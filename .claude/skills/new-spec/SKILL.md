---
name: new-spec
description: Scaffold a new feature specification (SPEC-NNN) from specs/template.md with the next free number and its Spanish mirror, then fill it from the owner documents. Use when the user asks to start, create, or scaffold a spec for a feature.
argument-hint: "<slug> [\"Feature name\"] [\"Nombre en español\"]"
---

Follow the "new-spec" section of `SKILLS.md` at the project root. That section is the single source of the procedure.

Run `scripts/new_spec.sh $ARGUMENTS` from the repository root; it allocates the number and writes both language skeletons without overwriting anything. In Codex, pass the slug and titles the user supplied in place of `$ARGUMENTS`.
