# Brief: consultation workflow screens

Status: draft v0.1, 2026-10-17. Producer: Claude Design. Result: pending; no design has been produced.

## Purpose

Design the screens of the consultation workflow decided in D-25 and specified in SPEC-002: the doctor's consultation interface (UI-D02) with identity verification, clinical entry, prescription, and service indication; the patient's pending payment order (UI-P09); and the cashier's sale started from an order (UI-K03) with the queue on the cashier home (UI-K01). Readers: the team, to review the workflow before any implementation. Not a deliverable of the first academic submission.

## Content

1. UI-D02 Consultation, three zones. Identity panel: patient name, age, sex, appointment folio, specialty, room, scheduled time, blood type, active allergies and conditions, latest weight and height, and an explicit "identity verified" action that unlocks the rest. Clinical entry: findings, weight, height, diagnosis, treatment, observations, and prescription lines (medication, instructions). Additional services: two lists, general services (injection, vaccination, wound care, blood test) and the doctor's specialty services, every candidate entry tagged "proposal" (PRN-15), with quantity, optional clinical indication, and a summary of the service order and the pending payment order that closure will issue, with no consultation-fee line.
2. UI-P09 Pending payment order: folio, items, quantities, prices, total, validity, state; print version handed over at the consultation; item names only, no clinical text.
3. UI-K03 Sale from an order: search by folio or patient name; lines copied from the order; optional medication lines removable at the patient's request, shown as an explicit alternative while P-18 is open; stock check; collection; receipt. UI-K01 shows the queue of pending orders. The walk-in sale without an order stays reachable (RN-16).
4. States: consultation outside the clinical window, VPN absent, identity not confirmed, specialty catalog without candidates, inactive service, order summary with nothing to pay, order not found, already paid, expired or canceled, insufficient stock.

## Style and notation

Low-fidelity wireframes in Spanish, consistent with `role-navigation-map.md`: restrained, operational content first, text labels for states. Doctor views for computer and tablet; cashier views for computer; the patient's order for mobile and computer. Fictional data and the working name.

## Format

Claude Design artifact, or its exported HTML/PNG under `design/consultation-workflow/` when brought into the repository; decisions and questions recorded in the Result section and then in the owner documents.

## Constraints

Confirmed: D-04 (consultation prepaid online), D-09 (VPN for consultation functions), D-24 (clinical window, addenda), D-25 (this workflow); RN-14, RN-22, RN-29, RN-30, RN-31. Shown as proposals: the PRN-15 catalog, the PRN-16 lifecycle, optional medication lines. Open: P-18, P-19, P-20. The cashier screens contain no diagnosis, treatment, findings, prescription instructions, or medical-record data; a reviewer must be able to confirm it by looking. No rescheduling and no cashier consultation payments. Nothing in the design implies implementation.

## Instructions for Claude Design

Attach `docs/00-context.md`, `docs/03-business-rules.md` (permissions matrix and the PRN-15 catalog), `docs/04-view-design.md`, `specs/002-consultation-service-order.md`, and this brief. When the design is created from a Claude Code session, Claude reads those files directly. Prompt:

```text
Design low-fidelity wireframes in Spanish for the consultation workflow of an academic hospital management system (SPEC-002, decision D-25). Read the attached documents; distinguish confirmed decisions from proposals and open questions, and keep the UI identifiers.

Screens: (1) UI-D02 Consulta, for computer and tablet, with an identity panel (patient name, age, sex, appointment folio, specialty, room, time, blood type, active allergies and conditions, latest weight and height) and an explicit "identidad verificada" action that unlocks the clinical entry; then findings, weight, height, diagnosis, treatment, observations, prescription lines (medication and instructions), and a section to indicate additional services from two lists: general services (inyección, vacunación, curación de heridas, análisis de sangre) and the doctor's specialty services from the PRN-15 table, every candidate labeled "propuesta". Show the summary of the service order and the pending payment order that closing will issue; the consultation fee never appears because it was prepaid online. (2) UI-P09 Orden de pago pendiente, mobile and computer: folio, items, quantities, prices, total, validity, state, and a print version; item names only. (3) UI-K03 Venta for the cashier, computer: start from a pending order by folio or patient name or from scratch for a walk-in customer; lines copied from the order; optional medication lines that can be removed at the patient's request, presented as an alternative because P-18 is open; stock check; collection; receipt. (4) UI-K01 Inicio cajero with the queue of pending orders.

Hard rules: the cashier never sees diagnosis, treatment, findings, prescription instructions, or the medical record; the consultation fee is never collected at the cashier; reception never sees clinical content; the doctor's screens require the hospital-network VPN and show an access-denied state without clinical content when it is missing; there is no rescheduling. Use fictional data in Spanish and a working hospital name.

Include empty and error states listed in the brief. Mark every proposal (catalog entries, order validity of 30 days, optional medication lines) visibly as "propuesta". Deliver the wireframes, a short list of design decisions, and a separate list of questions for the team. Do not choose the production stack and do not connect anything real.
```

## Acceptance checklist

- [ ] UI-D02 shows identity verification before clinical entry and keeps the prescription and the service order as separate records.
- [ ] Candidate services are visibly labeled as proposals; general services are the source examples.
- [ ] The payment order summary never includes the consultation fee.
- [ ] UI-K03 and UI-K01 show only sale data; a reviewer can confirm no clinical field is present.
- [ ] Optional medication lines and the P-18 question are represented as an explicit alternative.
- [ ] The walk-in sale without an order remains reachable.
- [ ] New questions are listed separately for the team.

## Result

Pending as of 2026-10-17: no artifact or export exists. Claude Design has not been used for this brief.
