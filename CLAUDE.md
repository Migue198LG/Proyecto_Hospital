# Context for Claude Code

@AGENTS.md

## Claude Code specifics

- The `PostToolUse` hook `.claude/hooks/md-changed.sh` runs after `Write`/`Edit` on a mirrored `.md` and asks you to apply `spanish-sync` and run `trace_check.py`. It does not fire for edits made through Bash; apply both yourself in that case.
- Shared setup (2026-10-27): `.claude/` (skills, `settings.json`, hook) is tracked so teammates on Claude Code get the same configuration; the hook needs `jq` on the `PATH`. Personal preferences belong in `.claude/settings.local.json` or `CLAUDE.local.md` (ignored), and each collaborator's comment and commit mark is set in the table of the "comment-xd" section of `SKILLS.md`.
- Commit when the user explicitly asks, in words ("haz el commit") or with `/commit-push`, following the `commit-push` skill; never commit on your own initiative.
- Any collaborator's Claude (the owner's or a teammate's) may create files and modify existing ones anywhere in the repository when its user asks, following `AGENTS.md`. The only files nobody edits by hand are the PDFs in `contexto/`, the generated `exports/` tree and ER relationship tables (regenerate them with `scripts/`), and `teammates/submissions/`.
- Project skills (`.claude/skills/`, shared with Codex through `.agents/skills`): `claude-codex-sync`, `spanish-sync`, `comment-xd`, `commit-push`, `trace-check`, `new-spec`, `sql-conventions`, `visual-brief`, `review-submission`. Their procedures live in `SKILLS.md`.
- Hooks and subagents exist only in Claude Code. Before adding one, check that a script in `scripts/` plus a `SKILLS.md` procedure is not enough, because that is what Codex and teammates can run. Use a subagent for independent work that can proceed in parallel or for a review that should not be anchored on your own conclusion; do not spawn one for a few tool calls.
- Claude Design from this session: the Artifact tool's Design type (`quickstart` with intent `design`) creates a design from a brief in `docs/briefs/` and returns a private claude.ai link; there is no shell command for it, and the `DesignSync` tool only syncs design-system component libraries. Record what was produced in the brief's Result section; "pending" means nothing was produced.

## Visual assets (permanent rule, 2026-10-18)

Claude must never create or render a diagram, chart, graph, mockup, or other visual asset directly through Mermaid, Graphviz, DOT, SVG, Python drawing libraries, HTML canvas, or repository rendering scripts. Claude must first create or update the corresponding brief in `docs/briefs/`, then commission the visual through Claude Design using the Design Artifact capability. If that capability is unavailable, Claude must leave the brief ready and tell the user that artifact initiation is required; it must not substitute a self-generated visual.

- Claude may write and validate the exact semantic content that the visual must contain (tables of processes, flows, entities, relationships, and cardinalities in the documents; `scripts/er_relationships.py` checks the ER relationships against the dictionary).
- Claude may inspect and review a returned Claude Design artifact.
- Claude may not claim that Claude Design was used unless a real artifact link exists.
- For M1, Claude Design must receive only the Spanish DFD and ER briefs (`espanol/docs/briefs/context-dfd.md`, `espanol/docs/briefs/er-logical-model.md`).
- M1 artifacts must be created directly in Spanish.
- Claude must not create English duplicates of the M1 diagram artifacts.
- Claude must not commission unrelated briefs unless the user requests them.
- The visual brief's Result section is the record of what actually happened.
- Owner-requested exception (2026-10-22): editable, uncompressed draw.io XML sources of the M1 DFD and ER diagrams live in `espanol/diagramas/`; any collaborator's Claude may create new ones and edit existing ones, keeping them derived from the text tables and Spanish briefs (which prevail); the repository never renders or exports them to images.
- Owner-requested exception (2026-11-22): the second submission's use-case and sequence diagrams still start with a brief in `docs/briefs/` and with their semantic content (actors, use cases, participants, messages) as text tables in `docs/diagrams/`, following the notation of the instructor's textbook. Commissioning them through Claude Design is optional: Claude may draw them directly as editable, uncompressed draw.io XML in `espanol/diagramas/casos-de-uso-es/` and `espanol/diagramas/secuencia-es/` when a Claude Design artifact adds nothing, and commissions one first when it does. The tables and briefs prevail over the XML, the brief's Result section records which path was taken, and the repository never renders or exports the XML to images. Every other visual asset keeps the rule above.
- Owner-requested exception (2026-10-29): the Gate Boards of the the-foreman plugin may be rendered and published as private status pages. They show workflow progress only, never diagrams, mockups, or deliverable content, and they never enter the repository.
