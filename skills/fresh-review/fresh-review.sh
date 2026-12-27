#!/usr/bin/env bash
# Let Codex review a change that Claude built. Read-only: Codex cannot write to the worktree.
#
#   fresh-review.sh <worktree> <start> <ticket file> <model> <effort> <report file>
#   fresh-review.sh --recheck <worktree> <reviewed commit> <ticket file> <model> <effort> <report file> <findings file>
#
# Exit 0: the review ran and the report file has it, with the reviewed commit on the first line.
# Exit 2: called wrongly. Exit 3: not run; the last line on stderr says why.
# FRESH_REVIEW_MINUTES sets the time limit (default 20).
#
# Started from a terminal of the Herdr app, it also opens a tab in that space where the user can follow
# Codex live. The tab only shows the log (<report file>.log); closing it does not stop the review.
set -euo pipefail

if [ "${1:-}" = --watch ]; then  # what runs in that tab
  # Tells Herdr (OSC 7501) that this tab is Codex and how it is doing, so it is in the Agents list.
  status() { printf '\033]7501;state=%s:app=codex\033\\' "$1"; }
  status working
  tail -n +1 -f "$2" & viewer=$!
  while [ ! -e "$2.ended" ]; do sleep 1; done
  sleep 1; kill "$viewer" 2>/dev/null || true
  case "$(cat "$2.ended")" in "Review done"*) status done ;; *) status error ;; esac
  printf '\n=== %s\nPress Enter to close this tab. ' "$(cat "$2.ended")"
  read -r _ || true
  exit 0
fi

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
template="$here/review.md"; want=6
if [ "${1:-}" = --recheck ]; then template="$here/recheck.md"; want=7; shift; fi
[ $# -eq "$want" ] || { sed -n '4,9p' "$0" >&2; exit 2; }
worktree="$1"; start="$2"; ticket="$3"; model="$4"; effort="$5"; report="$6"; findings="${7:-}"

log="$report.log"
ended() { echo "$1" >"$log.ended"; }
not_run() { rm -f "$report"; [ ! -e "$log" ] || ended "Review not run: $1"; echo "not run: $1" >&2; exit 3; }

# Opens the tab without taking the user's focus. No Herdr, or anything goes wrong: no tab, same review.
show_in_herdr() {
  [ -n "${HC_TERMINAL_ID:-}" ] && command -v herdr-app >/dev/null && command -v python3 >/dev/null || return 0
  ha() { env -u HC_SESSION -u HC_TERMINAL_SOCKET HERDR_APP_HOME="$HOME/.config/herdr-app" herdr-app "$@"; }
  local space
  space="$(ha ls | python3 -c 'import json,sys
for s in json.load(sys.stdin)["spaces"]:
    if any(t["terminal"] == sys.argv[1] for tab in s["tabs"] for t in tab["terminals"]): print(s["id"])' "$HC_TERMINAL_ID")"
  [ -n "$space" ] || return 0
  ha do tab.new "$(python3 -c 'import json,sys
print(json.dumps({"name": sys.argv[1], "space": sys.argv[2], "folder": sys.argv[3], "focus": False,
                  "argv": ["bash", sys.argv[4], "--watch", sys.argv[5]]}))' \
    "Codex review" "$space" "$worktree" "$here/fresh-review.sh" "$log")"
}

[ -s "$ticket" ] || { echo "no ticket file: $ticket" >&2; exit 2; }
[ -z "$findings" ] || [ -s "$findings" ] || { echo "no findings file: $findings" >&2; exit 2; }
head="$(git -C "$worktree" rev-parse HEAD)" || exit 2
start="$(git -C "$worktree" rev-parse --verify "$start^{commit}")" || exit 2
[ -z "$(git -C "$worktree" status --porcelain)" ] || { echo "the worktree has uncommitted changes" >&2; exit 2; }
! git -C "$worktree" diff --quiet "$start...$head" || { echo "nothing changed since $start" >&2; exit 2; }

command -v codex >/dev/null || not_run "Codex is not installed"
codex login status >/dev/null 2>&1 || not_run "Codex is not logged in"

prompt="$(cat "$template")"
prompt="${prompt//'{{WORKTREE}}'/$worktree}"
prompt="${prompt//'{{START}}'/$start}"
prompt="${prompt//'{{HEAD}}'/$head}"
prompt="${prompt//'{{TICKET}}'/$ticket}"
prompt="${prompt//'{{FINDINGS}}'/$findings}"

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
mkdir -p "$(dirname "$report")"; log="$(cd "$(dirname "$report")" && pwd)/$(basename "$report").log"
rm -f "$log.ended"; echo "Codex ($model, $effort) reviews $worktree at $head" >"$log"
show_in_herdr >/dev/null 2>&1 || true
minutes="${FRESH_REVIEW_MINUTES:-20}"
# perl, because macOS has no `timeout`. It ends Codex and everything Codex started.
code=0
printf '%s' "$prompt" | perl -e '
  my $limit = shift; my $pid = fork;
  if (!$pid) { setpgrp; exec @ARGV or exit 127 }
  $SIG{ALRM} = sub { kill "TERM", -$pid; sleep 2; kill "KILL", -$pid; exit 124 };
  alarm $limit; waitpid $pid, 0; exit($? & 127 ? 1 : $? >> 8)' \
  "$((minutes * 60))" codex exec --ephemeral --sandbox read-only --cd "$worktree" \
  --model "$model" --effort "$effort" --output-last-message "$work/answer.md" - >>"$log" 2>&1 || code=$?

[ "$code" -ne 124 ] || not_run "Codex was not done after $minutes minutes"
[ "$code" -eq 0 ] || not_run "Codex stopped with an error: $(grep -iE 'error|limit' "$log" | tail -1 | cut -c1-300)"
[ -s "$work/answer.md" ] || not_run "Codex gave no answer"
[ -z "$(git -C "$worktree" status --porcelain)" ] || not_run "the worktree changed during the review"
[ "$(git -C "$worktree" rev-parse HEAD)" = "$head" ] || not_run "the branch moved during the review"

{ echo "Reviewed commit: $head by Codex ($model, $effort)"; echo; cat "$work/answer.md"; } >"$report"
ended "Review done: $report"
echo "reviewed $head: $report"
