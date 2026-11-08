# Brief: context diagram and data-flow diagrams (context, levels 0, 1, and 2)

Status: draft v0.9, 2026-11-02 (flows 2 and 60 add the final prescription and its PDF under D-52); v0.8, 2026-10-22; updated for D-42–D-49 (level 1 process 3.8 for free follow-up and replacement consultation appointments, the consultation check-in window and no-show, the administrator's refund validation without clinical content, reception's daytime same-day service bookings and walk-in service customer and guardian records, night services booked and paid online only, the automatic adult account link at 18, self-reported health data, receptionist reactivation by the administrator, result generation, and the dispensing-class prescription check; store D2 renamed to include walk-in customers, and the walk-in customer entity's Spanish label changed to `Cliente sin cuenta`); the 2026-10-21 update covered D-32–D-41 (process 9.0 and store D13 for check-in and technician assignment, the technician as external entity, guardians and minors, the D-35 account allocation, incomplete-consultation follow-up and administrator review, service cancellation and booking expiration, prescription verification and sale voids, the simulated payment service, automatic e-mail attempts with no doctor retry, and shifts and the slot grid); earlier updates covered D-30 and D-31. Producer: Claude Design (Design artifact type), the only producer; the repository renders no diagram. Input for Claude Design: the Spanish mirror of this brief, [`../../espanol/docs/briefs/context-dfd.md`](../../espanol/docs/briefs/context-dfd.md), never this English version. Result: see the last section.

## Purpose

First-assessment data-flow deliverable (S2, 30%; the rubric says "three context diagrams, levels 0, 1, and 2"), delivered as four separate diagrams under D-29: context diagram, level 0, level 1, and level 2, in Gane and Sarson notation and balanced parent to child. The reading of the rubric is validated with the instructor (IQ-01). Superseded on 2026-11-07 by D-53: three diagrams, the context diagram as level 0, level 1 with the eight major processes, and level 2 of process 3.0; the current tables are in `../diagrams/context-dfd.md`. Readers: the instructor and the team. The academic deliverable is intentionally produced in Spanish only, for the Spanish submission PDF; this English brief is the synchronized project documentation and is not an input for artifact generation, and no English artifact is created.

Sources and decisions: [`../diagrams/context-dfd.md`](../diagrams/context-dfd.md) (canonical text tables, balancing tables, store-to-table mapping), `../07-data-model.md` (tables behind each store), `../03-business-rules.md`, and `../00-context.md`: D-04 (online consultation payments outside the cashier), D-24 (review corrections), D-25 and D-26 (consultation, services, payment orders, fulfillment), D-27 (login identifiers), D-28 (reception manages cashier accounts), D-29 (four diagrams, Gane and Sarson), D-30 (autosaved consultation in progress and explicit closure), D-31 (final-prescription e-mail delivery), D-32 (shifts and slot grid), D-33 (check-in, technicians, simulated results), D-34 (minors and guardians), D-35 (account permissions and administrator read access), D-36 (incomplete consultations and administrator review), D-37 (service cancellation and refunds), D-38 (simulated payment, prescription verification, sale voids), D-40 (automatic e-mail attempts), D-42 (incomplete-consultation follow-up and refund validation), D-43 (consultation check-in window, no-show, free replacement), D-44 (night services and reception's same-day service bookings), D-45 (adult account at 18, walk-in service customer and guardian records), D-46 (self-reported health data), D-47 (receptionist reactivation and review scope), D-48 (result generation), D-49 (prescription classification). Open points shown as labels: P-09, P-21, P-24, P-25, P-28, P-30, P-32, P-33, P-34, PRN-13. If this brief and `../diagrams/context-dfd.md` ever differ, the document prevails and the brief is corrected before commissioning.

## Content

**Superseded on 2026-11-07:** after the instructor's first review the text tables in [`../diagrams/context-dfd.md`](../diagrams/context-dfd.md) moved to v2.0 (eight level 0 processes, level 1 of 3.0 Manage appointments, level 2 with five subprocesses, no walk-in customer entity, short labels without D-/P-/RN- references). The content below still describes v1.1 and must be regenerated from those tables before Claude Design is commissioned again; until then the text tables prevail.

Four diagrams, each one artboard. Every element and every flow below must appear exactly once in its diagram (except permitted duplicates of stores and entities, see notation), with the label exactly as written. No other element, flow, or label may be added. External entities in all diagrams: Patient, Doctor, Walk-in customer, Receptionist, Cashier, Administrator, Online payment service (simulated, D-38), E-mail delivery service (provider open, P-25), Technician (staff record without account, D-33), each where its flows require it. The Patient entity also stands for a guardian with an account acting for linked minors (D-34); the technician is not an application user. Stores D1–D13 are defined in the level 0 table.

Balancing (D-29): every flow between the context process and an entity reappears at level 0 split by process; every level 0 flow touching 3.0 reappears at level 1; every level 1 flow touching 3.2 reappears at level 2. The flow tables below already satisfy this; drawing them exactly keeps the set balanced. Each lower diagram's title names its parent process.

### Context diagram (`dfd-context-es`)

The whole hospital management system is one process (0); only external entities and the principal flows between them and the system appear. No data store is drawn at this level.

Processes:

| Number | Name |
| --- | --- |
| 0 | Hospital management system |

**External entities:** Patient, Doctor, Walk-in customer, Technician (staff record without account, D-33), Receptionist, Cashier, Administrator, Online payment service (simulated, D-38), E-mail delivery service (provider open, P-25).

**Data stores:** None at this level.

Data flows:

| # | From | To | Data (exact label) |
| --- | --- | --- | --- |
| 1 | Patient | 0 | registration data and credentials, adult account of a former minor (D-45), linked minors (guardian, D-34), self-reported allergies, height and weight updates (D-46), appointment request, service selection, service-only booking, cancellation, follow-up or refund choice (D-36) |
| 2 | 0 | Patient | access by role, linked minors and turned-18 notice (D-34, D-45), self-reported health data (D-46), available slots, rejection reasons, confirmation document and payment reference, free appointment confirmation (D-42, D-43), payment and booking status, cancellation and refund status, follow-up case status (D-36), pending payment order (D-25), service status and simulated results (D-26, D-33), prescription delivery status (D-40), final prescription and its PDF (D-52) |
| 3 | Doctor | 0 | credentials, consultation in progress (autosave), prescription entries, consultation closure, service request, performed service, clinical correction, cancellation request |
| 4 | 0 | Doctor | access by role, own schedule, patient clinical data within the access window, relevant service results (P-30), save state, final prescription and delivery state (read-only) |
| 5 | Walk-in customer | 0 | items requested and payment (through the cashier) |
| 6 | 0 | Walk-in customer | sales receipt |
| 7 | Technician (staff record without account, D-33) | 0 | performed service, start and completion, outcome, evidence (recording channel open, P-21) |
| 8 | 0 | Technician (staff record without account, D-33) | assigned services to perform |
| 9 | Receptionist | 0 | credentials; patient, doctor, receptionist, technician and cashier registrations; deactivations and reactivations of patients, doctors, cashiers and technicians (D-35); walk-in service customer and accompanying guardian records, no account created (D-45); technician qualifications (P-21); schedule blocks; bookings and cancellations on behalf; daytime same-day service bookings (D-44); free follow-up or replacement consultation appointments (D-42, D-43; P-34); check-in within the consultation window (D-43) and technician assignment (D-33); approvals, outcome resolutions, consultation no-shows (D-43), incomplete-consultation case record (whether reception declares it is open, P-28), audit queries |
| 10 | 0 | Receptionist | access by role, issued identifiers and account and record states (D-35); general schedule, available slots, rejection reasons, service booking folio, free appointment confirmation; check-in list, consultation check-in window (D-43) and available qualified technicians (D-33); follow-up queue (D-24) and incomplete-consultation cases awaiting a follow-up appointment (D-42); audit log entries (metadata only) |
| 11 | Cashier | 0 | credentials, sale lines (medications only at night, D-32, D-44) and collected payment, prescription verification (D-38, D-49), sale incident, void request (D-38) |
| 12 | 0 | Cashier | access by role, pending payment orders (sale data only), prices, stock, prescription requirement (D-49), sales receipt, void request status |
| 13 | Administrator | 0 | credentials, receptionist account creation, deactivation and reactivation (D-35, D-47), catalogs, service flags, stock entries, audit and hospital record queries, incident review, void and incomplete-consultation refund decisions (D-36, D-38, D-42) |
| 14 | 0 | Administrator | access by role, receptionist account states (D-35, D-47), audit log entries, hospital records read-only except consultations in progress (D-35), review queue (D-47): sale incidents, void requests, incomplete-consultation refund requests without clinical content (D-42), unpaid-service incidents and custom-service reviews |
| 15 | Online payment service (simulated, D-38) | 0 | payment notification (reference, amount, provider payment time, transaction id), refund result |
| 16 | 0 | Online payment service (simulated, D-38) | payment reference issued, refund request |
| 17 | 0 | E-mail delivery service (provider open, P-25) | recipient address, final prescription PDF, idempotency key, automatic attempts at 0, +5 min and +1 h (D-40) |
| 18 | E-mail delivery service (provider open, P-25) | 0 | delivery result per attempt, provider message id (D-40) |

### Level 0 DFD: major processes and data stores (`dfd-level-0-es`)

Decomposes process 0 of the context diagram. Every external flow of the context diagram reappears here split by process (first balancing table below). Stores are drawn next to each process that uses them; a store drawn more than once carries the duplicate mark.

Processes:

| Number | Name |
| --- | --- |
| 1.0 | Manage access and accounts |
| 2.0 | Maintain catalogs and schedules |
| 3.0 | Schedule appointments and services, verify online prepayment |
| 4.0 | Manage cancellations, outcomes and online refunds |
| 5.0 | Attend consultations and issue prescriptions |
| 6.0 | Sell medications and services (cashier) |
| 7.0 | Record and query audit logs and hospital records |
| 8.0 | Fulfill services, record results and history |
| 9.0 | Check in patients and assign technicians |

**External entities:** Patient, Doctor, Cashier, Receptionist, Administrator, Online payment service (simulated, D-38), E-mail delivery service (provider open, P-25), Walk-in customer, Technician (staff record without account, D-33).

Data stores:

| Identifier | Name | Used by |
| --- | --- | --- |
| D1 | Accounts, employees and technicians | 1.0, 9.0 |
| D2 | Patients, guardians and walk-in customers | 1.0, 3.0, 5.0, 6.0, 7.0, 9.0 |
| D3 | Catalogs | 2.0, 3.0, 5.0, 6.0 |
| D4 | Schedules | 2.0, 3.0 |
| D5 | Appointments | 2.0, 3.0, 4.0, 5.0, 9.0 |
| D6 | Payment references and provider events | 3.0 |
| D7 | Refund requests | 3.0, 4.0 |
| D8 | Clinical records | 1.0, 5.0, 7.0, 8.0 |
| D9 | Medications and stock movements | 2.0, 6.0 |
| D10 | Sales and payment orders | 5.0, 6.0 |
| D11 | Audit logs | 1.0, 3.0, 4.0, 5.0, 7.0 |
| D12 | Service requests and fulfillment history | 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0 |
| D13 | Check-ins | 4.0, 5.0, 8.0, 9.0 |

Data flows:

| # | From | To | Data (exact label) |
| --- | --- | --- | --- |
| 1 | Patient | 1.0 | registration data (name, birth date, e-mail, password; optional allergies, height, weight, phone), credentials, adult account of a former minor (D-45), linked minors (guardian, D-34), self-reported allergies, height and weight updates (D-46) |
| 2 | Doctor | 1.0 | credentials |
| 3 | Cashier | 1.0 | credentials |
| 4 | Receptionist | 1.0 | credentials; patient, doctor, receptionist, technician and cashier registrations; deactivations and reactivations of patients, doctors, cashiers and technicians (D-35); walk-in service customer record (name, gender, birth date, one contact method) and accompanying guardian record of a minor (also relationship), no account created (D-45; gender values P-09); technician qualifications (P-21) |
| 5 | Administrator | 1.0 | credentials, receptionist account creation, deactivation and reactivation (D-35, D-47) |
| 6 | 1.0 | Patient | access by role, linked minors, turned-18 notice (D-34), self-reported health data (D-46; display P-32) |
| 7 | 1.0 | Doctor | access by role |
| 8 | 1.0 | Cashier | access by role |
| 9 | 1.0 | Receptionist | access by role, issued identifiers, account and record states (D-35) |
| 10 | 1.0 | Administrator | access by role, receptionist account states (D-35, D-47) |
| 11 | 1.0 | D1 Accounts, employees and technicians | account, employee and technician data, qualifications, issued identifier, account and record state |
| 12 | D1 Accounts, employees and technicians | 1.0 | login identifier, credential hash, role and account state |
| 13 | 1.0 | D2 Patients, guardians and walk-in customers | patient registered, guardian and guardian links, adult account linked to the existing record and guardian link ended (D-45), walk-in service customer and accompanying guardian records (D-45) |
| 14 | 1.0 | D11 Audit logs | account and record events: creation, identifier issuance, deactivation, reactivation, adult account link and guardian link end, logins (D-27, D-35, D-45) |
| 15 | Administrator | 2.0 | catalog updates, service flags and mappings, stock entries |
| 16 | Receptionist | 2.0 | schedule blocks, unavailability |
| 17 | 2.0 | D3 Catalogs | specialties, rooms, services, prices |
| 18 | 2.0 | D4 Schedules | schedule blocks |
| 19 | D5 Appointments | 2.0 | future appointments (change validation) |
| 20 | 2.0 | D9 Medications and stock movements | stock movements |
| 21 | Patient | 3.0 | appointment request, service selection, service-only booking, for self or a linked minor (D-34) |
| 22 | Receptionist | 3.0 | booking on behalf; daytime same-day service booking for a person at the hospital (D-44); free follow-up or no-show replacement consultation appointment linked to the original (D-42, D-43; P-34) |
| 23 | 3.0 | Receptionist | general schedule, available slots, rejection reasons, service booking folio, free appointment confirmation (D-42, D-43, D-44) |
| 24 | D2 Patients, guardians and walk-in customers | 3.0 | patient record, guardian links and age (D-34, D-45), walk-in service customer and guardian records (D-45) |
| 25 | D3 Catalogs | 3.0 | specialties, costs, rooms, consultation and service policies, service prices and online flags, shifts and grid (D-32) |
| 26 | D4 Schedules | 3.0 | working schedules, unavailability |
| 27 | D5 Appointments | 3.0 | occupied slots, pending appointments, deadlines, original appointment and follow-up case (D-42, D-43) |
| 28 | 3.0 | D5 Appointments | reservation (two-hour interval, shift), payment deadline, status 1/2/3, free appointment linked to the original without payment reference (D-42, D-43; status P-34) |
| 29 | 3.0 | D6 Payment references and provider events | payment reference, provider events, match results |
| 30 | D6 Payment references and provider events | 3.0 | payment references, prior provider events |
| 31 | 3.0 | D7 Refund requests | unapplied verified payment for refund (D-24) |
| 32 | 3.0 | Online payment service (simulated, D-38) | payment reference issued |
| 33 | Online payment service (simulated, D-38) | 3.0 | payment notification |
| 34 | 3.0 | Patient | available slots, rejection reasons, confirmation document and payment reference, payment status, service booking folio, turned-18 notice (D-34, D-45), free appointment confirmation (D-42, D-43) |
| 35 | 3.0 | D12 Service requests and fulfillment history | service bookings with deadline and frozen service policy, same-day reception bookings (D-44), service requests from bookings, prepaid mark, expiration (D-26, D-37) |
| 36 | 3.0 | D11 Audit logs | appointment status events |
| 37 | Patient | 4.0 | appointment or service cancellation, follow-up or refund choice for an incomplete consultation (D-36, D-42) |
| 38 | Doctor | 4.0 | cancellation request |
| 39 | Receptionist | 4.0 | approval, cancellation on behalf, outcome resolution, consultation no-show after the 15-minute grace period (D-43), incomplete-consultation case record (whether reception declares it is open, P-28) |
| 40 | D5 Appointments | 4.0 | appointment, frozen start, payment, follow-up case |
| 41 | 4.0 | D5 Appointments | status 4/5/7 (no-show without refund, D-43), cancellation data, follow-up case and patient choice, refund decision with reason, administrator and time, case closed after an approved refund (D-36, D-42; P-28) |
| 42 | 4.0 | D7 Refund requests | refund entitlement (consultation or service bands, D-37, D-44, or approved 100% for an incomplete consultation, D-42) |
| 43 | D7 Refund requests | 4.0 | refund state |
| 44 | 4.0 | Online payment service (simulated, D-38) | refund request |
| 45 | Online payment service (simulated, D-38) | 4.0 | refund result |
| 46 | 4.0 | Patient | cancellation and refund status, follow-up case status and refund review outcome (D-36, D-42) |
| 47 | 4.0 | Receptionist | follow-up queue (D-24), incomplete-consultation cases awaiting a follow-up appointment, administrative data only (D-42) |
| 48 | 4.0 | D11 Audit logs | appointment status events |
| 49 | Doctor | 5.0 | consultation in progress (autosave), prescription entries, consultation closure, service request, performed service, clinical correction |
| 50 | D5 Appointments | 5.0 | paid appointment or free follow-up or replacement appointment, access window (D-42, D-43) |
| 51 | D2 Patients, guardians and walk-in customers | 5.0 | patient data |
| 52 | D8 Clinical records | 5.0 | medical record, self-reported health data apart from clinician entries (D-46; P-32), last saved consultation, relevant service results (P-30), pending deliveries and attempt schedule (D-40) |
| 53 | D3 Catalogs | 5.0 | service catalog (general and specialty) |
| 54 | 5.0 | D8 Clinical records | saved consultation revision, final prescription, service order, prescription delivery record and attempts (D-40), clinical versions |
| 55 | 5.0 | D5 Appointments | status 6 completed |
| 56 | 5.0 | Doctor | own schedule, clinical data within the access window, relevant service results (P-30), save state, final prescription and delivery state (read-only) |
| 57 | 5.0 | D11 Audit logs | consultation history events |
| 58 | 5.0 | D10 Sales and payment orders | pending in-hospital payment order (D-25, D-26) |
| 59 | 5.0 | D12 Service requests and fulfillment history | service requests, performed services |
| 60 | 5.0 | Patient | pending payment order (folio, items, total), prescription delivery status (D-40), final prescription and its PDF (D-52) |
| 61 | Walk-in customer | 6.0 | items requested and payment (through the cashier) |
| 62 | Cashier | 6.0 | sale lines (medications only at night, D-32, D-44), prescription verification by dispensing class (D-38, D-49), collected payment, incident report, void request (D-38) |
| 63 | Administrator | 6.0 | incident review, void decision (D-38) |
| 64 | D10 Sales and payment orders | 6.0 | pending payment order (sale data only) |
| 65 | D12 Service requests and fulfillment history | 6.0 | mandatory service lines, prepaid marks, prescription flag |
| 66 | D3 Catalogs | 6.0 | services and prices, medication dispensing class and prescription requirement: fractions I–IV, antibiotic flags (D-38, D-49), cash-desk scope by shift (D-32) |
| 67 | D9 Medications and stock movements | 6.0 | medication price and stock |
| 68 | D2 Patients, guardians and walk-in customers | 6.0 | registered patient or walk-in service customer name (D-45) |
| 69 | 6.0 | D9 Medications and stock movements | stock decrement |
| 70 | 6.0 | D10 Sales and payment orders | sale, receipt, prescription verification, incident, void request and decision |
| 71 | 6.0 | D12 Service requests and fulfillment history | cashier payment link, walk-in service request |
| 72 | 6.0 | Cashier | pending payment orders (sale data only), receipt, prices, stock, prescription requirement (D-49), void request status |
| 73 | 6.0 | Walk-in customer | sales receipt |
| 74 | 6.0 | Administrator | sale incidents and void requests for review (D-24, D-38) |
| 75 | Receptionist | 7.0 | audit query |
| 76 | Administrator | 7.0 | audit query, hospital record query (D-35) |
| 77 | D11 Audit logs | 7.0 | log entries |
| 78 | 7.0 | Receptionist | log entries (metadata only) |
| 79 | 7.0 | Administrator | log entries, hospital records read-only (D-35) |
| 80 | Technician (staff record without account, D-33) | 8.0 | performed service, start and completion, outcome, evidence (recording channel open, P-21) |
| 81 | D12 Service requests and fulfillment history | 8.0 | paid, ready or scheduled services with assigned technician and scheduled start, same-day reception bookings (D-44, D-48) |
| 82 | 8.0 | D12 Service requests and fulfillment history | fulfillment state, corrections, insert-only history |
| 83 | 8.0 | Technician (staff record without account, D-33) | assigned services to perform |
| 84 | 8.0 | Patient | service status, simulated results: PDF reports and graphs (D-33) |
| 85 | 8.0 | Administrator | unpaid-service incidents, custom-service reviews |
| 86 | 5.0 | E-mail delivery service (provider open, P-25) | recipient address, final prescription PDF, idempotency key, automatic attempts at 0, +5 min and +1 h (D-40) |
| 87 | E-mail delivery service (provider open, P-25) | 5.0 | delivery result per attempt, provider message id (D-40) |
| 88 | D2 Patients, guardians and walk-in customers | 1.0 | patient record, guardian links, birth date (turning 18) |
| 89 | 1.0 | D8 Clinical records | self-reported allergies at registration (proposed placement, P-32) |
| 90 | D12 Service requests and fulfillment history | 4.0 | service booking, frozen service start, payment, service policy (D-37) |
| 91 | 4.0 | D12 Service requests and fulfillment history | service booking or service canceled (D-37) |
| 92 | Administrator | 4.0 | incomplete-consultation refund decision: approval or rejection with reason (D-36, D-42) |
| 93 | 4.0 | Administrator | incomplete-consultation refund requests for review, administrative case data only, no clinical content (D-36, D-42) |
| 94 | D13 Check-ins | 5.0 | appointment check-in (D-33) |
| 95 | D2 Patients, guardians and walk-in customers | 7.0 | patient, guardian and walk-in service customer records (administrator reading, D-35, D-45) |
| 96 | D8 Clinical records | 7.0 | clinical records, prescriptions and results, never a consultation in progress (D-35) |
| 97 | D12 Service requests and fulfillment history | 7.0 | service history (administrator reading, D-35) |
| 98 | 8.0 | D8 Clinical records | simulated service results: PDF report and graph generated at the scheduled start with check-in recorded, or at the completion point of a same-day booking (D-48; templates and edge cases pending, P-30) |
| 99 | D8 Clinical records | 8.0 | service results for the patient's service history |
| 100 | D13 Check-ins | 8.0 | service check-in (D-33, D-48) |
| 101 | Receptionist | 9.0 | in-person check-in (consultation from start − 15 min to start + 15 min, D-43; service window open, P-33; guardian present for a minor), technician assignment (D-33) |
| 102 | D5 Appointments | 9.0 | paid or free appointments to check in, frozen start (D-43) |
| 103 | D12 Service requests and fulfillment history | 9.0 | scheduled services and same-day reception bookings to check in (D-44), technician assignments (availability) |
| 104 | D2 Patients, guardians and walk-in customers | 9.0 | patient identity, linked guardians, walk-in service customer and guardian records (D-45) |
| 105 | D1 Accounts, employees and technicians | 9.0 | active technicians and their qualifications |
| 106 | 9.0 | D13 Check-ins | check-in record |
| 107 | 9.0 | D12 Service requests and fulfillment history | assigned technician as performer of record, assignment actor and time (D-33) |
| 108 | 9.0 | Receptionist | check-in list, consultation check-in window (D-43), available qualified technicians |
| 109 | D12 Service requests and fulfillment history | 3.0 | service bookings past their payment deadline (D-37) |
| 110 | D8 Clinical records | 1.0 | own self-reported health entries (D-46) |
| 111 | D13 Check-ins | 4.0 | consultation check-in, or none by start + 15 min (D-43) |

### Level 1 DFD: decomposition of process 3.0 (`dfd-level-1-p3-scheduling-es`)

Parent: level 0 process 3.0, "Schedule appointments and services, verify online prepayment". It keeps every external input and output of 3.0 (second balancing table below) and introduces no external entity absent from the parent's flows. The refund itself (request to the payment service, result, and patient status) belongs to 4.0 and is not repeated here; 3.6 only records the entitlement to refund an unapplied payment. Consultations occupy four 30-minute slots inside the morning or afternoon shift and services two slots in any shift (D-32); service bookings follow the 24-hour to three-month window, the `created_at` + 8 hours deadline, and the frozen service policy (D-37). Process 3.8 books, at reception's request, the free follow-up appointment of an incomplete consultation (D-42) and the free replacement appointment after a consultation no-show (D-43): it is linked to the original appointment and its case, carries no payment reference, and does not pass through 3.2 or 3.3, so the RN-01 window, RN-03, and the eight-hour payment deadline are not drawn for it; whether they apply, who books a no-show replacement, and its status are open (P-34). Reception's daytime same-day service booking (D-44) for a patient or a walk-in service customer record (D-45) goes through 3.7, and the turned-18 notice appears when a consultation (3.1) or a service (3.7) is booked (D-45).

Processes:

| Number | Name |
| --- | --- |
| 3.1 | Select specialty, doctor, date, slot and services |
| 3.2 | Validate rules and reserve slot |
| 3.3 | Issue confirmation document and payment reference |
| 3.4 | Receive and verify provider notification |
| 3.5 | Expire unpaid appointments and service bookings (time-triggered) |
| 3.6 | Park late or unmatched events for follow-up |
| 3.7 | Book services only (no consultation) |
| 3.8 | Book free follow-up or replacement appointment (D-42, D-43; P-34) |

**External entities:** Patient, Receptionist, Online payment service (simulated, D-38).

Data stores:

| Identifier | Name | Used by |
| --- | --- | --- |
| D2 | Patients, guardians and walk-in customers | 3.1, 3.2, 3.7 |
| D3 | Catalogs | 3.1, 3.2, 3.7, 3.8 |
| D4 | Schedules | 3.1, 3.2, 3.8 |
| D5 | Appointments | 3.1, 3.2, 3.4, 3.5, 3.8 |
| D6 | Payment references and provider events | 3.3, 3.4, 3.6 |
| D7 | Refund requests | 3.6 |
| D11 | Audit logs | 3.2, 3.4, 3.5, 3.8 |
| D12 | Service requests and fulfillment history | 3.2, 3.4, 3.5, 3.7 |

Data flows:

| # | From | To | Data (exact label) |
| --- | --- | --- | --- |
| 1 | Patient | 3.1 | appointment request (specialty, doctor, date, slot, optional services), for self or a linked minor (D-34) |
| 2 | Receptionist | 3.1 | booking on behalf |
| 3 | D3 Catalogs | 3.1 | specialties, costs, rooms, online-bookable services, shifts and grid (D-32) |
| 4 | D4 Schedules | 3.1 | working schedules, unavailability |
| 5 | D5 Appointments | 3.1 | occupied slots |
| 6 | 3.1 | Patient | available dates and two-hour slots in the morning and afternoon shifts (D-32), turned-18 notice (D-45) |
| 7 | 3.1 | Receptionist | general schedule, available slots |
| 8 | 3.1 | 3.2 | chosen slot and services |
| 9 | D2 Patients, guardians and walk-in customers | 3.2 | patient record |
| 10 | D3 Catalogs | 3.2 | consultation price, consultation cancellation policy, service prices, shifts and grid (D-32) |
| 11 | D4 Schedules | 3.2 | working schedules, unavailability (revalidation) |
| 12 | D5 Appointments | 3.2 | doctor's reservations, patient's pending appointments, slot recheck (four slots) |
| 13 | 3.2 | D5 Appointments | reservation: status 1, frozen data and shift, two-hour interval, payment deadline = created_at + 8 h |
| 14 | 3.2 | D12 Service requests and fulfillment history | service requests added to the booking (frozen prices, D-26) |
| 15 | 3.2 | D11 Audit logs | status event: created |
| 16 | 3.2 | Patient | rejection reasons |
| 17 | 3.2 | Receptionist | rejection reasons |
| 18 | 3.2 | 3.3 | reserved appointment with services |
| 19 | 3.3 | D6 Payment references and provider events | payment reference issued (fee plus services, or services only) |
| 20 | 3.3 | Patient | confirmation document and payment reference |
| 21 | 3.3 | Online payment service (simulated, D-38) | payment reference issued (fictional reference, D-38) |
| 22 | Online payment service (simulated, D-38) | 3.4 | payment notification |
| 23 | D6 Payment references and provider events | 3.4 | payment references, prior provider events |
| 24 | D5 Appointments | 3.4 | reservation and deadline |
| 25 | 3.4 | D6 Payment references and provider events | provider event: dedup key, provider payment time, verification time, match result |
| 26 | 3.4 | D5 Appointments | status 2 when verified at or before the deadline (D-24) |
| 27 | 3.4 | D12 Service requests and fulfillment history | services marked prepaid, booking paid (D-26) |
| 28 | 3.4 | D11 Audit logs | status event: paid |
| 29 | 3.4 | Patient | payment status |
| 30 | 3.4 | 3.6 | late, duplicate or unmatched event |
| 31 | D5 Appointments | 3.5 | status 1 past deadline |
| 32 | 3.5 | D5 Appointments | status 3, slot released (now > deadline, D-24) |
| 33 | 3.5 | D11 Audit logs | status event: expired |
| 34 | 3.6 | D6 Payment references and provider events | match result, resolver, resolution time, outcome (D-24) |
| 35 | 3.6 | D7 Refund requests | unapplied verified payment for online refund |
| 36 | Patient | 3.7 | service-only booking (services, date and time; 24 h to three months ahead, any shift; a night service only booked and paid online in advance, D-44), for self or a linked minor (D-32, D-34) |
| 37 | Receptionist | 3.7 | service-only booking on behalf; daytime same-day service booking for a person at the hospital, without the 24-hour minimum, for a patient or a walk-in service customer record (D-44, D-45) |
| 38 | D3 Catalogs | 3.7 | online-bookable services, scheduling flag, service cancellation policy, shifts and grid (D-32, D-37, D-44) |
| 39 | 3.7 | D12 Service requests and fulfillment history | service booking (payment deadline = created_at + 8 h, frozen service policy) and service requests with one-hour intervals (D-37); same-day reception booking paid under the in-hospital service rules (D-26, D-44; online payment open, P-24) |
| 40 | 3.7 | Patient | service booking folio, rejection reasons, turned-18 notice (D-34, D-45) |
| 41 | 3.7 | 3.3 | service booking to charge |
| 42 | D2 Patients, guardians and walk-in customers | 3.7 | patient record, guardian links and age (D-34), walk-in service customer and guardian records (D-45) |
| 43 | D12 Service requests and fulfillment history | 3.5 | service bookings past their payment deadline (D-37) |
| 44 | 3.5 | D12 Service requests and fulfillment history | service booking expired, its services canceled (now > deadline, D-37) |
| 45 | D2 Patients, guardians and walk-in customers | 3.1 | linked minors and age (D-34, D-45) |
| 46 | 3.7 | Receptionist | service booking folio, rejection reasons (same-day booking only in the morning and afternoon shifts, D-44) |
| 47 | Receptionist | 3.8 | free follow-up (incomplete consultation, D-42) or no-show replacement (D-43; who books it, P-34) consultation appointment request linked to the original appointment |
| 48 | D5 Appointments | 3.8 | original appointment and follow-up case, doctor's reservations (four slots) |
| 49 | D4 Schedules | 3.8 | working schedules, unavailability |
| 50 | D3 Catalogs | 3.8 | shifts and grid (D-32) |
| 51 | 3.8 | D5 Appointments | free appointment: frozen data and shift, two-hour interval, link to the original appointment and case, no payment reference (status P-34) |
| 52 | 3.8 | D11 Audit logs | status event: free appointment created (status P-34) |
| 53 | 3.8 | Receptionist | free appointment confirmation, rejection reasons |
| 54 | 3.8 | Patient | free appointment confirmation (no payment reference) |

### Level 2 DFD: decomposition of process 3.2 (`dfd-level-2-p3-2-reservation-es`)

Parent: level 1 process 3.2, "Validate rules and reserve slot". The sibling processes 3.1 and 3.3 appear dashed only as the source and destination of the flows that enter and leave 3.2. Validations run in order; each one that fails sends the violated rule to 3.2.6, which returns the rejection reasons to whoever booked. 3.2.2 also checks that the four slots fit within one morning or afternoon shift (D-32). RN-03 depends on the definition of pending (P-04; PRN-08 proposes statuses 1 and 2), and the check of two appointments at the same instant is the proposal PRN-13; overlapping intervals are rejected by the booking procedure under the resource lock (proposed). Free follow-up and replacement appointments are booked by level 1 process 3.8 and never pass through 3.2; whether the RN-01 window applies to them is open (P-34).

Processes:

| Number | Name |
| --- | --- |
| 3.1 | Select specialty, doctor, date, slot and services (sibling at level 1, reference only) |
| 3.2.1 | Validate booking window (RN-01) |
| 3.2.2 | Validate shift fit and doctor availability (RN-47, RN-02, RN-04) |
| 3.2.3 | Validate patient restrictions (RN-03; PRN-13 proposed) |
| 3.2.4 | Reserve slot and freeze booking data (PRN-02, PRN-05) |
| 3.2.5 | Attach selected services at frozen prices (D-26) |
| 3.2.6 | Report rejection reasons |
| 3.3 | Issue confirmation document and payment reference (sibling at level 1, reference only) |

**External entities:** Patient, Receptionist.

Data stores:

| Identifier | Name | Used by |
| --- | --- | --- |
| D2 | Patients, guardians and walk-in customers | 3.2.3 |
| D3 | Catalogs | 3.2.2, 3.2.4, 3.2.5 |
| D4 | Schedules | 3.2.2 |
| D5 | Appointments | 3.2.2, 3.2.3, 3.2.4 |
| D11 | Audit logs | 3.2.4 |
| D12 | Service requests and fulfillment history | 3.2.5 |

Data flows:

| # | From | To | Data (exact label) |
| --- | --- | --- | --- |
| 1 | 3.1 | 3.2.1 | chosen slot and services |
| 2 | 3.2.1 | 3.2.2 | request within the window |
| 3 | 3.2.2 | 3.2.3 | available slot |
| 4 | 3.2.3 | 3.2.4 | eligible request |
| 5 | 3.2.4 | 3.2.5 | reserved appointment, selected services |
| 6 | 3.2.5 | 3.3 | reserved appointment with services |
| 7 | D4 Schedules | 3.2.2 | working schedules, unavailability (revalidation) |
| 8 | D5 Appointments | 3.2.2 | doctor's reservations (overlap across four slots) |
| 9 | D2 Patients, guardians and walk-in customers | 3.2.3 | patient record |
| 10 | D5 Appointments | 3.2.3 | patient's pending appointments |
| 11 | D3 Catalogs | 3.2.4 | consultation price, consultation cancellation policy |
| 12 | D5 Appointments | 3.2.4 | slot recheck under lock (all four slots) |
| 13 | 3.2.4 | D5 Appointments | reservation: status 1, frozen data and shift, two-hour interval, payment deadline = created_at + 8 h |
| 14 | 3.2.4 | D11 Audit logs | status event: created |
| 15 | D3 Catalogs | 3.2.5 | service prices |
| 16 | 3.2.5 | D12 Service requests and fulfillment history | service requests added to the booking (frozen prices, D-26) |
| 17 | 3.2.1 | 3.2.6 | date outside 48 h to three months, or past |
| 18 | 3.2.2 | 3.2.6 | slot taken, outside the working schedule, or not four consecutive slots within one morning or afternoon shift |
| 19 | 3.2.3 | 3.2.6 | pending appointment with the same doctor |
| 20 | 3.2.4 | 3.2.6 | slot taken during confirmation |
| 21 | 3.2.6 | Patient | rejection reasons |
| 22 | 3.2.6 | Receptionist | rejection reasons |
| 23 | D3 Catalogs | 3.2.2 | shifts and 30-minute grid (D-32) |

## Style and notation

Gane and Sarson (D-29):

- **Process:** rounded rectangle divided by a horizontal line into an identification compartment on top (process number in bold: `0`, `1.0`–`9.0`, `3.1`–`3.8`, `3.2.1`–`3.2.6`) and a description compartment below (process name). White fill, dark outline.
- **External entity:** rectangle with a light gray fill and the entity name. An entity drawn more than once in the same diagram (to keep flows short) carries the Gane and Sarson duplicate mark, a short diagonal line across its lower-right corner, on every copy.
- **Data store:** open-ended rectangle, closed on the left and open on the right, with a left identifier compartment (`D1`–`D13`) separated by a vertical line, then the store name. A store drawn more than once carries the duplicate mark, an extra vertical line at the left end, on every copy.
- **Data flow:** solid directional arrow with its label next to it; the label names the data, never the action. No unlabeled arrow.
- **Sibling reference (level 2 only):** processes 3.1 and 3.3 drawn as dashed rounded rectangles in gray, marked "proceso hermano del nivel 1", only as source and destination of the flows that cross the boundary of 3.2.
- Each diagram includes a small legend of the symbols it uses and a one-line subtitle naming the notation and, for levels 1 and 2, the parent process.
- Monochrome; no decorative color, icons, gradients, or shadows. Decision and open-question marks (D-24 to D-49, P-09, P-21, P-24, P-25, P-28, P-30, P-32, P-33, P-34, PRN-13) stay inside the labels exactly as written.

## Format

- Artifact: one Claude Design canvas holding four artboards named exactly `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es`, and `dfd-level-2-p3-2-reservation-es`.
- Language: Spanish for every visible text (titles, subtitles, process names, entities, stores, flow labels, legends, notes). Identifiers stay as written (`D1`, `3.2.1`, `RN-01`, `created_at`).
- Canvas sizes (CSS px at 100 %): context about 2500 × 1250 (letter landscape when printed); level 0 up to about 4600 × 4400 (tabloid landscape when printed); level 1 about 2500 × 3450 (tabloid portrait); level 2 about 3000 × 2300 (letter landscape).
- Layout: entities on the left, processes in the middle, stores on the right; flows as straight horizontal or vertical segments; at level 0 each process may form its own band with copies of its entities and stores; at levels 1 and 2 the process-to-process flows run vertically between stacked process boxes.
- Legibility at 100 %: flow labels at least 13 px, entity and process names at least 15 px, titles at least 28 px; no label crosses a line or another label; no arrow crosses a box; nothing clipped at the artboard edge.
- Exports: none are imported into the repository unless the team accepts an artifact; an accepted export goes to `design/context-dfd/`.
- Editable sources: draw.io XML files of the four diagrams are kept in `espanol/diagramas/` (`dfd-context-es.xml`, `dfd-level-0-es.xml`, `dfd-level-1-p3-scheduling-es.xml`, `dfd-level-2-p3-2-reservation-es.xml`) as editable support derived from the Spanish tables (project owner request of 2026-10-22); the repository renders no image from them, and where they differ, this brief and `../diagrams/context-dfd.md` prevail.

## Constraints

- Do not add, remove, rename, merge, split, or reinterpret any process, entity, store, or flow, and do not change any label, number, or identifier. If something looks wrong, list it in a note outside the diagrams and draw it as written.
- The cashier has no flow to stores D6 or D7 or to processes 3.0 and 4.0 (D-04); reception's account flows reach only 1.0 (D-35); reception has no flow from D8 (D-33); the technician connects only to 8.0 (D-33); the e-mail delivery service connects only to 5.0, and no doctor flow initiates or retries a delivery (D-40); the Walk-in customer entity connects only to 6.0, and a walk-in service customer's record enters through the Receptionist (D-45); reception receives no result, clinical content, or refund, and the administrator's refund review carries administrative case data only, while the in-person conversation with the doctor is not a flow and is not drawn (D-42); free follow-up and replacement appointments never reach 3.3 or the online payment service (D-42, D-43).
- Fictional system; nothing is presented as implemented.

## Instructions for Claude Design

Input: only the Spanish brief `espanol/docs/briefs/context-dfd.md` (this file's mirror). Prompt: create one Spanish canvas with four artboards, `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es`, and `dfd-level-2-p3-2-reservation-es`, drawing each diagram from its tables in the brief in Gane and Sarson notation with the symbols, sizes, and legibility rules above; draw every process, entity, store, and flow exactly as listed, with the exact Spanish labels; state the parent process in the title of levels 1 and 2; add nothing, remove nothing, rename nothing; record any inconsistency found in the sources as a note on the canvas.

## Acceptance checklist

- [ ] Four artboards exist with the exact names, created from the Spanish brief, entirely in Spanish.
- [ ] Every process, entity, store, and flow of each table appears with its exact label; no extra element.
- [ ] Gane and Sarson symbols as specified, including duplicate marks on every repeated store or entity.
- [ ] Balancing holds against the three balancing tables in `../diagrams/context-dfd.md`.
- [ ] Legibility rules met at 100 %; no clipped or overlapping labels; no arrow crosses a box.
- [ ] Reviewed visually and semantically by the team (pending; an artifact is a review candidate until then).
- [ ] Readable inside the Spanish submission PDF (checked when the PDF exists).

## Result

2026-10-18, superseded: Graphviz PNG references were rendered by the retired `scripts/export_diagrams.py` and deleted the same day when the repository stopped rendering diagrams (the tracked ones are recoverable from Git history). A first Design canvas, https://claude.ai/artifact/FsbRe28N5F9Cf342FwZsap, held a Spanish context diagram drawn from the former DOT source rather than from the Spanish brief; it is not the M1 candidate.

2026-10-18, current review candidate: Claude Design artifact "Diagramas de flujo de datos (Gane y Sarson)", https://claude.ai/artifact/AmpFXj7CsyhaYv2js4MpUA, created from the Claude Code session with the Artifact tool's Design type and only the Spanish brief as input. Language: Spanish; the academic deliverable is intentionally produced in Spanish and no English artifact exists. Artboards: `dfd-context-es` (2128 × 1380 px), `dfd-level-0-es` (3728 × 3360 px; each process drawn as a band with marked copies of its entities and stores), `dfd-level-1-p3-scheduling-es` (1848 × 3960 px), `dfd-level-2-p3-2-reservation-es` (2408 × 2840 px), and an index board. It includes the D-31 e-mail delivery service and its flows. A text comparison of the artboards against the Spanish brief found every flow label exactly once (18, 87, 41, and 22 flows) with one arrow per flow; that checks content, not appearance. In this session "Claude Design" is the Design artifact type, laid out by Claude from the brief rather than by a separate designer. Status: not accepted; visual and semantic review by the team pending (notation, balancing, legibility, print size of level 0 and level 1); no export imported into the repository. The artifact is private until it is shared from its Share menu.

2026-10-18, update of the same artifact (version id 1792388176-8288): the doctor's flows 3 and 4 on `dfd-context-es` and 49, 52, 54, and 56 on `dfd-level-0-es` were relabeled from the Spanish brief for D-30 (consultation in progress with autosave, prescription entries, explicit closure, delivery retry, save and delivery states); no element, arrow, or other label changed. The text comparison against the Spanish brief again found every flow label exactly once (18, 87, 41, and 22). The new labels were not visually inspected. Status unchanged: not accepted; team review pending; no export imported.

2026-10-19, verification without changes (live 1792388176-8288): no decision recorded since the last update changes this diagram's content, so no artboard was edited. Checked: the live files equal the published sources; the canonical flow tables of `../diagrams/context-dfd.md` equal this brief's (168 rows); every flow label appears once with one arrow on each board (18, 87, 41, 22); no cashier flow touches consultation payments or refunds; reception's cashier-account flows reach only 1.0 and D1; the e-mail delivery service and the D-30 doctor flows are present. Legibility, checked geometrically from the board sources because the browser extension was not connected: no text overlaps another label or box, no label line is likely to overflow its box, and the smallest font is 13 px. Known limitation: the boards are 2128 × 1380 px (context) up to 3728 × 3360 px (level 0); placed on a single portrait page, their text would shrink to roughly 2–4 pt, so the report needs a landscape or multi-page layout or exported detail crops. Not visually inspected. Status: updated, pending the project owner's visual review; not accepted; no export imported.

2026-10-21, out of date (not re-commissioned): the text tables above were updated for D-32–D-41 (context 18 flows relabeled; level 0 now 109 flows with process 9.0 and store D13; level 1 now 44 flows; level 2 now 23 flows; the doctor's delivery-retry flow removed). The artifact https://claude.ai/artifact/AmpFXj7CsyhaYv2js4MpUA (version 1792388176-8288) predates D-32–D-41 and no longer matches this brief. Re-commissioning from the updated Spanish brief is pending and was not done in this update; no artifact was created or edited. Status: out of date; not accepted; no export imported.

2026-10-22, updated in place (version 16, version id 1792693057-966f): before this update the live canvas was version 1792691716-ee2a (the coordinator had read 1792651053-b60b earlier the same day; neither is recorded above, the last recorded being 1792388176-8288), and its boards still showed content older than D-32–D-41 (processes 1.0–8.0, stores D1–D12, shortened labels). The four DFD artboards of https://claude.ai/artifact/AmpFXj7CsyhaYv2js4MpUA were rebuilt in place from the tables of the Spanish brief by a layout script kept outside the repository (Claude laid them out through the Design artifact type; no separate designer), and the index board and the board frames in the canvas index were updated; no new canvas was created and no image was rendered in the repository. Boards: `dfd-context-es` 2528 × 1228 px (process 0, 9 entities, 18 flows, no stores); `dfd-level-0-es` 4608 × 3096 px (processes 1.0–9.0 as bands in two columns, stores D1–D13, 9 entities, 111 flows, every repeated entity and store marked as a copy); `dfd-level-1-p3-scheduling-es` 2528 × 3430 px (3.1–3.8, 8 stores, 3 entities, 54 flows); `dfd-level-2-p3-2-reservation-es` 2988 × 2274 px (3.2.1–3.2.6 with the dashed siblings 3.1 and 3.3, 6 stores, 2 entities, 23 flows); index board 1400 × 1040 px with the new counts and notes. Every flow is one straight arrow with its exact label; flow labels are 13 px, entity, store, and process names 15–16 px, and titles 30 px. Checked by script on the live files after publishing: the live files equal the files sent; each board has exactly one arrow and one label per flow row of this brief (18, 111, 54, 23), each label equal to the brief's text; each arrow starts on an edge of its source element and stops 1 px short of its target as the table states; every process, entity, and store of the tables is present and nothing else; repeated entities and stores carry the copy mark on every copy and single ones do not; balancing taken from the drawn endpoints holds (18 entity-direction pairs between the context and level 0, 17 boundary pairs at 3.0, 11 at 3.2); no element box overlaps another, no arrow crosses a box, a label, or another arrow, everything stays 64 px inside its board, and no text exceeds its box by a conservative character-width estimate. These checks are geometric, from the sources, not a rendering. Visual inspection was not possible: the Claude in Chrome extension was not connected after three attempts, so the boards have not been looked at in a browser. Editable draw.io XML sources are kept separately in `espanol/diagramas/` (produced by another agent and not checked here); this brief and `../diagrams/context-dfd.md` prevail. The live version later moved to 1792694678-bd9e with identical `project/` board files (only the Design type's runtime files changed), so 1792693057-966f remains the content version. Status: updated in place; team visual and semantic review pending; not accepted; no export imported; not yet included in any submitted PDF.

2026-11-02, out of date (not re-commissioned): the text tables above add the final prescription and its PDF to flows 2 and 60 under D-52, and the same labels were edited in `../../espanol/diagramas/dfd-context-es.xml` and `dfd-level-0-es.xml`. The Claude Design artifact was not updated and still shows the earlier labels of those flows.

2026-11-07, out of date (not re-commissioned): after the instructor's first review the text tables in `../diagrams/context-dfd.md` moved to v2.0 and the four draw.io sources in `../../espanol/diagramas/` were regenerated from them (context: 8 entities, 16 flows; level 0: 8 processes, 102 flows; level 1: 8 subprocesses, 51 flows; level 2: 5 subprocesses plus siblings 3.1 and 3.3, 20 flows), checked by script for balance, overlaps, flows crossing shapes, diagonal segments and flow crossings (none). The Claude Design artifact and the Content section of this brief were not updated and still show v1.1.

2026-11-07, out of date (not re-commissioned), structure change under D-53: the text tables in `../diagrams/context-dfd.md` moved to v2.1 with three diagrams (context as level 0, level 1 with processes 1.0–8.0, level 2 of process 3.0); the draw.io sources were renamed `../../espanol/diagramas/dfd-level-1-es.xml` (former level 0) and `../../espanol/diagramas/dfd-level-2-citas-es.xml` (former level 1 of 3.0), with their titles and the names of processes 2.0 (Maintain catalogs and schedules) and 8.0 (Manage logs and records) updated and every cell identifier kept; `dfd-level-2-p3-2-reservation-es.xml` was removed, and the checks of process 3.2 became the reservation validation rules table. Script checks on the three sources: valid XML, no duplicate identifiers or broken references, no overlapping shapes, flows over other shapes, diagonal segments, flow crossings, or D-/P-/RN- references in labels. The Content section of this brief still describes the earlier four-diagram set, and the Claude Design artifact was not updated.

2026-11-07, out of date (not re-commissioned), D-54–D-57: the text tables in `../diagrams/context-dfd.md` moved to v2.2 and the draw.io sources `../../espanol/diagramas/dfd-context-es.xml`, `dfd-level-1-es.xml`, and `dfd-level-2-citas-es.xml` were regenerated from them, keeping cell identifiers: services are booked only through 4.0, reception verifies identity at check-in, 5.0 records the consultation as the prescription and issues the optional service order, flows 47 and 66 of level 1 are withdrawn, flow 87 now reads the prescription folio and medication names from D8, and D10 is renamed Sales. Script checks: valid XML, no duplicate identifiers or broken references, no overlapping shapes, flows over other shapes, diagonal segments, or flow crossings, and balancing complete in both languages. The Claude Design artifact was not updated.
