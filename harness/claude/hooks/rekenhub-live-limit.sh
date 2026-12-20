#!/usr/bin/env bash
# Limits paid model runs of the Rekenhub question generator to MAX runs per day.
# PreToolUse hook on Bash. Counts a command as a paid run only when it really starts the live suite
# (`npm run live`, or vitest with the live config or a .live.ts file) or curls Vertex AI directly.
# The command must stand at the start of a line or after && ; | : text that only mentions it
# (a grep, a heredoc, a commit message, a JSON edit) is not counted.
# Exit 2 blocks the command and tells the agent why.
MAX=50
STATE_DIR="$HOME/.claude/state"
COUNTER="$STATE_DIR/rekenhub-live-runs-$(date +%F)"

cmd=$(jq -r '.tool_input.command // empty')
[ -z "$cmd" ] && exit 0

B='(^|[;&|])[[:space:]]*([A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+)*'
PAT="${B}npm (run )?live([[:space:]]|$)|${B}(npx )?vitest[^|;&]*(--config[= ][^[:space:]]*live|\.live\.ts)|${B}curl[^|;&]*aiplatform\.googleapis\.com"

if printf '%s' "$cmd" | grep -Eq "$PAT"; then
  mkdir -p "$STATE_DIR"
  count=$(cat "$COUNTER" 2>/dev/null || echo 0)
  if [ "$count" -ge "$MAX" ]; then
    echo "Blocked: the Rekenhub live suite (paid Vertex AI calls) already ran $count times today; the limit is $MAX per day. Stop, and report the results and the open problem in the PR for Ayman. Do not try another way to call the models." >&2
    exit 2
  fi
  echo $((count + 1)) > "$COUNTER"
fi
exit 0
