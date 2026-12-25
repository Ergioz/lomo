# shellcheck shell=bash
# Sourced by the live-session scripts of `uiverify` (click, keys, sendkeys, panel, snap): refuses to run under a factory run.
#
# A factory run (`LOMO_FACTORY=1`) is headless and unattended, so a script that moves the real pointer, sends keys to the focused
# window or opens panels of the live shell must not act. Verification there goes through `lomo-gallery` or `lomo-e2e`, which run
# their own process. Use: `lomo_factory_guard "$(basename "$0")"` as the first command after `set -euo pipefail`.

lomo_factory_guard() {
  if [ "${LOMO_FACTORY:-}" = 1 ]; then
    echo "$1: refusing to act on the live session under LOMO_FACTORY=1; use lomo-gallery or lomo-e2e" >&2
    exit 1
  fi
}
