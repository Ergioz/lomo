# Progress display for long `lomo` verbs: the stage and percentage on a live line, with the last line of what the stage prints.
#
# Sourced by `sh/lomo`. Drawn on the terminal the call started on (fd 3), never on stdout, so an
# agent reading stdout sees none of it. Modes (`--progress=`): `auto` draws only on a terminal,
# `plain` prints one line per finished stage to stderr, `none` is silent.
# shellcheck shell=bash

# stage_run <index> <total> <label> <typical-seconds|""> <logfile> <command...>
# Runs the command with its output in <logfile>, drawing progress while it runs; returns its exit code.
stage_run() {
  local idx="$1" total="$2" label="$3" typical="$4" log="$5" pid rc start now secs
  shift 5
  start=$(date +%s)
  ( "$@" ) >"$log" 2>&1 &
  pid=$!
  # shellcheck disable=SC2064
  trap "kill $pid 2>/dev/null" INT TERM
  if [ "$LOMO_PROGRESS_MODE" = bar ]; then
    while kill -0 "$pid" 2>/dev/null; do
      now=$(date +%s); secs=$((now - start))
      draw_progress "$idx" "$total" "$label" "$secs" "$typical" "$log"
      sleep 0.25
    done
  fi
  wait "$pid" && rc=0 || rc=$?
  trap - INT TERM
  secs=$(( $(date +%s) - start ))
# shellcheck disable=SC2034
  STAGE_SECS="$secs"
  if [ "$LOMO_PROGRESS_MODE" = bar ]; then printf '\r\033[K' >&3; fi
  if [ "$LOMO_PROGRESS_MODE" != none ] && [ "$LOMO_PROGRESS_MODE" != bar ]; then
    printf '[%s/%s] %s: %s (%ss)\n' "$((idx + 1))" "$total" "$label" "$([ "$rc" -eq 0 ] && echo ok || echo FAILED)" "$secs" >&3
  fi
  return "$rc"
}

# stage_run_logged <index> <total> <label> <times-file> <run-log> <command...>
# One stage of `check` or of a verb: looks up the label's typical time in <times-file>, runs it through `stage_run`,
# appends `==> <label> (exit N, Ns)` and its output to <run-log>. Sets STAGE_RC, STAGE_SECS and, when it failed, STAGE_TAIL
# (the last 40 lines of its output); the caller decides what a failure means.
stage_run_logged() {
  local idx="$1" total="$2" label="$3" timesfile="$4" runlog="$5" typical stagelog
  shift 5
  typical="$(awk -F'\t' -v l="$label" '$1 == l { print $2 }' "$timesfile" 2>/dev/null || true)"
  stagelog="$(mktemp)"
  # shellcheck disable=SC2034
  stage_run "$idx" "$total" "$label" "$typical" "$stagelog" "$@" && STAGE_RC=0 || STAGE_RC=$?
  { printf '==> %s (exit %s, %ss)\n' "$label" "$STAGE_RC" "$STAGE_SECS"; cat "$stagelog"; } >> "$runlog"
  # shellcheck disable=SC2034
  STAGE_TAIL=""
  # shellcheck disable=SC2034
  [ "$STAGE_RC" -eq 0 ] || STAGE_TAIL="$(tail -n 40 "$stagelog")"
  rm -f "$stagelog"
}

draw_progress() { # index total label elapsed typical logfile
  local idx="$1" total="$2" label="$3" secs="$4" typical="$5" log="$6" fp=0 pct filled bar width last head
  if [ -n "$typical" ] && [ "$typical" -gt 0 ]; then
    fp=$((secs * 100 / typical)); [ "$fp" -le 95 ] || fp=95
  fi
  pct=$(( (idx * 100 + fp) / total ))
  filled=$((pct * 20 / 100))
  bar="$(printf '%*s' "$filled" '' | tr ' ' '#')$(printf '%*s' $((20 - filled)) '' | tr ' ' '-')"
  head="$(printf '[%s] %3s%% (%s/%s) %s %ss' "$bar" "$pct" "$((idx + 1))" "$total" "$label" "$secs")"
  if [ -n "$typical" ] && [ "$typical" -gt 0 ]; then head="$head/~${typical}s"; fi
  width="$(stty size <&3 2>/dev/null | cut -d' ' -f2)"; width="${width:-80}"
  # The last line of the stage's output, so activity is visible even when no percentage moves.
  last="$(tail -n 1 "$log" 2>/dev/null | sed 's/\x1b\[[0-9;]*[A-Za-z]//g' | awk -F'\r' 'END { print $NF }')"
  printf '\r\033[K%s' "$(printf '%s  %s' "$head" "$last" | cut -c1-"$((width - 1))")" >&3
}
