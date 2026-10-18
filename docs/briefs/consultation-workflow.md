# Brief: consultation workflow screens

Status: draft v0.2, 2026-10-18 (extended for D-26). Producer: Claude Design. Result: pending; no design has been produced.

## Purpose

Design the screens of the consultation workflow decided in D-25 and D-26 and specified in SPEC-002: the doctor's consultation interface (UI-D02) with mandatory identity verification, clinical entry, prescription, and services requested or recorded; the doctor's fulfillment screen (UI-D07); the patient's in-hospital payment order (UI-P09) and services view (UI-P11); the cashier's sale from an order (UI-K03) with the queue on the cashier home (UI-K01); and the administrator's catalog, incidents, and custom-service review (UI-A07). Readers: the team, to review the workflow before any implementation. Not a deliverable of the first academic submission.

## Content

1. UI-D02 Consultation, four zones. Identity panel: patient name, age, sex, appointment folio, specialty, room, time, blood type, active allergies and conditions, latest weight and height, and an explicit "identidad verificada" action that unlocks the rest. Clinical entry: findings, measurements, diagnosis, treatment, observations, consultation outcome, and prescription lines (medication, instructions). Services: two modes, "solicitar" (performed later, payment before the service) and "registrar realizado" (performed in the room, mandatory charge), from the general list (injection, vaccination, wound care, blood test, `Servicio personalizado`) and the doctor's specialty list from the catalog in `docs/03-business-rules.md`; quantity, optional clinical indication, and for `Servicio personalizado` a required description and reason with the price shown as fixed and not editable. Closure summary: the service order and the in-hospital payment order, with mandatory lines, optional prescribed-medication lines (automatic), prepaid services marked, and no consultation-fee line.
2. UI-D07 Services of my consultations: list by consultation with request, payment, and fulfillment states; mark a service the doctor performed as in progress or performed with start, completion, location, outcome; correction after fulfillment shown as an appended note with reason.
3. UI-P09 In-hospital payment order: folio, patient name and identifier, mandatory and optional lines, quantities, prices, total, payment state, issue time; print version; item names only. UI-P11 My services: each service with origin, payment status and channel, prepaid mark, date and place, fulfillment state.
4. UI-K03 Sale from an order: search by folio or patient name; mandatory lines locked, optional medication lines removable; prepaid services shown as paid and not chargeable; prescription-verification prompt when a service supplies a prescription medication; stock check; collection; receipt. UI-K01 shows the queue of unpaid orders and the incidents recorded at end of visit. The walk-in sale without an order stays reachable (RN-16).
5. UI-A07 Catalog maintenance (names, descriptions, activation, prices, online availability, specialty mappings, scheduling and payment-before flags, custom-service fixed price) and review of service-payment incidents and repeated custom descriptions.
6. States: consultation outside the clinical window, VPN absent, identity not confirmed, specialty catalog empty, inactive service, custom service without description or reason, order not found, already paid, expired or canceled, mandatory line removal refused, insufficient stock, prescription required, unpaid-after-performance incident, correction after fulfillment.

## Style and notation

Low-fidelity wireframes in Spanish, consistent with `role-navigation-map.md`: restrained, operational content first, text labels for states. Doctor views for computer and tablet; cashier and administrator views for computer; the patient's order and services for mobile and computer. Fictional data and the working name.

## Format

Claude Design artifact, or its exported HTML/PNG under `design/consultation-workflow/` when brought into the repository; decisions and questions recorded in the Result section and then in the owner documents.

## Constraints

Confirmed: D-04 (consultation prepaid online), D-09 (VPN for consultation functions), D-24 (clinical window, addenda), D-25 and D-26 (this workflow); RN-14, RN-22, RN-29 to RN-39. Shown as proposals: PRN-16 (validity of unperformed, unpaid requests), PRN-17 (generic employee performer), PRN-18 (scheduling grid). Open: P-19, P-21, P-23 (custom-service price: show "precio fijo por definir", never an amount), P-24. The cashier and administrator screens contain no diagnosis, treatment, findings, dosage instructions, or medical-record data; a reviewer must be able to confirm it by looking. The doctor never collects money. No rescheduling and no cashier consultation payments. Nothing in the design implies implementation.

## Instructions for Claude Design

Attach `docs/00-context.md`, `docs/03-business-rules.md` (service lifecycle, permissions matrix, and the catalog), `docs/04-view-design.md`, `specs/002-consultation-service-order.md`, and this brief. When the design is created from a Claude Code session, Claude reads those files directly. Prompt:

```text
Design low-fidelity wireframes in Spanish for the consultation workflow of an academic hospital management system (SPEC-002, decisions D-25 and D-26). Read the attached documents; distinguish confirmed decisions from proposals and open questions, and keep the UI identifiers.

Screens: (1) UI-D02 Consulta, computer and tablet: identity panel (patient name, age, sex, appointment folio, specialty, room, time, blood type, active allergies and conditions, latest weight and height) with an explicit "identidad verificada" action that unlocks everything else; then findings, measurements, diagnosis, treatment, observations, consultation outcome, prescription lines (medication, instructions), and a services section with two actions, "Solicitar servicio" (to be performed later, paid before the service) and "Registrar servicio realizado" (performed in the room, mandatory charge), choosing from the general services (inyección, vacunación, curación de heridas, análisis de sangre, Servicio personalizado) and the doctor's specialty services listed in the catalog; Servicio personalizado requires a description and a reason and shows a fixed price that cannot be edited and is labeled "por definir". Show the closure summary with the service order and the in-hospital payment order: mandatory service lines, optional prescribed-medication lines added automatically, prepaid services marked, and no consultation fee. (2) UI-D07 Servicios de mis consultas: states per service and the action to mark a service the doctor performed as en curso or realizado with start, completion, location, and outcome; corrections after fulfillment appear as appended notes with a reason. (3) UI-P09 Orden de pago en el hospital and UI-P11 Mis servicios for the patient, mobile and computer. (4) UI-K03 Venta and UI-K01 Inicio cajero for the cashier: start from an order or from scratch for a walk-in customer; mandatory lines locked; optional medication lines removable; prepaid services not chargeable; a prescription-verification prompt when a service supplies a prescription medication; the queue of unpaid orders and the incidents recorded at end of visit. (5) UI-A07 for the administrator: catalog maintenance fields and the review lists.

Hard rules: the cashier and the administrator never see diagnosis, treatment, findings, dosage instructions, or the medical record; the doctor never collects money; the consultation fee is never collected at the cashier; a performed service can never be removed from the order; reception never sees clinical content; the doctor's screens require the hospital-network VPN and show an access-denied state without clinical content when it is missing; there is no rescheduling. Use fictional data in Spanish and a working hospital name.

Include the empty and error states listed in the brief. Mark every proposal (order validity, the employee performer, the scheduling grid) visibly as "propuesta" and every open amount as "por definir". Deliver the wireframes, a short list of design decisions, and a separate list of questions for the team. Do not choose the production stack and do not connect anything real.
```

## Acceptance checklist

- [ ] UI-D02 blocks clinical entry until identity is verified and keeps the prescription and the service order as separate records.
- [ ] The two service modes are distinct, and a service recorded as performed appears as a mandatory line.
- [ ] `Servicio personalizado` demands description and reason and shows a fixed, non-editable price marked "por definir".
- [ ] The payment order summary never includes the consultation fee and marks prepaid services.
- [ ] UI-K03, UI-K01, and UI-A07 show only sale and catalog data; a reviewer can confirm no clinical field is present.
- [ ] The walk-in sale without an order remains reachable; the unpaid-after-performance incident is represented.
- [ ] Proposals and open amounts are labeled; new questions are listed separately for the team.

## Result

Pending as of 2026-10-18: no artifact or export exists. Claude Design has not been used for this brief.
