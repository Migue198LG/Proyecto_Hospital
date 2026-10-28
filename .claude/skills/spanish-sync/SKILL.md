---
name: spanish-sync
description: Translate updated project Markdown and update its mirror in espanol/. Use after creating, editing, renaming, or deleting any project .md file not listed in scripts/mirror-exclusions.txt (espanol/, contexto/, .claude/, .agents/, and the local agent files).
argument-hint: "[path to English .md]"
---

Follow the "spanish-sync" section of `SKILLS.md` at the project root for the file `$ARGUMENTS` (or, without arguments, for the .md files changed in this session). That section is the single source of the procedure.

In Codex, use the path explicitly supplied by the user in place of `$ARGUMENTS`; if none was supplied, use the .md files changed in this session. Read the source from disk before translating. If it is already in Spanish, preserve its wording and only adjust relative links needed by the mirror. Finish with `python3 scripts/trace_check.py`.
