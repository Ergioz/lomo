# Which flake builds a host: the checkout for a host kept in it, else the private flake that imports lomo (`lib.mkHost`).
# Sourced by the session verbs, `lomo <object> check` and the gate.
# shellcheck shell=bash
# shellcheck disable=SC2034 # `flake_ref` and `flake_opts` are read by the scripts that source this file

# Where private hosts live when they are not in the checkout.
private="${LOMO_PRIVATE:-$HOME/lomo-private}"
flake_repo="${LOMO_ROOT:-$HOME/lomo}"

# The hosts that can be evaluated from here, one name per line.
host_names() {
  local d
  for d in "$flake_repo"/objects/system/nix/hosts/*/ "$private"/hosts/*/; do
    # `if`: with no host at all the unmatched glob must not fail the caller (`set -e`).
    if [ -f "$d/default.nix" ]; then basename "$d"; fi
  done | sort -u
}

# flake_of <host> : sets `flake_ref` (the flake) and `flake_opts` (options for nix and nixos-rebuild). The private flake is
# built with the checkout in place of its pinned lomo input.
flake_of() {
  if [ ! -f "$flake_repo/objects/system/nix/hosts/$1/default.nix" ] && [ -f "$private/hosts/$1/default.nix" ]; then
    flake_ref="$private"
    flake_opts=(--override-input lomo "git+file://$flake_repo")
  else
    flake_ref="$flake_repo"
    flake_opts=()
  fi
}
