#!/usr/bin/env bash
# Mac-only: start the multi-code-review stack (OrbStack + docker compose) just before
# a Bash call runs mcr.mjs, and stop it when the session that started it ends.
# Keeps factory-start identical to Windows. Never blocks the tool call: always exits 0.
#   mcr-stack.sh pre   (PreToolUse, matcher Bash)
#   mcr-stack.sh end   (SessionEnd)
MCR="$HOME/dev/vendor/phassle-multi-code-review"
STATE="$HOME/.claude/state/mcr-stack"
PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
input="$(cat)"
field() { printf '%s' "$input" | /usr/bin/python3 -I -c "import json,sys;d=json.load(sys.stdin);v=d$1;print(v or '')" 2>/dev/null; }
up() { curl -s -o /dev/null -m 2 -w '%{http_code}' http://127.0.0.1:7700/healthz | grep -q 200; }
mkdir -p "$STATE"

case "$1" in
  pre)
    cmd="$(field "['tool_input'].get('command')")"
    case "$cmd" in *mcr.mjs*) ;; *) exit 0 ;; esac
    up && exit 0
    echo "mcr-stack: starting OrbStack and the analyzer stack…" >&2
    orb start >/dev/null 2>&1
    (cd "$MCR" && docker compose up -d >/dev/null 2>&1)
    for _ in $(seq 1 60); do up && break; sleep 2; done
    if up; then
      sid="$(field ".get('session_id')")"
      [ -n "$sid" ] && touch "$STATE/$sid"
      echo "mcr-stack: ready" >&2
    else
      echo "mcr-stack: gateway still down; the review will be skipped" >&2
    fi
    ;;
  end)
    sid="$(field ".get('session_id')")"
    [ -n "$sid" ] && [ -e "$STATE/$sid" ] || exit 0
    rm -f "$STATE/$sid"
    # Another session still using it? Leave it running.
    [ -n "$(ls -A "$STATE" 2>/dev/null)" ] && exit 0
    (cd "$MCR" && docker compose stop >/dev/null 2>&1)
    orb stop >/dev/null 2>&1
    ;;
esac
exit 0
