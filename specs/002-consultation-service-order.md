# SPEC-002 — Consultation with service order and pending payment order

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-10-17, revised 2026-10-18. Documents the workflow instructed by the project owner (D-25, extended by D-26); nothing here is implemented or mocked up yet.

## Need and scope

During a scheduled, paid appointment the assigned doctor must verify the patient's identity, record the visit, issue the prescription, and request or record additional services, so that the patient leaves with a prescription and one in-hospital payment order that the cashier can collect without seeing clinical content. Services are either requested for later performance (payment before the service) or recorded as performed in the room (service before payment); a performed service is a mandatory charge. The observable results are a closed consultation (appointment Completed, RF-16), a prescription, a service order with one service request per service, a pending payment order, the fulfillment records, and later a finalized sale with its receipt.

In scope: the consultation interface (UI-D02), the catalogs shown to the doctor, the creation of the service order, the service requests and the payment order, the doctor's fulfillment screen (UI-D07), the patient's view of the order (UI-P09), the cashier's collection from the order (UI-K03), and the unpaid-after-performance incident. Out of scope: scheduling and prepayment (SPEC-001), services added to a booking and service-only bookings (SPEC-003), online refunds, stock replenishment, and sale incidents after collection.

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 3–5 (doctor functions, prescription fields, additional services, pharmacy, sales receipt).
- Requirements: RF-11, RF-12, RF-13, RF-14, RF-16, RF-19, RF-22, RF-23; RNF-03, RNF-04, RNF-08.
- Rules: RN-14, RN-16, RN-17, RN-18, RN-21, RN-22, RN-29, RN-30, RN-31, RN-32, RN-33, RN-34, RN-36, RN-37, RN-38, RN-39; proposals PRN-03, PRN-11, PRN-14, PRN-16, PRN-17, PRN-18, used as labeled proposals.
- Decisions: D-04, D-09, D-24, D-25, D-26; open questions: P-06, P-08, P-12, P-19, P-21, P-23, P-24.
- Screens: UI-D02, UI-D03, UI-D04, UI-D07, UI-P09, UI-P11, UI-K01, UI-K03, UI-K04, UI-A07; brief `docs/briefs/consultation-workflow.md` (design pending).
- Data: `consultation`, `prescription`, `prescription_item`, `service`, `specialty_service`, `service_order`, `service_request`, `service_request_log`, `service_payment_incident`, `payment_order`, `payment_order_item`, `sale`, `sale_line` in `docs/07-data-model.md`.

## Actors, permissions, and data

- **Assigned doctor, connected to the hospital-network VPN (D-09):** opens the consultation within the clinical access window (D-24), verifies identity, records findings, measurements, diagnosis, treatment, observations, and outcome, issues the prescription, requests or records services, and may perform and record a service they are authorized to perform. Only the appointment's doctor; the doctor never collects money (RN-29).
- **Service performer (role open, P-21):** performs a requested service later and records start, completion, location, and outcome; modeled as a generic employee reference until P-21 is decided (PRN-17).
- **System:** at closure, issues the service order, one service request per service, and the pending payment order with frozen prices and a folio, copies every prescribed medication as an optional line (RN-34), and writes the audit and history entries (RN-17; RN-39).
- **Patient:** receives the prescription and the payment order, printed at the consultation and visible in UI-P09; pays the mandatory service lines and the medications they choose at the cashier during the visit.
- **Cashier, connected to the VPN:** finds the order by folio or patient name; sees folio, patient name and identifier, items (medication name, presentation, unit; service name), quantities, prices, total, and state; collects every mandatory line and the chosen medications; issues the receipt. Never sees diagnosis, treatment, findings, dosage instructions, or the medical record (RN-31). Never collects the consultation fee or a prepaid service (RN-22; RN-33).
- **Receptionist:** no clinical content (RN-14); may cancel a pending order only when none of its lines was performed (PRN-16, P-19).
- **Administrator:** reviews unpaid-after-performance incidents and repeated `Servicio personalizado` descriptions (UI-A07).
- **Data not exposed:** clinical text to the cashier or on the patient-facing order; card or payment-provider data anywhere in this workflow.

## Behavior

Preconditions: appointment in status 2 (paid), assigned doctor authenticated through the VPN, current instant within the clinical window.

1. The doctor opens the consultation. The interface loads the patient's name, the appointment data, and the permitted clinical information (birth date and age, sex, folio, specialty, room, scheduled time, blood type, active allergies and conditions, latest weight and height) and requires an explicit identity-verification action before any entry (RF-11; UI-D02).
2. The doctor records findings, measurements, diagnosis, treatment, observations, and the consultation outcome. Diagnosis, treatment, and outcome are required to close (RF-11).
3. The doctor issues the prescription: medications, as free text with an optional catalog link, and medical instructions per line (RF-12). The prescription is immutable once issued (PRN-14).
4. The doctor adds services from the general catalog and the catalog of their specialty, in one of two modes: **request** a service to be performed later (payment before the service, for example radiography or Holter monitoring) or **record** a service already performed in the room (service before payment, for example an injection or wound care). Each becomes a service request with quantity, frozen price, payment timing, an optional clinical indication that never leaves the clinical record, and, for `Servicio personalizado`, a required description and reason and the central fixed price (RN-37; P-23). While the consultation is open the doctor may remove a request entered by mistake.
5. The doctor closes the consultation. The system sets the appointment to Completed (RF-16), issues the service order, and issues one pending payment order payable during the visit: one mandatory line per performed service, one line per requested service with payment before the service, and one optional line per prescribed medication that exists in the catalog (automatic, RN-34), with catalog prices frozen (RN-33), the folio, the patient name and identifier, the total, the payment state, and the issue time. Services already prepaid online (SPEC-003 or a booking with services) are excluded. The consultation fee is never a line (RN-22). If there is nothing to pay, no payment order is issued.
6. The patient receives the printed prescription and payment order; UI-P09 shows the same order with its state, and UI-P11 shows each service with its payment and fulfillment state.
7. At the cashier, the sale starts from the order: lines are copied as sale lines; optional medication lines may be removed at the patient's request without touching the prescription; mandatory lines cannot be removed; quantities are checked against stock (PRN-03); the cashier collects and finalizes the sale, which issues the receipt, decrements stock, marks the order paid, and marks each service request paid through the cashier channel (RF-14; D-24 draft and finalization rules apply).
8. Requested services are performed later at the hospital: the performer records start, completion, location, and outcome; the request moves through the lifecycle of RN-39 and every change is logged. After fulfillment, a correction appends actor, reason, and timestamp and preserves the original.
9. Alternative cases: order not found or already paid (rejected with its state); the patient leaves without paying an order that has a performed-service line (the order becomes unpaid after performance and a service-payment incident is recorded for the administrator, RN-32); service inactive at collection (line rejected and reported to reception); price changed since issue (the order price holds, RN-33); walk-in customer without an order (ordinary sale, RN-16/RN-36); VPN absent (access denied without clinical content, RNF-03); unperformed, unpaid requested services past the proposed validity (P-19).

## Acceptance criteria

- CA-01: Given a paid appointment within the clinical window and the assigned doctor connected through the VPN, when the consultation opens, then the identity panel shows the patient's name and the appointment and medical-record data, and no clinical entry is accepted until the doctor confirms the identity.
- CA-02: Given a doctor who is not the appointment's doctor, or a request without VPN access, when the consultation is requested, then the server rejects it and returns no clinical content.
- CA-03: Given a consultation with one service recorded as performed, one service requested for later, and a prescription with one catalog medication, when the doctor closes it, then the appointment is Completed, the service order has two service requests with frozen prices and the right payment timing, and one pending payment order exists with one mandatory line, one line for the requested service, one optional medication line, a folio, the total, and no consultation fee.
- CA-04: Given a pending payment order, when the cashier opens it, then the response contains folio, patient name and identifier, items (medication name, presentation, unit; service name), quantities, prices, total, and state, and contains no diagnosis, treatment, findings, dosage instructions, or medical-record fields.
- CA-05: Given a pending payment order with an optional medication line, when the cashier removes that line at the patient's request and finalizes the sale, then the receipt and the stock decrement reflect the remaining lines, the prescription is unchanged, and the order is marked paid.
- CA-06: Given a pending payment order with a mandatory performed-service line, when the cashier tries to remove that line, then the system refuses and the line stays on the order.
- CA-07: Given an order already paid, expired, or canceled, when the cashier tries to collect it, then the sale is rejected with the order's state and no stock changes.
- CA-08: Given a walk-in customer without an order, when the cashier sells a general service or a medication, then the sale completes as in RF-14 and, for a service, a service request with origin walk-in sale is created for fulfillment.
- CA-09: Given a pending order with a performed-service line and a visit that ends without collection, when the system closes the visit, then the order state is unpaid after performance, a service-payment incident exists with service, patient, amount, performer, timestamps, and reason, and nothing was removed or written off.
- CA-10: Given the doctor selects `Servicio personalizado`, when they try to save it without a description or a reason, or with a price different from the central configuration, then the request is rejected; with both texts it is saved at the configured price.
- CA-11: Given a performed service, when the doctor corrects its record afterwards, then the original values are preserved and a history entry with actor, reason, and timestamp is appended.
- CA-12: Given reception, when it requests a pending payment order or a service order, then it receives at most the order folio, state, and schedule, never the clinical indication.

## Technical plan and tasks

Pending until the stack is a recorded decision. Known elements: a stored procedure for consultation closure that issues the service order, the service requests, and the payment order in one transaction with the audit insert; an order lookup for the cashier through a view that excludes every clinical column; the sale finalization procedure extended to mark the order and its service requests paid; an end-of-visit procedure that records service-payment incidents; and insert-only history through the same procedures.

## Verification and result

Not verified: no mockup, simulation, or implementation exists. Design pending in `docs/briefs/consultation-workflow.md`. Open before implementation: P-19 (validity of unperformed, unpaid requests), P-21 (performer role), P-23 (custom-service price), P-24 (scheduling resources); P-06 for interrupted care; P-08 for prescription requirements on medication sales.
