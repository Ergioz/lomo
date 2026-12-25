# shellcheck shell=bash
# Sourced by `factory-run`: the turns and refused commands of a headless run, counted from its transcripts.
#
# The JSON result of `claude -p` covers only the last wake after background tasks: it reports a fraction of the turns
# and no refusals. The transcripts (the session file and one per subagent) have both.
# Use: `factory_record <session_id>`, prints nothing and returns 1 when there is no transcript.

# How a refused call reads in a tool result: a denied or not-allowed command, a path or a command shape the harness blocks.
_factory_refused='has been denied|requires approval|requires? (your )?permission|was blocked\. For security|creates git repository structure files'

factory_record() { # <session_id>
  local projects="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/projects" main files=() f turns=0 n id cmd refused=()
  main="$(find "$projects" -name "$1.jsonl" -print -quit 2>/dev/null)"
  [ -n "$main" ] || return 1
  files=("$main")
  for f in "${main%.jsonl}"/subagents/*.jsonl; do [ ! -f "$f" ] || files+=("$f"); done

  for f in "${files[@]}"; do
    # One model message spans several lines (one per content block), so count its ids once.
    n="$(yq -p json -oy 'select(.type == "assistant") | .message.id' "$f" | grep -v '^---$' | sort -u | wc -l)"
    turns=$((turns + n))
    while IFS= read -r id; do
      cmd="$(ID="$id" yq -p json -oy 'select(.type == "assistant") | .message.content[] | select(.type == "tool_use" and .id == strenv(ID)) | .input.command // .name' "$f" | grep -v '^---$' | head -1 || true)"
      refused+=("${cmd:0:110}")
    done < <(RE="$_factory_refused" yq -p json -oy 'select(.type == "user") | .message.content | select(tag == "!!seq") | .[] | select(.is_error == true and (.content | @json | test(strenv(RE)))) | .tool_use_id' "$f" | grep -v '^---$' || true)
  done

  echo "factory: $turns turns (${#files[@]} transcripts), ${#refused[@]} refused"
  [ "${#refused[@]}" -eq 0 ] || printf 'factory:   refused: %s\n' "${refused[@]}"
}
