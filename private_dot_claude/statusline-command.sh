#!/usr/bin/env bash
# Claude Code status line: dir (branch) | model | N% context

input=$(cat)

if ! command -v jq >/dev/null 2>&1; then
  echo "statusline: jq not found"
  exit 0
fi

dir=$(printf '%s' "$input" | jq -r '.workspace.current_dir // .cwd // empty')
model=$(printf '%s' "$input" | jq -r '.model.display_name // empty')
used=$(printf '%s' "$input" | jq -r '.context_window.used_percentage // empty | floor + (if . - floor >= 0.5 then 1 else 0 end)' 2>/dev/null)

out=""
if [ -n "$dir" ]; then
  out=$(basename "$dir")
  branch=$(git --no-optional-locks -C "$dir" symbolic-ref --short -q HEAD 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git --no-optional-locks -C "$dir" rev-parse --short HEAD 2>/dev/null)
  fi
  [ -n "$branch" ] && out="$out ($branch)"
fi

[ -n "$model" ] && out="${out:+$out | }$model"
[ -n "$used" ] && out="${out:+$out | }${used}% context"

printf '%s\n' "$out"
