#!/bin/bash
# PostToolUse: when an English .md changes, ask the agent to sync its Spanish mirror (SKILLS.md → spanish-sync). xd
input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
# Repo root is two levels above this script, so it works whatever folder the session was opened in. xd
root="$(cd "$(dirname "$0")/../.." && pwd)"
case "$file" in
  "$root"/*.md) rel="${file#"$root"/}" ;;
  *) exit 0 ;;
esac
# Single exclusion list shared with scripts/trace_check.py; fall back to the built-in list if it is missing. xd
exclusions="$root/scripts/mirror-exclusions.txt"
if [[ -f "$exclusions" ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" ]] && continue
    if [[ "$line" == */ ]]; then
      [[ "$rel" == "$line"* ]] && exit 0
    else
      [[ "$rel" == "$line" ]] && exit 0
    fi
  done < "$exclusions"
else
  case "$rel" in
    espanol/*|contexto/*|.claude/*|.agents/*|.codex/*|AGENTS.md|CLAUDE.md|SKILLS.md) exit 0 ;;
  esac
fi
jq -n --arg rel "$rel" '{hookSpecificOutput: {hookEventName: "PostToolUse",
  additionalContext: ("\($rel) changed. Apply the spanish-sync skill from SKILLS.md: update espanol/\($rel) with the Spanish translation, then run python3 scripts/trace_check.py before finishing.")}}'
