# Business rules

Status: draft v0.3, 2026-10-16. References S1/EQUIPO and decisions D-* are in `00-context.md`; D-24 records the review corrections adopted on 2026-10-16. Open questions P-* must be retained until the team resolves them. Clauses marked "(D-24)" are decisions. Sections and clauses marked "(proposed)" carry proposals taken from `../plans/2026-10-16-project-plan.md`; they are not approved team rules and each one names the open question it depends on.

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
| RN-15 | Reception can register and view receptionists, doctors, and patients; administrators can also register receptionists | S1 p. 5; final allocation in P-02 |
| RN-16 | Medications and services can be sold to people without patient registration | S1 p. 5; prescription requirements in P-08 |
| RN-17 | Audit logs allow reading and insertion; updating and deleting are prohibited for all users | S1 p. 5; insertion through system operations is proposed |
| RN-18 | There must be at least ten specialties, four doctors per specialty, and three additional services other than consultations and medications | S1 pp. 2/4 |
| RN-19 | The consultation cost depends on the specialty | S1 p. 2 |
| RN-20 | There are five roles, and all their interfaces are web-based | D-01/D-02 |
| RN-21 | Reception, administrator, and cashier operations, and doctors' consultation functions (patient/clinical data, medical records, diagnoses, treatments, and prescriptions), require VPN access to the hospital's private network in addition to application authentication and role permissions | D-03/D-09; implementation, remote VPN policy, other doctor functions, and connection loss in P-10 |
| RN-22 | The cashier collects only medication and additional-service payments. Consultations are prepaid online by línea de captura; their payments, cancellations, and associated refunds are managed online without cashier intervention. Reception does not collect payments | D-04; provider and reconciliation P-01/P-05/P-07; doctor approval remains RN-08 |
| RN-29 | During a consultation, the assigned doctor records findings, diagnosis, treatment, and prescription and may indicate additional services from the general catalog and from their specialty's catalog; the indication is a service order linked to the consultation, separate from the prescription | D-25; catalog contents proposed in PRN-15 (P-20) |
| RN-30 | The system prepares one pending payment order per consultation with the indicated services and the prescribed medications the patient will buy, carrying order folio, patient name, items, quantities, prices, and total; the cashier collects it and issues the sales receipt; the consultation fee is never part of it | D-25; RN-22; medication inclusion P-18; lifecycle P-19 |
| RN-31 | The cashier sees of a pending payment order only the data the sale needs: folio, patient name and identifier, items, quantities, prices, total, and state; diagnosis, treatment, findings, prescription instructions, and the medical record are never shown or transmitted to the cashier | D-25; same principle as RN-14 and PRN-06 |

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

Let `t` be the time elapsed between the instant the cancellation is committed (database clock) and the appointment's frozen start. The bands below close the gaps in the source text and remain a proposal pending P-06; the rounding rule and the doctor exception are decisions (D-24).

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

## Permissions matrix (proposed)

Vocabulary: C create, R read, U update, D deactivate, A approve, I issue, P print; "own" limits the action to the user's own records; "—" means no permission. Network scope: Public (reachable from the Internet with authentication), Private (hospital network through VPN, RN-21), System (job or server operation without an interactive user), Provider (dedicated online-payment integration endpoint). Everything in this matrix is enforced on the server after authentication, regardless of the network (RNF-04). Each row inherits the status of its basis: S1 and D-* entries are source or decisions, PRN-* and P-* entries are proposals or open questions.

| Domain | Operation | Patient | Doctor | Receptionist | Cashier | Administrator | Network | Data scope | Basis |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Accounts | Self-register as patient | C own | — | — | — | — | Public | Own personal data; adults only, minors via reception | S1 p. 2; RN-10; PRN-12 (P-09) |
| Accounts | Register receptionist | — | — | C | — | C | Private | Employee data | S1 p. 5; RN-15 |
| Accounts | Register doctor (employee and doctor data) | — | — | C | — | C | Private | Employee and license data | RN-11/RN-15; administrator share P-02 |
| Accounts | Register cashier or administrator | — | — | — | — | C | Private | Employee data | Proposed; P-02 |
| Accounts | Assign or change a role | — | — | — | — | U | Private | One role per account | Proposed; reception's registration is not role escalation; P-02 |
| Accounts | Deactivate account and revoke sessions | — | — | — | — | D | Private | Any account; no physical deletion | Proposed; P-02 |
| Patients | Register patient, including a minor with a responsible adult | — | — | C | — | — | Private | Personal data; responsible-adult fields for minors | RN-15; PRN-12 (P-09) |
| Patients | View patient personal data | R own | R linked | R | R name and identifier for a sale | — | Patient: Public; others: Private | Doctor limited to patients of their appointments within the clinical window | RN-10/RN-15; PRN-06/PRN-11 (P-02/P-04) |
| Patients | Update patient personal data | U own | — | U | — | — | Patient: Public; reception: Private | Fields to be agreed; identity fields proposed read-only after registration | P-09 |
| Staff | View employee and doctor data | — | R own | R | — | R | Private | Doctors read their own sensitive fields without editing them (D-24); other employees' sensitive fields visible only to reception and administration | RN-15; D-24 |
| Staff | Update doctor sensitive data (employee number, license, CURP, name, specialty) | — | — | U | — | U | Private | One active specialty per doctor | RN-12/RN-13; owner P-02 |
| Staff | Update own contact data | — | U own | U own | U own | U own | Private; doctor non-clinical scope pending P-10 | Non-sensitive fields only | RN-12 (only sensitive fields are restricted); P-02 |
| Catalogs | View specialties, costs, rooms, services, and medications | R booking data | R | R | R services, medications, prices | R | Patient: Public; others: Private | Patient sees what booking needs | S1 pp. 2/4; RF-04/RF-13 |
| Catalogs | Edit specialties, costs, rooms, services, and medications | — | — | — | — | C/U/D | Private | Catalog rows; changes must not invalidate future appointments (PRN-05) | Proposed; P-02 |
| Catalogs | Maintain the specialty service catalog (which services each specialty may indicate) | — | R own specialty | — | — | C/U/D | Private | Candidate links labeled as proposals until approved (PRN-15); general services need no link | D-25; P-02/P-20 |
| Catalogs | Manage doctor working schedules and unavailability | — | R own | C/U | — | C/U | Private | Weekly blocks, room, effective dates | RN-13; PRN-07 (P-02/P-03) |
| Catalogs | Record stock entries and adjustments | — | — | — | — | C | Private | Movements with reason in the medication's explicit sellable unit (D-24); sales decrement stock only through a sale | Proposed; D-24; PRN-03 (P-08) |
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
| Clinical | Record the consultation (diagnosis, treatment, observations, weight, height) | — | C/U own | — | — | — | Private | Own consultation, from the scheduled start until the same upper bound (D-24) | S1 p. 3; RF-11; D-24; PRN-11 |
| Clinical | Indicate additional services during the consultation (service order) | — | C/U own | — | — | — | Private | Own open consultation; general catalog and the doctor's specialty catalog; the order and the pending payment order are issued at closure; clinical indications stay in the clinical record | D-25; RN-29/RN-30; PRN-15/PRN-16 (P-19/P-20) |
| Clinical | Add a clinical correction after closure | — | C own | — | — | — | Private | Reasoned, linked addendum to the doctor's own record; original text preserved; grants no broader patient-record access (D-24) | D-24; PRN-14 (P-12) |
| Clinical | Correct allergies and previous conditions | — | C/U linked | — | — | — | Private | Linked versions keep original values, author, time, and reason; logical deactivation only; reception cannot read these revisions (D-24) | D-24; PRN-14 (P-12) |
| Clinical | Issue a prescription | — | I own | — | — | — | Private | Own consultations; immutable once issued | S1 p. 3; RF-12; RN-14 |
| Clinical | View or print a prescription | — | R/P own | — | — | — | Private | Reception sees only the opaque reference in the history log; patient access open | RN-14 (P-04) |
| Sales | Register a sale of medications or services, collect payment, and issue the receipt | — | — | — | C/I | — | Private | Registered patient or named walk-in customer; quantities in the sellable unit (D-24) | RN-16/RN-22; D-24; PRN-03 |
| Sales | View pending payment orders | R own | — | R folio and state | R sale data only | R | Patient: Public; others: Private | Folio, patient name and identifier, items, quantities, prices, total, state; no diagnosis, findings, prescription instructions, or medical record (RN-31) | D-25; RN-30/RN-31; administrator access proposed P-02 |
| Sales | Collect a pending payment order and issue the receipt | — | — | — | C/I | — | Private | The sale starts from the order's lines; optional medication lines may be removed at the patient's request (P-18); the consultation fee is never collected (RN-22) | D-25; RN-30; PRN-16 (P-18/P-19) |
| Sales | Cancel or expire a pending payment order | — | — | U with reason | — | — | Private; expiry by System | Pending orders only; a new order requires a new consultation | PRN-16 (P-19) |
| Sales | View sales and receipts | — | — | — | R | R | Private | Administrator access proposed | S1 p. 4; P-02 |
| Sales | Correct a draft sale before collection | — | — | — | U own draft | — | Private | Drafts only; a finalized sale is never silently edited (D-24) | D-24 |
| Sales | Record an incident on a finalized sale and review it | — | — | — | C | R/A | Private | Incident with reason for administrator review; no money or stock change; a financial reversal workflow remains P-07 and is not simulated with a stock adjustment (D-24) | D-24; P-07 |
| Audit | Insert audit entries | — | — | — | — | — | System | Entries are written by the operations themselves | RN-17 |
| Audit | Read the appointment status log | — | — | R | — | R | Private | Full log | S1 p. 4; viewer allocation P-12 |
| Audit | Read the doctor–patient consultation history log | — | — | R | — | R | Private | Reception sees metadata only; prescription reference is opaque | S1 pp. 4–5; RN-14 (P-12) |
| Audit | Update or delete audit entries | — | — | — | — | — | — | Prohibited for every role, including administrators | RN-17 |

Cashiers and administrators receive no clinical content solely by holding those roles (PRN-06). Reception never collects or refunds consultation payments (RN-22). A VPN connection grants no permission by itself (RN-21).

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
| PRN-08 | "Pending" in RN-03 means statuses 1 and 2, evaluated after resolving expiration | Definition of pending; P-04 |
| PRN-09 | The payment deadline is the booking `created_at` plus eight hours; only server-verified evidence marks an appointment paid; a payment after expiration never reactivates it and is recorded for online reconciliation | RN-06 boundary. Adopted in part by D-24: inclusive deadline, strict expiration afterwards, provider payment time stored separately, late-verified notifications to reconciliation. Provider-specific timestamp verification remains P-05; reconciliation execution P-07 |
| PRN-10 | Status transitions follow the guards table above: cancellations are committed before the frozen start, completion requires a closed consultation after the start, no-show is recorded by reception at or after the scheduled end, and a rejected request leaves the appointment unchanged | Actors and guards for RN-09; P-06. D-24 adds the decided parts: no automatic completion or no-show, reception's follow-up queue at the scheduled end, and the exceptional doctor cancellation after the start |
| PRN-11 | The assigned doctor reads the medical record from 24 hours before a paid appointment until the consultation is closed, writes only after the appointment start, and afterwards reads only their own consultation and prescriptions; unpaid, canceled, or no-show appointments grant no clinical access | Scope of "patients related to their care" in PRN-06. Adopted by D-24 with an upper bound of 24 hours after the scheduled start and read-only access to the doctor's own documents afterwards; patient access remains P-04 |
| PRN-12 | Online self-registration is for adults; reception registers minors with the responsible adult's name, relationship, and phone, and performs their booking and cancellation | Narrows the source's general self-registration; still a proposal (P-09; IQ-02). If adopted, D-24 requires limited, expiring financial access for the verified responsible adult |
| PRN-13 | A patient cannot hold two active appointments (statuses 1 or 2) with the same start instant, even with different doctors | Beyond RN-03; prevents impossible simultaneous attendance; P-03 |
| PRN-14 | Allergies and previous conditions are child records with author, timestamp, inactive state, and correction reason, never deleted; consultation corrections after closure are linked addenda; an issued prescription is immutable and a correction references the superseded one | Clinical history integrity. Linked versions with original values and reasoned corrections are adopted by D-24; prescription immutability and supersession remain proposals (P-12) |
| PRN-15 | Candidate catalog of additional services: four general services from the source examples (injection, vaccination, wound care, blood test) available to every specialty, plus up to three candidate services per specialty listed below; all are fictional proposals, not approved hospital offerings | Gives the consultation a concrete catalog to design against (D-25); approval and maintenance P-20 |
| PRN-16 | Order lifecycle: the service order is a draft while the consultation is open and is issued at closure; the pending payment order is issued at the same moment with catalog prices frozen, stays pending for 30 days, is paid when the collecting sale is finalized, can be canceled by reception with a reason, and expires afterwards; medication lines are optional and the cashier may remove them at the patient's request; a price change before collection keeps the order price | Proposed answers to P-18 and P-19 for the mockup; none is decided |

These proposals can be considered in mockups with labels indicating that they are pending. They are not approved as the team's business rules.

### Candidate service catalog (PRN-15)

Fictional proposals for the mockup and the data model; none is an approved hospital offering, and the team may replace any entry (P-20). General services, available to every specialty and to walk-in customers under RN-16: injection, vaccination, wound care, and blood test (the examples of S1 p. 4). A service may be linked to more than one specialty.

| Specialty | Candidate specialty services (proposal, up to three) |
| --- | --- |
| Cardiology | Electrocardiogram; ambulatory blood pressure monitoring; lipid profile test |
| Dermatology | Cryotherapy of a skin lesion; skin biopsy; phototherapy session |
| Gynecology | Pap smear; pelvic ultrasound; contraceptive device placement |
| General medicine | Capillary glucose test; nebulization; urinalysis |
| Nephrology | Renal function panel; urinalysis; renal ultrasound |
| Nutrition | Body composition analysis; personalized meal plan; follow-up measurement session |
| Ophthalmology | Visual acuity exam; tonometry; fundus examination |
| Oncology | Tumor marker blood test; biopsy sample collection; infusion session |
| Orthopedics | Cast placement; splint fitting; joint infiltration |
| Pediatrics | Pediatric vaccination dose; growth and development assessment; pediatric nebulization |
