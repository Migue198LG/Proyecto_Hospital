# Context and decisions

Status: draft v0.1, 2026-10-12. Working name: Hospital management system.

## Sources and status

| Key | Source | Use |
| --- | --- | --- |
| S1 | `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, five pages | Academic functions, rules, data, and permissions |
| S2 | `contexto/Rúbrica_Eval_Proyecto_1P.pdf` | Deliverables for the first assessment |
| S3 | `contexto/Rúbrica_Eval_Proyecto_2P.pdf` | Deliverables for the second assessment |
| EQUIPO | Conversation with the team on 2026-10-12 | Explicit decisions on scope and working process |

**Confirmed:** comes from an explicit team instruction. **Source:** required by a PDF. **Proposed:** a recommendation still open to revision. **Open:** information not yet decided. The entire package is a draft; extracting a requirement does not mean its final wording has been approved.

## Confirmed decisions

| ID | Decision | Origin |
| --- | --- | --- |
| D-01 | Five roles: patient, doctor, receptionist, administrator, and cashier | EQUIPO |
| D-02 | All interfaces will be web-based; the desktop application is ruled out | EQUIPO |
| D-03 | Receptionist, administrator, and cashier functions are restricted to the hospital's private network through a VPN | EQUIPO; network scope clarified by the user, 2026-10-16 |
| D-04 | The cashier collects only medication and additional hospital-service payments. Consultations are prepaid online using a payment reference (línea de captura); appointment payments, cancellations, and associated refunds are managed online, outside the cashier workflow. Reception does not collect payments | EQUIPO; explicit user clarification, 2026-10-16 |
| D-05 | Specification-driven development using Codex and Claude | EQUIPO |
| D-06 | First Claude Design assignment: general map of the five roles | EQUIPO |
| D-07 | Claude Code and Codex share project skills; updates to Claude's project skills must also be available to Codex | Explicit user instruction, 2026-10-15 |
| D-08 | Use English Markdown document filenames in both language versions; primary documentation is in English with Spanish mirrors. Document 06 extracts project-relevant source content; original PDFs retain their names | Explicit user instruction, 2026-10-16; PDF preservation follows project instructions |
| D-09 | Doctors must use the same hospital-network VPN access for consultation functions: patient care, patient/clinical data, medical records, diagnoses, treatments, and prescriptions | Explicit user instruction, 2026-10-16 |
| D-24 | Adopt the review corrections below for M1 planning and subsequent specifications; unrelated project-plan proposals remain unapproved | User delegated the necessary review changes, 2026-10-16 |
| D-25 | Consultation workflow with service order and pending payment order: the assigned doctor verifies identity, records findings, diagnosis, treatment, and prescription, and may indicate additional services; the system issues a service order and a pending payment order that the cashier collects and receipts; the consultation fee stays prepaid online and the cashier sees no clinical content | Project owner instruction, 2026-10-17 |

Academic constraint: Microsoft SQL Server (S1, p. 1). The programming language is unrestricted. The specific VPN implementation remains open; the decision to require it is confirmed.

## Authorized review corrections (D-24)

These corrections are documented decisions, not implemented controls. They refine D-04 and the reviewed plan without approving the entire stack or all remaining proposals.

- **Payment:** the deadline is `created_at + 8 hours`. Accept verified payment through the exact deadline (`now <= deadline`); expire only when `now > deadline`. Store the provider's verified payment time separately from receipt/verification time. A notification verified after the deadline goes to online reconciliation even if the provider reports an on-time payment; resolve expiration first and never reactivate or reallocate an expired/canceled appointment. Return a verified payment that cannot be applied through the online refund workflow. If provider evidence/time is missing or untrusted, retain the event for reconciliation; never invent a payment time. Provider selection, authentication, exception ownership, and refund execution remain P-01/P-07.
- **Clinical access:** the assigned doctor's broad record access starts 24 hours before a paid appointment and ends at the earliest of closure, cancellation/no-show, or 24 hours after the scheduled start. Clinical entry starts no earlier than the scheduled start and shares that upper bound. Afterward, the doctor may read their own consultation/prescriptions and append a reasoned correction to their own clinical record; this grants no broader patient-record access. Unresolved appointments enter a reception follow-up queue at scheduled end. No automatic completion/no-show is inferred; reception coordinates documented resolution before another booking with that doctor under RN-03.
- **Doctor unable to attend:** reception may exceptionally cancel a still-paid appointment after its start as status 5 when no care was provided and no consultation began. Record reason, evidence, actor, and time; refund 100% online. Patient cancellations still require time before start. Do not rewrite terminal outcomes or mislabel the doctor's absence as patient no-show. Interrupted care or a wrongly recorded terminal outcome still requires a separate policy in P-06. Validate this source-gap interpretation with the instructor.
- **Minors:** if the adult-only self-registration proposal is adopted, reception records the responsible adult and verifies their contact; that person receives access limited to one appointment's payment reference and payment/refund status, with no clinical data. Access expires within 24 hours and can be reissued after contact verification; the payment reference itself is not an access credential. Booking/cancellation remains with reception in this model. The adult-only restriction and delivery/verification mechanism remain P-09; validate the restriction against S1 with the instructor.
- **Permissions and history:** doctors can read their own sensitive profile fields but cannot edit them (RN-12). Allergy/condition corrections append linked versions retaining original values, author, time, and reason; logical deactivation never erases prior clinical content. Reception cannot read these clinical revisions.
- **Money and sales:** round refunds to two decimal places with ties away from zero. Each medication has one explicit sellable unit; stock and sale quantities use that same unit. A cashier can correct a draft before collection; finalized sales are not silently edited. Errors after collection become recorded incidents for administrator review; a financial reversal workflow remains P-07 and must not be simulated with a stock-only adjustment.
- **M1 delivery:** preserve crow's-foot ER and use faithful Yourdon-DeMarco DFD symbols, including two parallel lines for a data store. Keep exporter smoke fixtures self-contained with all FK targets present. The final Spanish PDF is mandatory. These choices concern deliverable preparation, not selection of the application stack.

The tracked [M1 execution plan](../plans/2026-10-16-m1-execution.md) supersedes the local Claude “What's next” execution instructions. The first-submission work may continue without treating a commit/push as permission already granted.

## Consultation, service order, and pending payment order (D-25)

Project owner instruction of 2026-10-17. It is a documented decision, not an implemented behavior; it refines RF-11, RF-12, RF-14, and RF-19 without changing the cashier's scope under D-04.

- **Consultation interface:** during a scheduled, paid appointment the assigned doctor opens the consultation through the hospital-network VPN (D-09) within the clinical window (D-24). The interface loads the patient's name and the relevant appointment and medical-record data so the doctor verifies identity, then records findings, diagnosis, treatment, and the prescription (medications and medical instructions).
- **Additional services:** in the same workflow the doctor may select additional services from the general catalog, whose entries are the source examples (injection, vaccination, wound care, blood test), and from the catalog of their specialty. The candidate catalog of up to three services per specialty is a proposal (PRN-15) and must be labeled as such wherever it appears; none is an approved hospital offering.
- **Records:** the prescription records medications and instructions; a service order records the services indicated; the system prepares one pending payment order per consultation with the indicated services and the prescribed medications the patient will buy, carrying the order folio, patient name, items, quantities, prices, and total.
- **Cashier:** collects the pending payment order for medications and additional services and issues the final sales receipt. The consultation fee remains prepaid online through the payment reference and is never part of the cashier's collection (D-04; RN-22). The cashier sees only the data the sale needs and never the diagnosis, treatment, findings, prescription instructions, or medical record (RN-31). Sales to customers without a patient account keep working without an order (RN-16).
- **Open:** whether prescribed medications enter the payment order automatically or only when the patient chooses to buy them (P-18); order validity, cancellation, partial purchase, price changes, and service fulfillment (P-19); the specialty catalog and its maintenance (P-20). PRN-16 proposes defaults for the mockup.

## Hospital network and VPN access

D-03 and D-09 restrict reception, administration, cashier operations, and the doctor's consultation functions to the hospital's private network through an authorized VPN connection. These protected functions must not be directly accessible from the public Internet, even with valid application credentials.

For doctors, the restriction covers reading patient and clinical data during care, viewing medical records, recording the consultation, diagnoses and treatments, and issuing or viewing prescriptions (RF-11/RF-12; UI-D02/UI-D03/UI-D04). This decision does not automatically extend the same restriction to every doctor function: the network policy for the schedule, profile, and cancellation requests remains to be defined in P-10.

VPN access complements application authentication and role authorization; the server must enforce both. A VPN connection alone does not grant clinical permissions or remove reception's prohibition on viewing prescriptions and medical records. This is a documented requirement, not an implemented control.

P-10 must distinguish access to the hospital network from physical presence at the hospital: it is still undecided whether the VPN may accept connections originating outside the facilities. Provider, topology, and behavior on connection loss also remain open. D-03/D-09 are team decisions in addition to the academic source, which does not specify a VPN.

## Scope

Includes accounts and roles, patients, doctors and working schedules, employees, specialties, consultation rooms, appointments with prepayment, cancellations, consultations, medical records, prescriptions, pharmacy, additional services, payment collection, sales receipts, refunds, and audit logs.

Online consultation prepayment through a payment reference (línea de captura) and online cancellation/refund management are confirmed by D-04. The provider, verification/reconciliation mechanism, and whether the academic demonstration uses a real integration or an explicitly labeled simulation remain open in P-01/P-05/P-07. These flows do not involve the cashier. Doctor cancellation still requires reception’s approval through the web application (RN-08).

Not committed for this version: insurance providers, inpatient care, telemedicine, tax invoicing, a native mobile application, or a desktop application. These are proposed boundaries, not academic prohibitions.

## Allocation of responsibilities

| Role | Responsibility | Restriction / status |
| --- | --- | --- |
| Patient | Self-registration; personal data and appointments; scheduling and cancellation | S1. Access to their own prescriptions is still undecided |
| Doctor | Schedule, patient care, medical records, prescriptions, and cancellation requests | S1. No self-registration or editing of sensitive data; consultation functions require hospital-network VPN access (D-09) |
| Receptionist | Administrative registration, scheduling, and cancellations; approval of doctors' requests | S1 + D-04. No payment collection, prescriptions, or medical records |
| Cashier | Medication and additional-service sales, payment collection, and sales receipts | D-04; no consultation payments, consultation cancellations, or associated refunds |
| Administrator | Accounts, roles, catalogs, inventory, and viewing audit logs | Proposed allocation; S1 only explicitly states the ability to register receptionists |

S1 allows reception to register doctors and other receptionists. Adding an administrator does not automatically remove that permission. Sharing or reassigning those operations must be resolved in P-02. As an initial proposal, cashiers and administrators do not receive access to clinical content solely by holding those roles.

## Open decisions

| ID | Question | Affects |
| --- | --- | --- |
| P-01 | Online consultation prepayment through a línea de captura is confirmed (D-04). Which provider issues/verifies the reference, what evidence is retained, and is the academic integration real or simulated? | Online payment integration; mockups must not claim a live connection |
| P-02 | Which registration/editing operations are shared by administration and reception? Who manages working schedules, prices, and inventory? Can a user have multiple roles? | Final permissions matrix |
| P-03 | How long does a consultation last, and how is a working schedule with breaks represented? | Availability, overlaps, and scheduling |
| P-04 | Pending-status definition and patient prescription access remain open. Bounded clinical access and unresolved-outcome follow-up are adopted in D-24; see PRN-08 for the pending-status proposal | Scheduling and permissions |
| P-05 | D-24 fixes the eight-hour origin, inclusive acceptance deadline, strict expiration, and late-notification handling. Calendar-month interpretation and provider-specific timestamp verification still need specification | Remaining time boundaries and integration |
| P-06 | D-24 permits exceptional doctor cancellation after start only when no care began. Completion/no-show ownership, interrupted care, and correction of wrongly recorded terminal outcomes still need decisions | Outcome resolution; instructor validation of the exception |
| P-07 | Consultation refunds are managed online, outside the cashier workflow (D-04). What provider/process executes them, with what timing, evidence, calculation base, and exception owner? Separately, can medication/service sales be voided? | Online consultation refunds; separate sales policy |
| P-08 | Does a medication sale require a prescription? Are batches/expiration dates and units tracked? How is initial stock recorded? | Pharmacy; S1 does not establish these rules |
| P-09 | Name, visual identity, required personal fields, and adult-only self-registration remain open. D-24 requires limited financial access for a responsible adult if the reception-managed minors model is adopted; choose its verified delivery mechanism | Identity, minors, and payment access |
| P-10 | Stack, deployment, VPN provider/topology, whether VPN connections may originate outside hospital facilities, network policy for the doctor's non-clinical functions, logout, and behavior if the VPN connection is lost during an operation | Technical design and hospital-network access; D-03/D-09 define the protected functions |
| P-11 | How are consultation rooms reserved, and how are overlaps prevented between doctors sharing one? | Scheduling; proposed additional rule |
| P-12 | Which clinical actions require later corrections, and how is their history preserved? Who can view each audit log? | Medical records, prescriptions, and auditing |
| P-18 | Do prescribed medications enter the pending payment order automatically, or only when the patient chooses to buy them at the hospital? | RF-19; optional order items; UI-D02/UI-K03; PRN-16 proposes optional items |
| P-19 | Lifecycle of the service order and the payment order: validity and expiration, cancellation, partial purchase, price changes before collection, who performs the service and when, and whether a specialty service requires the doctor's indication or is also sold to walk-in customers | RF-14/RF-19; RN-16; PRN-16 proposes defaults |
| P-20 | Specialty service catalog: which services each specialty offers (the PRN-15 candidates are proposals), which are general, their prices, and who maintains the mapping | Catalogs; administrator permissions P-02 |

Mockups can represent open questions as explicit alternatives; a visual option does not resolve them by itself. Define P-01/P-02/P-03 before detailing the corresponding operational workflows.

Proposed answers to P-03/P-04/P-05/P-06/P-09/P-11/P-12 are recorded as PRN-07–PRN-14 in `03-business-rules.md` and as labeled proposals in the data model; questions for the instructor are listed as IQ-* in `09-roadmap.md`. Only the corrections explicitly adopted in D-24 are confirmed; the remaining proposals stay open. PRN-15 and PRN-16 propose the service catalog and the order lifecycle for D-25; their open questions are P-18, P-19, and P-20.

## Next cycle

1. Review the problem statement, RF/RNF, and rules with the team.
2. Create the general map and navigation for five roles in Claude Design.
3. Record findings from the mockup; resolve open questions that affect the next workflow.
4. Specify scheduling and its payment; then create the data model and technical design.
