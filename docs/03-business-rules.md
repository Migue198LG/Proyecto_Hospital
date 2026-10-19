# Business rules

Status: draft v0.3, 2026-10-16; RN-15 and the account rows updated under D-28, and RN-45/RN-46 added under D-30/D-31 on 2026-10-18 and reconciled the same day (revision-conflict state, pending saves, doctor retry, consultation and prescription matrix rows). References S1/EQUIPO and decisions D-* are in `00-context.md`; D-24 records the review corrections adopted on 2026-10-16. Open questions P-* must be retained until the team resolves them. Clauses marked "(D-24)" are decisions. Sections and clauses marked "(proposed)" carry proposals taken from `../plans/2026-10-16-project-plan.md`; they are not approved team rules and each one names the open question it depends on.

## Extracted rules and confirmed decisions

| ID | Rule | Origin / clarification pending |
| --- | --- | --- |
| RN-01 | Appointments are requested at least 48 hours and no more than three months in advance; past dates are not allowed | S1 p. 1; exact boundaries and months in P-05 |
| RN-02 | A doctor cannot have appointments occupying the same time slot | S1 p. 1; duration and overlaps in P-03 |
| RN-03 | A patient cannot request another pending appointment with the same doctor | S1 p. 1; definition of pending in P-04 |
| RN-04 | Every appointment must fit within the doctor's working schedule | S1 pp. 1/3; breaks and duration in P-03 |
| RN-05 | An appointment is not rescheduled: it is canceled and a new one is requested | S1 p. 1 |
| RN-06 | Scheduling grants an 8-hour deadline to confirm payment; missing it cancels the appointment for nonpayment and releases the slot | S1 p. 1; exact deadline and payment evidence in P-01/P-05 |
| RN-07 | Patient cancellation applies the refund policy according to how far in advance it occurs | S1 p. 2; interval interpretation below |
| RN-08 | Doctors request cancellation and need reception's prior approval; a cancellation requested by a doctor gives a 100% refund | S1 pp. 1/3/5; monetary operation in P-07 |
| RN-09 | Appointment statuses are the seven specified below | S1 p. 1; transitions and owners in P-06 |
| RN-10 | Patients can register, view their data and appointments, and cancel their appointments | S1 p. 2 |
| RN-11 | Doctors do not register themselves; reception registers them | S1 p. 3; any additional administrator permission is resolved in P-02 |
| RN-12 | Doctors cannot edit their employee number, professional license number, CURP, name, or specialty | S1 p. 3 |
| RN-13 | A doctor practices one specialty at a time and has a working schedule | S1 p. 3 |
| RN-14 | Reception cannot view prescriptions or medical records | S1 p. 5 |
| RN-15 | Reception can register and view receptionists, doctors, and patients; administrators can also register receptionists. Reception can also register, view, and deactivate cashier accounts, a capability the administrator keeps together with reactivation; a cashier referenced by sales, audit records, or other history is deactivated, never deleted; reception never creates, deactivates, or reactivates administrator accounts and never promotes any account to administrator; the cashier's institutional identifier follows RN-42/RN-43; creation and deactivation are audited (RN-44); none of this gives reception access to consultation payments or refunds (RN-22), cashier sales, or clinical information (RN-14) | S1 p. 5 (receptionists, doctors, patients); cashier accounts by user-authorized team decision D-28, not in S1; remaining allocation in P-02 |
| RN-16 | Medications and services can be sold to people without patient registration | S1 p. 5; prescription requirements in P-08 |
| RN-17 | Audit logs allow reading and insertion; updating and deleting are prohibited for all users | S1 p. 5; insertion through system operations is proposed |
| RN-18 | There must be at least ten specialties, four doctors per specialty, and three additional services other than consultations and medications | S1 pp. 2/4 |
| RN-19 | The consultation cost depends on the specialty | S1 p. 2 |
| RN-20 | There are five roles, and all their interfaces are web-based | D-01/D-02 |
| RN-21 | Reception, administrator, and cashier operations, and doctors' consultation functions (patient/clinical data, medical records, diagnoses, treatments, and prescriptions), require VPN access to the hospital's private network in addition to application authentication and role permissions | D-03/D-09; implementation, remote VPN policy, other doctor functions, and connection loss in P-10 |
| RN-22 | The cashier collects only medication and additional-service payments. Consultations are prepaid online by línea de captura; their payments, cancellations, and associated refunds are managed online without cashier intervention. Reception does not collect payments | D-04; provider and reconciliation P-01/P-05/P-07; doctor approval remains RN-08 |
| RN-29 | During a consultation, the assigned doctor verifies the patient's identity, records findings, measurements, diagnosis, treatment, observations, outcome, and prescription, and may request services to be performed later or record services already performed, from the general catalog and from their specialty's catalog; the service order is a clinical record separate from the prescription; the doctor may perform and record a service when authorized and never collects money | D-25; D-26; catalog in the section below |
| RN-30 | The system prepares one pending payment order per consultation, payable during the same hospital visit, with folio, patient name and identifier, services, optional prescribed medications, quantities, frozen unit prices, total, payment state, and issue timestamp; the cashier collects it and issues the sales receipt; the consultation fee and any service prepaid online are never part of it | D-25; D-26; RN-22; same-visit boundary P-19 |
| RN-31 | The cashier sees of a pending payment order only the data the sale needs: folio, patient name and identifier, items (medication name, presentation, sellable unit; service name), quantities, prices, total, and state; diagnosis, treatment, findings, dosage or treatment instructions, and the medical record are never shown or transmitted to the cashier | D-25; D-26; same principle as RN-14 and PRN-06 |
| RN-32 | A service that was performed is mandatory to pay: it is never silently removed, canceled, or lost through expiration; a performed service left unpaid when the patient leaves is kept as an unpaid balance and recorded as a service-payment incident for administrator review with service, patient, price, performer, timestamps, reason, and payment state | D-26 |
| RN-33 | Prices freeze when the online payment reference or the cashier order is generated; later catalog price changes affect only new orders; a service prepaid online is visibly marked prepaid and is never charged again by the cashier | D-26 |
| RN-34 | Every prescribed medication is copied automatically into the pending payment order as an optional line; the patient buys all, some, or none; removing a line from the sale never changes the prescription; an eligible prescribed medication may be bought later through a separate pharmacy sale | D-26; resolves P-18; prescription requirements for pharmacy sales P-08 |
| RN-35 | While booking a consultation the patient may add online-bookable services; the payment reference covers the consultation fee, the services, and the combined total under the eight-hour deadline (RN-06). Services may also be booked alone online through a payment reference; that journey is never represented as a medical consultation and its policy is not copied from the consultation (P-22). No service is performed through the website | D-26; RN-06 |
| RN-36 | Any additional service may be sold to a registered patient or a named walk-in customer without a consultation; when the service administers or supplies a medication that requires a prescription, a valid prescription is verified before fulfillment; permission to purchase a service is distinct from clinical permission to perform it, and the cashier records no clinical findings and views no medical information | D-26; RN-16; prescription scope P-08 |
| RN-37 | `Servicio personalizado` is a general catalog option for a simple service without its own entry: one centrally configured fixed price (amount open in P-23) that no doctor, cashier, or performer may change per use, frozen on the reference or order; a plain-language description and the reason the catalog lacked it are required; requesting actor, performer, and request, payment, and fulfillment timestamps are recorded; it appears in audit and fulfillment history; repeated descriptions are reviewed by the administrator for promotion. It is not used for medications, consultations, complex diagnostic studies, invasive procedures, or to circumvent a prescription, specialty, or authorization rule, and it is never offered online | D-26; P-23 |
| RN-38 | The administrator maintains the service catalog: names and descriptions, activation, prices, online availability, specialty mappings, whether scheduling is required, and whether payment precedes fulfillment; a general service offered to a specialty is one record through scope and mappings; doctors read and use the catalog but cannot modify it | D-26; resolves P-20; shared administrative permissions P-02 |
| RN-39 | Every service request keeps an immutable, insert-only history of its request, payment, and fulfillment states (requested, awaiting payment, paid, ready, in progress, performed, canceled, failed, unpaid after performance), kept apart so one status never represents all three; the doctor may correct a request while the consultation is open; after fulfillment, corrections preserve the original and append actor, reason, and timestamp; no application role updates or deletes history entries; traceability fields do not by themselves establish legal compliance | D-26; RN-17 |
| RN-40 | Patients sign in with their registered e-mail; doctors, administrators, receptionists, and cashiers sign in with a system-generated institutional identifier; staff e-mail is contact information, never a login identifier; the identifier is a username, not a password, token, secret, key, or authorization: access still requires the correct credential, an active account, the applicable VPN (RN-21), and server-side role authorization, and a valid identifier alone grants nothing | D-27 |
| RN-41 | Institutional identifiers follow the role formats of the section below (DOC with a three-letter specialty code, ADM, REC, and CAJ, each with a five-digit zero-padded sequence) in uppercase ASCII with hyphen separators; the specialty segment is the code of the doctor's primary specialty at issuance, taken from the specialty catalog; login input may be normalized to uppercase before comparison and the identifier is always displayed in canonical form | D-27 |
| RN-42 | Identifiers are generated by the system when the staff account is created: one numeric sequence per role, one shared sequence for all doctors regardless of specialty, never restarted; the complete identifier is unique across all staff accounts; allocation prevents duplicate numbers under concurrent creation; deactivated or deleted accounts never release their numbers; users cannot choose or edit their identifier | D-27 |
| RN-43 | An issued identifier is immutable and is never reassigned to another person; deactivation keeps it reserved and reactivation restores the same account with the same identifier; a doctor's specialty change keeps the identifier and updates only the current specialty (RN-13), rewriting no history; the specialty code inside the identifier is issuance information, never the authoritative current specialty | D-27 |
| RN-44 | The formatted identifier is a login name only: primary and foreign keys, audit records, authentication events, account status changes, and clinical and administrative operations use the immutable internal account key; staff account creation, identifier issuance, deactivation, reactivation, role changes, doctor specialty changes, failed logins, and rejected attempts to modify an identifier are recorded in an insert-only account event log that no role may update or delete | D-27; RN-17 |
| RN-45 | After identity verification, the assigned doctor's consultation in progress autosaves its clinical fields, prescription entries, and service selections on the server. It saves after 3 seconds without changes, at least every 30 seconds while changes remain unsaved, on section changes, or manually. Every save requires the current consultation revision, VPN, the clinical write window, and the assigned doctor; a stale revision is rejected rather than overwriting newer content. Autosave does not create a prescription, complete the appointment, create final orders, write a final clinical-history event, or expose clinical content to another role. Closing is explicit and atomic: it requires the latest edits to be saved, validates mandatory data, creates and freezes the prescription and related orders, changes the appointment to Completed, and writes the history. The interface shows saving, saved, failed, and revision-conflict states; a failed or pending save blocks closure and remains visibly unsaved | D-30; D-09/D-24/D-25/D-26 |
| RN-46 | When a patient has a registered e-mail, closing the consultation queues at most one PDF copy of the final prescription using the recipient address frozen at closure. The e-mail body contains no diagnosis, treatment, medication instructions, or other clinical text. Sending occurs after the closure transaction commits and records pending, sent, or failed; failure never rolls back or reopens the consultation, never creates a duplicate prescription, and remains visible to the doctor, who can retry it, while the printable prescription remains available. If no address exists, closure succeeds, no delivery row is created, and the screen reports that only the printable copy is available | D-31; provider, retries, credentials, and retention P-25 |

The six identifiers between RN-22 and RN-29 are not defined here: the 2026-10-16 project plan reserved them for a promotion of PRN-01–PRN-06 that has not happened, and they are not reused.

## Patient cancellation policy

Proposed interpretation of the text in S1, p. 2, to turn it into intervals without gaps:

| Time before the appointment starts | Refund percentage |
| --- | --- |
| At least 48 hours | 100% |
| At least 24 and less than 48 hours | 50% |
| Less than 24 hours, before the appointment | 0% |

Confirm this interpretation and what happens after the appointment starts (P-06). Consultation refunds are managed online without cashier intervention (D-04); the calculation base, execution mechanism, and timing remain in P-07. Canceling and verifying an actually issued refund are separate operations.

### Exact boundaries

Let `t` be the time elapsed between the instant the cancellation is committed (database clock) and the appointment's frozen start. The bands below close the gaps in the source text and remain a proposal pending P-06; the teammate review of 2026-10-17 reached the same bands independently; the rounding rule and the doctor exception are decisions (D-24).

| Condition | Refund entitlement | Notes |
| --- | --- | --- |
| `t ≥ 48 h` | 100% of the verified payment | |
| `24 h ≤ t < 48 h` | 50% of the verified payment | |
| `0 < t < 24 h` | 0% | Cancellation is allowed; no refund is due |
| `t ≤ 0` (at or after the start) | Not allowed for the patient | Patient cancellation requires time before the start; the appointment is resolved as completed or no-show, or through the exceptional doctor cancellation below (D-24); interrupted care and wrongly recorded outcomes remain P-06 |

- A cancellation requested by the doctor entitles 100% of the verified payment, provided reception's approval is committed before the start (RN-08). Reception canceling directly on behalf of the patient follows the patient bands.
- Exceptional doctor cancellation (D-24): when no care was provided and no consultation began, reception may cancel a still-paid appointment after its start as status 5, recording reason, evidence, actor, and time; the refund is 100% online. This never relabels the doctor's absence as a patient no-show and never rewrites a terminal outcome. Validate this interpretation of a source gap with the instructor (IQ-08).
- Canceling an appointment that is still awaiting payment (status 1) produces zero entitlement; the zero is recorded in the audit log rather than omitted.
- Entitlement is calculated from the payment actually verified, rounded to two decimals with ties away from zero (D-24); it is a financial record separate from the refund execution, whose mechanism, timing, evidence, and exception owner remain in P-07. No-show produces no refund.

### Payment expiration

- The payment deadline is the booking's database `created_at` plus eight hours (RN-06; D-24).
- A verified payment is accepted through the exact deadline (`now <= deadline`); the appointment expires only when `now > deadline` with no verified payment: status 1 becomes 3 (canceled for nonpayment) and the slot is released (D-24). A periodic system job performs the transition, and the same rule is applied when booking or reading availability, so a stopped job never blocks a slot indefinitely (proposed).
- The provider's verified payment time is stored separately from the system's receipt and verification time. A notification verified after the deadline goes to online reconciliation even if the provider reports an on-time payment; expiration is resolved first, and an expired or canceled appointment is never reactivated or reallocated. A verified payment that cannot be applied is returned through the online refund workflow (D-24; execution P-07).
- If provider evidence or its time is missing or untrusted, the event is retained for reconciliation and no payment time is invented (D-24). Provider selection, authentication, and provider-specific timestamp verification remain P-01/P-05; the calendar-month interpretation of RN-01 remains P-05. No document may describe these checks as implemented.

## Appointment statuses from the source

1. Scheduled, awaiting payment.
2. Paid, awaiting consultation.
3. Canceled for nonpayment.
4. Canceled by patient.
5. Canceled by doctor.
6. Completed.
7. No-show.

Do not add clinical or financial statuses to this list without an explicit decision. A doctor's cancellation request can be modeled as an associated process with pending/approved/rejected statuses; this is a proposal, not an approved eighth appointment status.

## Status transitions and guards (proposed)

Every transition rechecks the current status inside the same transaction, captures one authoritative database instant after acquiring the appointment's lock, and inserts the audit entry in that transaction (RN-17). Numbers refer to the statuses above. Guards marked (D-24) are decisions; the remaining actors and guards are proposals pending P-05/P-06; the allowed set itself follows the source statuses (RN-09).

| Transition | Actor | Guards | Audit record |
| --- | --- | --- | --- |
| 1 → 2 Paid | System, from a verified online payment notification | Status is still 1; evidence verified server-side (reference, amount, currency, unique transaction id); verification instant ≤ payment deadline (D-24); provider payment time recorded separately (D-24); the appointment is not expired | Old/new status, instant, amount, transaction reference, actor `system` |
| 1 → 3 Canceled for nonpayment | System job, or the same rule applied at booking/availability time | Status 1; instant > payment deadline (D-24); no verified payment | Old/new status, instant, actor `system`; slot released |
| 1 → 4 or 2 → 4 Canceled by patient | Patient on their own appointment, or receptionist on the patient's behalf | Status 1 or 2; instant < frozen start; entitlement computed from the bands above (zero when status 1) | Old/new status, instant, actor, reason, policy applied, refunded amount (entitlement) |
| 1 → 5 or 2 → 5 Canceled by doctor | Receptionist, approving the doctor's pending request or canceling directly on the doctor's behalf (S1 p. 5) | Request pending (when one exists); status 1 or 2 rechecked at approval; instant < frozen start; entitlement 100% when paid | Old/new status, instant, approving receptionist, doctor request reference, reason, refunded amount |
| 2 → 5 Canceled by doctor, after the start (exceptional) | Receptionist | Status 2; instant ≥ frozen start; no care provided and no consultation began; reason and evidence recorded (D-24); interpretation of a source gap, IQ-08 | Old/new status, instant, receptionist, reason, evidence reference, refunded amount (100%) |
| 2 → 6 Completed | Assigned doctor, by closing the consultation | Status 2; instant ≥ frozen start; a consultation record exists and is closed; no concurrent no-show | Status log entry plus consultation history entry with outcome completed |
| 2 → 7 No-show | Receptionist | Status 2; instant ≥ frozen end; no consultation started; resolution documented from the follow-up queue (D-24); no refund; interrupted care remains P-06 | Status log entry plus consultation history entry with outcome no-show |
| Request rejected | Receptionist | Request pending | Appointment unchanged; request marked rejected with reason; history entry (request process, not an appointment status) |
| Unresolved at scheduled end (no transition) | System lists; reception resolves | Status 2, instant ≥ frozen end, no closed consultation and no recorded outcome: the appointment enters reception's follow-up queue; nothing is inferred automatically (D-24) | No status entry until reception records the resolution; the queue is derived, not stored as a status |

Not allowed: any transition out of statuses 3, 4, 5, 6, or 7; 2 → 1; and 3 → 2 (a late payment is a reconciliation case, not a reactivation, D-24). Completion and no-show must not race: the consultation start or closure and the no-show record lock the same appointment. An unresolved appointment still counts as pending under RN-03 until reception records its resolution (D-24; PRN-08).

## Service lifecycle (D-26)

A service request carries three states that are recorded separately (RN-39): the request itself, its payment, and its fulfillment. The combined labels below are the ones the interface shows; none of them is an appointment status (RN-09), and no role updates or deletes the history that records each change (RN-17).

| Label | Request | Payment | Fulfillment | Typical origin and next step |
| --- | --- | --- | --- | --- |
| Requested | active | awaiting payment | not started | Doctor request with payment before the service; patient adds it to a booking; service-only booking created |
| Awaiting payment | active | awaiting payment | not started or performed | Online reference issued, or in-hospital order pending; a performed service here is already mandatory (RN-32) |
| Paid | active | paid | not started | Reference verified or cashier sale finalized; prepaid services are marked and never charged again (RN-33) |
| Ready | active | paid | ready | Scheduled date, time, and resource confirmed when the service requires them (P-24) |
| In progress | active | paid or awaiting payment | in progress | Performer started; services performed inside the consultation may start before payment |
| Performed | active | paid or awaiting payment | performed | Performer recorded completion; payment after the service is collected at the cashier during the visit |
| Canceled | canceled | n/a | canceled | Only before performance; reason recorded; refund rules for prepaid services remain P-07/P-22 |
| Failed | active | paid or awaiting payment | failed | Attempted and not completed; reason recorded; financial handling P-07 |
| Unpaid after performance | active | unpaid after performance | performed | Patient left without paying; service-payment incident for administrator review (RN-32) |

Corrections: while the consultation is open the doctor may cancel a request entered by mistake or not performed; after fulfillment, a correction appends actor, reason, and timestamp and preserves the original. Who may mark a service as performed, beyond the doctor who performed it, is open in P-21.

## Staff login identifiers (D-27)

Patients sign in with their registered e-mail; staff sign in with the institutional identifier below (RN-40). These formats, validation patterns, and specialty codes are the canonical reference for the data dictionary (`user_account.institutional_login_id`, `specialty.institutional_code`) and for the login screen (UI-C01).

| Role | Format | Validation pattern | Example |
| --- | --- | --- | --- |
| Doctor | `DOC-[SPECIALTY]-[00000]` | `^DOC-[A-Z]{3}-[0-9]{5}$` | `DOC-CAR-00001` |
| Administrator | `ADM-[00000]` | `^ADM-[0-9]{5}$` | `ADM-00001` |
| Receptionist | `REC-[00000]` | `^REC-[0-9]{5}$` | `REC-00001` |
| Cashier | `CAJ-[00000]` | `^CAJ-[0-9]{5}$` | `CAJ-00001` |

Specialty codes of the existing catalog (no second catalog is created); the segment records the primary specialty at issuance and the current specialty stays in the doctor record (RN-43):

| Specialty | Code | Example |
| --- | --- | --- |
| General medicine | `MGE` | `DOC-MGE-00001` |
| Cardiology | `CAR` | `DOC-CAR-00002` |
| Dermatology | `DER` | `DOC-DER-00003` |
| Gynecology | `GIN` | `DOC-GIN-00004` |
| Nephrology | `NEF` | `DOC-NEF-00005` |
| Nutrition | `NUT` | `DOC-NUT-00006` |
| Ophthalmology | `OFT` | `DOC-OFT-00007` |
| Oncology | `ONC` | `DOC-ONC-00008` |
| Orthopedics | `ORT` | `DOC-ORT-00009` |
| Pediatrics | `PED` | `DOC-PED-00010` |

Sequence examples after some issuances: `DOC-CAR-00027`, `DOC-PED-00142`, `ADM-00003`, `REC-00018`, `CAJ-00007`. All doctors draw from one sequence, so a cardiologist and a pediatrician never share a number. RN-41 to RN-44 state the generation, immutability, and audit requirements; the physical mechanism (one SQL Server sequence per role, construction inside the account-creation transaction) is described in `07-data-model.md`.

## Permissions matrix (proposed)

Vocabulary: C create, R read, U update, D deactivate, A approve, I issue, P print; "own" limits the action to the user's own records; "—" means no permission. Network scope: Public (reachable from the Internet with authentication), Private (hospital network through VPN, RN-21), System (job or server operation without an interactive user), Provider (dedicated online-payment integration endpoint). Everything in this matrix is enforced on the server after authentication, regardless of the network (RNF-04). Each row inherits the status of its basis: S1 and D-* entries are source or decisions, PRN-* and P-* entries are proposals or open questions.

| Domain | Operation | Patient | Doctor | Receptionist | Cashier | Administrator | Network | Data scope | Basis |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Accounts | Self-register as patient | C own | — | — | — | — | Public | Own personal data; adults only, minors via reception | S1 p. 2; RN-10; PRN-12 (P-09) |
| Accounts | Sign in | e-mail | institutional identifier | institutional identifier | institutional identifier | institutional identifier | Patient: Public; staff: Private (doctor non-clinical functions pending P-10) | E-mail or identifier plus password, active account, VPN where required, and server-side authorization; generic failure messages (RNF-11) | D-27; RN-40/RN-41; RNF-03/RNF-04 |
| Accounts | Register receptionist | — | — | C | — | C | Private | Employee data; the institutional identifier is issued automatically and shown read-only (RN-42) | S1 p. 5; RN-15; D-27 |
| Accounts | Register doctor (employee and doctor data) | — | — | C | — | C | Private | Employee and license data; the identifier takes the primary specialty code at issuance (RN-41/RN-42) | RN-11/RN-15; D-27; administrator share P-02 |
| Accounts | Register cashier | — | — | C | — | C | Private | Employee data; the `CAJ-` identifier is issued automatically and shown read-only (RN-42); creation and issuance audited (RN-44) | D-28; RN-15; D-27 |
| Accounts | View cashier accounts | — | — | R | — | R | Private | Employee data, institutional identifier, and active or inactive state; no sales, receipts, or collected amounts (D-28 grants no sales access) | D-28; RN-15 |
| Accounts | Deactivate a cashier account | — | — | D | — | D | Private | Cashier accounts only; reason required; sign-in blocked and sessions revoked; never deleted when referenced by sales, audit records, or other history; identifier kept (RN-43); audited (RN-44) | D-28; RN-15 |
| Accounts | Register administrator | — | — | — | — | C | Private | Employee data; identifier issued automatically (RN-42); reception never creates administrators (D-28) | Proposed; D-27; D-28; P-02 |
| Accounts | Assign or change a role | — | — | — | — | U | Private | One role per account; the change is audited and the issued identifier is not reissued (RN-43/RN-44); reception never changes a role and never promotes a cashier, receptionist, doctor, or patient to administrator (D-28) | Proposed; reception's registration is not role escalation; D-28; P-02 |
| Accounts | Deactivate or reactivate any account and revoke sessions | — | — | — | — | D/U | Private | Any account, including cashier reactivation, which reception does not perform (D-28); no physical deletion; the institutional identifier stays reserved and is restored on reactivation; both events audited (RN-43/RN-44) | Proposed; D-27; D-28 for cashiers; P-02 |
| Accounts | Edit an institutional identifier | — | — | — | — | — | — | Prohibited for every role, including administrators; attempts are rejected and logged (RN-43/RN-44) | D-27 |
| Patients | Register patient, including a minor with a responsible adult | — | — | C | — | — | Private | Personal data; responsible-adult fields for minors | RN-15; PRN-12 (P-09) |
| Patients | View patient personal data | R own | R linked | R | R name and identifier for a sale | — | Patient: Public; others: Private | Doctor limited to patients of their appointments within the clinical window | RN-10/RN-15; PRN-06/PRN-11 (P-02/P-04) |
| Patients | Update patient personal data | U own | — | U | — | — | Patient: Public; reception: Private | Fields to be agreed; identity fields proposed read-only after registration | P-09 |
| Staff | View employee and doctor data | — | R own | R | — | R | Private | Doctors read their own sensitive fields without editing them (D-24); other employees' sensitive fields visible only to reception and administration | RN-15; D-24 |
| Staff | Update doctor sensitive data (employee number, license, CURP, name, specialty) | — | — | U | — | U | Private | One active specialty per doctor; a specialty change keeps the institutional identifier and is audited (RN-43/RN-44) | RN-12/RN-13; D-27; owner P-02 |
| Staff | Update own contact data | — | U own | U own | U own | U own | Private; doctor non-clinical scope pending P-10 | Non-sensitive fields only | RN-12 (only sensitive fields are restricted); P-02 |
| Catalogs | View specialties, costs, rooms, services, and medications | R booking data | R | R | R services, medications, prices | R | Patient: Public; others: Private | Patient sees what booking needs | S1 pp. 2/4; RF-04/RF-13 |
| Catalogs | Edit specialties, costs, rooms, services, and medications | — | — | — | — | C/U/D | Private | Catalog rows; changes must not invalidate future appointments (PRN-05) | Proposed; P-02. The source's example reception interface holds specialties, rooms, services, and the pharmacy (S1 pp. 3–4); assigning their editing to the administrator departs from that example and is the team's to decide |
| Catalogs | Maintain the service catalog: names, descriptions, activation, prices, online availability, specialty mappings, scheduling and payment-before flags, and the `Servicio personalizado` fixed price | — | R own specialty and general | — | R | C/U/D | Private | One record per service; general and specialty scope; doctors never modify it | D-26; RN-37/RN-38; P-02/P-23 |
| Catalogs | Manage doctor working schedules and unavailability | — | R own | C/U | — | C/U | Private | Weekly blocks, room, effective dates | RN-13; PRN-07 (P-02/P-03) |
| Catalogs | Record stock entries and adjustments | — | — | — | — | C | Private | Movements with reason in the medication's explicit sellable unit (D-24); sales decrement stock only through a sale | Proposed; D-24; PRN-03 (P-08). The source places the pharmacy inventory in the reception interface (S1 p. 4); the administrator as owner is pending P-02 |
| Appointments | Book an appointment | C own | — | C on behalf | — | — | Patient: Public; reception: Private | Any patient for reception, including minors | S1 pp. 1–2; RN-01/RN-02/RN-03/RN-04; PRN-02/PRN-07/PRN-13 |
| Appointments | View appointments | R own | R own schedule | R all | — | — | Patient: Public; doctor schedule pending P-10; reception: Private | Administrator access to the schedule is open in P-02 | S1 pp. 2–4; RF-08 |
| Appointments | Cancel an appointment under the patient policy | U own | — | U on behalf | — | — | Patient: Public; reception: Private | Before the frozen start | RN-07; PRN-10 (P-06) |
| Appointments | Request cancellation as doctor | — | C own | — | — | — | Private; pending P-10 for non-clinical functions | Own appointments | RN-08 |
| Appointments | Approve or reject a doctor's cancellation request | — | — | A | — | — | Private | Any pending request | RN-08 |
| Appointments | Record no-show | — | — | U | — | — | Private | Paid appointments after their scheduled end | S1 status 7; PRN-10 (P-06) |
| Appointments | Complete an appointment by closing the consultation | — | U assigned | — | — | — | Private | Own consultations | S1 status 6; PRN-10 |
| Online payments | Issue the payment reference with the confirmation document | R own | — | R | — | — | System on booking; patient view Public | Reference, amount, deadline | D-04; RN-06; RF-06 (P-01) |
| Online payments | Verify a consultation payment | — | — | — | — | — | Provider | Verified evidence only; no manual confirmation by any role | D-04; RN-22; PRN-04/PRN-09 (P-01/P-05) |
| Online payments | View payment and refund status | R own | — | R | — | — | Patient: Public; reception: Private | Status and evidence references, no card data | RN-22; RF-10 |
| Online payments | View a minor's appointment payment reference and payment/refund status as the verified responsible adult | Responsible adult: R, limited and expiring | — | R | — | — | Public, time-limited access | One appointment only; no clinical data; access expires within 24 hours and is reissued after contact verification; the payment reference itself is not a credential | D-24, applies only if PRN-12 is adopted (P-09) |
| Online payments | Execute a consultation refund | — | — | — | — | — | System through the online mechanism | Entitlement computed by the cancellation; execution outside all roles | D-04; RN-22 (P-07) |
| Online payments | Expire unpaid appointments | — | — | — | — | — | System | Status 1 past its deadline | RN-06; PRN-09 (P-05) |
| Clinical | View the medical record | — | R linked | — | — | — | Private | From 24 hours before a paid appointment until the earliest of closure, cancellation/no-show, or 24 hours after the scheduled start (D-24); patient access open | RN-14; D-24; PRN-06/PRN-11 (P-04/P-12) |
| Clinical | Record the consultation in progress (diagnosis, treatment, observations, weight, height, prescription entries), autosaved | — | C/U own | — | — | — | Private | Own open consultation after identity verification, from the scheduled start until the same upper bound (D-24); revision-checked saves (D-30) | S1 p. 3; RF-11; D-24; D-30; RN-45; PRN-11 |
| Clinical | Request or record additional services during the consultation (service order) | — | C/U own | — | — | — | Private | Own open consultation; general catalog and the doctor's specialty catalog; payment before or after the service; `Servicio personalizado` with description and reason; corrections only while open | D-25; D-26; RN-29/RN-32/RN-37; PRN-16 |
| Clinical | Perform a service and mark it performed, with start, completion, location, and outcome | — | U own | — | — | — | Private | Services the doctor personally performs; other performers are open in P-21 (generic employee reference proposed, PRN-17); corrections after fulfillment are appended with actor, reason, and time | D-26; RN-39; P-21 |
| Clinical | View a patient's service requests and fulfillment history | R own | R linked | R folio, state, schedule | — | R | Patient: Public; others: Private | Reception and administration see no clinical indication; the patient sees their own services and payment status | D-26; RN-14/RN-39 |
| Clinical | Add a clinical correction after closure | — | C own | — | — | — | Private | Reasoned, linked addendum to the doctor's own record; original text preserved; grants no broader patient-record access (D-24) | D-24; PRN-14 (P-12) |
| Clinical | Correct allergies and previous conditions | — | C/U linked | — | — | — | Private | Linked versions keep original values, author, time, and reason; logical deactivation only; reception cannot read these revisions (D-24) | D-24; PRN-14 (P-12) |
| Clinical | Issue the final prescription by explicitly closing the consultation | — | I own | — | — | — | Private | Own consultations; only through the atomic closure, never by autosave; immutable once issued | S1 p. 3; RF-12; RN-14; D-30; RN-45 |
| Clinical | Retry the e-mail delivery of a final prescription | — | U own | — | — | — | Private | Own failed delivery; the frozen recipient is reused and no new prescription or delivery record is created | D-31; RN-46 (P-25) |
| Clinical | View or print a prescription | — | R/P own | — | — | — | Private | Reception sees only the opaque reference in the history log; printing stays available whatever the e-mail delivery state (D-31); patient portal access open | RN-14; RN-46 (P-04) |
| Sales | Register a sale of medications or services, collect payment, and issue the receipt | — | — | — | C/I | — | Private | Registered patient or named walk-in customer; quantities in the sellable unit (D-24) | RN-16/RN-22; D-24; PRN-03 |
| Sales | View pending in-hospital payment orders | R own | — | R folio and state | R sale data only | R | Patient: Public; others: Private | Folio, patient name and identifier, items (medication name, presentation, unit; service name), quantities, prices, total, state; mandatory and optional lines distinguished; no diagnosis, findings, dosage instructions, or medical record (RN-31) | D-25; D-26; RN-30/RN-31; administrator access proposed P-02 |
| Sales | Collect a pending payment order and issue the receipt | — | — | — | C/I | — | Private | Every mandatory (performed) service line is collected; optional medication lines may be removed at the patient's request without touching the prescription (RN-34); prepaid services and the consultation fee are never collected (RN-22/RN-33) | D-26; RN-30/RN-32/RN-34 |
| Sales | Cancel or expire a pending payment order | — | — | U with reason | — | — | Private; expiry by System | Only orders without performed-service lines; an order with a performed service becomes an unpaid-after-performance incident instead (RN-32); the rest remains P-19 | PRN-16 (P-19); RN-32 |
| Sales | Sell an additional service to a registered patient or a named walk-in customer, without a consultation | — | — | — | C/I | — | Private | Any catalog service; the sale creates the service request for fulfillment; a valid prescription is verified before fulfillment when the service administers or supplies a prescription medication; the cashier records no clinical data | D-26; RN-16/RN-36; P-08 |
| Sales | Record and review a service-payment incident (performed service left unpaid) | — | — | — | C | R/A | Private; recorded by System at end of visit | Service, patient, price, performer, timestamps, reason, payment state; settlement through a later sale; no silent write-off | D-26; RN-32 |
| Online payments | Add services to a consultation booking and pay them in the same payment reference | C own | — | C on behalf | — | — | Patient: Public; reception: Private | Online-bookable services only; fee plus services under the eight-hour deadline; prepaid mark on verification | D-26; RN-06/RN-33/RN-35 |
| Online payments | Book services only and pay by payment reference | C own | — | C on behalf | — | — | Patient: Public; reception: Private | Separate journey, never a consultation; deadline, cancellation, refund, and scheduling rules open in P-22/P-24 | D-26; RN-35; [SPEC-003](../specs/003-service-only-booking.md) |
| Sales | View sales and receipts | — | — | — | R | R | Private | Administrator access proposed | S1 p. 4; P-02 |
| Sales | Correct a draft sale before collection | — | — | — | U own draft | — | Private | Drafts only; a finalized sale is never silently edited (D-24) | D-24 |
| Sales | Record an incident on a finalized sale and review it | — | — | — | C | R/A | Private | Incident with reason for administrator review; no money or stock change; a financial reversal workflow remains P-07 and is not simulated with a stock adjustment (D-24) | D-24; P-07 |
| Audit | Insert audit entries | — | — | — | — | — | System | Entries are written by the operations themselves | RN-17 |
| Audit | Read the appointment status log | — | — | R | — | R | Private | Full log | S1 p. 4; viewer allocation P-12 |
| Audit | Read the doctor–patient consultation history log | — | — | R | — | R | Private | Reception sees metadata only; prescription reference is opaque | S1 pp. 4–5; RN-14 (P-12) |
| Audit | Update or delete audit entries | — | — | — | — | — | — | Prohibited for every role, including administrators | RN-17 |

Cashiers and administrators receive no clinical content solely by holding those roles (PRN-06). Reception never collects or refunds consultation payments (RN-22); managing cashier accounts (D-28) changes no sales, payment, or clinical row of this matrix. A VPN connection grants no permission by itself (RN-21).

## Additional proposals to validate

| ID | Proposal | Reason / open question |
| --- | --- | --- |
| PRN-01 | Prevent consultation room overlaps even when doctors differ | Scheduling consistency; P-11 |
| PRN-02 | Revalidate availability at confirmation and ensure an atomic reservation | Prevent two simultaneous requests from occupying the same slot |
| PRN-03 | Prevent sales with insufficient stock and update inventory with the sale | Pharmacy consistency; P-08 |
| PRN-04 | Prevent confirming the same payment twice or issuing the same refund twice | Online consultation payment/refund consistency and separate medication/service sales; P-01/P-07 |
| PRN-05 | Preserve the cost and policy applied to an appointment even if catalogs change | Consistent history; to be validated |
| PRN-06 | Administrators and cashiers have no clinical content access by default; doctors have access to patients related to their care | Permissions matrix pending P-02/P-04/P-12 |
| PRN-07 | Appointments occupy 30-minute slots on a hospital-wide `:00`/`:30` grid; intervals are start-inclusive and end-exclusive and do not cross midnight. Working schedules are weekly blocks with weekday, start/end, room, and effective dates; breaks are separate blocks; unavailability is a dated interval | Gives RN-02/RN-04 a verifiable duration and room assignment; P-03/P-11 |
| PRN-08 | "Pending" in RN-03 means statuses 1 and 2, evaluated after resolving expiration | Definition of pending; P-04; same reading reached independently in the teammate review of 2026-10-17 |
| PRN-09 | The payment deadline is the booking `created_at` plus eight hours; only server-verified evidence marks an appointment paid; a payment after expiration never reactivates it and is recorded for online reconciliation | RN-06 boundary. Adopted in part by D-24: inclusive deadline, strict expiration afterwards, provider payment time stored separately, late-verified notifications to reconciliation. Provider-specific timestamp verification remains P-05; reconciliation execution P-07 |
| PRN-10 | Status transitions follow the guards table above: cancellations are committed before the frozen start, completion requires a closed consultation after the start, no-show is recorded by reception at or after the scheduled end, and a rejected request leaves the appointment unchanged | Actors and guards for RN-09; P-06. D-24 adds the decided parts: no automatic completion or no-show, reception's follow-up queue at the scheduled end, and the exceptional doctor cancellation after the start |
| PRN-11 | The assigned doctor reads the medical record from 24 hours before a paid appointment until the consultation is closed, writes only after the appointment start, and afterwards reads only their own consultation and prescriptions; unpaid, canceled, or no-show appointments grant no clinical access | Scope of "patients related to their care" in PRN-06. Adopted by D-24 with an upper bound of 24 hours after the scheduled start and read-only access to the doctor's own documents afterwards; patient access remains P-04 |
| PRN-12 | Online self-registration is for adults; reception registers minors with the responsible adult's name, relationship, and phone, and performs their booking and cancellation | Narrows the source's general self-registration; still a proposal (P-09; IQ-02). If adopted, D-24 requires limited, expiring financial access for the verified responsible adult |
| PRN-13 | A patient cannot hold two active appointments (statuses 1 or 2) with the same start instant, even with different doctors | Beyond RN-03; prevents impossible simultaneous attendance; P-03 |
| PRN-14 | Allergies and previous conditions are child records with author, timestamp, inactive state, and correction reason, never deleted; consultation corrections after closure are linked addenda; an issued prescription is immutable and a correction references the superseded one | Clinical history integrity. Linked versions with original values and reasoned corrections are adopted by D-24; prescription immutability and supersession remain proposals (P-12) |
| PRN-15 | Superseded on 2026-10-18: the candidate catalog became the approved academic catalog adopted by D-26 (section below). Kept for traceability; not cited as a proposal anymore | D-26 resolved P-20 |
| PRN-16 | Order lifecycle, remaining proposal after D-26: a pending in-hospital order whose lines are all unperformed and unpaid stays pending for 30 days, may be canceled by reception with a reason, and expires afterwards; the same-visit boundary is the end of the calendar day. Decided by D-26 and no longer proposals: performed services are mandatory charges, prices are frozen at issue, medication lines are optional | Remaining part of P-19 |
| PRN-17 | The performer of a service is recorded as the doctor who performed it or, when another kind of employee performs it, as a generic reference to `employee`; that reference, whether such employees need an application account, and who may mark a service performed are labeled proposed until P-21 is decided | P-21; the five roles are not extended |
| PRN-18 | Services that require scheduling use a date and time on the same 30-minute grid as appointments and an optional consultation room; equipment and durations are not modeled yet | P-24; PRN-07 |

These proposals can be considered in mockups with labels indicating that they are pending. They are not approved as the team's business rules.

### Academic service catalog (D-26)

Initial fictional catalog adopted by the project owner on 2026-10-17 (resolves P-20). The administrator maintains it (RN-38): names and descriptions, activation, prices, online availability, specialty mappings, whether scheduling is required, and whether payment precedes fulfillment. A general service also offered to a specialty is one record: `scope` general plus, where useful, a specialty mapping; never a duplicate row. Prices are fixture values, and the `Servicio personalizado` price is open (P-23).

General services, available to every specialty and to walk-in customers (RN-36): injection, vaccination, wound care, blood test, and the custom simple service shown as `Servicio personalizado` (RN-37; never online-selectable).

| Specialty | Services (three per specialty) |
| --- | --- |
| Cardiology | Electrocardiogram; echocardiogram; Holter monitoring |
| Dermatology | Dermoscopy; cryotherapy; skin biopsy |
| Gynecology | Pap-smear sample collection; colposcopy; pelvic ultrasound |
| General medicine | Injection; vaccination; wound care (the general records, mapped) |
| Nephrology | Renal-function tests; urinalysis; twenty-four-hour urine collection |
| Nutrition | Anthropometric assessment; body-composition analysis; indirect calorimetry |
| Ophthalmology | Visual-acuity and refraction assessment; tonometry; fundus photography |
| Oncology | Tumor-marker panel; biopsy sample collection; specialized catheter care |
| Orthopedics | Radiography; splint placement or removal; cast placement or removal |
| Pediatrics | Nebulization; pediatric sample collection; vaccination (the general record, mapped) |

Payment timing by default: services that can be completed in the consultation room (injection, vaccination, wound care, nebulization, cryotherapy, splint or cast work, `Servicio personalizado`) may be performed before payment and collected at the cashier during the visit; studies and procedures that need another room, equipment, or a later date (radiography, laboratory tests, Holter monitoring, echocardiogram, colposcopy, biopsies, calorimetry, fundus photography) are paid before the service. The administrator sets the flag per service (RN-38); which services require scheduling and with which resources is P-24.
