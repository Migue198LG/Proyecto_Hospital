# Context for Claude Code

@AGENTS.md

## Claude Code specifics

- The `PostToolUse` hook `.claude/hooks/md-changed.sh` runs after `Write`/`Edit` on a mirrored `.md` and asks you to apply `spanish-sync` and run `trace_check.py`. It does not fire for edits made through Bash; apply both yourself in that case.
- Shared setup (2026-10-27): `.claude/` (skills, `settings.json`, hook) is tracked so teammates on Claude Code get the same configuration; the hook needs `jq` on the `PATH`. Personal preferences belong in `.claude/settings.local.json` or `CLAUDE.local.md` (ignored), and each collaborator's comment and commit mark is set in the table of the "comment-xd" section of `SKILLS.md`.
- `/commit-push` is the only commit path and is user-invoked only; never run it on your own.
- Project skills (`.claude/skills/`, shared with Codex through `.agents/skills`): `claude-codex-sync`, `spanish-sync`, `comment-xd`, `commit-push`, `trace-check`, `new-spec`, `sql-conventions`, `visual-brief`, `review-submission`. Their procedures live in `SKILLS.md`.
- Hooks and subagents exist only in Claude Code. Before adding one, check that a script in `scripts/` plus a `SKILLS.md` procedure is not enough, because that is what Codex and teammates can run. Use a subagent for independent work that can proceed in parallel or for a review that should not be anchored on your own conclusion; do not spawn one for a few tool calls.
- Subagent model and effort (user instruction, 2026-10-22): run every newly created subagent on Claude Opus 5.5 (`claude-opus-5-5`) with effort `high`; never change the main session's model or effort for this. In this setup that means passing `model: "opus"` and `effort: "high"` on every Agent tool call (built-in types such as general-purpose, Explore, Plan, and claude-code-guide included). The per-call `model` parameter accepts only the aliases `sonnet`, `opus`, `haiku`, and `fable`, not a full model ID; per the Claude Code subagent docs, `opus` gives the subagent the main conversation's exact model when that is an Opus model (Opus 5.5 here), and otherwise the alias's current recommended Opus. This is guidance Claude follows, not an enforced setting: CLAUDE.md is context, not configuration, and nothing in `.claude/settings.json` pins it. Limitations: a fork (`subagent_type: "fork"`) ignores both overrides and runs on the main session's model at the main session's effort; workflow-script agents have no documented per-agent effort option, so their effort cannot be set to `high` except through a custom subagent definition with `effort: high`; Claude Code has no setting for a subagent-only default effort, and `CLAUDE_CODE_EFFORT_LEVEL` would also change the main session, so it is not used. An enforced default model is possible with `CLAUDE_CODE_SUBAGENT_MODEL=claude-opus-5-5` in the `env` block of `.claude/settings.json` (not configured).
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
- Owner-requested exception (2026-10-22): editable, uncompressed draw.io XML sources of the M1 DFD and ER diagrams live in `espanol/diagramas/`; they are source files only, derived from the text tables and Spanish briefs, and are never rendered or exported to images by the repository.
