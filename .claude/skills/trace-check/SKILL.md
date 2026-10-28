---
name: trace-check
description: Run the structural traceability check (identifier definitions, local links, Spanish mirrors) and act on its report. Use before finishing any task that creates or edits Markdown in docs/, specs/, plans/, or README.md.
allowed-tools: Bash(python3 scripts/trace_check.py:*)
---

Follow the "trace-check" section of `SKILLS.md` at the project root. That section is the single source of the procedure and of what the check does not prove.

Run `python3 scripts/trace_check.py` from the repository root. Fix every `ERROR` in the owner document or mirror it names, re-run until clean, and report remaining `WARN` lines with the delivery. In Codex, run the same command directly; there is no slash command.
