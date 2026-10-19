# Review: requirements document by Miguel

| Field | Value |
| --- | --- |
| Submission | `teammates/submissions/2026-10-18-Miguel-DocumentoDeRequerimientos/` (named, not linked: it is not in the repository) |
| Files reviewed | `Documento_Requerimientos.docx` (no version mark inside; file dated 2026-10-18) and `request.md` (2026-10-18) |
| Author | Miguel |
| Received | 2026-10-18 |
| Reviewed by | Claude Code, on behalf of the repository owner |
| Review date | 2026-10-18 |
| Sharing | local only; `request.md` says authorization was not indicated, so the original stays out of Git |
| Verdict | needs changes |

## Summary

The document defines the system (section 1), lists functional requirements in eleven groups (section 2), states eight non-functional requirements (section 3), and specifies the main processes (section 4), in Spanish, for the first submission (S2: problem statement 5%, functional requirements 8%, non-functional requirements 7%, business rules 5%). It restates the academic source very faithfully: scheduling limits, the seven statuses, the refund table, the doctor's protected fields, the prescription and audit-log fields, the catalog minimums, and insert-only audit logs all match S1 and the project's RN-01–RN-19. Its main issues are that it predates or omits several confirmed team decisions: login by e-mail and institutional identifier (D-27), the five fixed roles (D-01), consultation prepayment online and cashier-only sales (D-04), the VPN (D-03/D-09), the consultation and services workflow (D-25/D-26), the autosaved consultation with explicit closure (D-30) and the prescription e-mail (D-31), and reception's management of cashier accounts (D-28). Requirements carry no identifiers or acceptance criteria, so they cannot be traced or verified as written. Next: the author aligns the text with the confirmed decisions below; the strengths and contributions listed here can be considered for the canonical documents in the separate incorporation phase the owner authorized.

## Scope and references used

- Deliverables targeted: problem statement, functional and non-functional requirements, and business rules of the first submission (S2), as stated in `request.md`.
- Compared with: `docs/00-context.md` (D-01–D-09 and D-24–D-31 confirmed; P-01–P-12 and P-18–P-25 open), `docs/01-problem-statement.md`, `docs/02-requirements.md` (RF-01–RF-16, RF-19–RF-23, RNF-01–RNF-11), `docs/03-business-rules.md` (RN-01–RN-22 and RN-29–RN-46, PRN-01–PRN-18, transitions, permissions matrix), `docs/04-view-design.md` (UI-D02, UI-D04), `docs/06-source-requirements.md` (S1, S2), `docs/07-data-model.md`, `docs/diagrams/context-dfd.md`, `docs/09-roadmap.md` (IQ-*), and SPEC-002 and SPEC-004.
- Notation: the document's section numbers (for example "§2.4, bullet 3") locate findings, since the converted text has no page numbers.
- Not reviewed: formatting, tables, and layout of the DOCX (read through a plain-text conversion); the document contains no diagrams, screens, or data model.

## Strengths

| # | Location | Strength | Basis | Why it is worth keeping |
| --- | --- | --- | --- | --- |
| S1 | §2.4 and §4.2 | Scheduling validations complete and faithful: 48 hours to three months, past dates, working schedule, doctor overlaps, one pending appointment per doctor, no rescheduling, doctor belongs to the specialty, current price; a failed validation creates no partial appointment and reserves no slot | Source: S1 pp. 1–2; Confirmed: RN-01–RN-06, RF-05 | The "no partial appointment, no reserved slot" sentence states the failure behavior more plainly than RF-05 does |
| S2 | §2.6, refund table | Patient refund intervals written as closed ranges: 48 hours or more 100%, 24 hours or more and under 48 hours 50%, under 24 hours 0%; unpaid appointments refund nothing; doctor cancellation refunds 100% of the amount paid | Source: S1 p. 2; Confirmed: RN-07, RN-08; the exact bands under RN-07 are a proposal pending P-06 | Same reading as the proposed bands; a clear Spanish wording for the report |
| S3 | §2.5 | The seven statuses with their source names, controlled transitions, no reactivation of a final status, and every change logged | Source: S1 p. 1; Confirmed: RN-09, RF-16, RN-17 | Matches the status catalog and the audit rule |
| S4 | §2.9, §2.10, §4.5, §3 "Integridad" | Sale and stock decrement in one transaction, no negative stock, unit prices frozen on each sale line, totals computed by the system | Confirmed: D-24 (money and sales), RN-33; Proposal: RNF-05 | Good acceptance wording for sales integrity |
| S5 | §2.11, §4.6 | Both audit logs with the source fields, including the optional machine or IP, read and insert only | Source: S1 pp. 4–5; Confirmed: RN-17, RF-15 | Faithful to the source |
| S6 | §2.1 bullet 3, §3 "Seguridad" | Permissions enforced on the server, even on direct URL access; passwords stored with a secure hash | Proposal: RNF-04, RNF-06 | Agrees with the project's proposals |
| S7 | §2.2 bullet 3, §4.7 | One specialty per doctor; doctors cannot change employee number, license, CURP, name, or specialty; catalog minimums of ten specialties, four doctors per specialty, and three additional services | Source: S1 pp. 2–4; Confirmed: RN-12, RN-13, RN-18 | Faithful to the source |
| S8 | §3 "Consistencia" and "Mantenibilidad" | Uniform presentation of dates, times, amounts, folios, and statuses across modules; modular code organization | Not in RNF-01–RNF-11 | Candidate additions (see "Recommended contributions") |
| S9 | §1 | Concise one-paragraph definition of the system, its modules, profiles, rule validation, and SQL Server | Source: S1 p. 1; Confirmed: D-02, RNF-01 | Useful Spanish wording for the report introduction |

## Findings

| # | Location | Finding | Basis | Severity | Suggested change |
| --- | --- | --- | --- | --- | --- |
| 1 | §2.1 bullet 1 | Login "mediante nombre de usuario y contraseña" | Confirmed: D-27, RF-01, RN-40, RN-41; SPEC-004 | blocking | Patients sign in with their registered e-mail; doctors, administrators, receptionists, and cashiers with the system-generated institutional identifier (`DOC-XXX-00000`, `ADM-00000`, `REC-00000`, `CAJ-00000`); the identifier alone grants nothing |
| 2 | §2.1 bullet 2; §4.1 | "Deberá manejar los perfiles Paciente, Doctor y Recepcionista, y podrá incluir Cobro y Administrador": the cashier and administrator are optional | Confirmed: D-01, RN-20 | blocking | Five fixed roles: patient, doctor, receptionist, cashier, and administrator; call the profile "Cajero" rather than "Cobro" |
| 3 | §2.10 bullet 2 | "Las recepcionistas y los usuarios autorizados de Cobro podrán vender medicamentos, servicios o ambos" | Confirmed: D-04, RN-22, RF-14 | blocking | Only the cashier sells and collects medications and additional services; reception never collects payments |
| 4 | §2.8 bullets 1–2; §4.4 | The prescription is an optional later step ("podrá emitir una receta", "recetas relacionadas con las citas atendidas") after the doctor records the result | Confirmed: D-30, RN-45, RF-11, RF-12 | blocking | During care the doctor works in a consultation in progress that autosaves after identity verification; an explicit, atomic closure validates the latest saved revision, creates the final prescription and the service/payment outputs, and marks the appointment Completed; no draft prescription is presented |
| 5 | §2.8 | No delivery of the final prescription | Confirmed: D-31, RN-46, UI-D04; Open: P-25 | should fix | Add: when the patient has a registered e-mail, closure queues one PDF copy sent after commit; the body has no clinical text; pending, sent, or failed is recorded; a failure never reopens the consultation; the doctor can retry and always print; without an e-mail only the printable copy is offered |
| 6 | §3 | No VPN requirement for reception, cashier, administrator, and the doctor's consultation functions; §1 says only "navegadores web modernos" | Confirmed: D-03, D-09, RN-21, RNF-03 | should fix | Add the VPN as a non-functional requirement that complements authentication and server-side authorization |
| 7 | §2.5 bullet 2; §4.2 | Payment records a "método de pago" and a "pago válido" changes the status, without saying where the consultation is paid | Confirmed: D-04, D-24 (payment clause), RF-07, RN-22; Proposal: PRN-09 | should fix | Consultations are prepaid online by línea de captura; only provider-verified evidence marks the appointment paid; payments, cancellations, and refunds are online, outside the cashier |
| 8 | §2.6 bullet 2 | Doctor cancellations "autorizadas y ejecutadas por una recepcionista" can be read as reception executing the refund | Confirmed: RN-08, D-04, RF-10; Open: P-07 | should fix | Reception approves the doctor's request online; the refund is executed through the online mechanism, never by reception |
| 9 | §2.6, §4.3 | Reception's cancellations on behalf of the patient or doctor are missing | Source: S1 p. 3; Confirmed: RF-09, D-24 (doctor unable to attend) | should fix | Add reception cancelling on behalf of the patient or doctor, and the exceptional post-start cancellation when no care began |
| 10 | §2.1 bullet 5; §4.1 | Registration lists only receptionists, doctors, patients, and the administrator registering receptionists | Confirmed: D-28, RN-15, RF-03 | should fix | Add: reception registers, views, and deactivates cashier accounts; the administrator keeps that and reactivates them; reception never manages administrator accounts |
| 11 | §2.7 bullet 3 | "El doctor podrá cerrar una cita con resultado Atendida o No acudió" | Confirmed: D-24 (no automatic outcome), D-30, RF-16; Proposal: PRN-10; Open: P-06 | should fix | Completed results only from the doctor's explicit consultation closure; the project assigns no-show to reception at or after the scheduled end (still a proposal, P-06); state that no outcome is inferred automatically |
| 12 | §2.10 | The consultation workflow with services is missing: service order, one pending in-hospital payment order per consultation, prescribed medications as optional lines, performed services as mandatory charges, prepaid services never charged again, the approved catalog and `Servicio personalizado`, named walk-in customers | Confirmed: D-25, D-26, RF-19–RF-23, RN-29–RN-39 | should fix | Add the confirmed workflow or reference it; "personas externas" become named walk-in customers (RN-36) |
| 13 | §2.4 bullet 1; §4.2 bullet 5 | The patient chooses an available consultation room | Source: S1 booking flow (no room selection; the room is printed on the confirmation); Open: P-11; Proposal: PRN-07 | should fix | Drop room selection by the patient; state that the room comes with the doctor's schedule as a proposal pending P-11 |
| 14 | §2.4 bullet 5 | "Pendientes" defined as statuses 1 and 2 | Proposal: PRN-08; Open: P-04 | should fix | Keep the reading but label it as the team's proposal pending P-04 |
| 15 | §2.7 bullet 2; §2.2 bullet 5 | Doctors read "historiales médicos autorizados" with no time limit | Confirmed: D-24 (clinical access window), D-09 | should fix | State the clinical window: from 24 hours before a paid appointment until the earliest of closure, cancellation or no-show, or 24 hours after the start, and only through the VPN |
| 16 | §2.9 | No explicit sellable unit per medication and no draft versus finalized sale | Confirmed: D-24 (money and sales), RF-13; Open: P-08 | should fix | Add one sellable unit per medication shared by stock and sales; draft sales are corrected before collection; finalized sales are never edited and errors become incidents |
| 17 | Whole document | Requirements have no identifiers, no source or decision references, and no acceptance criteria | `05-spec-driven-development.md`; request question 2 | should fix | Map each requirement to RF-*/RNF-*/RN-* or mark it new; add one verifiable criterion per requirement |
| 18 | §2.2 bullet 1 | Required personal fields fixed (CURP, sex, phone, e-mail for patients; employee number and profile for employees) | Open: P-09; model: `patient.curp` nullable, `patient.sex` value list pending P-09 | should fix | Present the fields as the team's proposal pending P-09; CURP is optional for patients in the current model |
| 19 | §3 "Rendimiento" | "tiempos razonables" is not verifiable | Open: RNF-10 (measurable targets deferred) | suggestion | Reference RNF-10 and leave the targets open rather than using a vague term |
| 20 | §3 "Diseño adaptable" | Every interface adapts to computers, tablets, and phones | Proposal: RNF-02 (patient on mobile, internal operations on computer) | suggestion | Align with RNF-02 or raise the broader target as a proposal |
| 21 | §2.8 bullet 2 | "Edad calculada a partir de su fecha de nacimiento" | Model: `prescription.patient_age_years` frozen at issue | suggestion | Calculated at issue and frozen; never recalculated |
| 22 | §2.8 bullet 4 | "una receta por cita cuando así lo establezca el modelo" | Model: filtered unique index on `prescription.consultation_id`; Proposal: PRN-14 | suggestion | One original prescription per consultation; a correction is a linked prescription that never modifies the original (proposal) |
| 23 | §2.7 bullet 1 | Weight and height stored in the medical record | Source: S1 p. 3; Open: IQ-04 (default: recorded per consultation) | suggestion | Note the project's default pending IQ-04 |
| 24 | §2.11 bullet 4 | "Los movimientos se generarán automáticamente" | Confirmed: RN-17; insertion through system operations is proposed | suggestion | Label automatic insertion as a proposal; mention the account event log for D-27/D-28 account changes |

## Consistency with project decisions

- **Follows:** D-02 (web), RNF-01 (SQL Server), RN-01–RN-19 from the source, RN-17 (insert-only audit logs), D-24 frozen prices and transactional sales.
- **Contradicts:** D-27 (login), D-01 (optional roles), D-04/RN-22 (reception sells), D-30 (prescription as an optional later step).
- **Omits:** D-03/D-09 (VPN), D-24 clinical window and sale states, D-25/D-26 (consultation services and payment orders), D-28 (cashier accounts), D-31 (prescription e-mail).
- **Proposals assumed without labels:** PRN-08 (pending statuses), PRN-07 (room with the schedule, implied), RNF-04 and RNF-06 (proposed security requirements), automatic audit insertion.
- **Open questions answered implicitly:** P-09 (personal fields), P-11 (room selection), P-04 (pending definition), P-06 (who records no-show), IQ-04 (weight and height location). These are points to resolve with the team, not defects.
- The hospital name is not mentioned, which preserves P-09.

## Questions and gaps found in the project documents

1. **Prescription instruction structure:** the document splits instructions into dose, frequency, and duration; the canonical model keeps one `instructions` text per line, and S1 lists only medications and treatments. Whether to structure instructions is a team question, not a defect.
2. **Consultation without medication:** under D-30 and RF-12 the closure always creates the final prescription. The documents do not say explicitly what the prescription contains when no medication is indicated (diagnosis and treatment only). Worth one sentence in RF-12.
3. **Presentation consistency and maintainability:** no RNF covers uniform formats of dates, amounts, folios, and statuses, or code organization; see the recommended contributions.
4. **Responsive scope:** RNF-02 limits mobile use to the patient interface; the submission assumes every interface on phones. The team may want to confirm the intended scope.

## Recommended contributions

For the separate incorporation phase authorized in `request.md`. Each is a proposal; none becomes a decision by being incorporated.

| # | Contribution | Target | Basis | Reason |
| --- | --- | --- | --- | --- |
| C1 | Uniform presentation of dates, times, amounts, folios, and statuses across modules | New RNF in `docs/02-requirements.md`, labeled proposed | Submission §3 "Consistencia"; complements RNF-07 | Verifiable and useful for the demonstration; no current RNF covers it |
| C2 | Failure behavior of booking: a failed validation creates no partial appointment and reserves no slot | RF-05 wording | Submission §2.4 bullet 8; RN-01–RN-04; RNF-05 | Makes the negative case explicit and testable |
| C3 | Refund table phrased as closed ranges in Spanish | Spanish mirror of RN-07 (wording only) | Submission §2.6; RN-07 | Same meaning, clearer for the Spanish report |
| C4 | Modular code organization for maintainability | `docs/02-requirements.md`, proposed RNF or a note for `docs/08-architecture.md` once the stack is decided | Submission §3 "Mantenibilidad"; stack open (P-10) | Belongs with architecture; must not delay M1 |
| C5 | System definition paragraph (modules, profiles, rule validation, SQL Server) | Introduction of `docs/01-problem-statement.md` and the Spanish report | Submission §1; D-02; RNF-01 | Concise Spanish wording for the report |

Not recommended for incorporation without a team decision: dose, frequency, and duration fields (question 1), responsive design for every interface (question 4), and patient room selection (P-11).

## Suggested next steps

- For the author:
  1. Correct the four blocking findings (1–4): login by e-mail or institutional identifier, five fixed roles, cashier-only sales, consultation in progress with explicit closure.
  2. Add the omitted confirmed decisions (findings 5–12, 15–16).
  3. Label proposals and open questions (findings 13–14, 18), and give each requirement an identifier or reference and a verifiable criterion (finding 17).
  4. Apply the suggestions (findings 19–24) where they fit.
- For the project:
  1. In the authorized incorporation phase, consider C1–C5 in `docs/02-requirements.md`, `docs/03-business-rules.md` (RN-07 Spanish wording), and `docs/01-problem-statement.md`, keeping them as proposals where they are new.
  2. Decide questions 1–4 above; record any decision in `docs/00-context.md` before changing RF-12, RNF-02, or the data model.
  3. Obtain the author's written agreement before the original enters Git.

## Adoption results

Adoption pass of 2026-10-18, authorized in `request.md`. A contribution was adopted only when the source or a confirmed decision supports it, it fits the five roles and current permissions, and it answers no open question and promotes no proposal. The original DOCX was not modified.

| Review item | Decision | Reason | Basis | Files/identifiers changed |
| --- | --- | --- | --- | --- |
| C1 uniform presentation (§3 "Consistencia") | Adopted, narrowed | Only the backed checks were added: source status names, two-decimal amounts, identical folios; no date-format or time-zone rule, since nothing supports one | Source: S1 p. 1 (statuses); Confirmed: RN-09, D-24 (two decimals), RF-06 (folios) | RNF-07 verification in `docs/02-requirements.md`; RNF-07 stays Proposed |
| C2 failed booking creates nothing (§2.4, §4.2) | Adopted | Makes the negative case of booking explicit and testable in the requirement | Source: S1 booking flow step 5; Confirmed: RN-01–RN-04; already tested by SPEC-001/CA-02, SPEC-001/CA-03, SPEC-001/CA-08 | RF-05 |
| C3 refund table as closed ranges (§2.6) | Already covered | The exact-boundaries table under RN-07 already states the same bands in both languages; they are a proposal pending P-06 and are not upgraded | Confirmed: RN-07; Open: P-06 | None |
| C4 modular code (§3 "Mantenibilidad") | Not adopted | No source or decision basis; depends on the stack, belongs in the future architecture document, and must not delay M1 | Open: P-10 | None |
| C5 system-definition paragraph (§1) | Adopted | The report's problem statement now names the modules, matching the minimum entities of the source | Source: S1 p. 2; Confirmed: D-01, D-02, RNF-01 | `docs/01-problem-statement.md`, proposal paragraph |
| Question 2: consultation with no medication | Adopted (clarification, approved by the project owner) | D-30 makes closure always create the final prescription; the documents did not say what it holds with no medication | Confirmed: D-30, RF-12; Source: S1 p. 3 (prescription fields) | RF-12; SPEC-002 behavior step 5; new SPEC-002/CA-20 |
| Question 1: dose, frequency, and duration fields (§2.8) | Requires a project decision | Not in the source, which lists medications and treatments; it would change `prescription_item` and the data model | Source: S1 p. 3 | None |
| Question 4: responsive design for every interface (§3) | Requires a project decision | RNF-02 scopes mobile use to the patient interface; widening it is a team choice | Confirmed: D-02; Proposal: RNF-02 | None |
| Finding 13: patient chooses the room (§2.4, §4.2) | Not adopted | The source booking flow has no room step; adopting it would answer an open question | Source: S1 p. 2; Proposal: PRN-07; Open: P-11 | None |
| Finding 14: pending = statuses 1 and 2 (§2.4) | Already covered | Same reading already recorded as a proposal | Proposal: PRN-08; Open: P-04 | None |
| Finding 18: required personal fields, patient CURP (§2.2) | Requires a project decision | Required fields are open; the model keeps `patient.curp` optional | Open: P-09 | None |
| Finding 23: weight and height in the record (§2.7) | Not adopted | The project's default records them per consultation, pending the instructor | Open: IQ-04 | None |
| Finding 11: the doctor records No-show (§2.7) | Not adopted | No outcome is inferred automatically, and the no-show actor is still a proposal | Confirmed: D-24, RF-16; Proposal: PRN-10; Open: P-06 | None |
| §2.3: consultation price kept in the appointment | Already covered | The appointment freezes its price at booking | Proposal: PRN-05; `appointment` in `docs/07-data-model.md` | None |
| Findings 1–10, 12, 15–17 | Already covered | Author-side corrections; the canonical documents already state the confirmed behavior | Confirmed: D-27/RF-01/RN-40, D-01/RN-20, D-04/RN-22/RF-14, D-30/RN-45, D-31/RN-46, D-03/D-09/RNF-03, RF-07, RF-09, RF-10, D-28/RN-15, D-25/D-26/RF-19, D-24, RF-13 | None |
| Findings 19–22, 24 | Already covered | RNF-10 keeps performance targets open; RNF-02 as in question 4; the age is frozen in `prescription.patient_age_years`; one original prescription per consultation through the filtered unique index; RN-17 and the account event log cover audit insertion | Open: RNF-10; Proposal: PRN-14; Confirmed: RN-17 | None |
| Strengths S1, S3–S7 | Already covered | Match existing requirements and rules | Confirmed: RN-01–RN-06, RN-09, RN-12, RN-13, RN-17, RN-18; Proposal: RNF-04–RNF-06 | None |

Adopted contributions in detail:

- **C1:** Miguel's "Consistencia" requirement. It makes presentation verifiable in the demonstration. Basis: S1 p. 1, RN-09, D-24, RF-06. Changed: RNF-07 (still Proposed). Dependent: Spanish mirror; roadmap evidence row.
- **C2:** Miguel's "Si una validación falla, el sistema informará el motivo sin crear una cita incompleta ni reservar el horario". It adds the negative case to the requirement itself. Basis: S1 booking step 5; RN-01–RN-04. Changed: RF-05. Dependent: Spanish mirror; roadmap evidence row; SPEC-001 already covers it.
- **C5:** Miguel's §1 module list. It gives the report introduction a scope sentence traced to the source. Basis: S1 p. 2; D-01; D-02; RNF-01. Changed: `docs/01-problem-statement.md`. Dependent: Spanish mirror; roadmap evidence row.
- **Question 2:** revealed by Miguel's optional prescription (§2.8, §4.4). It closes a gap in RF-12 without changing D-30. Basis: D-30; S1 p. 3. Changed: RF-12, SPEC-002 step 5, SPEC-002/CA-20. Dependent: Spanish mirrors; roadmap evidence row.

No change touched `docs/07-data-model.md`, the DFD definitions, the briefs, or the Design artifacts, so no generated deliverable needed regeneration.
