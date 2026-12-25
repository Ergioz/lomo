# `lomo <object> check`: lint and tests of the object's parts, an eval of the hosts that use it, then its dependents; cached when unchanged.
#
# Sourced by `sh/lomo`. Stages are planned first so progress can show `n/N` and a percentage; each
# stage's full output goes to a log, stdout gets one summary line (the failing stage's tail on failure).
# shellcheck shell=bash

STATE="${LOMO_STATE:-$HOME/.local/state/lomo}"

# shellcheck source=core/sh/lib/flake.sh
. "${BASH_SOURCE[0]%/*}/flake.sh"

# A command whose first word is not installed runs through `nix shell nixpkgs#<word>`.
with_tool() {
  local first="${1%% *}"
  if command -v "$first" >/dev/null 2>&1; then printf '%s' "$1"
  else printf 'env -u LD_LIBRARY_PATH nix shell nixpkgs#%s --command bash -c %q' "$first" "$1"; fi
}

# Hash of what a green check covered: the object's files, its dependencies' files, and for an
# object with Nix code the host profiles and the flake that enable it.
check_hash() {
  local n="$1" dep f hosts h
  hosts="$(hosts_dir)"
  {
    owned_files "$n"
    for dep in $(list "$n" '.depends'); do owned_files "$dep"; done
    if [ -n "$(field "$n" '.nix.home // .nix.system // ""')" ]; then
      for f in "${FILES[@]}"; do case "$f" in "$hosts"/*/default.nix|flake.nix|flake.lock) printf '%s\n' "$f" ;; esac; done
    fi
    # Private hosts are outside the checkout, so their files are hashed by their own paths.
    if [ -n "$(field "$n" '.nix.home // .nix.system // ""')" ]; then
      for h in "$private"/hosts/*/default.nix "$private"/local.nix "$private"/flake.nix; do [ -f "$h" ] && printf '%s\n' "$h"; done
    fi
  } | sort -u | (cd "$ROOT" && xargs -r sha256sum) | sha256sum | cut -d' ' -f1
}

# Emit the result as text or, with --json, as one JSON object.
check_result() { # object ok summary details
  if [ "${LOMO_JSON:-0}" = 1 ]; then
    O="$1" K="$2" S="$3" D="${4:-}" yq -n -o=json -I0 '.object = strenv(O) | .verb = "check" | .ok = (strenv(K) == "true") | .summary = strenv(S) | .details = strenv(D)'
  else
    printf '%s\n' "$3"
    [ -z "${4:-}" ] || printf '%s\n' "$4"
  fi
}

# eval_host <host>: evaluate (no build) the host's system if the object is enabled there.
eval_host() {
  local host="$1" opt enabled
  opt="$(field "$CHECK_OBJ" '.nix.option // ""')"
  cd "$ROOT" || return 1
  flake_of "$host"
  local conf="$flake_ref#nixosConfigurations.$host.config"
  # An object that declares no enable option (the `system` barrel) applies to every host: evaluate the system itself.
  # An empty option would make `config.` evaluate the whole configuration tree and never finish.
  if [ -z "$opt" ]; then
    nix eval "$conf.system.build.toplevel.drvPath" "${flake_opts[@]}"
    return
  fi
  if [ -n "$(field "$CHECK_OBJ" '.nix.home // ""')" ]; then
    enabled="$(nix eval "$conf.home-manager.users" "${flake_opts[@]}" --apply "u: (builtins.head (builtins.attrValues u)).${opt}")"
  else
    enabled="$(nix eval "$conf.${opt}" "${flake_opts[@]}")"
  fi
  if [ "$enabled" != true ]; then echo "$CHECK_OBJ is not enabled on $host: nothing to evaluate"; return 0; fi
  nix eval "$conf.system.build.toplevel.drvPath" "${flake_opts[@]}"
}

run_dependent() { (LOMO_DEPENDENTS=0 LOMO_JSON=0 LOMO_PROGRESS_MODE=none "$SELF" "$1" check); }
run_cmd() { (cd "$ROOT" && bash -c "$(with_tool "$1")"); }

cmd_check() {
  local n="$1" force="${2:-0}" d p kind files cmd dep host hosts touched hash cachefile timesfile
  local i total runlog runner failed="" tail_out
  d="${OBJ_DIR[$n]}"
  CHECK_OBJ="$n"
  compute_owners
  mkdir -p "$STATE/cache" "$STATE/logs"
  cachefile="$STATE/cache/$n.check"
  timesfile="$STATE/cache/$n.times"
  runlog="$STATE/logs/$n.check.log"
  hash="$(check_hash "$n")"
  if [ "$force" != 1 ] && [ "$(field "$n" '.verbs.check.cache // true')" = "true" ] \
     && [ -f "$cachefile" ] && [ "$(cat "$cachefile")" = "$hash" ]; then
    check_result "$n" true "$n check: unchanged since the last green check (--force to run again)"
    return 0
  fi

  # Plan: label, kind (cmd | host | dep) and argument of every stage, before any runs.
  local -a SLABEL=() SKIND=() SARG=()
  add() { SLABEL+=("$1"); SKIND+=("$2"); SARG+=("$3"); }
  if [ -n "$(field "$n" '.verbs.check.run // ""')" ]; then
    add "check script" cmd "$d/$(field "$n" '.verbs.check.run')"
  else
    for p in $(field "$n" '(.parts // {}) | keys | .[]'); do
      files="$(owned_files "$n" | grep -E "^$d/$p/" | grep -vE '/object\.toml$' | while IFS= read -r f; do printf '%q ' "$f"; done || true)"
      for kind in lint test; do
        cmd="$(field "$n" ".parts.$p.$kind // \"\"")"
        [ -n "$cmd" ] || continue
        if [[ $cmd == *"{files}"* ]] && [ -z "$files" ]; then continue; fi
        cmd="${cmd//\{files\}/$files}"
        cmd="${cmd//\{dir\}/$d/$p}"
        add "$p $kind" cmd "$cmd"
      done
    done
  fi
  if [ -n "$(field "$n" '.nix.home // .nix.system // ""')" ]; then
    touched="$({ git -C "$ROOT" diff --name-only HEAD; git -C "$ROOT" ls-files --others --exclude-standard; } 2>/dev/null | grep -E "^$d/.*\.nix$" || true)"
    if [ -n "$touched" ] || [ "$force" = 1 ]; then
      for host in $(host_names); do add "eval $host" host "$host"; done
    fi
  fi
  if [ "${LOMO_DEPENDENTS:-1}" = 1 ]; then
    for dep in $(dependents_of "$n"); do add "dependent $dep" dep "$dep"; done
  fi

  total="${#SLABEL[@]}"
  : > "$runlog"
  local times=""
  for ((i = 0; i < total; i++)); do
    case "${SKIND[$i]}" in
      cmd) runner=run_cmd ;;
      host) runner=eval_host ;;
      dep) runner=run_dependent ;;
    esac
    stage_run_logged "$i" "$total" "${SLABEL[$i]}" "$timesfile" "$runlog" "$runner" "${SARG[$i]}"
    if [ "$STAGE_RC" -ne 0 ]; then
      failed="${SLABEL[$i]}"
      tail_out="$STAGE_TAIL"
      break
    fi
    times="$times${SLABEL[$i]}"$'\t'"$STAGE_SECS"$'\n'
  done

  if [ -n "$failed" ]; then
    rm -f "$cachefile"
    check_result "$n" false "$n check: FAILED at $failed (full log: $runlog)" "$tail_out"
    return 1
  fi

  printf '%s' "$hash" > "$cachefile"
  printf '%s' "$times" > "$timesfile"
  check_result "$n" true "$n check: ok ($total stage(s), log: $runlog)"
}
