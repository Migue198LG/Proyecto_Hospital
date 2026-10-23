# M1 execution plan after the proposal review

Status: revised execution instructions, 2026-10-16; diagram section updated 2026-10-18 for D-28 and D-29. The user authorized the necessary review corrections. Their behavioral scope is recorded as D-24 in [context](../docs/00-context.md); D-10–D-23 are not approved wholesale. This tracked plan supersedes the local Claude plan `~/.claude/plans/what-s-next-serene-heron.md` where they differ. The [project plan](2026-10-16-project-plan.md) remains the broader roadmap.

Note of 2026-10-21: the decisions D-32–D-41 recorded in `docs/00-context.md` postdate this plan and the M1 date of 2026-10-20; the M1 diagrams and dictionary reflect the decisions through D-31, and their update is tracked in `docs/09-roadmap.md`.

Note of 2026-10-22: the project owner moved the M1 date from 2026-10-20 to **2026-10-26**; the dates below that refer to the earlier schedule are kept as history. The documentation now reflects D-32–D-49, the DFD and ER artifacts are updated in place from the updated Spanish briefs (their state is recorded in the briefs' Result sections and in `docs/09-roadmap.md`), and editable draw.io XML sources are kept in `espanol/diagramas/` at the owner's request. Which artifact versions enter the final submission PDF and package is recorded only when the package is actually assembled.

## Scope and ownership

Deliver the first-assessment package for 2026-10-26 (moved on 2026-10-22 from 2026-10-20): problem statement, RF/RNF, business rules, four separate data-flow diagrams (context diagram, level 0, level 1, and level 2; D-29), ER model, and Excel data dictionary. Prepare the Spanish PDF and supporting exports. Do not implement the application or choose a payment provider merely to complete these artifacts.

Inspect the current working tree before editing. Some original T1–T5 work already exists in docs 01–03, 07, and 09 and their mirrors; reconcile it instead of regenerating or reverting it. One agent owns a file at a time. Finish with Spanish mirrors and structural checks. A baseline commit is not a prerequisite to proceed, and no commit/push or course submission is authorized by this plan; `/commit-push` remains the separate trigger.

## Corrections that govern the documents

Use D-24 as the authority for these corrections; preserve existing identifiers and annotate partial adoption of PRN-09–PRN-12/PRN-14 rather than renumbering them.

1. **Payments:** eight hours from booking `created_at`; verification accepted through the exact deadline, expiration strictly afterward. Keep provider payment time and system verification time separate. Late notification is different from late payment, but neither restores an expired/canceled appointment; unapplied verified money follows online reconciliation/refund. Missing/untrusted evidence cannot mark a payment verified. Cashier handles only medications/additional services. P-01/P-07 still govern provider and exception execution.
2. **Clinical access:** end broad access and ordinary clinical entry no later than 24 hours after scheduled start, or earlier at closure/cancellation/no-show. Reading own historical documents and appending a justified correction do not reopen the whole patient record. Put unresolved outcomes on reception's follow-up list; never infer that care happened or that a patient failed to attend.
3. **Doctor cancellation:** reception may apply status 5 after start to a still-paid, unserved appointment when no consultation began; require reason/evidence and 100% online refund. Patient cancellation remains before start. Terminal-outcome corrections and interrupted care remain P-06. Add the source-gap interpretation to the instructor questions.
4. **Minors:** adult-only self-registration is still a proposal. If retained, provide the verified responsible adult limited, expiring access to that appointment's online payment and refund status, with no clinical access and no shared child login. Reception still handles booking/cancellation. Do not draw an online payment journey that nobody can access.
5. **Permissions/history:** doctors read their own sensitive profile fields without editing them. Clinical corrections append linked versions/addenda preserving original values. Distinguish authorized D-24 clauses from unapproved adjacent assumptions in tables and captions.
6. **Money/sales:** explicit sellable units; two-decimal refund rounding with ties away from zero. Draft sales can be corrected before collection. Errors in finalized sales become recorded incidents; do not silently edit money/stock or claim that a sale reversal is implemented.

## Resume T1–T5: align rules, requirements, and model

- Reconcile docs 00/02/03/04/07/09, SPEC-001, and the project plan with D-24. Update the Spanish mirrors. Keep source extraction in doc 06 intact; update only its later-team-decisions section if needed.
- The matrix is not automatically confirmed because its basis omits a particular P identifier. Each clause inherits its actual source/decision/proposal status, including P-06/P-09/P-10 and PRN references.
- Keep the proposed 31-entity inventory as a starting point, not an enforced count. Model payment timestamps separately; retain event verification/match/result evidence, refund linkage, clinical version links, and the bounded financial-access mechanism for responsible adults. A reconciliation result must record who/what resolved it, when, and with which financial outcome, even if no separate reconciliation table is used.
- Add instructor questions for the exceptional doctor cancellation, minors restriction, permitted simulation, the DFD set and level numbering (IQ-01, team reading D-29), and dictionary size notation. Online consultation payment itself is already D-04; do not describe the cashier as the source-required consultation payment route.
- Update only claims actually supported by the current files. File existence is not completion, rendering, approval, or verification.

## T6 and T9–T13: dictionary and workbook

The canonical dictionary remains in `docs/07-data-model.md`, with the format specified by `sql-conventions`. The Spanish mirror is the source for the submission workbook. Use the spreadsheet skill when creating the actual exporter/workbook.

- Test the parser/exporter first against a disposable, complete fixture containing `role` and `user_account`, with the FK target present. It is not the hospital's final dictionary. Test malformed rows, duplicate columns, unresolved FKs, invalid null values, and failure without partial output.
- Do not relax FK validation to accommodate an incomplete three-table hospital skeleton. For each intermediate model export, include the complete dependency set or wait for the full dictionary before claiming validation passed.
- Preserve key/field/type/size/null information required by S2, plus defaults, constraints, and descriptions. Define what size means for length, precision/scale, and fixed-size types; do not silently leave required rubric data blank. Document instructor-dependent interpretation.
- Include an index with links, readable column widths/wrapping, filters, and frozen headers. Reopen and compare every exported field with its source; inspect workbook appearance in a spreadsheet application or rendered preview.
- Guarantee repeatable semantic contents. Setting only `wb.properties.created` does not establish byte-identical XLSX files. Record checksums of the actual final artifacts; claim byte reproducibility only if serialization/ZIP metadata are controlled and tested.
- Crow's-foot ER panels must cover every FK and preserve optionality. Provide a coverage map assigning each relation a canonical panel; repeated context entities are allowed. Make composite and multivalued attributes explicit in diagram annotations and the mapping table. Retain normalization reasoning and historical snapshots.

## T7–T8 and T14: diagrams

Use faithful Gane and Sarson notation (D-29, which replaces the earlier DFD notation clause of D-24): processes as rounded rectangles divided into a number compartment and a name compartment, rectangular external entities, data stores as open-ended rectangles with an identifier compartment (a repeated store carries the duplicate mark), and labeled directional arrows. A database cylinder is not an acceptable substitute. Since 2026-10-18 the repository renders no diagram: the DFD and ER content lives as text tables (`docs/diagrams/context-dfd.md`; the relationship tables in `docs/07-data-model.md`), and the pictures are commissioned through Claude Design from the Spanish briefs only, created directly in Spanish, with no English duplicate.

Deliver four separate diagrams (D-29), each listed on its own in the rubric coverage:

1. **Context diagram** (`dfd-context`): the whole hospital management system as one process with its external entities and principal flows; never labeled level 0.
2. **Level 0** (`dfd-level-0`): the whole system decomposed into major processes 1.0–8.0 and data stores D1–D12 (1.0–9.0 and D1–D13 since D-33, 2026-10-21).
3. **Level 1** (`dfd-level-1-p3-scheduling`): decomposition of level 0 process 3.0 (scheduling, services, and online prepayment).
4. **Level 2** (`dfd-level-2-p3-2-reservation`): decomposition of level 1 process 3.2 (rule validation and slot reservation).

State each lower diagram's parent process, keep the parent's external inputs and outputs (balancing tables for context→0, 3.0→level 1, and 3.2→level 2), and label every flow. Include reception's cashier-account flows (D-28) through the access process. Validate with the instructor that this set answers the S2 wording "three context diagrams, levels 0, 1, and 2" (IQ-01). Include the online payment service as an external entity; label a simulator only if selected. Keep cashier sales separate from consultation payment/refund flows. Trace stores to model tables.

Commission the context diagram, the three DFD levels, and the ER panels through the Claude Design artifact capability from `espanol/docs/briefs/context-dfd.md` and `espanol/docs/briefs/er-logical-model.md`, with the artifact names `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es`, `dfd-level-2-p3-2-reservation-es`, and `er-logical-model-es` with its panels. Review each returned artifact for notation, completeness against the text tables, balancing, clipping, overlaps, and legibility; record link, date, language, status, and pending review in the brief's Result. An artifact is a review candidate until the team accepts it; an export enters the repository only when actually imported.

## T15–T19: assemble and verify the mandatory package

- Update README/docs 05/docs 09 with actual artifact paths, commands, status, evidence, and unanswered instructor questions. Do not claim that all decisions after D-09 are unapproved: D-24 is recorded, while D-10–D-23 remain proposals except for the explicit adopted corrections.
- Run `python3 scripts/trace_check.py`; fix errors, review warnings, and report them. Search for stale payment, access-window, and cancellation wording manually. A search for words such as “confirmed” is not an approval audit; legitimate confirmed decisions must remain labeled correctly.
- Reserve time on October 25 (October 19 under the earlier schedule) for **mandatory T19: the Spanish submission PDF**. Use the PDF skill to render and visually inspect it. Include all S2 items and clear references to the accompanying workbook. Ensure diagrams are readable at normal viewing size.
- Build the final package containing the PDF, Excel dictionary, diagram exports, and a text manifest of file hashes and source revision/working-tree status. Mark submission evidence pending until someone actually submits through the authorized course channel.
- If reviewers do not answer, record “review not received,” never approval. Preserve unresolved business/instructor decisions as such.

## Cut order and completion evidence

If time is tight, cut decorative polish, redundant overview diagrams, and optional architectural elaboration first. Do not cut the PDF, dictionary fields, required notation, balancing, existing clinical-history requirements, or availability entities while the retained rules depend on them. Any scope cut must propagate consistently through RF/RN, model, dictionary, diagrams, and mirrors.

Done means every S2 row has an existing artifact and actual evidence: structural check, complete dictionary/FK check, workbook reopen comparison, inspected diagrams, inspected PDF, and source-to-artifact coverage. It does not mean the application, VPN, payments, SQL schema, or clinical controls are implemented.
