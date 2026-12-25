# `lomo core lint`: validates every manifest and checks that each tracked file has exactly one owner.
#
# Sourced by `sh/lomo`. Two stages (manifests, ownership) drawn like any other long verb; one summary
# line when green, one line per problem otherwise.
# shellcheck shell=bash

# Stage 1: each manifest on its own (fields, layers, parts, verbs, nix files).
lint_manifests() {
  load_index
  local errors=0 n d m l g v run sub p part key
  err() { printf 'lomo core lint: %s\n' "$*"; errors=$((errors + 1)); }
  for m in "${INDEX_ERRORS[@]}"; do err "$m"; done

  # The part-folder list lives in two places (this shell and the flake's discovery): keep them equal.
  local nix_parts
  nix_parts="$(grep -oE 'partDirs = \[[^]]*\]' "$ROOT/core/nix/discover.nix" | grep -oE '"[a-z]+"' | tr -d '"' | tr '\n' ' ')"
  [ "${nix_parts% }" = "$PART_DIRS" ] || err "core/nix/discover.nix partDirs (${nix_parts% }) differs from PART_DIRS in core/sh/lib/manifest.sh ($PART_DIRS)"

  mapfile -t valid_layers < <(layers)
  for n in "${OBJ_NAMES[@]}"; do
    d="${OBJ_DIR[$n]}"
    [ "$(basename "$d")" = "$n" ] || err "$d/object.toml: name '$n' differs from the folder name"
    [ -n "$(field "$n" '.summary // ""')" ] || err "$d/object.toml: no summary"
    l="$(field "$n" '.layer // ""')"
    if [ -z "$l" ]; then err "$d/object.toml: no layer"
    elif ! printf '%s\n' "${valid_layers[@]}" | grep -qx -- "$l"; then err "$d/object.toml: unknown layer '$l' (see core/layers.toml)"; fi

    while IFS= read -r g; do
      [ -n "$g" ] || continue
      [ -n "${OBJ_DIR[$g]:-}" ] || err "$d/object.toml: depends on '$g', which is not an object"
    done < <(list "$n" '.depends')

    # Folders inside an object: a part (one per file type) or a child object.
    while IFS= read -r sub; do
      part="$(basename "$sub")"
      if [ -f "$ROOT/$sub/object.toml" ]; then continue; fi
      case " $PART_DIRS " in *" $part "*) ;; *) err "$sub: neither a part ($PART_DIRS) nor an object (no object.toml)" ;; esac
    done < <(cd "$ROOT" && find "$d" -mindepth 1 -maxdepth 1 -type d | sort)

    while IFS= read -r part; do
      [ -n "$part" ] || continue
      case " $PART_DIRS " in *" $part "*) ;; *) err "$d/object.toml: unknown part '$part'" ;; esac
      [ -d "$ROOT/$d/$part" ] || err "$d/object.toml: part '$part' has no folder $d/$part/"
    done < <(field "$n" '(.parts // {}) | keys | .[]')

    while IFS= read -r v; do
      [ -n "$v" ] || continue
      if [ "$(field "$n" ".verbs.$v.builtin // false")" = "true" ]; then continue; fi
      run="$(field "$n" ".verbs.$v.run // \"\"")"
      [ -n "$run" ] || { err "$d/object.toml: verb '$v' has no run"; continue; }
      [ -x "$ROOT/$d/$run" ] || err "$d/$run: verb '$v' runs a file that is missing or not executable"
      [ -n "$(field "$n" ".verbs.$v.summary // \"\"")" ] || err "$d/object.toml: verb '$v' has no summary"
    done < <(field "$n" '(.verbs // {}) | keys | .[]')

    for key in $(field "$n" '(.nix // {}) | keys | .[]'); do
      case "$key" in
        home|system) [ -f "$ROOT/$d/$(field "$n" ".nix.$key")" ] || err "$d/object.toml: nix.$key names a file that does not exist" ;;
        option) ;;
        *) err "$d/object.toml: unknown nix field '$key'" ;;
      esac
    done
  done
  [ "$errors" -eq 0 ]
}

# Succeeds when `core/export.toml` excludes the path or glob $1 (one of its patterns covers it).
export_excludes() {
  local pat
  [ -f "$ROOT/core/export.toml" ] || return 1
  while IFS= read -r pat; do
    # shellcheck disable=SC2254
    case $1 in $pat) return 0 ;; esac
  done < <(yq -p toml -oy '.exclude[]' "$ROOT/core/export.toml" 2>/dev/null)
  return 1
}

# Stage 2: paths the manifests name exist, and every tracked file has exactly one owner.
# The last line on success is `@summary ...`, printed by the caller.
lint_ownership() {
  compute_owners
  local errors=0 n d g p hit key file
  err() { printf 'lomo core lint: %s\n' "$*"; errors=$((errors + 1)); }

  for n in "${OBJ_NAMES[@]}"; do
    d="${OBJ_DIR[$n]}"
    for key in owns touches; do
      while IFS= read -r g; do
        [ -n "$g" ] || continue
        hit=0
        for p in "${FILES[@]}"; do
          # shellcheck disable=SC2053
          if [[ $p == $g ]]; then hit=1; break; fi
        done
        # A claim on files the public export leaves out (core/export.toml) legitimately matches nothing in the public copy.
        [ "$hit" -eq 1 ] || export_excludes "$g" || err "$d/object.toml: $key '$g' matches no tracked file"
      done < <(list "$n" ".$key")
    done
  done
  for file in "${UNOWNED[@]}"; do err "$file: no owner (put it in an object folder or claim it with an owns glob)"; done
  for file in "${DOUBLE[@]}"; do err "${file%%: *}: more than one owner (${file#*: })"; done

  [ "$errors" -eq 0 ] || return 1
  printf '@summary ok (%s objects, %s layers, %s files)\n' \
    "${#OBJ_NAMES[@]}" "$(layers | wc -l)" "${#FILES[@]}"
}

# Stage 3: the layer rule (plan decision 3, frozen in phase 4).
#   - an edge A -> B (A lists B in `depends`, or a QML file of A has a directory import into B) must
#     not point to a higher layer; the same layer is fine, cycles are not;
#   - `core` is infrastructure: edges to it are ignored;
#   - a child object declares a layer that is not higher than its parent's;
#   - a QML import into another object must be declared in `depends`, and every import must exist;
#   - an import into a folder no object owns is an error;
#   - a `depends` between two QML objects with no import between them is a warning (it may be real
#     through Nix or the daemon, which this lint cannot see).
# Prints `@warn ...` lines for the caller.
lint_layers() {
  load_index
  local errors=0 n d l p best rank_n rank_t from to key f imp dir rel t i changed out
  err() { printf 'lomo core lint: %s\n' "$*"; errors=$((errors + 1)); }
  declare -A RANK=() EDGE=() HAS_QML=() IMPORTED=()
  declare -a EDGES=()
  i=0
  while IFS= read -r l; do RANK[$l]=$i; i=$((i + 1)); done < <(layers)

  # owner_of_path <repo-relative path>: the deepest object folder holding it, "" when none.
  owner_of_path() {
    local x o best="" bl=0
    for o in "${OBJ_NAMES[@]}"; do
      x="${OBJ_DIR[$o]}"
      if [[ $1 == "$x" || $1 == "$x/"* ]] && [ "${#x}" -gt "$bl" ]; then best="$o"; bl="${#x}"; fi
    done
    printf '%s' "$best"
  }
  add_edge() { # from to why
    [ "$1" != "$2" ] && [ "$2" != core ] && [ "$1" != core ] || return 0
    if [ -z "${EDGE["$1:$2"]:-}" ]; then EDGE["$1:$2"]="$3"; EDGES+=("$1:$2"); fi
  }

  for n in "${OBJ_NAMES[@]}"; do
    d="${OBJ_DIR[$n]}"
    l="$(field "$n" '.layer // ""')"
    [ -n "${RANK[$l]:-}" ] || continue
    best=""
    for p in "${OBJ_NAMES[@]}"; do
      [ "$p" != "$n" ] || continue
      if [[ $d == "${OBJ_DIR[$p]}/"* ]]; then best="$p"; fi
    done
    if [ -n "$best" ] && [ "$best" != core ]; then
      p="$(field "$best" '.layer // ""')"
      if [ -n "${RANK[$p]:-}" ] && [ "${RANK[$l]}" -gt "${RANK[$p]}" ]; then
        err "$d/object.toml: layer '$l' is higher than its parent '$best' ($p)"
      fi
    fi
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      [ -n "${OBJ_DIR[$t]:-}" ] || continue
      add_edge "$n" "$t" "depends"
    done < <(list "$n" '.depends')
  done

  # Directory imports of every QML file. The Quickshell config root is `objects/`, so an import is
  # a plain relative folder. Files outside an object folder (the entries `objects/*.qml`) are only
  # checked for the folder existing: they are wiring, not an object.
  while IFS= read -r f; do
    n="$(owner_of_path "$f")"
    [ -n "$n" ] && HAS_QML[$n]=1
    while IFS= read -r imp; do
      [ -n "$imp" ] || continue
      dir="$(dirname "$f")"
      rel="$(realpath -m --relative-to="$ROOT" "$ROOT/$dir/$imp")"
      case "$rel" in
        ..|../*) err "$f: import \"$imp\" leaves the repository"; continue ;;
      esac
      if [ ! -d "$ROOT/$rel" ]; then err "$f: import \"$imp\" names a folder that does not exist"; continue; fi
      [ -n "$n" ] || continue
      t="$(owner_of_path "$rel")"
      if [ -z "$t" ]; then err "$f: import \"$imp\" names a folder no object owns"; continue; fi
      [ "$t" != "$n" ] || continue
      IMPORTED["$n:$t"]=1
      # A here-string, not `list | grep -q`: under pipefail grep closing the pipe early fails at random.
      if [ "$t" != core ] && ! grep -qx -- "$t" <<< "$(list "$n" '.depends')"; then
        err "$f: imports $t ($rel) but '$n' does not list it in depends"
      fi
      add_edge "$n" "$t" "QML import in $f"
    done < <(sed -n 's/^[[:space:]]*import[[:space:]]\{1,\}"\([^"]*\)".*/\1/p' "$ROOT/$f")
  done < <(cd "$ROOT" && find objects core -name '*.qml' 2>/dev/null | sort)

  for key in "${EDGES[@]}"; do
    from="${key%%:*}"; to="${key#*:}"
    rank_n="${RANK[$(field "$from" '.layer // ""')]:-}"
    rank_t="${RANK[$(field "$to" '.layer // ""')]:-}"
    [ -n "$rank_n" ] && [ -n "$rank_t" ] || continue
    if [ "$rank_t" -gt "$rank_n" ]; then
      err "${OBJ_DIR[$from]}/object.toml: '$from' ($(field "$from" '.layer')) reaches up to '$to' ($(field "$to" '.layer')) through ${EDGE[$key]}"
    fi
  done

  # Cycles: drop objects with no outgoing edge to a remaining object until nothing changes.
  declare -A ALIVE=()
  for n in "${OBJ_NAMES[@]}"; do ALIVE[$n]=1; done
  changed=1
  while [ "$changed" -eq 1 ]; do
    changed=0
    for n in "${!ALIVE[@]}"; do
      out=0
      for key in "${EDGES[@]}"; do
        if [ "${key%%:*}" = "$n" ] && [ -n "${ALIVE[${key#*:}]:-}" ]; then out=1; break; fi
      done
      if [ "$out" -eq 0 ]; then unset "ALIVE[$n]"; changed=1; fi
    done
  done
  if [ "${#ALIVE[@]}" -gt 0 ]; then err "dependency cycle among: $(printf '%s\n' "${!ALIVE[@]}" | sort | paste -sd' ' -)"; fi

  for key in "${EDGES[@]}"; do
    [ "${EDGE[$key]}" = depends ] || continue
    from="${key%%:*}"; to="${key#*:}"
    if [ -n "${HAS_QML[$from]:-}" ] && [ -n "${HAS_QML[$to]:-}" ] && [ -z "${IMPORTED[$key]:-}" ]; then
      printf '@warn %s depends on %s but no QML import links them\n' "$from" "$to"
    fi
  done
  [ "$errors" -eq 0 ]
}

cmd_lint() {
  local log1 log2 log3 problems=0 summary warns
  log1="$(mktemp)"; log2="$(mktemp)"; log3="$(mktemp)"
  stage_run 0 3 "manifests" "" "$log1" lint_manifests || true
  stage_run 1 3 "ownership" "" "$log2" lint_ownership || true
  stage_run 2 3 "layers" "" "$log3" lint_layers || true
  problems="$(cat "$log1" "$log2" "$log3" | grep -c '^lomo core lint: ' || true)"
  if [ "$problems" -gt 0 ]; then
    grep -h '^lomo core lint: ' "$log1" "$log2" "$log3" >&2
    printf 'lomo core lint: %s problem(s)\n' "$problems" >&2
    rm -f "$log1" "$log2" "$log3"
    return 1
  fi
  summary="$(grep -h '^@summary ' "$log2" | sed 's/^@summary //')"
  warns="$(grep -h '^@warn ' "$log3" | sed 's/^@warn /lomo core lint: warning: /')"
  rm -f "$log1" "$log2" "$log3"
  [ -z "$warns" ] || printf '%s\n' "$warns" >&2
  printf 'lomo core lint: %s\n' "$summary"
}
