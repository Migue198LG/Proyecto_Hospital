---
name: review-submission
description: Review a teammate's submission under teammates/submissions/ against the project's confirmed decisions, requirements, and business rules, and write a separate report in teammates/reviews/ without editing, moving, or deleting the original. Use when the user asks to review, check, or give feedback on a teammate's file or folder.
argument-hint: "<path under teammates/submissions>"
---

Follow the "review-submission" section of `SKILLS.md` at the project root; it is the single source of the procedure.

Treat `$ARGUMENTS` as the submission path (in Codex, the path the user supplied). Never write inside `teammates/submissions/`; converted copies go to the scratchpad. The report is `teammates/reviews/<same stem>.md` from `teammates/reviews/template.md`, plus its Spanish mirror from the Spanish template; cite identifiers, separate confirmed decisions from proposals and open questions, then run `python3 scripts/trace_check.py`. Originals enter Git only through `/commit-push` with `git add -f` after the author agreed to share them.
