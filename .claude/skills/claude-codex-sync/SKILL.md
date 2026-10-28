---
name: claude-codex-sync
description: Maintain shared project skills between Claude Code and Codex. Use when adding, editing, renaming, removing, or troubleshooting skills in this project's .claude/skills, .agents/skills, or SKILLS.md.
---

# Shared Claude and Codex skills

Use `.claude/skills/` as the canonical project skill directory and `.agents/skills` as a relative symlink to `../.claude/skills`. Both agents read the same files, including this skill; additions, edits, renames, removals, and supporting resources require no copying. This applies to this project's skills, not globally installed skills or plugins.

1. From the project root, check that `.agents/skills` is a symlink and resolves to `.claude/skills`. If absent, create `.agents/` and the relative link. If it already resolves correctly, leave it untouched. If another directory, file, or link occupies that path, inspect and report the conflict; preserve its contents rather than replacing it automatically. Use the host's required approval mechanism for protected paths.
2. Make skill changes in `.claude/skills/`. Read `SKILLS.md` for shared procedures; edit each procedure in its existing source instead of maintaining a second copy. Preserve unrelated skills and resources.
3. Keep shared instructions portable. Resolve resource paths from the canonical skill directory. Interpret Claude's `$ARGUMENTS` as the user's explicit skill input in Codex. Claude-specific hooks, tools, commands, and frontmatter do not acquire equivalent Codex behavior merely because files are shared; adapt the relevant instruction or report the missing capability without claiming it works.
4. After changes, compare skill names and file contents through both directory paths. Validate `SKILL.md` frontmatter (`name` and `description`) and any changed scripts. When checking add/remove behavior, use an isolated temporary fixture, not a dummy skill in the live project.
5. Report the shared skills and validation performed. Files are shared immediately, but an already-running client may need to refresh discovery or restart to list a new skill. Reading a skill successfully is not proof that the client's selector has loaded it.

Keep `AGENTS.md` and `CLAUDE.md` pointing agents to `SKILLS.md` at task start, so the shared procedures can still be followed if automatic skill discovery has not refreshed. Apply `spanish-sync` to changed project documentation; exclude `.claude/` and `.agents/` from translated mirrors.
