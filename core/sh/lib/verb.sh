# Shared by the verbs of an object that run long steps: the same live stage line, full log and result line as `check`.
#
# Sourced by a verb script (`. "$LOMO_ROOT/core/sh/lib/verb.sh"`), run by the dispatcher, which exports `LOMO_OBJECT`
# and `LOMO_VERB` and keeps fd 3 open on the terminal. The contract of docs/agents/objects.md: one result line on stdout
# (`<object> <verb>: ok (...)` or `FAILED at <stage> (full log: ...)`), details only on failure, everything else in
# `~/.local/state/lomo/logs/<object>.<verb>.log`.
#   verb_begin                         # call first: empties the log
#   verb_stage <i> <n> <label> cmd...  # stage <i> (0-based) of <n>; stops the verb with the failure report if cmd fails
#   verb_ok "details"                  # the result line, exit 0
#   verb_fail "what" "details"         # the failure line plus the details, exit 1
# shellcheck shell=bash

VERB_STATE="${LOMO_STATE:-$HOME/.local/state/lomo}"
VERB_NAME="${LOMO_OBJECT:?verb.sh needs the dispatcher} ${LOMO_VERB:?}"
VERB_LOG="$VERB_STATE/logs/${LOMO_OBJECT}.${LOMO_VERB}.log"
VERB_TIMES="$VERB_STATE/cache/${LOMO_OBJECT}.${LOMO_VERB}.times"
LOMO_PROGRESS_MODE="${LOMO_PROGRESS_MODE:-none}"
# Without the dispatcher's fd 3 (a verb run by hand) progress goes to stderr.
{ true >&3; } 2>/dev/null || exec 3>&2
# shellcheck source=core/sh/lib/progress.sh
. "$LOMO_ROOT/core/sh/lib/progress.sh"

verb_begin() {
  mkdir -p "$VERB_STATE/logs" "$VERB_STATE/cache"
  : > "$VERB_LOG"
}

verb_fail() { # what, details
  printf '%s: FAILED at %s (full log: %s)\n' "$VERB_NAME" "$1" "$VERB_LOG"
  [ -z "${2:-}" ] || printf '%s\n' "$2"
  exit 1
}

verb_ok() { # details
  printf '%s: ok (%s, log: %s)\n' "$VERB_NAME" "$1" "$VERB_LOG"
}

verb_stage() { # index total label command...
  local idx="$1" total="$2" label="$3"
  shift 3
  stage_run_logged "$idx" "$total" "$label" "$VERB_TIMES" "$VERB_LOG" "$@"
  [ "$STAGE_RC" -eq 0 ] || verb_fail "$label" "$STAGE_TAIL"
  { grep -v "^$label	" "$VERB_TIMES" 2>/dev/null || true; printf '%s\t%s\n' "$label" "$STAGE_SECS"; } > "$VERB_TIMES.new"
  mv "$VERB_TIMES.new" "$VERB_TIMES"
}
