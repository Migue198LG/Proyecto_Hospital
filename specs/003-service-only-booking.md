# SPEC-003 — Service-only booking

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-10-18, revised 2026-10-21 and 2026-10-22. Documents the journey decided in D-26. Its booking window, payment deadline, cancellation limits, and refund percentages are decided by D-32 and D-37 (2026-10-21) and confirmed by D-44 (2026-10-22), which also makes this online journey, with payment verified in advance, the only way to obtain a night service; resource scheduling (P-24) and the remaining policy points of P-22 are still open and are not copied from the consultation policy.

## Need and scope

A patient must be able to book eligible additional services online without booking a consultation, for themselves or, as a guardian with an account, for a linked minor (D-34), pay them through a payment reference, and have them performed physically at the hospital after an in-person check-in, with the technician and the fulfillment recorded. The observable results are a service booking with its folio, one service request per service with frozen prices, a payment reference with its items, a verified online payment that marks the booking paid and every service prepaid, the check-in, the technician assignment, the fulfillment record with performer and times, and the simulated result.

In scope: service selection, date and time selection on the scheduling grid, issue and verification of the payment reference, the booking lifecycle, cancellation and refund behavior as decided, check-in and technician assignment for the booked services, fulfillment, results, and the patient's status view. Out of scope: consultations (the journey is never one), cashier sales, walk-in sales, reception's same-day or immediate service booking for a person at the hospital and the walk-in records it needs (D-44; D-45; SPEC-007; UI-R07), and `Servicio personalizado`, which is never offered online (RN-37).

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 4–5 (additional services and payment collection). The source does not describe online service bookings; the instructor is asked in IQ-09 (`docs/09-roadmap.md`).
- Requirements: RF-07, RF-21, RF-22, RF-23, RF-24, RF-25, RF-26, RF-27; RNF-03, RNF-04, RNF-08.
- Rules: RN-16, RN-17, RN-22, RN-33, RN-35, RN-36, RN-38, RN-39, RN-47, RN-48, RN-49, RN-50, RN-51, RN-52, RN-53, RN-55, RN-56; RN-64 only for the boundary that free rebooking never applies to services; proposals PRN-04 and PRN-09 (payment verification mechanics); PRN-17 and PRN-18 are adopted in part by D-33 and D-32.
- Decisions: D-04, D-24, D-26, D-32, D-33, D-34, D-37, D-38, D-41, D-43, D-44, D-45, D-48, D-67, D-74; open questions: P-01, P-05, P-07, P-21, P-22, P-24, P-30, P-33.
- Screens: UI-P10, UI-P11, UI-P07, UI-P06, UI-P12, UI-R02, UI-R06; brief `docs/briefs/online-service-booking.md` (design pending).
- Data: `service_booking` (with `payment_deadline_at` = `created_at` + 8 hours), `service_request`, `service_request_log`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request`, `check_in`, `technician`, `technician_qualification`, `service_result`, `patient_guardian` in `docs/07-data-model.md`.

## Actors, permissions, and data

- **Patient (public, authenticated):** books for themselves or, as a guardian with an account, for a linked minor (RN-55); sees only active, online-bookable, non-custom services; selects date and time; pays online; sees the booking and each service's payment, check-in, fulfillment, and result state (UI-P10, UI-P11). When the selected person has turned 18 without an own account, the persistent age-18 notice is shown, as it is on consultation bookings (D-45; RN-56), and the guardian cannot book for that person (D-67).
- **Receptionist (hospital network, on site, D-41):** may book on behalf of a registered patient within this journey's 24-hour to three-month window (its same-day booking is SPEC-007); whether a night service booked by reception on a patient's behalf counts as the online booking that D-44 requires is not stated by D-44 and is not decided here; sees folio, state, schedule, and services; records the patient's in-person check-in before each service (RN-51) and assigns an available, qualified technician before the service starts (RN-52; timing relative to the check-in open, P-21/P-33); no clinical content exists in this journey.
- **System:** issues the folio, the service requests with frozen prices, and the payment reference with one item per service and the eight-hour deadline; verifies payment evidence server-side; marks the booking paid and the services prepaid; expires an unpaid booking after its deadline; writes the history; generates the simulated result when the scheduled date and time arrive and the check-in is recorded (D-48; RN-53; templates and edge-case timing P-30).
- **Online payment service:** in the academic version, a simulated payment button with a fictional payment reference; no live provider is integrated (D-38); the production provider remains P-01.
- **Technician (staff record without account, D-33):** performs the service on the day; the assignment by reception records the performer. Who records the start and completion is open (P-21).
- **Cashier:** no role in this journey; a prepaid service is never charged at the cashier (RN-33).
- **Data not exposed:** clinical information (none is collected here); card or provider data; the booking is never labeled as a consultation.

## Service selection

- Catalog filter: active, online-bookable, not custom (RN-37; RN-38). General services and the specialty services the administrator marked bookable appear; the specialty is shown as information, not as a consultation.
- Each line shows name, description, and the price that will be frozen; quantity defaults to 1.
- Services that require a prescription show a notice that a valid prescription is verified before fulfillment (RN-36); whether prescription-related services may be booked online at all is part of P-22.

## Date, time, and resource availability

- A service lasts one hour and occupies two consecutive 30-minute slots on the hospital grid; it may be scheduled in any shift, including the night (21:00–07:00), where it may cross midnight but must end by 07:00, so the latest night start is 06:00 (D-32; RN-47). A night service exists only through this online journey and only once its online payment is verified; no night service is booked at the cash desk or paid in person (D-44; RN-50). Whether a daytime service may span the boundary between two shifts is open (P-24).
- The service start must lie from 24 hours to three months after the booking (D-37, confirmed by D-44; RN-48); the exemption from the 24-hour minimum belongs only to reception's same-day booking for a person at the hospital (SPEC-007), never to this journey; the three months end on the same day of the month three months later, or on that month's last day when that day does not exist (D-74); the exact 24-hour boundary is P-05. The consultation limits of RN-01 do not apply.
- Which services need a room or equipment and who schedules them are open (P-24). Services the catalog marks as not requiring scheduling (RN-38) were previously performed on presentation with the folio; how the booking window and the cancellation bands apply to such a booking is not stated by D-37 and remains a question for the team.

## Payment reference and verification

- One payment reference per booking: one item per service with its frozen amount, the total as their sum, currency MXN; the deadline is `created_at` + 8 hours, stored as `service_booking.payment_deadline_at`; a verified payment is accepted through the exact deadline and the booking expires only when the deadline has passed (D-37; RN-48; D-24).
- Verification follows the mechanics of RF-07: payment evidence verified on the server, de-duplicated events, provider time kept apart from verification time (D-24); in the academic version the evidence comes from the simulated payment (D-38). On verification the booking becomes paid, every service request becomes paid through the online channel with its paid-at instant and the prepaid mark, and the reference becomes paid.
- Late, duplicate, or unmatched events go to reconciliation as in the consultation path; a payment verified after the deadline never reactivates an expired booking (D-24; RN-48).

## Status lifecycle

- Booking: awaiting payment → paid; awaiting payment → canceled; awaiting payment → expired when the deadline passes without a verified payment; paid → canceled under the service bands, only before the service starts.
- Each service request follows the service lifecycle of `docs/03-business-rules.md` (RN-39): awaiting payment → paid → ready → in progress → performed, or canceled or failed with a reason; the booking state never replaces the per-service states.

## Cancellation and refund behavior

- Before payment the patient or reception may cancel freely; no money is involved.
- After payment, the patient may cancel only before the service starts. Let `t` be the time from the committed cancellation to the frozen service start: `t ≥ 24 h` gives 100% of the verified payment, `8 h ≤ t < 24 h` gives 50%, `0 < t < 8 h` gives 0% (the cancellation is allowed, no refund is due), and at `t ≤ 0` the patient cannot cancel (D-37, confirmed by D-44; RN-49). Entitlements are rounded to two decimals with ties away from zero (D-24). The consultation bands (RN-07) do not apply.
- A refund request with origin service-booking cancellation records the entitlement; execution is simulated in the academic version and its production mechanism remains P-07. Whether the bands apply per service or per booking when one booking holds services at different times, a cancellation by the hospital (for example, no qualified technician available), and refunds of services paid at the cashier are open (P-22).

## Fulfillment

- On the scheduled date the patient checks in with reception in person (RN-51; whether the consultation window of D-43 also applies to services, what happens when a service patient misses it, and corrections are P-33); reception assigns, before the service starts, an available technician qualified for the service, which records the performer (RN-52; timing relative to the check-in open, P-21/P-33); the service is performed at the hospital and its start, completion, location, and outcome are recorded (RF-22; who records them P-21); the system generates the simulated result when the scheduled date and time arrive and the check-in is recorded, visible to the patient in UI-P11 (D-48; RN-53; templates and edge-case timing P-30). Unpaid bookings are not performed: in this journey payment always precedes the service. A missed service never receives a free rebooking, which applies to consultations only (D-43; RN-64).
- No service is performed through the website; the application only requests, schedules, charges, and records it.

## Acceptance criteria

- CA-01: Given a patient, when they open the service-only booking, then only active, online-bookable, non-custom services appear and nothing on the screen names a consultation.
- CA-02: Given two selected services, one requiring scheduling with a chosen date and time, when the patient confirms, then a booking folio, one service request per service with frozen prices, and a payment reference with two items and the sum as total exist, and the booking is awaiting payment.
- CA-03: Given a verified payment event that matches the reference, when verification succeeds, then the booking is paid, both requests are paid through the online channel with a paid-at instant and the prepaid mark, the reference is paid, and a repeated event creates no second payment.
- CA-04: Given a prepaid service request, when the cashier searches it for a sale, then it is shown as prepaid and cannot be added as a sale line.
- CA-05: Given a booking awaiting payment, when the patient cancels it, then the booking is canceled with the reason recorded and no refund request exists.
- CA-06: Given a paid booking whose service has not started, when the patient cancels, then the system records the cancellation and a refund request whose entitlement follows the service bands of RN-49 from the committed instant to the frozen service start, rounded under D-24 (revised 2026-10-21: the policy was pending before D-37).
- CA-07: Given a paid, scheduled service on its date with a recorded check-in and an assigned technician, when its completion is recorded, then the request is performed with start, completion, location, the technician as performer, and a history entry, and the booking still is not shown as a consultation.
- CA-08: Given reception, when it opens a service booking, then it sees folio, state, services, and schedule, and no clinical field is requested or shown anywhere in the journey.
- CA-09: Given a requested service start less than 24 hours or more than three months after the booking instant, when the patient confirms, then the server rejects the booking and creates nothing (RN-48; three months per D-74; exact 24-hour boundary P-05).
- CA-10: Given night-shift availability, when bookings starting at 23:30 and at 06:00 are confirmed, then both are accepted and end one hour later (00:30 of the following day and 07:00); when a start at 06:30 or off the grid such as 10:15 is attempted, then the server rejects it (RN-47).
- CA-11: Given a paid booking with a frozen service start, when the patient cancels at exactly 24 hours before the start, then the entitlement is 100%; just under 24 hours and at exactly 8 hours, 50%; just under 8 hours, 0% with the cancellation recorded; and at or after the start, the cancellation is refused and nothing changes (RN-49).
- CA-12: Given a booking created at instant `c`, when a verified payment arrives at exactly `c` + 8 hours, then it is accepted; when no verified payment exists after `c` + 8 hours, then the booking expires, and a payment verified later goes to reconciliation without reactivating it (RN-48; D-24).
- CA-13: Given a paid booking whose patient has not checked in, when the start of the service is recorded, then the server rejects it (D-33; RN-51); an available technician qualified for the service can be assigned before the start, and the timing of that assignment relative to the check-in is not fixed here (RN-52; P-21/P-33).
- CA-14: Given a guardian with an account and a linked minor, when the guardian confirms a booking for that minor, then the booking belongs to the minor's patient record and records the guardian as the booking actor; given a selected person who turned 18 without an own account, the persistent notification is shown and the server rejects the booking, creating nothing (RN-55; RN-56; D-67). (Annotated 2026-10-22: D-45 confirms the notice on service and consultation bookings. Annotated 2026-11-26: D-67 decides that the guardian books nothing for that person.)
- CA-15: Given a patient booking online a service whose start falls in the night shift, when the booking is confirmed, then it is created awaiting payment with the eight-hour deadline, no in-person payment option is offered for it, and, if no verified online payment exists by the deadline, the booking expires and the night service is never performed; the cash desk never sells or collects it (D-44; RN-48; RN-50).
- CA-16: Given a paid booking whose service has a recorded check-in, when its scheduled start arrives, then the simulated result is generated and shown in UI-P11 to the patient, or to the guardian of a linked minor until the minor's adult account exists, and never to reception or the cashier (D-45; D-48; RN-53; edge cases P-30).
- CA-17: Given a requested start less than 24 hours after the booking instant, when the patient confirms it in this journey, then the server rejects it as in CA-09; this journey offers no same-day option, which exists only as reception's booking for a person at the hospital (D-44; SPEC-007).
- CA-18: Given a paid service whose patient did not check in, when any role requests a free replacement booking for it, then the server rejects the request, because free rebooking applies to consultations only (D-43; RN-64); the outcome of the missed service and its payment are not decided here (P-33).

## Technical plan and tasks

Pending until the stack is a recorded decision. Known elements: reuse of the payment-reference issue and verification procedures of SPEC-001 and RF-07 with reference items and the eight-hour deadline; an availability check on the 30-minute grid and the fixed shifts, including midnight crossing within the night window and the rule that a night service exists only once paid online (D-44); a booking lookup for reception that joins no clinical table; check-in and technician-assignment operations shared with SPEC-002; fulfillment updates that write the history in the same transaction; and the refund-entitlement calculation by service band.

## Verification and result

Not verified: no mockup, simulation, or implementation exists. Design pending in `docs/briefs/online-service-booking.md`. Open before implementation: P-22 (bands per service or per booking, prescription-related services, bundled services, hospital cancellation, refunds of cashier-paid services), P-24 (resources, who schedules, services spanning two shifts), P-21 (technician recording), P-30 (result templates and edge cases), P-33 (check-in window and missed check-ins for services), P-01/P-05/P-07 (production provider, boundaries, and refund execution), how the window and bands apply to services without scheduling, and IQ-09 (instructor's view of the journey).
