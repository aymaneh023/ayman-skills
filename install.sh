#!/usr/bin/env bash
# macOS setup. Links own skills from skills/ into Claude Code, Codex and Copilot CLI, clones the vendor repos into
# ~/dev/vendor, and links the vendor skills in vendor-links.txt into Claude Code; the ones
# named in codex-skills.txt go to Codex too. Safe to run again: it skips links that exist and
# pulls nothing.
set -euo pipefail
repo="$(cd "$(dirname "$0")" && pwd)"
vendor="$HOME/dev/vendor"
codex_skills="$HOME/.agents/skills"  # the user folder Codex documents

link() {  # link <target> <link path>
  if [ -e "$2" ] || [ -L "$2" ]; then
    # Leave a real folder alone; it is not ours to replace.
    [ -L "$2" ] || echo "skip $2 (exists, not a link)" >&2
    return
  fi
  ln -s "$1" "$2"
  echo "linked $2"
}

for skill in "$repo"/skills/*/; do
  [ -f "$skill/SKILL.md" ] || continue
  name="$(basename "$skill")"
  for root in "$HOME/.claude/skills" "$codex_skills" "$HOME/.copilot/skills"; do
    mkdir -p "$root"
    link "${skill%/}" "$root/$name"
  done
done

mkdir -p "$vendor"
for pair in "mattpocock-skills https://github.com/mattpocock/skills.git" \
            "phassle-skills https://github.com/phassle/skills.git" \
            "phassle-multi-code-review https://github.com/phassle/multi-code-review.git" \
            "ponytail https://github.com/DietrichGebert/ponytail.git"; do
  set -- $pair
  [ -d "$vendor/$1" ] || git clone "$2" "$vendor/$1"
done

mkdir -p "$HOME/.claude/skills"
while read -r name path; do
  [ -n "$name" ] || continue
  if [ ! -d "$vendor/$path" ]; then
    echo "missing $vendor/$path (vendor repo moved it?)" >&2
    continue
  fi
  link "$vendor/$path" "$HOME/.claude/skills/$name"
  if grep -qx "$name" "$repo/codex-skills.txt"; then link "$vendor/$path" "$codex_skills/$name"; fi
done < "$repo/vendor-links.txt"

# Harness: CLAUDE.md, status line and hooks are links into harness/claude, so an edit here
# is live at once. Codex gets the same CLAUDE.md under the name AGENTS.md. A real file is replaced only when it holds the same text.
claude="$HOME/.claude"
mkdir -p "$claude/hooks"
link_file() {  # link_file <target> <link path>
  if [ -L "$2" ]; then return; fi
  if [ -e "$2" ]; then
    if cmp -s "$1" "$2"; then rm "$2"; else echo "skip $2 (differs from the harness; compare by hand)" >&2; return; fi
  fi
  ln -s "$1" "$2"
  echo "linked $2"
}
link_file "$repo/harness/claude/CLAUDE.md" "$claude/CLAUDE.md"
mkdir -p "$HOME/.codex"
link_file "$repo/harness/claude/CLAUDE.md" "$HOME/.codex/AGENTS.md"
link_file "$repo/harness/claude/statusline-command.sh" "$claude/statusline-command.sh"
for hook in "$repo"/harness/claude/hooks/*.sh; do
  link_file "$hook" "$claude/hooks/$(basename "$hook")"
done

# Settings: merge, never replace. See harness/merge-settings.jq for the rules.
settings="$claude/settings.json"
[ -f "$settings" ] || echo '{}' > "$settings"
merged="$(mktemp)"
jq -n --slurpfile cur "$settings" --slurpfile tpl "$repo/harness/claude/settings.json" \
  --slurpfile hooks "$repo/harness/claude/hooks.json" --arg dir "$claude" --arg os mac \
  -f "$repo/harness/merge-settings.jq" > "$merged"
if cmp -s <(jq -S . "$settings") <(jq -S . "$merged"); then
  rm "$merged"
else
  cp "$settings" "$settings.bak-before-install"
  mv "$merged" "$settings"
  echo "merged $settings (old one in settings.json.bak-before-install)"
fi
