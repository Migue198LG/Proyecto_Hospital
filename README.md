# Hospital management system — initial documentation

Status: draft v0.1. Date: 2026-10-12.

Academic project to manage appointments, consultations, prescriptions, medications, services, and payments with Microsoft SQL Server. All five role interfaces will be web-based: patient, doctor, receptionist, cashier, and administrator. Receptionist, cashier, and administrator functions, and the doctor's consultation functions, are available only while physically connected within the hospital network, never through remote access or a remote-access VPN (D-03/D-09/D-41).

Payment scope (D-04, clarified 2026-10-16): consultations are prepaid online through a payment reference (línea de captura), and their cancellations/refunds are managed online. The cashier collects only medication and additional hospital-service payments. In the academic version the online payment is simulated with a fictional reference and a simulated payment button (D-38); a production provider remains to be defined (P-01).

## Start here

1. [Context, agreements, and open questions](docs/00-context.md).
2. [Problem statement and objectives](docs/01-problem-statement.md).
3. [Functional and non-functional requirements](docs/02-requirements.md).
4. [Business rules](docs/03-business-rules.md).
5. [View map and design agreements](docs/04-view-design.md); its design assignment is the [role navigation map brief](docs/briefs/role-navigation-map.md), one of the briefs in `docs/briefs/`.
6. [Data model and data dictionary](docs/07-data-model.md), [context diagram and data-flow diagrams](docs/diagrams/context-dfd.md), and [roadmap, rubric coverage, and instructor questions](docs/09-roadmap.md). Generated dictionary workbooks live in `exports/`; diagrams are Claude Design artifacts listed in their briefs, and their editable draw.io XML sources (owner request of 2026-10-22) live in `espanol/diagramas/`.
7. [Practical guide to specification-driven development](docs/05-spec-driven-development.md) and [first feature example](specs/001-schedule-appointment.md).
8. [Repository structure](docs/10-repository-structure.md): what belongs in each folder and how files are named.
9. Research notes of 2026-10-21, which inform decisions without making them: [hospital-network access options](docs/11-hospital-network-access.md) (D-41, P-10) and [prescription-required medicines in Mexico](docs/12-prescription-medicines-mexico.md) (D-38, P-08). The [application architecture proposal](docs/13-architecture-proposal.md) (P-10) awaits the owner's decision.

The original PDFs are preserved in `contexto/`. [Project requirements from the original sources](docs/06-source-requirements.md) collects their scope, requirements, rules, data, and assessment deliverables in English, with a [Spanish version](espanol/docs/06-source-requirements.md). It omits institutional headings and page footers; use `docs/00-context.md` alongside it for later team decisions. The documents written here provide a basis for team review; they do not automatically approve the proposals.

Markdown document filenames are in English in both language versions. Primary documentation is in English; `espanol/` contains its Spanish counterpart with matching filenames. Original PDF filenames are preserved.

## Specification-driven development workflow

Work on small features. For each one: **need → specification → mockup → revisions → technical plan → implementation → verification**. Mockups can begin now and help uncover requirements. Documentation is updated when a decision changes.

| Stage | Output | Status |
| --- | --- | --- |
| Context and scope | Recorded agreements, owners, and questions | Foundation created; review pending |
| Basic documentation | Problem statement, RF, RNF, and business rules | Drafts created |
| Interface exploration | General map of five roles and mockups | Brief prepared; mockups pending |
| First academic submission | Context diagram plus data-flow diagrams levels 0, 1, and 2 (D-29), entity-relationship diagram, and data dictionary, along with the basic documentation | In progress (2026-10-22): due 2026-10-26 (moved from 2026-10-20); drafts updated through D-49, workbooks generated in `exports/`, Spanish DFD and ER artifacts in Claude Design as review candidates (links and update state in the Spanish briefs), editable XML sources in `espanol/diagramas/`, proposals labeled; team review, Spanish PDF, and submission package pending |
| Functional and data design | Use cases, sequences, and normalized relational model | Pending |
| Technical design | Architecture, authentication, hospital-network access (research note in `docs/11-hospital-network-access.md`), contracts, and SQL scripts | Pending; stack not selected |
| Implementation by workflow | Login and scheduling with validations first | Pending |
| Second academic submission | Scripts, connection, test data, four views, four functions, and scheduling from the application | Pending |

The academic deliverables were taken from the original rubrics; preparing mockups alone does not fulfill them.

## Context for agents

Since 2026-10-27 `AGENTS.md`, `CLAUDE.md`, `SKILLS.md`, `.claude/` (skills, settings, and hook), and `.agents/skills` are tracked, so a teammate with Claude Code or Codex gets the same setup; personal settings (`.claude/settings.local.json`, `CLAUDE.local.md`) stay local, and each collaborator sets their own comment and commit mark in the "comment-xd" section of `SKILLS.md`. The shared commands and definition of done are in the shared scripts section of `docs/05-spec-driven-development.md` for anyone working without an agent.

- `AGENTS.md`: shared project instructions and entry point for Codex.
- `CLAUDE.md`: imports the same instructions for Claude Code.
- `SKILLS.md`: shared procedures; `.agents/skills` links to `.claude/skills/` so both agents read the same project skills. Use `claude-codex-sync` to check or repair this arrangement.
- `docs/`: shared functional context; read only documents relevant to the task. `docs/10-repository-structure.md` explains every folder.
- `docs/briefs/`: one brief per diagram, mockup, or other visual asset (`template.md` there); the brief records which tool actually produced the asset.
- `teammates/`: work produced by teammates for review (`submissions/`, never edited and ignored by Git) and the review reports (`reviews/`); naming, request, and sharing rules in `teammates/README.md`.
- `specs/template.md`: lightweight format for specifying a feature when work on it begins.
- `specs/001-schedule-appointment.md`: draft example for learning the cycle before implementation.
- `plans/`: dated project plans. Proposals recorded there are not decisions until they appear in `docs/00-context.md`.
- `scripts/`: tracked tooling: `trace_check.py` (identifiers, links, and Spanish mirrors), `new_spec.sh` (new spec skeletons in both languages), `data_dictionary_xlsx.py` (Excel dictionary), `er_relationships.py` (ER relationship tables from the dictionary, text only), and `exports_manifest.py` (manifests of the generated files). `exports/` contains only the generated dictionary workbooks and manifests; diagrams are commissioned through Claude Design and are never rendered by the repository.

An assignment to an agent must include: objective, relevant RF/RN, files to modify, scope, relevant open questions, and how to verify the result. Both agents can implement or review; the team assigns responsibilities per task.

## Design briefs and Claude Design

Every diagram, mockup, or other visual asset starts with a brief in `docs/briefs/` that states its purpose, content, style, format, constraints, the instructions for Claude Design, an acceptance checklist, and the result actually obtained. The first design assignment (D-06) is [docs/briefs/role-navigation-map.md](docs/briefs/role-navigation-map.md): a **general map of the five roles**, not system development. The PDF it lists preserves the academic requirements; the Markdown files distinguish the team's later decisions from proposals.

Ways to hand a brief to Claude Design, checked on 2026-10-17:

- From a Claude Code session: ask Claude to create the design from the brief. Claude Code uses the Design artifact type (Claude Design inside Claude), reads the repository files directly, and returns a private claude.ai link to review in the browser. It needs a claude.ai login; Codex has no equivalent.
- From the Claude app: open Claude Design, attach the files listed in the brief, and paste its prompt.
- There is no terminal command that sends a brief: the `claude` CLI has no design subcommand, and the `/design-sync` skill only synchronizes a component library with a design-system project.

Afterward, record the result in the brief, incorporate the decisions and open questions into the project, and link screen names to their `UI-*` identifiers before assigning their implementation. Apart from the DFD and ER diagram artifacts recorded in their briefs, no design has been produced yet.

## October 26

First-assessment submission, planned for 2026-10-26 (moved from the earlier date of 2026-10-20). Deliverables (coverage, evidence, and open questions in [docs/09-roadmap.md](docs/09-roadmap.md)):

- [Problem statement](docs/01-problem-statement.md)
- [Functional and non-functional requirements](docs/02-requirements.md)
- [Business rules](docs/03-business-rules.md), including the proposed permissions matrix and status transitions
- [Context diagram and data-flow diagrams, levels 0, 1, and 2](docs/diagrams/context-dfd.md) (four separate diagrams in Gane and Sarson notation, D-29): textual definition; the Spanish Claude Design artifacts are listed in [the brief](espanol/docs/briefs/context-dfd.md)
- [Entity–relationship model](docs/07-data-model.md): relationship tables and dictionary; the Spanish Claude Design artifact is listed in [the brief](espanol/docs/briefs/er-logical-model.md)
- Data dictionary: `exports/es/data-dictionary.xlsx`, generated from the same document

## References

- [Academic specifications](contexto/ESPECIFICACIONES%20PROYECTO%20FINAL%20BASES%20DE%20DATOS%2026-2.pdf).
- [First rubric](contexto/Ru%CC%81brica_Eval_Proyecto_1P.pdf).
- [Second rubric](contexto/Ru%CC%81brica_Eval_Proyecto_2P.pdf).
- [Codex instructions with AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md).
- [Claude Code context and imports](https://code.claude.com/docs/en/memory).
- [Claude Design prototypes and handoff](https://academy.claude.com/tutorials/using-claude-design-for-prototypes-and-ux).
