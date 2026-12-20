#!/bin/bash
# Claude Code status line: "<model> | <dir> | ctx <pct>%"
input=$(cat)

model=$(echo "$input" | jq -r '.model.display_name // empty')
dir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd // empty')
used=$(echo "$input" | jq -r '.context_window.used_percentage // empty')

parts=()
[ -n "$model" ] && parts+=("$model")
[ -n "$dir" ] && parts+=("$(basename "$dir")")
[ -n "$used" ] && parts+=("$(printf 'ctx %.0f%%' "$used")")

out=""
for p in "${parts[@]}"; do
  if [ -z "$out" ]; then out="$p"; else out="$out | $p"; fi
done
printf '%s' "$out"
