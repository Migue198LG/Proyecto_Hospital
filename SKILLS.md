# Project skills

Reusable procedures for agents (Claude Code and Codex). Each skill states when it applies, the steps, and the rules that must hold. Since 2026-10-27 this file and the agent configuration (`AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`) are tracked in Git so teammates with Claude Code or Codex share the same setup; personal settings stay in `.claude/settings.local.json` or `CLAUDE.local.md` (ignored). The commands teammates without an agent need are also documented in `docs/05-spec-driven-development.md` and live in `scripts/`.

## claude-codex-sync — share project skills between agents

**When:** adding, editing, renaming, removing, or troubleshooting project skills.

Follow `.claude/skills/claude-codex-sync/SKILL.md`. The canonical folder is `.claude/skills/`; `.agents/skills` is a relative symlink to it. Both agents read the same skills and supporting files, so existing updates and future additions/removals require no copies or background synchronization. Edit the canonical folder and keep the link intact. This shares project skills only; global skills, plugins, and Claude hooks are separate. New skills may require a client discovery refresh or restart before appearing in its selector.

## spanish-sync — keep `espanol/` in sync with the English documents

**When:** every time a `.md` file is created, edited, renamed, or deleted outside the paths listed in `scripts/mirror-exclusions.txt` (currently `espanol/`, `contexto/`, `.claude/`, `.agents/`, `.codex/`, `AGENTS.md`, `CLAUDE.md`, `SKILLS.md`). The PDFs in `contexto/` are never touched. Agent files have no mirror: edit them in English only.

In Claude Code this runs automatically: the `PostToolUse` hook in `.claude/settings.json` (`.claude/hooks/md-changed.sh`) reads the same exclusion list, detects the change, and asks the agent to apply this skill. It can also be run manually with `/spanish-sync <path>`. The hook does not fire for edits made through shell commands, by Codex, or by people; in those cases apply the skill by hand.

### Steps

1. Identify the English source `<path>.md` and its mirror `espanol/<path>.md` (same relative path and same file name; file names are not translated).
2. Read the source and, if it exists, the current mirror.
3. Check that the mirror was not edited directly. If it contains content with no equivalent in the English version, do not overwrite it: report the difference and ask which version prevails.
4. Translate only what changed when the change is local; retranslate the whole file when the structure changed. Keep the rest of the mirror as it is so wording does not drift between syncs.
5. Write `espanol/<path>.md`. If the source was deleted or renamed, delete or rename the mirror the same way.
6. Run `python3 scripts/trace_check.py` (see `trace-check`) and report in the delivery which mirror was updated.

If the source is already in Spanish (for example, a source transcription), preserve its wording in the mirror. Adjust relative links to shared files such as the original PDFs according to the mirror's depth.

### Translation rules

- Formal Spanish from Mexico, consistent with the existing files in `espanol/`.
- Keep unchanged: identifiers (`RF-*`, `RNF-*`, `RN-*`, `UI-*`, `S1`–`S3`, `EQUIPO`), file names, paths, code, SQL, commands, and URLs.
- Status labels: Confirmed → Confirmado, Source → Fuente, Proposed → Propuesto, Open → Pendiente. Roles: patient → paciente, doctor → doctor, receptionist → recepcionista, cashier → cajero, administrator → administrador.
- Same structure: headings, lists, tables, and links in the same order. Relative links between documents stay the same because the folder replicates the structure; links to PDFs point to `../contexto/`.
- `espanol/README.md` keeps its introductory note on the Spanish version.
- Do not add, remove, or soften requirements, decisions, or permissions while translating. If the English text is ambiguous, translate it literally and point out the ambiguity.

### Verification

- The headings and IDs in the mirror match the source; `trace_check.py` compares heading levels and identifier sets.
- No mirror is missing: every `.md` outside the excluded paths has its counterpart.

## comment-xd — personal mark on code comments and commit messages

**When:** every time an agent writes or edits a comment in code (SQL, scripts, application code, configuration), and every time it writes a commit message (`commit-push`). Does not apply to Markdown documents, string literals, or third-party or generated code.

Each collaborator may have a personal mark. The agent applies the mark only of the person it is working for, and only when that person has one configured in the table below. The person is identified by `git config user.name` in the working copy; check it once at the start of the task.

| Git user (`git config user.name`) | Mark | Who |
| --- | --- | --- |
| `PopeyedBird6` | `xd` | Project owner |
| `<your Git user.name>` | | Teammate: replace the first cell with your Git user name and write your mark in the second; leave it empty for no mark |

### Rules

- If the Git user matches a row with a non-empty mark, every comment the agent writes ends with a space and that mark, after the final punctuation (for `PopeyedBird6`: ` xd`, lowercase).
- If the Git user has no row or the mark is empty, add no mark. Never use another collaborator's mark.
- Line comments (`--`, `//`, `#`): the mark goes at the end of the line.
- Block comments (`/* */`) and docstrings: the mark goes at the end of the last line of text, before the closing delimiter.
- Do not add a mark to strings, error messages, or data; only to comments and to the commit message line described in `commit-push`.
- Comments the agent does not touch keep whatever mark they have; never add or remove a mark on them. A comment the agent rewrites gets the current collaborator's mark (or none).

## trace-check — structural traceability check

**When:** before finishing any task that creates, edits, renames, or deletes Markdown in `docs/`, `specs/`, `plans/`, or `README.md`; after `spanish-sync`; when reviewing a teammate's documentation change.

### Steps

1. From the repository root run `python3 scripts/trace_check.py` (Python 3, no dependencies). Exit status 1 means errors; `--strict` also fails on warnings.
2. Fix each `ERROR` at its cause: define a new identifier in its owner document (first cell of a table row), cite criteria as `SPEC-NNN/CA-NN`, repair the link, or update the mirror. Never define an identifier outside its owner document to silence the check.
3. Read each `WARN`: an identifier that exists only in `plans/` is a proposal and must not be cited in docs or specs as if decided; a mirror of an excluded path can be deleted once any unique content is preserved.
4. Re-run until there are no errors. Report the final counts and the warnings that remain.
5. If `docs/07-data-model.md` changed, also run `python3 scripts/er_relationships.py --check` and `python3 scripts/data_dictionary_xlsx.py --check` (and `--lang es --check`); regenerate instead of hand-editing when they fail.

### Owner documents

| Namespace | Owner document |
| --- | --- |
| `D-*`, `P-*` | `docs/00-context.md` |
| `RF-*`, `RNF-*` | `docs/02-requirements.md` |
| `RN-*`, `PRN-*` | `docs/03-business-rules.md` |
| `UI-*` | `docs/04-view-design.md` |
| `SPEC-NNN`, `CA-*` | `specs/NNN-<slug>.md`; criteria are scoped as `SPEC-NNN/CA-NN` |

### What it checks and what it does not prove

- Checks: every cited identifier is defined once in its owner document (shorthand such as `RN-01/02` and ranges such as `D-01–D-09` are expanded); spec titles match their file number; local links resolve; every English `.md` outside the exclusion list has an `espanol/` mirror with the same heading levels and identifier set; identifiers defined only in `plans/` are listed as proposals.
- Does not prove: correct translation, permission consistency, diagram balancing, complete requirement coverage, or that anything is implemented. Those need a manual review and, for code, tests against acceptance criteria.

## new-spec — scaffold a feature specification

**When:** starting the specification of a new user journey or system operation.

### Steps

1. Choose a lowercase hyphenated slug and run `scripts/new_spec.sh <slug> ["Feature name"] ["Nombre en español"]` from the repository root. It allocates the next free number across `specs/` and `espanol/specs/`, copies both templates, replaces `SPEC-XXX`, and refuses to overwrite existing files.
2. Fill the English spec following the sections of `specs/template.md`. Keep the status `draft`; a generated spec is never "agreed" or "verified".
3. Take references only from the owner documents (see `trace-check`). Cite PRN-* and plan proposals as proposals. Any reference chosen from keywords is a suggestion that needs the team's review.
4. Update the Spanish mirror with `spanish-sync`. A skeleton with an untranslated title is not a finished mirror.
5. Run `trace-check`. Report the SPEC number, the identifiers cited, and the open P-* questions that block parts of the spec.

### Rules

- One spec per journey or operation. A spec never redefines a global rule or decision; change the owner document and cite it.
- The technical plan section stays pending until the stack is a recorded decision.

## visual-brief — brief before any diagram, mockup, or visual asset

**When:** before commissioning a diagram, chart, mockup, prototype, poster, or any other visual asset; also when an existing asset is redesigned. Claude Design is the only producer: the repository never renders visuals with Mermaid, Graphviz, DOT, SVG, Python drawing libraries, HTML canvas, or scripts.

### Steps

1. Copy `docs/briefs/template.md` to `docs/briefs/<asset-slug>.md` and `espanol/docs/briefs/template.md` to `espanol/docs/briefs/<asset-slug>.md`. The slug is lowercase and hyphenated and names the artifact and the future `design/<slug>/` folder.
2. Fill purpose, content, style and notation, format, constraints, instructions for Claude Design, and the acceptance checklist from the owner documents, citing identifiers. The content section carries the complete semantic content the visual must show (for model diagrams, every element, relationship, cardinality, and label, taken from the textual tables in the owner documents) so that Claude Design invents nothing. A brief defines no identifier and turns no proposal into a decision.
3. State Claude Design as the producer in the status line. Never write "Not applicable" under the Claude Design instructions.
4. Commission the asset through Claude Design from the brief (see below). For M1 diagrams (DFD and ER) only the Spanish brief is the input and the artifact is created in Spanish, with no English duplicate. Commission only the briefs the user asked for. If the Design capability is unavailable, leave the brief ready and tell the user that artifact initiation is required; never substitute a self-generated visual.
5. Record the Result: date, producer actually used, artifact link, language, status, pending review, and the decisions or questions discovered, which then go to their owner documents. If nothing was produced, or creation failed, the Result says so. A generated artifact is a review candidate, never accepted until the team has reviewed it visually and semantically.
6. Apply `spanish-sync` and `trace-check`.

### Claude Design handoff

- Terminal: no `claude design` subcommand exists (Claude Code 2.1.302, checked 2026-10-17), so a brief cannot be sent by a shell command.
- Claude Code session: ask Claude to create the design from `docs/briefs/<slug>.md`. It uses the Design artifact type (Claude Design inside Claude; `quickstart` with intent `design`), reads the repository files directly, and returns a private claude.ai link to review in the browser. It needs a claude.ai login. Codex has no equivalent: hand off manually.
- Claude app: open Claude Design, attach the files listed in the brief, and paste its prompt.
- The `/design-sync` skill and the `DesignSync` tool only synchronize a local component library with a design-system project; they do not create designs. Standalone claude.ai/design is announced to close on 2026-12-14 (per the Claude Code tool description, 2026-10-17); the in-Claude path above replaces it.

### Rules

- No visual asset without a brief, and no brief that claims a result that does not exist: "Claude Design was used" only when a real artifact link is referenced in the Result; an export is claimed only when it was actually imported.
- The semantic content of model diagrams lives as text in the owner documents (`docs/diagrams/context-dfd.md`, the relationship tables in `docs/07-data-model.md`); the repository keeps no diagram sources in DOT or Mermaid and no rendered images. Exception requested by the owner on 2026-10-22: editable, uncompressed draw.io XML sources of the M1 DFD and ER diagrams in `espanol/diagramas/<artifact-name>.xml`, which any collaborator's agent may create and edit, derived from the text tables and the Spanish briefs (which prevail), never rendered or exported by the repository; when a table changes, update the matching XML source and check it against the table. Second exception, requested by the owner on 2026-11-22: the use-case and sequence diagrams of the second submission keep their brief (`visual-brief`) and text tables in `docs/diagrams/`, which prevail, but the Claude Design commission is optional: they may be drawn directly as draw.io XML in `espanol/diagramas/casos-de-uso-es/` and `espanol/diagramas/secuencia-es/`, and the brief's Result section records which path was taken. Claude Design exports go to `design/<slug>/` only when brought into the repository and recorded as accepted.
- Fictional data only; proposals labeled; nothing presented as implemented.

## review-submission — review a teammate's work without touching it

**When:** the user asks to review, check, or give feedback on a file or folder under `teammates/submissions/`, or on teammate work that should first be placed there. The folder rules for teammates are in `teammates/README.md` (tracked, mirrored).

### Steps

1. Locate the submission (`teammates/submissions/YYYY-MM-DD-<author>-<topic>/` or a single file) and read its `request.md` if present: author, date, deliverable or document it targets, questions asked, and whether the originals may be shared. If the file is elsewhere, ask the user to place it under `submissions/` (or do so only when the user asks) instead of reviewing it in place.
2. Read every file read-only. PDFs and images: the Read tool. DOCX: `textutil -convert txt -output <scratchpad>/<name>.txt <file>` (macOS). XLSX: `openpyxl` in a short script. All converted copies go to the scratchpad, never into the repository.
3. Read only the project documents the work relates to: `docs/00-context.md` (D-01–D-09, D-24–D-57, and D-59 confirmed; P-* open), `docs/02-requirements.md`, `docs/03-business-rules.md`, `docs/04-view-design.md`, `docs/07-data-model.md`, `docs/diagrams/context-dfd.md`, `docs/06-source-requirements.md`, and `docs/09-roadmap.md` for IQ-*.
4. Compare and classify each finding by basis: confirmed (D/RF/RNF/RN/UI, source S1–S3), proposal (PRN-*, D-10–D-23, plan items), or open (P-*, IQ-*). A contradiction of a confirmed item or the source is *blocking*; a divergence from a proposal or an implicit answer to an open question is a point to resolve, *should fix* at most; form and clarity are *suggestion*.
5. Write `teammates/reviews/<same stem>.md` from `teammates/reviews/template.md` and its Spanish mirror `espanol/teammates/reviews/<same stem>.md` from the Spanish template. Name the submission in the header table; do not link to it (it may not be in the repository). Quote only what is needed to locate an issue. Every finding has a location, basis with identifiers, severity, and suggested change.
6. Record in the report any gap or inconsistency the submission reveals in the owner documents. Do not change the owner documents as part of the review; the user decides afterwards through the usual procedure.
7. Run `python3 scripts/trace_check.py` (reviews are scanned and mirrored; `submissions/` is skipped). If the submission uses an identifier that does not exist in the project, write it in the report without the hyphen (for example `RN 30`, marked "not defined") so the checker does not treat it as a citation.
8. Report to the user: verdict, blocking findings, and whether the author agreed to share the originals. Sharing happens only through a commit the user asks for (`commit-push`) with `git add -f`.

### Rules

- Never edit, move, rename, or delete anything under `teammates/submissions/`; a corrected excerpt belongs in the report, not next to the original.
- The review states what the work does and does not satisfy; it does not approve on the team's behalf, resolve open questions, or turn proposals into decisions.
- `teammates/submissions/` is excluded from mirroring and from the structural check; `teammates/reviews/` follows the normal rules (English source, Spanish mirror, identifiers validated).

## sql-conventions — SQL Server schema, procedures, and data dictionary

**Status:** D-01–D-09 and the SQL Server requirement are confirmed. D-51 (2026-10-30) confirms the strict SQL-first data-access policy: version-controlled SQL migrations, stored procedures for critical operations, SQL views and functions where appropriate, application database identities limited to the `EXECUTE` and `SELECT` permissions they require, and session-related operations through stored procedures. The other conventions below come from proposals D-11, D-13, D-14, D-21, and D-22 in `plans/2026-10-16-project-plan.md`. Apply them consistently so work is not redone, label them as proposed where a document states conventions, and when the team records a decision in `docs/00-context.md` or `docs/07-data-model.md` that document prevails and this section is updated.

### Naming

- English `snake_case` for schemas, tables, columns, constraints, and indexes; exception: the second-assessment database in `espanol/DB/` uses the Spanish `snake_case` names of the delivered data dictionary until the owner asks for the English version (D-59). Decide singular or plural table names once in `docs/07-data-model.md` and keep it.
- Prefixes: `usp_` for stored procedures (never `sp_`, reserved by Microsoft), `fn_` functions, `vw_` views, `trg_` triggers. Name every constraint and index explicitly.
- UI text is Spanish; identifiers, code, and comments are English.

### Time and money

- Instants are `datetime2(3)` in UTC; the authoritative clock is `SYSUTCDATETIME()`, read once per operation after acquiring its locks. Birth dates are `date`; recurring working hours are local time; display uses `America/Mexico_City`.
- Money is `decimal(12,2)` in MXN; quantities are positive integers; prices and stock have non-negative checks; never floating point. Calculated refunds round to two decimals. Folios are unique and may have gaps. Numbered identifiers (folios, staff institutional login identifiers) come from SQL Server `SEQUENCE` objects or an equivalent transactional allocator, one per series; values are never reused, gaps are allowed, and the identifier is built and inserted in the same transaction (D-27).
- Appointment slots use a 30-minute `:00`/`:30` grid and start-inclusive/end-exclusive intervals (D-32: a consultation is four slots inside the morning or afternoon shift and never crosses midnight; a service is two slots in any shift and may cross midnight only inside the 21:00–07:00 night window). Freeze start, end, doctor, specialty, room, price, and policy on the appointment.

### Transactions and integrity

- Critical operations run in stored procedures with `SET XACT_ABORT ON`, explicit transaction ownership, `TRY`/`CATCH` with rollback, and the audit insert in the same transaction.
- Database constraints plus server-side authorization; parameterized calls only.
- Durable operation identifiers for booking, payment, refund, and sale: a retry with the same payload returns the original result; a reuse with a different payload fails.
- Filtered unique indexes on active reservations (`doctor_id, start_at`; `patient_id, doctor_id`; `room_id, start_at`) rely on the fixed grid, so validate the grid in the database as well. Since D-32 a consultation spans four slots and a service two, so these indexes catch only identical starts: the booking procedure must also reject overlapping intervals for the same doctor, room, patient, or technician under the resource lock (proposed); a per-slot reservation table is deferred. Report errors by the constraint violated.

### Audit logs

- Insert and select only. Deny `UPDATE`/`DELETE` to every application role and add blocking triggers. System actions (scheduler, expiration) use an identifiable system actor. Record old/new status, actor, reason, and timestamp.
- These controls do not constrain a SQL Server sysadmin; keep that privilege separate from the application's administrator role and say so in documents.

### Migrations, privileges, and fixtures

- Ordered, versioned migrations with an applied-version ledger; `CREATE OR ALTER` for programmable objects; no blanket existence checks that hide drift. The rubric's full build script is generated from the apply order.
- The runtime identity gets only the `EXECUTE`/`SELECT` it needs on procedures and views; never `sa`, `dbo`, a schema owner, or the migration identity. Runtime, migration, and fixture privileges are separate.
- Fixtures are deterministic and fictional, anchored to a relative date, runnable twice without duplicates, and never loaded by disabling constraints or triggers.

### Data dictionary format for `docs/07-data-model.md`

One `### table_name` heading per table, one line stating its purpose, then exactly this table:

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK | | Surrogate key |
| doctor_id | int | no | | FK → doctor.doctor_id | | Assigned doctor |
| start_at | datetime2(3) | no | | | UQ active (doctor_id, start_at) | Start instant in UTC |
| price | decimal(12,2) | no | | | CK price >= 0 | Frozen consultation price |

`Type` includes length, precision, and scale. `Null` is `yes` or `no`. `Key` is `PK`, `FK → table.column`, or empty. `Constraints` lists unique indexes, checks, and defaults' rationale. Every row has a description. `scripts/data_dictionary_xlsx.py` parses exactly this format and fails on malformed tables, so do not vary it; one purpose paragraph between the heading and the table, nothing after the table except the next heading.

Spanish mirror: heading `## Diccionario de datos`, header `| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |`, `Nulo` is `sí` or `no`; identifiers, types, defaults, keys, and the code-like Constraints cell stay in English. ER relationship tables are generated: after any dictionary change run `python3 scripts/er_relationships.py` (both languages), `python3 scripts/data_dictionary_xlsx.py` with `--check` and `--lang es --check`, then `python3 scripts/exports_manifest.py`; never edit between the `er-relationships` markers.

### Comments

SQL and script comments carry the current collaborator's mark, if any (`comment-xd`).
