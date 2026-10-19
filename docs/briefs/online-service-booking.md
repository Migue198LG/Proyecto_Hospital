# Brief: online service selection and service-only booking

Status: draft v0.2, 2026-10-19; hospital name `Por definir`, the RF-05 rejection case, and RNF-07 added. Producer: Claude Design. Result: pending; no design has been produced.

## Purpose

Design the patient screens for the two public service journeys decided in D-26: adding services to a consultation booking (RF-20) and booking services only (RF-21, SPEC-003), plus the reception view of scheduled services. Readers: the team, to review the journeys before any implementation. Not a deliverable of the first academic submission.

## Content

1. UI-P03 Schedule appointment, new step "Servicios adicionales" between the slot and the review: online-bookable general and specialty services with description and price, quantity, and the running combined total; `Servicio personalizado` never appears. The review shows the consultation fee, each service, and the total; UI-P04 and UI-P07 show the same breakdown on the confirmation document and the payment screen, with the eight-hour deadline (RN-06) and, once verified, a "prepagado" mark per service.
2. UI-P10 Book services only: service selection with the same filter; date and time selection when a service requires scheduling (grid as a proposal, PRN-18); review with the total; booking folio and payment reference; a notice that the deadline, cancellation, and refund rules are pending (P-22), shown as "por definir", never as the consultation policy. The screen title never says "consulta".
3. UI-P07 Online payment of a reference: amount, items, deadline (or "por definir" for service bookings), payment instructions, verified status, prepaid marks.
4. UI-P11 My services: every service with origin (consultation, booking, service-only booking), payment status and channel, prepaid mark, scheduled date and place, and fulfillment state (requested, awaiting payment, paid, ready, in progress, performed, canceled, failed).
5. UI-R02 General schedule: scheduled services and service-only bookings by date and room, folio and state only, no clinical indication.
6. States: booking rejected by a validation rule (the reason is shown; no appointment is created and no slot is held, RF-05), no online-bookable services, service requires a prescription (notice), date or time unavailable, reference expired or policy pending, booking awaiting payment, paid, canceled, cancellation of a paid booking with refund "por definir", service performed.

## Style and notation

Low-fidelity wireframes in Spanish, consistent with `role-navigation-map.md` and `consultation-workflow.md`. Patient views for mobile and computer; reception for computer. Fictional data; the hospital name is shown as `Por definir` (P-09).

## Format

Claude Design artifact, or its exported HTML or image under `design/online-service-booking/` when brought into the repository; decisions and questions recorded in the Result section and then in the owner documents.

## Constraints

Confirmed: D-04, D-24, D-26; RF-05 (a rejected booking creates nothing); RN-06 (eight-hour deadline for the consultation booking), RN-33, RN-35, RN-36, RN-37, RN-38. Proposals: PRN-18 (scheduling grid). Open: P-22 (service-only deadline, cancellation, refund, expiration), P-24 (resources), P-01 (provider). A service-only booking is never represented as a medical consultation; no clinical field exists in these journeys; no service is performed through the website; prepaid services are never charged again; `Servicio personalizado` is never offered online. No amount or percentage is invented for open questions. Nothing in the design implies implementation or a real payment integration.

## Instructions for Claude Design

Attach `docs/00-context.md`, `docs/03-business-rules.md` (service lifecycle and catalog), `docs/04-view-design.md`, `specs/003-service-only-booking.md`, and this brief. When the design is created from a Claude Code session, Claude reads those files directly. Prompt:

```text
Design low-fidelity wireframes in Spanish for two public service journeys of an academic hospital management system (decision D-26, SPEC-003). Read the attached documents; distinguish confirmed decisions from proposals and open questions, and keep the UI identifiers.

Journey A, services added to a consultation booking: in UI-P03 add a step "Servicios adicionales" after the slot selection with online-bookable services (name, description, price, quantity) and a combined total; the review, the confirmation document (UI-P04), and the online payment screen (UI-P07) show consultation fee, services, and total under an eight-hour deadline, and after verification each service carries a "prepagado" mark.

Journey B, UI-P10 Reservar servicios: the same service filter, date and time selection when a service requires scheduling (label the 30-minute grid as "propuesta"), review with the total, booking folio and payment reference, and a notice that deadline, cancellation, and refund rules are "por definir"; the screen must never read as a consultation.

Also UI-P11 Mis servicios for the patient (origin, payment status and channel, prepaid mark, date and place, fulfillment state) and the reception view in UI-R02 of scheduled services and bookings by date and room with folio and state only.

Hard rules: no clinical field anywhere; Servicio personalizado never appears online; a prepaid service is never charged again; no amount or percentage is shown for open questions, write "por definir"; no real payment connection. Use fictional data in Spanish and show the hospital name as "Por definir". Appointment statuses use their source names, amounts show two decimals, and a folio looks the same on every screen. Include the empty and error states listed in the brief. Deliver the wireframes, a short list of design decisions, and a separate list of questions for the team. Do not choose the production stack.
```

## Acceptance checklist

- [ ] UI-P03 shows the services step and a combined total; the deadline is eight hours only for the consultation booking.
- [ ] UI-P10 never reads as a consultation and marks deadline, cancellation, and refund as "por definir".
- [ ] `Servicio personalizado` is absent from every online list.
- [ ] Prepaid services are marked on UI-P07 and UI-P11 and described as not chargeable at the cashier.
- [ ] UI-R02 shows services by date and room with folio and state only.
- [ ] Proposals are labeled; open amounts are never invented; new questions are listed separately.
- [ ] A rejected booking shows its reason and no appointment or reservation (RF-05); the hospital name reads `Por definir`; statuses, amounts, and folios follow RNF-07.

## Result

Pending as of 2026-10-18: no artifact or export exists. Claude Design has not been used for this brief.

2026-10-19: brief updated to the current decisions (RF-05 rejection case, hospital name `Por definir`, RNF-07). No Claude Design artifact exists for this brief, so none was updated; none was commissioned, because this pass updates existing artifacts only and the project rule forbids commissioning briefs outside M1 without a request. Status: brief ready; artifact pending a commission by the project owner.
