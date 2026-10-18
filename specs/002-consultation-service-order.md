# SPEC-002 — Consultation with service order and pending payment order

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-10-17. Documents the workflow instructed by the project owner (D-25); nothing here is implemented or mocked up yet.

## Need and scope

During a scheduled, paid appointment the assigned doctor must verify the patient's identity, record the visit, issue the prescription, and indicate any additional services, so that the patient leaves with a prescription and one pending payment order that the cashier can collect without seeing clinical content. The observable results are a closed consultation (appointment Completed, RF-16), a prescription, a service order, a pending payment order, and later a finalized sale with its receipt.

In scope: the consultation interface (UI-D02), the service catalogs shown to the doctor, the creation of the service order and the pending payment order, the patient's view of the order (UI-P09), and the cashier's collection from the order (UI-K03). Out of scope: scheduling and prepayment (SPEC-001), online refunds, performing the services, stock replenishment, and sale incidents after collection.

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 3–5 (doctor functions, prescription fields, additional services, pharmacy, sales receipt).
- Requirements: RF-11, RF-12, RF-13, RF-14, RF-16, RF-19; RNF-03, RNF-04, RNF-08.
- Rules: RN-14, RN-16, RN-17, RN-18, RN-21, RN-22, RN-29, RN-30, RN-31; proposals PRN-03, PRN-11, PRN-14, PRN-15, PRN-16, used as labeled proposals.
- Decisions: D-04, D-09, D-24, D-25; open questions: P-06, P-08, P-12, P-18, P-19, P-20.
- Screens: UI-D02, UI-D03, UI-D04, UI-P09, UI-K01, UI-K03, UI-K04; brief `docs/briefs/consultation-workflow.md` (design pending).
- Data: `consultation`, `prescription`, `prescription_item`, `service`, `specialty_service`, `service_order`, `service_order_item`, `payment_order`, `payment_order_item`, `sale`, `sale_line` in `docs/07-data-model.md`.

## Actors, permissions, and data

- **Assigned doctor, connected to the hospital-network VPN (D-09):** opens the consultation within the clinical access window (D-24), records findings, diagnosis, treatment, and observations, issues the prescription, and indicates services. Only the appointment's doctor; no other doctor sees the record.
- **System:** at closure, issues the service order and the pending payment order with frozen prices and a folio, and writes the audit entries (RN-17).
- **Patient:** receives the prescription and the pending payment order, printed at the consultation and visible in UI-P09, and pays medications and services at the cashier if they choose to buy them (P-18).
- **Cashier, connected to the VPN:** finds the order by folio or patient name; sees folio, patient name and identifier, items, quantities, prices, total, and state; collects and issues the receipt. Never sees diagnosis, treatment, findings, prescription instructions, or the medical record (RN-31). Never collects the consultation fee (RN-22).
- **Receptionist:** no clinical content (RN-14); may cancel a pending order with a reason (PRN-16, P-19).
- **Data not exposed:** clinical text to the cashier or on the patient-facing order; card or payment-provider data anywhere in this workflow.

## Behavior

Preconditions: appointment in status 2 (paid), assigned doctor authenticated through the VPN, current instant within the clinical window.

1. The doctor opens the consultation. The interface shows the identity panel: patient name, birth date and age, sex, appointment folio, specialty, room, scheduled time, blood type, active allergies and conditions, and the latest weight and height (RF-11; UI-D02). The doctor confirms the identity before entering data.
2. The doctor records findings, weight, height, diagnosis, treatment, and observations. Diagnosis and treatment are required to close (RF-11).
3. The doctor issues the prescription: medications, as free text with an optional catalog link, and medical instructions per line (RF-12). The prescription is immutable once issued (PRN-14).
4. The doctor indicates additional services from two lists: general services and the services linked to the doctor's specialty (PRN-15; every candidate entry labeled as a proposal). Each indication becomes a service-order line with quantity and an optional clinical indication that stays in the clinical record.
5. The doctor closes the consultation. The system sets the appointment to Completed (RF-16), issues the service order, and issues one pending payment order: one line per indicated service and one line per prescribed medication that exists in the catalog, with the catalog price frozen, the folio, the patient name, and the total. Medication lines are marked optional until P-18 is decided (PRN-16). The consultation fee is never a line (RN-22). If there is nothing to pay, no payment order is issued.
6. The patient receives the printed prescription and payment order; UI-P09 shows the same order with its state.
7. At the cashier, the sale starts from the order: lines are copied as sale lines; optional medication lines may be removed at the patient's request; quantities are checked against stock (PRN-03); the cashier collects and finalizes the sale, which issues the receipt, decrements stock, and marks the order paid (RF-14; the D-24 draft and finalization rules apply).
8. Alternative cases: order not found or already paid (rejected with its state); order expired or canceled (rejected; a new order requires a new consultation, P-19); service inactive at collection (line rejected and reported to reception); price changed since issue (the order price holds, PRN-16); walk-in customer without an order (ordinary sale, RN-16); VPN absent (access denied without clinical content, RNF-03).

## Acceptance criteria

- CA-01: Given a paid appointment within the clinical window and the assigned doctor connected through the VPN, when the consultation opens, then the identity panel shows the patient's name and the appointment and medical-record data before any clinical entry is accepted.
- CA-02: Given a doctor who is not the appointment's doctor, or a request without VPN access, when the consultation is requested, then the server rejects it and returns no clinical content.
- CA-03: Given a consultation with two indicated services and a prescription with one catalog medication, when the doctor closes it, then the appointment is Completed, a service order with two lines exists, and one pending payment order exists with three lines, a folio, frozen prices, the total, and no consultation fee.
- CA-04: Given a pending payment order, when the cashier opens it, then the response contains folio, patient name and identifier, items, quantities, prices, total, and state, and contains no diagnosis, treatment, findings, prescription instructions, or medical-record fields.
- CA-05: Given a pending payment order with an optional medication line, when the cashier removes that line at the patient's request and finalizes the sale, then the receipt and the stock decrement reflect the remaining lines and the order is marked paid.
- CA-06: Given an order already paid, expired, or canceled, when the cashier tries to collect it, then the sale is rejected with the order's state and no stock changes.
- CA-07: Given a walk-in customer without an order, when the cashier sells a general service or a medication, then the sale completes as in RF-14 without requiring an order.
- CA-08: Given reception, when it requests a pending payment order or a service order, then it receives at most the order folio and state, never the lines' clinical indication.

## Technical plan and tasks

Pending until the stack is a recorded decision. Known elements: a stored procedure for consultation closure that issues both orders in one transaction with the audit insert; an order lookup for the cashier through a view that excludes every clinical column; and the sale finalization procedure extended to mark the order paid.

## Verification and result

Not verified: no mockup, simulation, or implementation exists. Design pending in `docs/briefs/consultation-workflow.md`. Open before implementation: P-18, P-19, P-20; P-06 for interrupted care; P-08 for prescription requirements on medication sales.
