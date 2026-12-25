# Manifest access for the lomo dispatcher: finds every object.toml, reads fields with yq and decides who owns each tracked file.
#
# Sourced by `sh/lomo`; needs `ROOT` and `CORE_DIR` set. Fields are read with `yq` so a manifest
# is plain TOML; a missing field reads as an empty string (use `// ""` in the expression).
# shellcheck shell=bash

# Folders an object may hold besides child objects: one per file type, so a new language is a new folder.
# shellcheck disable=SC2034
PART_DIRS="nix qml js css py rs sh data seed assets"

declare -A OBJ_DIR=()
declare -a OBJ_NAMES=()
declare -a INDEX_ERRORS=()

# q <manifest> <yq-expression>: the value, "" when missing.
q() { yq -p toml -oy "$2" "$1" 2>/dev/null; }

manifest_paths() { (cd "$ROOT" && find core objects -name object.toml 2>/dev/null | sort); }

load_index() {
  [ "${#OBJ_NAMES[@]}" -eq 0 ] || return 0
  local m n d
  while IFS= read -r m; do
    n="$(q "$ROOT/$m" '.name // ""')"
    d="$(dirname "$m")"
    if [ -z "$n" ]; then INDEX_ERRORS+=("$m: no name"); continue; fi
    if [ -n "${OBJ_DIR[$n]:-}" ]; then INDEX_ERRORS+=("$m: the name '$n' is already used by ${OBJ_DIR[$n]}"); continue; fi
    OBJ_DIR[$n]="$d"
    OBJ_NAMES+=("$n")
  done < <(manifest_paths)
}

# field <object> <expression>
field() { q "$ROOT/${OBJ_DIR[$1]}/object.toml" "$2"; }

# hosts_dir: the folder of the Host Profiles (`hosts` in the `system` manifest), relative to the repository.
hosts_dir() { printf '%s/%s' "${OBJ_DIR[system]}" "$(field system '.hosts // ""')"; }
# list <object> <expression yielding a list>: one item per line
list() { q "$ROOT/${OBJ_DIR[$1]}/object.toml" "($2 // [])[]"; }

layers() { q "$CORE_DIR/layers.toml" '.layers[]'; }

# gate_rules: `<flag><TAB><glob>` for every `[gate]` entry of every object. The flag says what a changed file needs
# from `lomo core gate` (rust, qml, nix, fox) or that it needs nothing (ignore); the glob is a repository-relative path.
gate_rules() {
  load_index
  local n flag g
  for n in "${OBJ_NAMES[@]}"; do
    for flag in rust qml nix fox ignore; do
      while IFS= read -r g; do
        [ -n "$g" ] || continue
        printf '%s\t%s\n' "$flag" "$g"
      done < <(list "$n" ".gate.$flag")
    done
  done
}

# Tracked files (the index, so `git add -N` files count), or every file when there is no git.
list_files() {
  local f
  if git -C "$ROOT" rev-parse --git-dir >/dev/null 2>&1; then
    git -C "$ROOT" ls-files -c | while IFS= read -r f; do [ -e "$ROOT/$f" ] && printf '%s\n' "$f"; done
  else
    (cd "$ROOT" && find . -type f -not -path './.git/*' | sed 's|^\./||' | sort)
  fi
}

declare -A OWNER=()
declare -a UNOWNED=() DOUBLE=()
declare -a FILES=()

# Fill OWNER (file -> owner), UNOWNED and DOUBLE. An owner is the deepest object folder holding the
# file, or an `owns` glob of an object; exactly one is required.
compute_owners() {
  load_index
  local f n d best bestlen g owners cand
  declare -A owns_of=()
  for n in "${OBJ_NAMES[@]}"; do owns_of[$n]="$(list "$n" '.owns')"; done
  mapfile -t FILES < <(list_files)
  for f in "${FILES[@]}"; do
    declare -A seen=()
    best="" bestlen=0
    for n in "${OBJ_NAMES[@]}"; do
      d="${OBJ_DIR[$n]}"
      if [[ $f == "$d/"* ]] && [ "${#d}" -gt "$bestlen" ]; then best="$n"; bestlen="${#d}"; fi
      while IFS= read -r g; do
        [ -n "$g" ] || continue
        # shellcheck disable=SC2053
        if [[ $f == $g ]]; then seen[$n]=1; fi
      done <<< "${owns_of[$n]}"
    done
    [ -z "$best" ] || seen[$best]=1
    owners="${!seen[*]}"
    cand="${#seen[@]}"
    unset seen
    if [ "$cand" -eq 0 ]; then UNOWNED+=("$f")
    elif [ "$cand" -gt 1 ]; then DOUBLE+=("$f: $owners")
    else
      OWNER[$f]="$owners"
    fi
  done
}

# owned_files <object>: its files, one per line (needs compute_owners)
owned_files() {
  local f
  for f in "${FILES[@]}"; do [ "${OWNER[$f]:-}" = "$1" ] && printf '%s\n' "$f"; done
  return 0
}

# Names of the objects whose `depends` lists $1.
dependents_of() {
  local n
  for n in "${OBJ_NAMES[@]}"; do
    grep -qx -- "$1" <<< "$(list "$n" '.depends')" && printf '%s\n' "$n"
  done
  return 0
}
