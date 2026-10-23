# Brief: online service selection and service-only booking

Status: draft v0.4, 2026-10-22; hospital name `Por definir`, the RF-05 rejection case, and RNF-07 added on 2026-10-19; updated to D-32–D-41 on 2026-10-21 (shifts and grid, booking window, deadline, cancellation bands, check-in, minors, simulated payment); brought up to D-42–D-49 on 2026-10-22 (night services only booked and paid online in advance, the service bands confirmed, the age-18 notice on consultation bookings, the result generation point, and reception's same-day booking as a separate journey). Producer: Claude Design. Result: pending; no design has been produced.

## Purpose

Design the patient screens for the two public service journeys decided in D-26, with the scheduling and cancellation policy of D-32, D-37, and D-44: adding services to a consultation booking (RF-20) and booking services only (RF-21, SPEC-003), for the patient or a linked minor (D-34), plus the reception view of scheduled services and the check-in that precedes every service (D-33). Reception's same-day or immediate service booking for a person at the hospital (D-44; UI-R07; SPEC-007) is a different journey with no 24-hour minimum and is outside this brief. Readers: the team, to review the journeys before any implementation. Not a deliverable of the first academic submission.

## Content

1. UI-P03 Schedule appointment: a person selector (the patient or a linked minor) and, when the selected person has turned 18 without an own account, the persistent notification on the consultation booking itself and when services are added (D-45; RN-56; whether a guardian may still book for that person is "por definir", P-31); new step "Servicios adicionales" between the slot and the review: online-bookable general and specialty services with description and price, quantity, and the running combined total; `Servicio personalizado` never appears. The review shows the consultation fee, each service, and the total; UI-P04 and UI-P07 show the same breakdown on the confirmation document and the payment screen, with the eight-hour deadline (RN-06), the fictional línea de captura and simulated payment button (D-38) presented with one of the two alternatives of `../04-view-design.md` labeled "propuesta", and, once verified, a "prepagado" mark per service. When the added services are performed and who schedules them is "por definir" (P-24).
2. UI-P10 Book services only: the same person selector and notification; service selection with the same filter; date and one-hour time slot (two 30-minute slots) in any shift; night slots (21:00–07:00), where a service may cross midnight but ends by 07:00, exist only in this online journey and only with the online payment verified in advance, and no night service is sold or paid in person (D-32; D-44); dates from 24 hours to three months ahead (D-37; D-44); review with the total and the cancellation bands confirmed by D-44 (100% at 24 hours or more, 50% from 8 hours to less than 24 hours, 0% below 8 hours; no cancellation at or after the start); booking folio and payment reference with the eight-hour deadline. Still "por definir": rooms and equipment and whether a daytime service may span two shifts (P-24), bands per service or per booking, prescription-related services, services bundled with a canceled consultation, and cancellation by the hospital (P-22). The screen title never says "consulta".
3. UI-P07 Online payment of a reference: amount, items, the eight-hour deadline for consultation and service bookings alike, payment instructions, the simulated payment button, verified status, prepaid marks.
4. UI-P11 My services: every service with origin (consultation, booking, service-only booking), payment status and channel, prepaid mark, scheduled date and place, check-in state, fulfillment state (requested, awaiting payment, paid, ready, in progress, performed, canceled, failed), and the result, generated once the scheduled date and time arrive and the check-in is recorded (D-48), with a "Plantilla por definir" placeholder because the templates do not exist (edge cases P-30); cancellation under the service bands.
5. UI-R02 General schedule: scheduled services and service-only bookings by date, shift, and room, including night services, which appear only as online bookings already paid (D-44), with folio, state, check-in state, and the assigned technician's name only, no clinical indication; every service is preceded by the patient's in-person check-in at reception (UI-R06).
6. States: booking rejected by a validation rule (the reason is shown; no appointment is created and no slot is held, RF-05), no online-bookable services, night slot offered only with online prepayment, service requires a prescription (notice), date outside the 24-hour to three-month window, time off the 30-minute grid or night service ending after 07:00, date or time unavailable, reference expired, booking awaiting payment, paid, expired, canceled, cancellation of a paid booking with 100/50/0% by band, cancellation refused at or after the start, booking for a linked minor, notification of a person who turned 18 on a service or consultation booking, awaiting check-in, service performed with its result.

## Style and notation

Low-fidelity wireframes in Spanish, consistent with `role-navigation-map.md` and `consultation-workflow.md`. Patient views for mobile and computer; reception for computer. Fictional data; the hospital name is shown as `Por definir` (P-09).

## Format

Claude Design artifact, or its exported HTML or image under `design/online-service-booking/` when brought into the repository; decisions and questions recorded in the Result section and then in the owner documents.

## Constraints

Confirmed: D-04, D-24, D-26, D-32 (shifts, 30-minute grid, one-hour services in any shift), D-33 (check-in before every service, technicians, results), D-34 (booking for linked minors), D-37 (service window, deadline, and cancellation bands), D-38 (simulated payment with a fictional reference), D-39 (`Servicio personalizado` price, still never offered online), D-44 (service bands confirmed, night services only when booked and paid online in advance, reception's same-day booking as a separate journey), D-45 (age-18 notice on consultation and service bookings), and D-48 (result generation point); RF-05 (a rejected booking creates nothing); RN-06 and RN-48 (eight-hour deadline for consultation and service bookings), RN-33, RN-35, RN-36, RN-37, RN-38, RN-47, RN-49, RN-50, RN-51, RN-53, RN-55, RN-56. Proposals: the two presentation alternatives for the simulated payment, for the owner to choose. Open: P-22 (bands per service or per booking, prescription-related services, bundled services, hospital cancellation, refunds of cashier-paid services), P-24 (resources, who schedules, services spanning two shifts), P-30 (result templates and edge-case timing), P-31 (booking for a person who turned 18 without an account), P-01 (production provider). A service-only booking is never represented as a medical consultation; no clinical field exists in these journeys; no service is performed through the website; prepaid services are never charged again; `Servicio personalizado` is never offered online. No amount or percentage is invented for open questions. Nothing in the design implies implementation or a real payment integration.

## Instructions for Claude Design

Attach `docs/00-context.md`, `docs/03-business-rules.md` (service lifecycle and catalog), `docs/04-view-design.md`, `specs/003-service-only-booking.md`, and this brief. When the design is created from a Claude Code session, Claude reads those files directly. Prompt:

```text
Design low-fidelity wireframes in Spanish for two public service journeys of an academic hospital management system (decisions D-26, D-32, D-37, D-44, D-45, and D-48; SPEC-003). Read the attached documents; distinguish confirmed decisions from proposals and open questions, and keep the UI identifiers.

Both journeys start with a person selector (the patient or a linked minor). When the selected person has turned 18 without an own account, show a persistent notification that they must create their own account in the service-only journey and in the consultation booking, with or without added services; whether a guardian may still book for that person is "por definir".

Journey A, services added to a consultation booking: in UI-P03 add a step "Servicios adicionales" after the slot selection with online-bookable services (name, description, price, quantity) and a combined total; the review, the confirmation document (UI-P04), and the online payment screen (UI-P07) show consultation fee, services, and total under an eight-hour deadline, with a fictional línea de captura and a simulated payment button presented with one of the two alternatives of 04-view-design.md labeled "propuesta"; after verification each service carries a "prepagado" mark.

Journey B, UI-P10 Reservar servicios: the same service filter; date and one-hour time slot on the 30-minute grid in any shift; night slots (21:00–07:00), which may cross midnight but end by 07:00, exist only in this online journey and only with the online payment verified before the service, because no night service is sold or paid in person; dates from 24 hours to three months ahead; review with the total and the cancellation bands (100% at 24 hours or more, 50% from 8 to less than 24 hours, 0% below 8 hours, no cancellation at or after the start); booking folio and payment reference with an eight-hour deadline; the screen must never read as a consultation. Rooms and equipment, services spanning two shifts, bands per service or per booking, and prescription-related services are "por definir".

Also UI-P11 Mis servicios for the patient (origin, payment status and channel, prepaid mark, date and place, check-in state, fulfillment state, and the result, generated once the scheduled time arrives and the check-in is recorded, with a "Plantilla por definir" placeholder) and the reception view in UI-R02 of scheduled services and bookings by date, shift, and room with folio, state, check-in state, and technician name only; every service requires the patient's in-person check-in at reception first. Reception's same-day booking for a person at the hospital is a different journey and is not part of these wireframes.

Hard rules: no clinical field anywhere; Servicio personalizado never appears online; a prepaid service is never charged again; no amount or percentage is shown for open questions, write "por definir"; no real payment connection and no provider brand or card form. Use fictional data in Spanish and show the hospital name as "Por definir". Appointment statuses use their source names, amounts show two decimals, and a folio looks the same on every screen. Include the empty and error states listed in the brief. Deliver the wireframes, a short list of design decisions, and a separate list of questions for the team. Do not choose the production stack.
```

## Acceptance checklist

- [ ] UI-P03 shows the person selector, the services step, and a combined total; the deadline is eight hours for consultation and service bookings alike.
- [ ] UI-P10 never reads as a consultation, offers one-hour slots from 24 hours to three months ahead, offers night slots only with online prepayment, and shows the cancellation bands confirmed by D-44; the remaining open items read "por definir".
- [ ] The age-18 notice appears on the consultation booking as well as on service bookings (D-45); reception's same-day booking does not appear in the patient journeys (D-44).
- [ ] `Servicio personalizado` is absent from every online list.
- [ ] Prepaid services are marked on UI-P07 and UI-P11 and described as not chargeable at the cashier.
- [ ] UI-R02 shows services by date, shift, and room with folio, state, check-in state, and technician name only.
- [ ] The simulated payment follows one of the two alternatives of `../04-view-design.md`, labeled as a proposal, with no provider brand or card form.
- [ ] Proposals are labeled; open amounts are never invented; new questions are listed separately.
- [ ] A rejected booking shows its reason and no appointment or reservation (RF-05); the hospital name reads `Por definir`; statuses, amounts, and folios follow RNF-07.

## Result

Pending as of 2026-10-18: no artifact or export exists. Claude Design has not been used for this brief.

2026-10-19: brief updated to the current decisions (RF-05 rejection case, hospital name `Por definir`, RNF-07). No Claude Design artifact exists for this brief, so none was updated; none was commissioned, because this pass updates existing artifacts only and the project rule forbids commissioning briefs outside M1 without a request. Status: brief ready; artifact pending a commission by the project owner.

2026-10-21: brief updated to D-32–D-41. No Claude Design artifact exists for this brief, so nothing was updated or re-commissioned; a future commission must use this version. Status: brief ready; artifact pending a commission by the project owner.

2026-10-22: brief brought up to D-42–D-49. No Claude Design artifact exists for this brief, and nothing was commissioned or updated; a future commission must use this version. Status: brief ready; artifact pending a commission by the project owner.
