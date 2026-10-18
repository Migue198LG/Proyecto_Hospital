# Context and data-flow diagrams (levels 0, 1, and 2)

Status: draft v0.4, 2026-10-18 (service bookings, fulfillment process 8.0, store D12, and the service performer added under D-26; account event flow under D-27). Sources for the first-assessment context diagrams (S2). The diagrams use Yourdon-DeMarco notation: processes are circles, external entities are rectangles, data stores are two parallel lines, and every flow is a labeled arrow. Sources are Graphviz DOT blocks; `../../scripts/export_diagrams.py` renders them to `exports/<lang>/diagrams/`. The system described is the fictional case of `../01-problem-statement.md`; flows marked (D-24) follow the adopted review corrections, flows marked (proposed) depend on open questions, and nothing here is implemented.

## Conventions

| Symbol | Meaning | Numbering |
| --- | --- | --- |
| Circle | Process that transforms data | `0` for the whole system, `1.0`–`8.0` at level 1, `3.1`–`3.7` at level 2 |
| Rectangle | External entity (person or system outside the boundary) | Name only |
| Two parallel lines | Data store | `D1`–`D12`, mapped to tables below |
| Labeled arrow | Data flow; the label names the data, not the action | — |

The online payment service is an external entity under D-04; whether the academic demonstration uses a real provider or an explicitly labeled simulator is open in P-01 (IQ-03). The walk-in customer buys through the cashier and appears as an external entity because the source allows sales to people without patient registration (RN-16). Whether the context diagram counts as level 0 is confirmed with the instructor (IQ-01). The service performer is an external entity for the data it provides (performed service, outcome); it is not a sixth application role, and who it is remains open (P-21).

## Level 0: context diagram

```dot
// export: dfd-level-0 xd
digraph dfd_level_0 {
  graph [rankdir=LR, fontname="Helvetica", nodesep=0.7, ranksep=1.6, pad=0.4, splines=true];
  node  [fontname="Helvetica", fontsize=11];
  edge  [fontname="Helvetica", fontsize=9, arrowsize=0.7];

  patient  [shape=box, label="Patient"];
  doctor   [shape=box, label="Doctor"];
  customer [shape=box, label="Walk-in customer"];
  reception [shape=box, label="Receptionist"];
  cashier  [shape=box, label="Cashier"];
  admin    [shape=box, label="Administrator"];
  provider [shape=box, label="Online payment service\n(provider or labeled simulator, P-01)"];
  performer [shape=box, label="Service performer\n(employee; role open, P-21)"];

  sys [shape=circle, fixedsize=true, width=2.6, label="0\nHospital management\nsystem"];

  patient -> sys [label="registration data, appointment request,\nservice selection, service-only booking,\ncancellation, payment status query"];
  sys -> patient [label="confirmation document and payment reference,\nappointment, payment and refund status,\npending payment order (D-25),\nservice status (D-26)"];
  doctor -> sys [label="consultation record, prescription,\nclinical correction, cancellation request"];
  sys -> doctor [label="own schedule, patient clinical data\nwithin the access window"];
  customer -> sys [label="items requested and payment\n(through the cashier)"];
  sys -> customer [label="sales receipt"];
  performer -> sys [label="performed service, start and\ncompletion, outcome, evidence"];
  sys -> performer [label="paid or scheduled services\nto perform"];

  reception -> sys [label="patient, doctor and receptionist registrations,\nbookings and cancellations on behalf, approvals,\noutcome resolutions, schedule changes"];
  sys -> reception [label="general schedule, follow-up queue,\naudit log entries"];
  cashier -> sys [label="sale lines and collected payment,\nsale incident"];
  sys -> cashier [label="pending payment orders (sale data only),\nprices, stock, sales receipt"];
  admin -> sys [label="catalogs, accounts and roles,\nstock entries, incident review"];
  sys -> admin [label="audit log entries,\nsale incidents"];
  provider -> sys [label="payment notification (reference, amount,\nprovider payment time, transaction id),\nrefund result"];
  sys -> provider [label="payment reference issued,\nrefund request"];
}
```

## Level 1: main processes and data stores

```dot
// export: dfd-level-1 xd
digraph dfd_level_1 {
  graph [rankdir=LR, fontname="Helvetica", nodesep=0.5, ranksep=2.6, pad=0.4, splines=true];
  node  [fontname="Helvetica", fontsize=10];
  edge  [fontname="Helvetica", fontsize=8, arrowsize=0.6];

  // External entities xd
  node [shape=box];
  patient [label="Patient"]; doctor [label="Doctor"]; reception [label="Receptionist"];
  cashier [label="Cashier"]; customer [label="Walk-in customer"]; admin [label="Administrator"];
  provider [label="Online payment service"]; performer [label="Service performer\n(role open, P-21)"];
  { rank=min; patient; doctor; reception; cashier; customer; admin; provider; performer; }

  // Processes xd
  node [shape=circle, fixedsize=true, width=1.45];
  p1 [label="1.0\nManage access\nand accounts"];
  p2 [label="2.0\nMaintain catalogs\nand schedules"];
  p3 [label="3.0\nSchedule appointments\nand services, verify\nonline prepayment"];
  p4 [label="4.0\nManage cancellations,\noutcomes and online\nrefunds"];
  p5 [label="5.0\nAttend consultations\nand issue\nprescriptions"];
  p6 [label="6.0\nSell medications\nand services\n(cashier)"];
  p7 [label="7.0\nRecord and query\naudit logs"];
  p8 [label="8.0\nFulfill services\nand record\nhistory"];

  // Data stores xd
  node [shape=plaintext, fixedsize=false];
  d1  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D1</B> accounts and employees</TD></TR></TABLE>>];
  d2  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D2</B> patients</TD></TR></TABLE>>];
  d3  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D3</B> catalogs</TD></TR></TABLE>>];
  d4  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D4</B> schedules</TD></TR></TABLE>>];
  d5  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D5</B> appointments</TD></TR></TABLE>>];
  d6  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D6</B> payment references and provider events</TD></TR></TABLE>>];
  d7  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D7</B> refund requests</TD></TR></TABLE>>];
  d8  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D8</B> clinical records</TD></TR></TABLE>>];
  d9  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D9</B> medications and stock movements</TD></TR></TABLE>>];
  d10 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D10</B> sales</TD></TR></TABLE>>];
  d11 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D11</B> audit logs</TD></TR></TABLE>>];
  d12 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D12</B> service requests and fulfillment history</TD></TR></TABLE>>];
  { rank=max; d1; d2; d3; d4; d5; d6; d7; d8; d9; d10; d11; d12; }

  // 1.0 access and accounts xd
  patient -> p1 [label="registration data, credentials"];
  reception -> p1 [label="patient, doctor and\nreceptionist registrations"];
  admin -> p1 [label="accounts, roles,\ndeactivations"];
  p1 -> d1 [label="account and employee data"];
  d1 -> p1 [label="login identifier, credential hash,\nrole and account state"];
  p1 -> d11 [label="account events:\nidentifier issuance, state, logins (D-27)"];
  p1 -> d2 [label="patient registered"];
  p1 -> patient [label="access by role"];

  // 2.0 catalogs and schedules xd
  admin -> p2 [label="catalog updates, service flags\nand mappings, stock entries"];
  reception -> p2 [label="schedule blocks,\nunavailability"];
  p2 -> d3 [label="specialties, rooms,\nservices, prices"];
  p2 -> d4 [label="schedule blocks"];
  d5 -> p2 [label="future appointments\n(change validation)"];
  p2 -> d9 [label="stock movements"];

  // 3.0 scheduling and online prepayment xd
  patient -> p3 [label="appointment request,\nservice selection,\nservice-only booking"];
  reception -> p3 [label="booking on behalf"];
  d2 -> p3 [label="patient, pending appointments"];
  d3 -> p3 [label="specialties, costs, rooms,\nonline-bookable services"];
  d4 -> p3 [label="working schedules"];
  d5 -> p3 [label="occupied slots"];
  p3 -> d5 [label="reservation, payment deadline,\nstatus 1/2/3"];
  p3 -> d6 [label="payment reference,\nprovider events"];
  d6 -> p3 [label="matched payment"];
  p3 -> d7 [label="unapplied verified payment\nfor refund (D-24)"];
  p3 -> provider [label="payment reference issued"];
  provider -> p3 [label="payment notification"];
  p3 -> patient [label="confirmation document,\npayment reference, payment status,\nservice booking status"];
  p3 -> d12 [label="service requests from bookings,\nprepaid mark on verification (D-26)"];
  p3 -> d11 [label="appointment status events"];

  // 4.0 cancellations, outcomes, refunds xd
  patient -> p4 [label="cancellation"];
  doctor -> p4 [label="cancellation request"];
  reception -> p4 [label="approval, cancellation on behalf,\noutcome resolution"];
  d5 -> p4 [label="appointment, frozen start,\npayment"];
  p4 -> d5 [label="status 4/5/7,\ncancellation data"];
  p4 -> d7 [label="refund entitlement"];
  d7 -> p4 [label="refund state"];
  p4 -> provider [label="refund request"];
  provider -> p4 [label="refund result"];
  p4 -> patient [label="cancellation and\nrefund status"];
  p4 -> reception [label="follow-up queue (D-24)"];
  p4 -> d11 [label="appointment status events"];

  // 5.0 consultations and prescriptions xd
  doctor -> p5 [label="consultation record, prescription,\nservice request, performed service,\nclinical correction"];
  d5 -> p5 [label="paid appointment,\naccess window"];
  d2 -> p5 [label="patient data"];
  d8 -> p5 [label="medical record"];
  p5 -> d8 [label="consultation, prescription,\nservice order, clinical versions"];
  p5 -> d5 [label="status 6 completed"];
  p5 -> doctor [label="schedule, clinical data\nwithin the window"];
  p5 -> d11 [label="consultation history events"];
  d3 -> p5 [label="service catalog\n(general and specialty)"];
  p5 -> d10 [label="pending in-hospital payment order\n(D-25, D-26)"];
  p5 -> d12 [label="service requests,\nperformed services"];
  p5 -> patient [label="pending payment order\n(folio, items, total)"];
  d10 -> p6 [label="pending payment order\n(sale data only)"];
  d12 -> p6 [label="mandatory service lines,\nprepaid marks, prescription flag"];
  p6 -> d12 [label="cashier payment link,\nwalk-in service request"];

  // 6.0 sales xd
  customer -> p6 [label="items and payment\n(through the cashier)"];
  cashier -> p6 [label="sale lines, collected payment,\nincident report"];
  d3 -> p6 [label="services and prices"];
  d9 -> p6 [label="medication price and stock"];
  p6 -> d9 [label="stock decrement"];
  d2 -> p6 [label="registered patient name"];
  p6 -> d10 [label="sale, receipt, incident"];
  p6 -> cashier [label="receipt, prices, stock"];
  p6 -> customer [label="sales receipt"];
  p6 -> admin [label="sale incidents\nfor review (D-24)"];

  // 7.0 audit logs xd
  reception -> p7 [label="audit query"];
  admin -> p7 [label="audit query"];
  d11 -> p7 [label="log entries"];
  p7 -> reception [label="log entries\n(metadata only)"];
  p7 -> admin [label="log entries"];

  // 8.0 service fulfillment xd
  performer -> p8 [label="performed service, start and\ncompletion, outcome, evidence"];
  d12 -> p8 [label="paid, ready or\nscheduled services"];
  p8 -> d12 [label="fulfillment state, corrections,\ninsert-only history"];
  p8 -> performer [label="services to perform"];
  p8 -> patient [label="service status"];
  p8 -> admin [label="unpaid-after-performance incidents,\ncustom-service reviews"];
}
```

## Level 2: decomposition of 3.0 (scheduling, service selection, and online prepayment)

```dot
// export: dfd-level-2-scheduling xd
digraph dfd_level_2_scheduling {
  graph [rankdir=LR, fontname="Helvetica", nodesep=0.55, ranksep=2.2, pad=0.4, splines=true];
  node  [fontname="Helvetica", fontsize=10];
  edge  [fontname="Helvetica", fontsize=8, arrowsize=0.6];

  node [shape=box];
  patient [label="Patient"]; reception [label="Receptionist"]; provider [label="Online payment service"];
  { rank=min; patient; reception; provider; }

  node [shape=circle, fixedsize=true, width=1.45];
  p31 [label="3.1\nSelect specialty,\ndoctor, date, slot\nand services"];
  p32 [label="3.2\nValidate rules\nand reserve slot"];
  p33 [label="3.3\nIssue confirmation\ndocument and\npayment reference"];
  p34 [label="3.4\nReceive and verify\nprovider\nnotification"];
  p35 [label="3.5\nExpire unpaid\nappointments\n(time-triggered)"];
  p36 [label="3.6\nPark late or\nunmatched events\nfor follow-up"];
  p37 [label="3.7\nBook services\nonly (no\nconsultation)"];

  node [shape=plaintext, fixedsize=false];
  d2  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D2</B> patients</TD></TR></TABLE>>];
  d3  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D3</B> catalogs</TD></TR></TABLE>>];
  d4  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D4</B> schedules</TD></TR></TABLE>>];
  d5  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D5</B> appointments</TD></TR></TABLE>>];
  d6  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D6</B> payment references and provider events</TD></TR></TABLE>>];
  d7  [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D7</B> refund requests</TD></TR></TABLE>>];
  d11 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D11</B> audit logs</TD></TR></TABLE>>];
  d12 [label=<<TABLE BORDER="0" CELLBORDER="1" CELLSPACING="0" CELLPADDING="5"><TR><TD SIDES="TB"><B>D12</B> service requests and fulfillment history</TD></TR></TABLE>>];
  { rank=max; d2; d3; d4; d5; d6; d7; d11; d12; }

  // 3.1 selection xd
  patient -> p31 [label="appointment request\n(specialty, doctor, date, slot,\noptional services)"];
  reception -> p31 [label="booking on behalf"];
  d3 -> p31 [label="specialties, costs, rooms,\nonline-bookable services"];
  d4 -> p31 [label="working schedules,\nunavailability"];
  d5 -> p31 [label="occupied slots"];
  p31 -> patient [label="available dates and slots"];
  p31 -> p32 [label="chosen slot"];

  // 3.2 validation and reservation xd
  d2 -> p32 [label="patient, pending appointments"];
  d5 -> p32 [label="current reservations\n(atomic check)"];
  p32 -> d5 [label="reservation: status 1, frozen data,\npayment deadline = created_at + 8 h"];
  p32 -> d12 [label="service requests added to the booking\n(frozen prices, D-26)"];
  p32 -> d11 [label="status event: created"];
  p32 -> patient [label="rejection reasons"];
  p32 -> p33 [label="reserved appointment"];

  // 3.3 confirmation document and payment reference xd
  p33 -> d6 [label="payment reference issued\n(fee plus services, or services only)"];
  p33 -> patient [label="confirmation document\nand payment reference"];
  p33 -> provider [label="payment reference issued (P-01)"];

  // 3.4 provider notification xd
  provider -> p34 [label="payment notification"];
  p34 -> d6 [label="provider event: dedup key,\nprovider payment time,\nverification time, match result"];
  d6 -> p34 [label="payment reference, prior events"];
  d5 -> p34 [label="reservation and deadline"];
  p34 -> d5 [label="status 2 when verified\nat or before the deadline (D-24)"];
  p34 -> d12 [label="services marked prepaid,\nbooking paid (D-26)"];
  p34 -> d11 [label="status event: paid"];
  p34 -> patient [label="payment status"];
  p34 -> p36 [label="late, duplicate or\nunmatched event"];

  // 3.5 expiration xd
  d5 -> p35 [label="status 1 past deadline"];
  p35 -> d5 [label="status 3, slot released\n(now > deadline, D-24)"];
  p35 -> d11 [label="status event: expired"];

  // 3.6 follow-up xd
  p36 -> d6 [label="match result, resolver,\nresolution time, outcome (D-24)"];
  p36 -> d7 [label="unapplied verified payment\nfor online refund"];

  // 3.7 service-only booking xd
  patient -> p37 [label="service-only booking\n(services, date and time)"];
  d3 -> p37 [label="online-bookable services,\nscheduling flag"];
  p37 -> d12 [label="service booking and\nservice requests (P-22)"];
  p37 -> patient [label="booking folio"];
  p37 -> p33 [label="service booking to charge"];
}
```

## Balancing between levels

Every flow that touches process 3.0 at level 1 appears at level 2 with the same label or split into named parts; level 2 introduces no new external entity. Internal flows between 3.x processes do not appear at level 1.

| Level-1 flow at 3.0 | Level-2 flows |
| --- | --- |
| Patient → appointment request, service selection, service-only booking | Patient → 3.1 appointment request with optional services; 3.1 → 3.2 chosen slot; Patient → 3.7 service-only booking |
| Receptionist → booking on behalf | Receptionist → 3.1 booking on behalf |
| D2 → patient, pending appointments | D2 → 3.2 |
| D3 → specialties, costs, rooms, online-bookable services | D3 → 3.1; D3 → 3.7 |
| D4 → working schedules | D4 → 3.1 |
| D5 → occupied slots | D5 → 3.1 occupied slots; D5 → 3.2 current reservations; D5 → 3.4 reservation and deadline; D5 → 3.5 status 1 past deadline |
| 3.0 → D5 reservation, payment deadline, status 1/2/3 | 3.2 → D5 status 1; 3.4 → D5 status 2; 3.5 → D5 status 3 |
| 3.0 → D6 payment reference, provider events | 3.3 → D6 payment reference (fee plus services, or services only); 3.4 → D6 provider event; 3.6 → D6 match result and resolution |
| 3.0 → D12 service requests from bookings, prepaid mark | 3.2 → D12 services added to the booking; 3.7 → D12 service booking and requests; 3.4 → D12 prepaid mark |
| D6 → matched payment | D6 → 3.4 payment reference, prior events |
| 3.0 → D7 unapplied verified payment for refund | 3.6 → D7 |
| 3.0 → Online payment service: payment reference issued | 3.3 → provider |
| Online payment service → payment notification | provider → 3.4 |
| 3.0 → Patient: confirmation document, payment reference, payment status, service booking status | 3.1 → available dates and slots; 3.2 → rejection reasons; 3.3 → confirmation document and payment reference; 3.4 → payment status; 3.7 → booking folio |
| 3.0 → D11 appointment status events | 3.2, 3.4, 3.5 → D11 |

The refund itself (request to the provider, result, patient status) belongs to 4.0 and is not repeated at level 2; 3.6 only records the entitlement to refund an unapplied payment.

## Data stores and model tables

Stores group the tables of `../07-data-model.md`. `medication` appears in D3 for its catalog data and in D9 for its stock balance.

| Store | Tables |
| --- | --- |
| D1 accounts and employees | `role`, `user_account`, `employee`, `doctor` |
| D2 patients | `patient` |
| D3 catalogs | `specialty`, `consultation_room`, `service`, `specialty_service`, `medication` (catalog data), `cancellation_policy`, `appointment_status` |
| D4 schedules | `schedule_block`, `doctor_unavailability` |
| D5 appointments | `appointment`, `cancellation_request` |
| D6 payment references and provider events | `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `guardian_access_grant` |
| D7 refund requests | `refund_request` |
| D8 clinical records | `medical_record`, `patient_allergy`, `patient_condition`, `consultation`, `consultation_addendum`, `prescription`, `prescription_item`, `service_order` |
| D9 medications and stock movements | `medication` (stock balance), `stock_movement` |
| D10 sales | `payment_order`, `payment_order_item` (D-25; the cashier reads only these from the consultation), `sale`, `sale_line`, `sale_incident` |
| D11 audit logs | `appointment_status_log`, `consultation_history_log`, `account_event_log` (D-27) |
| D12 service requests and fulfillment history | `service_booking`, `service_request`, `service_request_log`, `service_payment_incident` (D-26) |
