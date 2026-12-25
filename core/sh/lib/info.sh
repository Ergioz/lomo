# `lomo core map`, `lomo core stats` and `lomo <object> info`: read-only views of the objects and the call log.
#
# Sourced by `sh/lomo`.
# shellcheck shell=bash

cmd_map() {
  load_index
  local l n d depth
  while IFS= read -r l; do
    printf '%s\n' "$l"
    for n in "${OBJ_NAMES[@]}"; do
      [ "$(field "$n" '.layer // ""')" = "$l" ] || continue
      d="${OBJ_DIR[$n]}"
      depth=$(awk -F/ '{ print NF - 1 }' <<< "$d")
      [ "$d" = core ] && depth=1
      printf '  %*s%-16s %s\n' $(((depth - 1) * 2)) '' "$n" "$(field "$n" '.summary // ""')"
    done
  done < <(layers)
}

cmd_info() {
  local n="$1" d v h readme files
  d="${OBJ_DIR[$n]}"
  compute_owners
  files="$(owned_files "$n" | wc -l)"
  printf '%s (layer %s): %s\n' "$n" "$(field "$n" '.layer // ""')" "$(field "$n" '.summary // ""')"
  printf 'folder: %s/   owned files: %s\n' "$d" "$files"
  readme="$d/README.md"; [ -f "$ROOT/$readme" ] && printf 'readme: %s\n' "$readme"
  printf 'depends: %s\n' "$(list "$n" '.depends' | paste -sd, - | sed 's/^$/-/')"
  printf 'used by: %s\n' "$(dependents_of "$n" | paste -sd, - | sed 's/^$/-/')"
  printf 'verbs: check info'
  for v in $(field "$n" '(.verbs // {}) | keys | .[]'); do
    case "$v" in check|info) ;; *) printf ' %s' "$v" ;; esac
  done
  printf '\n'
  for h in $(field "$n" '(.hazards // {}) | keys | .[]'); do
    printf 'hazard %s: %s\n' "$h" "$(field "$n" ".hazards.$h.summary // \"\"")"
  done
}

cmd_stats() {
  local log="${LOMO_STATE:-$HOME/.local/state/lomo}/calls.log"
  [ -s "$log" ] || { echo "lomo core stats: no calls logged yet ($log)"; return 0; }
  printf '%-16s %-10s %6s %6s %10s %8s\n' object verb calls failed out-bytes avg-ms
  awk -F'\t' '{ k = $2 "\t" $3; c[k]++; if ($6 != 0) f[k]++; b[k] += $5; t[k] += $4 }
    END { for (k in c) { split(k, a, "\t"); printf "%-16s %-10s %6d %6d %10d %8d\n", a[1], a[2], c[k], f[k], b[k], t[k] / c[k] } }' "$log" | sort -k5,5nr
}
