# Roadmap and rubric coverage

Status: draft v0.1, 2026-10-16. This document maps every academic deliverable (S2 and S3 in `06-source-requirements.md`) to its artifact, dependencies, and evidence; logs the questions to put to the instructor; lists what is deferred past each milestone; and records submission evidence. Milestones follow `../plans/2026-10-16-project-plan.md` (M1 is the first submission, 2026-10-20); the tracked [M1 execution plan](../plans/2026-10-16-m1-execution.md) governs the day-to-day work, and D-24 in `00-context.md` records the review corrections adopted on 2026-10-16. Statuses describe documents and exports, never implemented behavior.

## Rubric coverage

### First assessment (S2, 2026-10-20)

| Deliverable | Weight | Artifact(s) | Depends on | Evidence | Status |
| --- | --- | --- | --- | --- | --- |
| Problem statement | 5% | `01-problem-statement.md`; Spanish mirror used for the submission | — | `trace_check.py` with 0 errors; team review | Draft v0.2 |
| Business rules | 5% | `03-business-rules.md`: RN-01–RN-22, PRN-01–PRN-14, exact boundaries, transitions and guards, permissions matrix | P-02/P-04/P-05/P-06/P-12 remain open; D-24 clauses and proposals are labeled | `trace_check.py`; team review of the matrix | Draft v0.3 |
| Functional requirements | 8% | `02-requirements.md`: RF-01–RF-16 | — | `trace_check.py` | Draft v0.3 |
| Non-functional requirements | 7% | `02-requirements.md`: RNF-01–RNF-10 | RNF-07/RNF-10 measurable targets deferred | `trace_check.py` | Draft v0.1 wording |
| Three context diagrams (levels 0, 1, 2) | 30% | `diagrams/context-dfd.md` (Graphviz DOT sources, Yourdon-DeMarco symbols) exported to `exports/<lang>/diagrams/dfd-level-0.png`, `dfd-level-1.png`, `dfd-level-2-scheduling.png` | Level numbering IQ-01 | Rendered 2026-10-17 in both languages and inspected (circles, rectangles, two-line stores, labeled flows, no clipping); balancing table and store-to-table mapping cover all 38 tables; service-order and pending-payment-order flows added under D-25 and re-rendered 2026-10-17 | Draft v0.2, rendered |
| Entity-relationship diagram | 30% | `07-data-model.md`: four crow's-foot panels plus an overview generated from the dictionary by `scripts/er_panels.py`, and the composite/multivalued attribute mapping, exported to `exports/<lang>/diagrams/er-logical-*.png` | Data dictionary | Rendered 2026-10-17 and inspected; `er_panels.py --check` confirms 86 relationships drawn once across the four panels (28 + 22 + 14 + 22) after the D-25 tables were added; known cosmetic defect: two relationship labels overlap next to `consultation_history_log` in panel 3 (the dictionary names both) | Draft v0.2, rendered |
| Data dictionary in Excel | 15% | `07-data-model.md` dictionary section (38 tables, 341 columns) generated into `exports/<lang>/data-dictionary.xlsx` by `scripts/data_dictionary_xlsx.py` | IQ-05 | `--check` passes in both languages (38 tables, 341 columns match); opening the workbook in a spreadsheet application is still pending | Draft v0.1, generated |

### Second assessment (S3, date open: IQ-07)

| Deliverable | Weight | Planned artifact | Depends on | Status |
| --- | --- | --- | --- | --- |
| Use case diagram | 10% | New document per role, after the feature specs | Specs; M2 | Planned |
| Sequence diagrams | 10% | One per specified workflow | Specs; M2 | Planned |
| Normalized relational model | 10% | `07-data-model.md` normalization notes and the SQL schema | M1b; M3 | Planned |
| Database structure script (`.sql`) | 10% | Generated build script from ordered migrations | Stack and database host (P-10); M3 | Planned |
| Database connection demonstration | 10% | Application connected to SQL Server | Stack and database host; M3/M4 | Planned |
| At least ten records per table where applicable | 5% | Deterministic fictional fixtures; exemptions listed (IQ-06) | Schema; M3 | Planned |
| Four views | 7.5% | Named in `07-data-model.md` (proposed); SQL in M3 | Schema | Planned |
| Four functions | 7.5% | Named in `07-data-model.md` (proposed); SQL in M3 | Schema | Planned |
| Appointment insertion from the application with validations | 30% | [SPEC-001](../specs/001-schedule-appointment.md) implemented in M4 | Stack; P-01/P-03/P-05 | Planned |

### Evidence log

| Date | Item | Result |
| --- | --- | --- |
| 2026-10-17 | Renderers | Graphviz `dot` installed; `@mermaid-js/mermaid-cli@11.17.0` runs through `npx` (version printed 11.17.0) |
| 2026-10-17 | Diagram exports | `exports/en` and `exports/es` each hold 3 DFD and 4 ER renderings with `MANIFEST.txt` hashes; every PNG opened and inspected |
| 2026-10-17 | Dictionary workbook | `data_dictionary_xlsx.py --check` clean in both languages; malformed and tampered fixtures rejected with line numbers |
| 2026-10-17 | Structural check | `trace_check.py`: 0 errors; remaining warnings are the three ignored Spanish agent mirrors |
| 2026-10-17 | Repository structure | `briefs/` (template plus briefs for the DFD set, the ER model, and the role navigation map) and `10-repository-structure.md` added; the stale local Spanish mirrors of the agent files removed; `trace_check.py`: 0 errors, 0 warnings |
| 2026-10-17 | Consultation workflow (D-25) | RF-19, RN-29–RN-31, PRN-15/PRN-16, P-18–P-20, UI-P09, and [SPEC-002](../specs/002-consultation-service-order.md) added; five tables added to the dictionary (38 tables, 341 columns, 86 foreign keys); ER regenerated as four panels and DFD flows added, every changed PNG inspected; design brief `briefs/consultation-workflow.md` written, design pending |

## Questions for the instructor

Defaults are assumptions used to keep working; they are not decisions. Record the date asked and the answer in the last column, then update the affected documents.

| IQ | Question | Affects | Default assumed until answered | Asked / answer |
| --- | --- | --- | --- | --- |
| IQ-01 | Is the context diagram counted as level 0 and the first decomposition as level 1? | Context diagrams | Context = level 0 | Pending |
| IQ-02 | Can online self-registration be limited to adults, with reception registering minors and a responsible adult, although the source states general patient self-registration? | PRN-12; RF-02; P-09 | Yes, with responsible-adult data recorded | Pending |
| IQ-03 | Is online consultation prepayment by línea de captura, possibly shown with a clearly labeled simulator in the demonstration, acceptable in place of cashier collection of consultation payments? | D-04; RN-22; RF-07; P-01 | Yes, simulator labeled as such | Pending |
| IQ-04 | May weight and height be recorded per consultation, with the medical record showing the latest values, although the source lists them in the record? | RF-11; `07-data-model.md` | Yes | Pending |
| IQ-05 | Dictionary form: one workbook with an index sheet and one sheet per table; English identifiers with Spanish descriptions; what "size" means for fixed-size types such as `int` or `datetime2` | Excel deliverable | Accepted as described; size left blank for fixed-size types | Pending |
| IQ-06 | Do fixed catalogs (seven appointment statuses, five roles, cancellation policy versions) count as "where applicable" exemptions from ten records per table? | S3 fixtures | Exempt, with the exemption documented | Pending |
| IQ-07 | Date and scope of the second submission: all S1 workflows or the rubric subset? | Planning of M2–M5 | Rubric subset first; full scope by the end of the course | Pending |
| IQ-08 | May reception exceptionally cancel a still-paid appointment after its start as "canceled by doctor" (status 5, 100% refund) when no care was provided and no consultation began? The source does not cover a doctor's absence | D-24; RF-09; P-06 | Yes, with reason, evidence, actor, and time recorded | Pending |

## Scope decisions for M1

- RF-19 (service order and pending payment order, D-25, 2026-10-17) is the only functional requirement added after RF-16. The two plan identifiers between them stay unused because their content was folded into RF-07, RF-04, and RF-11, and the six rule identifiers between RN-22 and RN-29 stay reserved for the plan's unpromoted proposals.
- PRN-01–PRN-06 keep their identifiers; none was promoted to an RN because the team has not approved them.
- D-24 (2026-10-16) records the adopted review corrections. The other decisions proposed in the plan after D-09, and the plan's additional open items, remain proposals in the plan. `00-context.md` lists D-01–D-09 and D-24 as confirmed.

## Deferred past M1

- `08-architecture.md`: stack-dependent; after the stack is a recorded decision.
- Rewrite of [SPEC-001](../specs/001-schedule-appointment.md) and changes to `../specs/template.md`.
- Empty, error, loading, conflict, and permission states in `04-view-design.md`.
- The role navigation map and six initial views in Claude Design (D-06), from `briefs/role-navigation-map.md`; not an S2 deliverable, and no design exists yet.
- The consultation workflow screens (UI-D02, UI-P09, UI-K03) from `briefs/consultation-workflow.md`; SPEC-002 is documentation only, and P-18–P-20 are open.
- Technical tables (sessions, migration ledger, operation requests, account audit) and the SQL definitions of the four views and four functions.
- Measurable wording for RNF-07 and RNF-10.
- Recording the plan's additional open items in `00-context.md`.
- Schema-to-dictionary agreement check against SQL Server metadata.

## Submission record

| Milestone | Date and time | Channel | Files and SHA-256 | Commit | Submitter | Reviewers | Open IQ |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M1 | | | | | | | |
