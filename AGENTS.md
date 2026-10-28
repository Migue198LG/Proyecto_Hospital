# Shared project instructions

## Context

Current stage: basic documentation and exploration of views, with the first academic submission planned for 2026-10-26 (M1; moved from 2026-10-20 on 2026-10-22). Read `README.md` and `docs/00-context.md` when starting a task; after that, read only the necessary specifications.

Read `SKILLS.md` at task start and apply its relevant procedures. Project skills are shared: `.agents/skills` links to `.claude/skills/`. When changing skills or repairing discovery, follow `.claude/skills/claude-codex-sync/SKILL.md`. If discovery has not refreshed, read the relevant skill directly. Claude-specific hooks and slash commands do not run in Codex; the commands in `scripts/` are the portable fallback.

At the start of each task, decide whether an existing skill, hook, subagent, or script applies, and whether a new one would pay off. Create one only for a clear, reusable benefit: a procedure that will repeat across tasks, a check that must run every time, or independent work that can run in parallel. One-off work gets no new automation, and automation never delays M1.

Team agreements: five roles (patient, doctor, receptionist, cashier, and administrator), a fully web-based application, and hospital-network-only access for receptionist/cashier/administrator and for the doctor's consultation functions: on site only, never through remote access or a remote-access VPN (D-03/D-09/D-41). The cashier collects only medication and additional-service payments. Consultations are prepaid online by línea de captura; their payments, cancellations, and refunds are managed online without cashier intervention (D-04), simulated in the academic version (D-38). Microsoft SQL Server is an academic requirement. The stack, production network design and provider, database host, and production payment integration remain undecided.

## Plan and priorities

- `plans/2026-10-16-project-plan.md` is the revised project plan, status "proposed revision for review"; `plans/2026-10-16-m1-execution.md` governs the day-to-day M1 work. D-01–D-09 and D-24–D-49 are confirmed (D-35 supersedes D-28 in part, D-40 supersedes D-31's doctor retry, D-41 refines D-03/D-09, D-47 supersedes D-35 as to receptionist reactivation); D-30 defines server-side autosave of the consultation in progress, optimistic revision checks, visible save failures, and explicit atomic closure that creates the final prescription. D-31/D-40 queue that final prescription PDF for the patient's registered e-mail after commit, make three automatic attempts, and keep closure final when delivery fails. D-10–D-23 and P-14–P-17 are proposals until recorded in `docs/00-context.md`. Cite them as proposals, never as decisions, and do not renumber or fill gaps (there is no P-13).
- M1 (2026-10-26, moved from 2026-10-20) covers the first rubric: problem statement, RF/RNF, business rules, the context diagram plus data-flow diagrams levels 0, 1, and 2 (D-29), ER diagram, and data dictionary. Architecture elaboration and agent automation must not delay M1.
- Created 2026-10-17: `docs/07-data-model.md` (dictionary canon; see its entity inventory for the current table count; ER relationship tables are generated between `<!-- er-relationships:start -->` and `<!-- er-relationships:end -->` by `scripts/er_relationships.py`, never edited by hand), `docs/diagrams/context-dfd.md` (textual definition of the context diagram and DFD levels 0/1/2: processes, entities, stores, and labeled flows as tables; Gane and Sarson notation; Spanish artifacts `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es`, `dfd-level-2-p3-2-reservation-es`), `docs/09-roadmap.md`, `scripts/data_dictionary_xlsx.py`, `scripts/exports_manifest.py`, and the generated `exports/` tree, which holds only the dictionary workbooks and manifests (regenerate with the scripts; never hand-edit). Diagrams are never rendered by the repository (see "Visual assets" below). Since 2026-10-22, at the owner's request, `espanol/diagramas/` holds editable, uncompressed draw.io XML sources of the M1 DFD and ER diagrams, derived from the text tables and Spanish briefs (which prevail); any collaborator's agent may create and edit them; they are never rendered or exported by the repository and have no English mirror. Still not created: `docs/08-architecture.md` (stack-dependent).

## Repository layout and identifiers

| Namespace | Owner document |
| --- | --- |
| `D-*`, `P-*` | `docs/00-context.md` |
| `RF-*`, `RNF-*` | `docs/02-requirements.md` |
| `RN-*`, `PRN-*` | `docs/03-business-rules.md` |
| `UI-*` | `docs/04-view-design.md` |
| `SPEC-NNN`, `CA-*` | `specs/NNN-<slug>.md`; cite criteria as `SPEC-NNN/CA-NN` |

- Define an identifier only in its owner document (first cell of a table row); everywhere else, cite it. Never renumber; a superseded identifier stays defined with a note.
- Markdown outside `espanol/` is the English source; `espanol/` mirrors it at the same path with the same English file name. Paths in `scripts/mirror-exclusions.txt` have no mirror.
- `docs/10-repository-structure.md` describes every folder and the naming rules; put new files where it says. `contexto/` holds the original PDFs (read-only). `plans/` holds dated plans. `scripts/` holds tracked tooling. `docs/briefs/` holds one brief per visual asset. `teammates/` holds teammates' work for review (`submissions/`, never edited, ignored by Git) and the review reports (`reviews/`). `.claude/`, `.agents/`, `AGENTS.md`, `CLAUDE.md`, and `SKILLS.md` are tracked since 2026-10-27, so teammates with Claude Code or Codex share the same instructions, skills, and hook; personal settings go in `.claude/settings.local.json` or `CLAUDE.local.md`, which stay ignored, as do `.claude/worktrees/` and `.codex/`. Teammates without an agent must still find what they need in tracked documents and `scripts/`.
- UI text is Spanish; documentation, code, comments, and database identifiers are English. SQL, schema, and data-dictionary work follows `sql-conventions` in `SKILLS.md`.

## Specification-driven work

- The documents distinguish source requirements, confirmed decisions, proposals, and open questions. Do not turn proposals or design assumptions into team decisions.
- Consult RF/RNF in `docs/02-requirements.md` and RN in `docs/03-business-rules.md`. Keep identifiers stable and link changes to those IDs.
- For a new feature, run `scripts/new_spec.sh <slug>` (skill `new-spec`) and fill `specs/template.md` sections: scope, actors, rules, acceptance criteria, and relevant questions. A specification can be short.
- If the user has already authorized a decision, incorporate it into `docs/00-context.md` and update the affected documents. If it changes an academic rule, record the difference and the point to validate with the instructor.
- When a missing business decision would change the outcome, identify the open question and continue with independent work. Do not silently fill in that rule.
- Mockups use fictional data. Document visual decisions, empty states, errors, and permissions for each screen. The prototype does not demonstrate that permissions, hospital-network access, or the rules are implemented.
- Every diagram, mockup, prototype, or other visual asset starts with a brief in `docs/briefs/` (skill `visual-brief`, template `docs/briefs/template.md`): purpose, content, style, format, constraints, the instructions Claude Design needs, and the result actually obtained. Every diagram, chart, mockup, and prototype, including the DFDs and the ER diagram, is commissioned through Claude Design from its brief; the repository holds only the exact semantic content (tables in the documents) and never renders a visual with Mermaid, Graphviz, DOT, SVG, drawing libraries, or scripts. For M1, Claude Design receives only the Spanish DFD and ER briefs and produces the artifacts in Spanish. Never say Claude Design was used when only the brief exists.
- Teammates edit the repository like the owner, with or without an agent, under these same rules. Only a submission handed over for review is never edited: read it from `teammates/submissions/`, write the report from `teammates/reviews/template.md` (skill `review-submission`), compare it with D-01–D-09 and D-24–D-49, RF/RNF, RN, UI, the data model, and `docs/06-source-requirements.md`, cite identifiers, and label PRN-* and plan items as proposals and P-*/IQ-* as open. Gaps the review finds in the owner documents go into the report, not into silent fixes.
- Before writing production code, define the task's behavior and acceptance criteria. Verify relevant rules and boundaries, not just the happy path.
- Keep the PDFs in `contexto/` as original sources. Update the derived documentation without modifying those PDFs.
- Do not choose tools, frameworks, or infrastructure as part of a mockup task unless the user asks for it.
- When several tasks run in parallel, agree on an owner for each file and communicate dependencies. Do not overwrite another collaborator's changes.
- Before finishing any task that touches Markdown in `docs/`, `specs/`, `plans/`, or `README.md`: update the Spanish mirror (`spanish-sync`) and run `python3 scripts/trace_check.py` (`trace-check`) until it reports no errors. After a change to the dictionary in `docs/07-data-model.md`, also run `python3 scripts/er_relationships.py`, `python3 scripts/data_dictionary_xlsx.py` and its `--check` for both languages, and `python3 scripts/exports_manifest.py`. A clean check proves structure only.

## Permissions that must be preserved

- Reception does not collect payments or execute monetary refunds. The cashier collects only medication/additional-service payments, including the pending payment order a consultation issues (D-25), and sees of it only folio, patient name, items, quantities, prices, total, and state: never diagnosis, findings, prescription instructions, or medical record. Consultation payments and refunds are online, outside cashier permissions. Reception still approves doctor cancellations online. The doctor never collects money; a performed service is a mandatory charge that is never silently removed or expired; a service prepaid online is never charged again; prescribed medications are optional purchases (D-26).
- Reception cannot view prescriptions, medical records, or service results. Under D-35 (superseding D-28 in part) reception registers patients, doctors, receptionists, technicians, and cashiers and deactivates/reactivates patients, doctors, cashiers, and technicians; it never acts on receptionist or administrator accounts, never creates administrators, and never changes roles, and this gives it no sales, payment, refund, or clinical access. The administrator creates, deactivates, and reactivates receptionist accounts only (D-47) and reads all hospital data except a consultation in progress; when validating an incomplete-consultation refund it sees no clinical content of that consultation (D-42). Technicians are staff records, not accounts or a sixth role (D-33).
- Doctors cannot register themselves or modify their sensitive data; their cancellation requests require reception's approval.
- Audit logs: read and insert only; no one may update or delete entries. Inserting events through system operations is proposed.
- Hospital-network position complements authentication and role-based authorization (a VPN is not proof of presence, D-41); these must be enforced on the server. Staff institutional identifiers are usernames generated by the system, immutable, never reused, and kept through deactivation; they never replace the internal account key in relationships or audit records, and knowing one grants no access (D-27).
- Consultation autosave is server-side after identity verification, visible to the assigned doctor only, revision-checked to prevent stale-tab overwrites, and never presented as a draft prescription or equivalent to completing an appointment. Closure is explicit and atomic, and failed or pending saves block it (D-30/RN-45). When a registered patient e-mail exists, closure queues at most one final-prescription PDF delivery whose e-mail body carries no clinical text; sending happens after commit with three automatic attempts (initial, +5 minutes, +1 hour) and no doctor retry, the patient sees pending/sent/failed in their history, delivery failure never reopens the consultation, and the printable copy remains available (D-31/D-40/RN-46).

## Git

- Do not commit or push unless the user explicitly asks, in words or with `/commit-push`; when they do, follow the `commit-push` procedure, and push only if they asked to push or used `/commit-push`. Commit messages are in Spanish. Never add `Co-Authored-By` or other AI attribution trailers.
- Never force-push, amend, or rewrite history. Do not stage secrets, credentials, or local-only files.
- `teammates/submissions/` is ignored by Git. Stage a submission with `git add -f` only when its author agreed to share it (in its `request.md` or in writing) and the user asks for it.

## Deliverables

Briefly communicate what changed, what remains open, and what was verified. Do not claim that something is approved, tested, connected, or implemented when it is only documented or mocked up.
