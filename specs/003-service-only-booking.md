# SPEC-003 — Service-only booking

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-10-18. Documents the journey decided in D-26. Its payment deadline, cancellation limits, refund percentages, expiration, and resource scheduling are open (P-22, P-24) and are deliberately not copied from the consultation policy.

## Need and scope

A patient must be able to book eligible additional services online without booking a consultation, pay them through a payment reference, and have them performed physically at the hospital with their fulfillment recorded. The observable results are a service booking with its folio, one service request per service with frozen prices, a payment reference with its items, a verified online payment that marks the booking paid and every service prepaid, and the fulfillment record with performer and times.

In scope: service selection, date and time selection when a service requires scheduling, issue and verification of the payment reference, the booking lifecycle, cancellation and refund behavior as far as decided, fulfillment, and the patient's status view. Out of scope: consultations (the journey is never one), cashier sales, walk-in sales, and `Servicio personalizado`, which is never offered online (RN-37).

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 4–5 (additional services and payment collection). The source does not describe online service bookings; the instructor is asked in IQ-09 (`docs/09-roadmap.md`).
- Requirements: RF-07, RF-21, RF-22, RF-23; RNF-03, RNF-04, RNF-08.
- Rules: RN-16, RN-17, RN-22, RN-33, RN-35, RN-36, RN-38, RN-39; proposals PRN-04, PRN-09 (payment verification mechanics), PRN-18 (scheduling grid), PRN-17 (performer).
- Decisions: D-04, D-24, D-26; open questions: P-01, P-05, P-07, P-21, P-22, P-24.
- Screens: UI-P10, UI-P11, UI-P07, UI-R02; brief `docs/briefs/online-service-booking.md` (design pending).
- Data: `service_booking`, `service_request`, `service_request_log`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request` in `docs/07-data-model.md`.

## Actors, permissions, and data

- **Patient (public, authenticated):** books for themselves; sees only active, online-bookable, non-custom services; selects date and time when required; pays online; sees the booking and each service's payment and fulfillment state (UI-P10, UI-P11).
- **Receptionist (VPN):** may book on behalf of a registered patient; sees folio, state, schedule, and services; no clinical content exists in this journey.
- **System:** issues the folio, the service requests with frozen prices, and the payment reference with one item per service; verifies provider evidence server-side; marks the booking paid and the services prepaid; writes the history.
- **Online payment service:** provider or labeled simulator (P-01).
- **Service performer (role open, P-21):** performs on the day and records fulfillment.
- **Cashier:** no role in this journey; a prepaid service is never charged at the cashier (RN-33).
- **Data not exposed:** clinical information (none is collected here); card or provider data; the booking is never labeled as a consultation.

## Service selection

- Catalog filter: active, online-bookable, not custom (RN-37; RN-38). General services and the specialty services the administrator marked bookable appear; the specialty is shown as information, not as a consultation.
- Each line shows name, description, and the price that will be frozen; quantity defaults to 1.
- Services that require a prescription show a notice that a valid prescription is verified before fulfillment (RN-36); whether they may be booked online without one is part of P-22.

## Date, time, and resource availability

- When the service requires scheduling, the patient selects a date and time. Proposal PRN-18: the 30-minute grid of appointments and an optional room; which resources and durations apply and who confirms them are P-24. Services without scheduling are performed on presentation with the folio.
- Minimum advance and maximum horizon are not decided (P-22); the 48-hour and three-month limits of RN-01 are not assumed.

## Payment reference and verification

- One payment reference per booking: one item per service with its frozen amount, the total as their sum, currency MXN; the expiry is open (P-22) and stays null until decided.
- Verification follows the mechanics of RF-07: provider evidence verified on the server, de-duplicated events, provider time kept apart from verification time (D-24). On verification the booking becomes paid, every service request becomes paid through the online channel with its paid-at instant and the prepaid mark, and the reference becomes paid.
- Late, duplicate, or unmatched events go to reconciliation as in the consultation path; whether a late payment can revive an expired booking is P-22 and is not assumed.

## Status lifecycle

- Booking: awaiting payment → paid; awaiting payment → canceled; awaiting payment → expired once P-22 defines a deadline; paid → canceled under the refund policy of P-22.
- Each service request follows the service lifecycle of `docs/03-business-rules.md` (RN-39): awaiting payment → paid → ready → in progress → performed, or canceled or failed with a reason; the booking state never replaces the per-service states.

## Cancellation and refund behavior

- Before payment the patient or reception may cancel freely; no money is involved.
- After payment, the refund entitlement and percentages are not defined (P-22); the consultation policy (RN-07) does not apply. A refund request with origin service-booking cancellation records the entitlement only once P-22 decides it; execution remains P-07. No screen shows a refund amount for service bookings until then.

## Fulfillment

- On the scheduled date, or on presentation, the performer finds the paid booking, performs the service at the hospital, and records start, completion, location, and outcome (RF-22). Unpaid bookings are not performed: in this journey payment always precedes the service.
- No service is performed through the website; the application only requests, schedules, charges, and records it.

## Acceptance criteria

- CA-01: Given a patient, when they open the service-only booking, then only active, online-bookable, non-custom services appear and nothing on the screen names a consultation.
- CA-02: Given two selected services, one requiring scheduling with a chosen date and time, when the patient confirms, then a booking folio, one service request per service with frozen prices, and a payment reference with two items and the sum as total exist, and the booking is awaiting payment.
- CA-03: Given a verified provider event that matches the reference, when verification succeeds, then the booking is paid, both requests are paid through the online channel with a paid-at instant and the prepaid mark, the reference is paid, and a repeated event creates no second payment.
- CA-04: Given a prepaid service request, when the cashier searches it for a sale, then it is shown as prepaid and cannot be added as a sale line.
- CA-05: Given a booking awaiting payment, when the patient cancels it, then the booking is canceled with the reason recorded and no refund request exists.
- CA-06: Given a paid booking, when the patient requests cancellation, then the system records the request and shows that the refund policy is pending (P-22) without computing an amount.
- CA-07: Given a paid, scheduled service on its date, when the performer records completion, then the request is performed with start, completion, location, performer, and a history entry, and the booking still is not shown as a consultation.
- CA-08: Given reception, when it opens a service booking, then it sees folio, state, services, and schedule, and no clinical field is requested or shown anywhere in the journey.

## Technical plan and tasks

Pending until the stack is a recorded decision. Known elements: reuse of the payment-reference issue and verification procedures of SPEC-001 and RF-07 with reference items; a booking lookup for reception that joins no clinical table; fulfillment updates that write the history in the same transaction.

## Verification and result

Not verified: no mockup, simulation, or implementation exists. Design pending in `docs/briefs/online-service-booking.md`. Open before implementation: P-22 (deadline, cancellation, refund, expiration), P-24 (resources), P-21 (performer), P-01/P-05/P-07 (provider and refund execution), and IQ-09 (instructor's view of the journey).
