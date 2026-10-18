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
| Three context diagrams (levels 0, 1, 2) | 30% | `diagrams/context-dfd.md` (Graphviz DOT sources, Yourdon-DeMarco symbols) exported to `exports/<lang>/diagrams/dfd-level-0.png`, `dfd-level-1.png`, `dfd-level-2-scheduling.png` | Level numbering IQ-01 | Rendered 2026-10-17 in both languages and inspected (circles, rectangles, two-line stores, labeled flows, no clipping); balancing table and store-to-table mapping cover all 43 tables; process 8.0, store D12, the service performer, and level-2 process 3.7 added under D-26 and re-rendered 2026-10-18 as temporary PNG references (SVG drafts deleted; the final redesign is pending in Claude Design, see `briefs/context-dfd.md`) | Draft v0.3, temporary PNG rendered |
| Entity-relationship diagram | 30% | `07-data-model.md`: five crow's-foot panels plus an overview generated from the dictionary by `scripts/er_panels.py`, and the composite/multivalued attribute mapping, exported to `exports/<lang>/diagrams/er-logical-*.png` | Data dictionary | Rendered 2026-10-17 and inspected; `er_panels.py --check` confirms 113 relationships drawn once across the five panels (34 + 24 + 16 + 19 + 20) after the D-26 and D-27 tables were added; temporary PNG references only, SVG drafts deleted 2026-10-18, redesign pending in Claude Design (`briefs/er-logical-model.md`, which lists the known label overlaps left for the redesign) | Draft v0.3, temporary PNG rendered |
| Data dictionary in Excel | 15% | `07-data-model.md` dictionary section (43 tables, 441 columns) generated into `exports/<lang>/data-dictionary.xlsx` by `scripts/data_dictionary_xlsx.py` | IQ-05 | `--check` passes in both languages (43 tables, 441 columns match); opening the workbook in a spreadsheet application is still pending | Draft v0.1, generated |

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
| 2026-10-18 | Callejas review, item 1 | `employee.registered_by_account_id` added from the teammate review (38 tables, 342 columns, 87 foreign keys); ER panels, workbooks, and exports regenerated; `--check` clean in both languages |
| 2026-10-18 | Callejas review, item 2 | `consultation_room.floor` added from the teammate review (38 tables, 343 columns, 87 foreign keys); ER panels, workbooks, and exports regenerated; `--check` clean in both languages |
| 2026-10-18 | Callejas review, item 3 | Login identifier recorded as open in P-09 and labeled as a proposal on `user_account.login_email`; no column added (a display-name column was tried and reverted the same day); ER panels, workbooks, and exports regenerated; `--check` clean in both languages |
| 2026-10-18 | Callejas review, item 4 | Catalog prices strictly positive: `CK > 0` on `specialty.consultation_price`, `service.price`, and `medication.unit_price`, rule stated in §1 (proposed); workbooks regenerated; `--check` clean in both languages |
| 2026-10-18 | Additional services end to end (D-26) | D-26 recorded; P-18 and P-20 resolved, P-19 narrowed, P-21–P-24 opened; RF-20–RF-23, RN-32–RN-39, PRN-17/PRN-18, UI-P10/UI-P11/UI-D07/UI-A07, [SPEC-003](../specs/003-service-only-booking.md) added; dictionary at 42 tables, 425 columns, 110 foreign keys together with the parallel review columns (`consultation_payment` renamed `online_payment`; `service_order_item` replaced by `service_request`); ER regenerated as five panels and DFD levels 0/1/2 extended; all 16 SVG drafts deleted and the exporter now writes PNG only; every changed PNG inspected; briefs updated, Claude Design redesign pending |
| 2026-10-18 | Staff login identifiers (D-27) | D-27 recorded and the login part of P-09 resolved; RF-01/RF-02/RF-03 updated, RNF-11 and RN-40–RN-44 added with the identifier formats and specialty codes; UI-C01, UI-C02, UI-D05, UI-R04, UI-A02 updated; [SPEC-004](../specs/004-authentication-and-staff-identifiers.md) created; dictionary now 43 tables, 441 columns, 113 foreign keys (`role.login_prefix`, `user_account.institutional_login_id`, `institutional_login_issued_at`, `reactivated_at`, nullable `login_email`, `specialty.institutional_code`, `doctor.identifier_specialty_id`, new `account_event_log`, section 7 on sequences); ER panels, workbooks, and PNG references regenerated, no SVG recreated; the Callejas review got a D-27 follow-up section |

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
| IQ-09 | May the project offer online service bookings (services added to a consultation booking and service-only bookings paid by payment reference, D-26) although the source only describes cashier sales of services? | RF-20/RF-21; SPEC-003; P-22 | Yes, as a documented extension; the source's cashier sale is preserved | Pending |
| IQ-08 | May reception exceptionally cancel a still-paid appointment after its start as "canceled by doctor" (status 5, 100% refund) when no care was provided and no consultation began? The source does not cover a doctor's absence | D-24; RF-09; P-06 | Yes, with reason, evidence, actor, and time recorded | Pending |
| IQ-10 | In the doctor–patient history log, does "Atendida / No aumentará" mean completed / no-show ("No acudió")? | `06-source-requirements.md`; RF-16; `consultation_history_log` | Yes, read as no-show | Pending |

## Scope decisions for M1

- RF-19 (D-25) and RF-20 to RF-23 (D-26, 2026-10-18) are the functional requirements added after RF-16; RN-32 to RN-39 are the rules derived from D-26, and RN-40 to RN-44 plus RNF-11 derive from D-27 (login identifiers); no existing identifier was renumbered. The two plan identifiers between them stay unused because their content was folded into RF-07, RF-04, and RF-11, and the six rule identifiers between RN-22 and RN-29 stay reserved for the plan's unpromoted proposals.
- PRN-01–PRN-06 keep their identifiers; none was promoted to an RN because the team has not approved them.
- D-24 (2026-10-16) records the adopted review corrections. The other decisions proposed in the plan after D-09, and the plan's additional open items, remain proposals in the plan. `00-context.md` lists D-01–D-09 and D-24 as confirmed.

## Deferred past M1

- `08-architecture.md`: stack-dependent; after the stack is a recorded decision.
- Rewrite of [SPEC-001](../specs/001-schedule-appointment.md) and changes to `../specs/template.md`.
- Empty, error, loading, conflict, and permission states in `04-view-design.md`.
- The role navigation map and six initial views in Claude Design (D-06), from `briefs/role-navigation-map.md`; not an S2 deliverable, and no design exists yet.
- The consultation workflow screens (UI-D02, UI-D07, UI-P09, UI-P11, UI-K03, UI-A07) from `briefs/consultation-workflow.md`, and the online service journeys (UI-P03 services step, UI-P10, UI-P11) from `briefs/online-service-booking.md`; SPEC-002 and SPEC-003 are documentation only, and P-19, P-21–P-24 are open.
- Claude Design redesign of the three DFDs and the six ER renderings from `briefs/context-dfd.md` and `briefs/er-logical-model.md`; the PNG files in `exports/` are temporary references until a reviewed replacement exists, and the SVG drafts were deleted on 2026-10-18.
- Technical tables (sessions, migration ledger, operation requests, account audit) and the SQL definitions of the four views and four functions.
- Measurable wording for RNF-07 and RNF-10.
- Recording the plan's additional open items in `00-context.md`.
- Schema-to-dictionary agreement check against SQL Server metadata.

## Submission record

| Milestone | Date and time | Channel | Files and SHA-256 | Commit | Submitter | Reviewers | Open IQ |
| --- | --- | --- | --- | --- | --- | --- | --- |
| M1 | | | | | | | |
