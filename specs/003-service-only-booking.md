# SPEC-003 — Service-only booking

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-10-18, revised 2026-10-21, 2026-10-22, and 2026-11-29 (twice). Documents the journey decided in D-26. Since D-83 (2026-11-29) buying a service works like buying a medication: the patient chooses the services, date, and time, reviews, and pays in the same step, with no payment reference, deadline, or expiration, from the next 30-minute slot up to three months ahead in any shift, and each service is performed in the laboratory of its specialty or in the Laboratorio de Servicios generales. Since D-78 (2026-11-29) services are not cancelable. Since D-84 (2026-11-29) each technician belongs to one laboratory, recorded by reception, which is the qualification checked at check-in. This revision supersedes the booking window and payment deadline of D-32/D-37 and the night rule of D-44 described in earlier versions.

## Need and scope

A patient must be able to book eligible additional services online without booking a consultation, for themselves or, as a guardian with an account, for a linked minor (D-34), pay them in the same step through the simulated online payment, and have them performed physically at the hospital, in the laboratory shown on the receipt, after an in-person check-in, with the technician and the realization recorded. The observable results are a service booking with its folio, created only together with its verified online payment, one service request per service with frozen price and laboratory, the check-in with the technician assignment, the realization state, and the simulated result.

In scope: service selection, date and time selection on the scheduling grid, the review with the simulated payment, the receipt, the rule that a booking is not cancelable or refundable (D-78; D-83), check-in and technician assignment for the booked services, the realization states, results, and the patient's view. Out of scope: consultations (the journey is never one), the in-hospital purchase registered by reception and collected by the cashier and the walk-in records it needs (D-45; D-83; SPEC-007; UI-R07), and `Servicio personalizado`, which is never offered online (RN-37).

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 4–5 (additional services and payment collection). The source does not describe online service bookings; the instructor is asked in IQ-09 (`docs/09-roadmap.md`).
- Requirements: RF-07, RF-21, RF-22, RF-23, RF-24, RF-25, RF-26, RF-27; RNF-03, RNF-04, RNF-08.
- Rules: RN-16, RN-17, RN-22, RN-33, RN-35, RN-36, RN-38, RN-39, RN-47, RN-48, RN-51, RN-52, RN-53, RN-55, RN-56; RN-64 only for the boundary that free rebooking never applies to services; proposals PRN-04 (payment verification mechanics); PRN-17 and PRN-18 are adopted in part by D-33 and D-32.
- Decisions: D-04, D-24, D-26, D-32, D-33, D-34, D-38, D-41, D-43, D-45, D-48, D-67, D-74, D-78, D-83, D-84; open questions: P-01, P-05, P-21, P-24, P-30, P-33.
- Screens: UI-P10, UI-P11, UI-P12, UI-R02, UI-R06; UI-P07 is withdrawn (D-83); brief `docs/briefs/online-service-booking.md` (design pending; it predates D-83).
- Data: `service_booking` (channel online, created with its payment), `service_request`, `service_request_log`, `payment_provider_event`, `online_payment` (`service_booking_id`), `check_in`, `technician` (`specialty_id`, the technician's laboratory, D-84), `service_result`, `patient_guardian` in `docs/07-data-model.md`.

## Actors, permissions, and data

- **Patient (public, authenticated):** books for themselves or, as a guardian with an account, for a linked minor (RN-55); sees only active, online-bookable, non-custom services, each with its laboratory; selects date and time; pays in the same step; sees each service's state, laboratory, technician, and result in "Servicios" (UI-P10, UI-P11). When the selected person has turned 18 without an own account, the persistent age-18 notice is shown, as it is on consultation bookings (D-45; RN-56), and the guardian cannot book for that person (D-67).
- **Receptionist (hospital network, on site, D-41):** sees folio, state, schedule, laboratory, and services; records the patient's in-person check-in inside the window and, in the same step, assigns an available technician of the service's laboratory (RN-51; RN-52); no clinical content exists in this journey. Booking in the hospital on a person's behalf is the in-hospital purchase of SPEC-007.
- **System:** creates the folio, the booking, the service requests with frozen prices and laboratories, and the online payment in one transaction from the verified payment event; writes the history; sets Realizado when the service hour ends with the arrival registered and generates the simulated result then, or No acudió once start + 15 minutes passes without a check-in (D-48; D-83; RN-53; templates P-30).
- **Online payment service:** in the academic version, a simulated payment button; no live provider is integrated (D-38); the production provider remains P-01.
- **Technician (staff record without account, D-33):** performs the service in its laboratory; the assignment by reception records the performer. Every slot is available because each laboratory has several technicians (D-83).
- **Cashier:** no role in this journey; a service paid online is never charged at the cashier (RN-33).
- **Data not exposed:** clinical information (none is collected here); card or provider data; the booking is never labeled as a consultation.

## Service selection

- Catalog filter: active, online-bookable, not custom (RN-37; RN-38). General services and the specialty services the administrator marked bookable appear; each shows its laboratory, that of its specialty or the Laboratorio de Servicios generales, derived from the catalog (D-83), and the specialty is information, not a consultation.
- Each line shows name, description, laboratory, and the price that will be frozen; quantity defaults to 1.
- Services that require a prescription show a notice that a valid prescription is verified before the service is performed (RN-36); prescription-related services are booked like any other (D-83).

## Date, time, and resource availability

- A service lasts one hour and occupies two consecutive 30-minute slots on the hospital grid; it may be scheduled in any shift, including the night (21:00–07:00), where it may cross midnight but must end by 07:00, so the latest night start is 06:00 (D-32; RN-47). Whether a service may span the boundary between two shifts is open (P-24).
- The service start must lie from the next 30-minute slot after the booking instant up to three months after it (RN-48; D-83); the three months end on the same day of the month three months later, or on that month's last day when that day does not exist (D-74). The consultation limits of RN-01 do not apply.
- There are no capacity limits and no room or equipment to reserve: every slot is offered, because each laboratory has several technicians and working equipment (D-83).

## Payment in the review step

- The review shows the person, the services with dates, times, and laboratories, the total, and the notice that services are not cancelable or refundable (D-78; D-83), with the simulated payment button on the same screen (D-38).
- Verification follows the mechanics of RF-07: payment evidence verified on the server and de-duplicated events, with the provider time kept apart from the verification time (D-24); in the academic version the evidence comes from the simulated payment (D-38). There is no línea de captura, deadline, pending-payment state, confirm-booking step, or expiration (D-83).
- On a verified payment the booking, its service requests, and its online payment are created in one transaction and the receipt is shown; on a failed or unverified payment nothing is created and the patient may try again; a repeated event creates no second booking or payment (PRN-04).

## Status lifecycle

- A booking is created already paid and has no state of its own; it is never canceled by the patient, a guardian, or reception and has no refund (D-78; D-83).
- Each service request follows the realization states of `docs/03-business-rules.md` (RN-39): Por realizar when paid → Llegada registrada at check-in → Realizado when its hour ends, or No acudió once start + 15 minutes passes without a check-in; there is no canceled, failed, or unpaid state (D-83).

## Cancellation and refund behavior

- **Withdrawn by D-78 (2026-11-29):** services are not cancelable. Neither the patient, a guardian, nor reception cancels a booking or one of its services, so the bands of D-37 (100/50/0% at 24 and 8 hours) no longer apply and canceling a service creates no refund request.
- Since D-83 no service has a refund at all, not even after a No acudió, and there is no cancellation by the hospital, which always has technicians and working equipment; P-22 is resolved.

## Fulfillment

- On the scheduled date the patient checks in with reception in person from 15 minutes before to 15 minutes after the start (RN-51; D-83); the same step assigns an available technician of the service's laboratory, which records the performer and sets Llegada registrada (RN-52); the service is performed in that laboratory; when its hour ends the system sets Realizado and generates the simulated result, visible to the patient in UI-P11 (D-48; RN-53; templates P-30). Without a check-in by start + 15 minutes the system sets No acudió, with no refund; a missed service never receives a free rebooking, which applies to consultations only (D-43; RN-64).
- No service is performed through the website; the application only books, charges, and records it.

## Acceptance criteria

- CA-01: Given a patient, when they open the service-only booking, then only active, online-bookable, non-custom services appear, each with its laboratory, and nothing on the screen names a consultation.
- CA-02: Given two selected services with a chosen date and time each, when the simulated payment is verified in the review step, then a booking folio, one service request per service with frozen price and laboratory in Por realizar, and one online payment for the total exist, created in one transaction, and the receipt is shown (D-83).
- CA-03: Given the review step, when the simulated payment fails or is not verified, then no booking, service request, or online payment exists and the patient may try again; when a verified event is repeated, then no second booking or payment is created (D-83; PRN-04).
- CA-04: Given a service request paid online, when the cashier searches it for a sale, then it is shown as paid and cannot be added as a sale line.
- CA-05: **Withdrawn by D-78 (2026-11-29):** services are not cancelable; a cancellation attempt is refused (CA-19).
- CA-06: **Withdrawn by D-78 (2026-11-29):** services are not cancelable, so no cancellation creates a refund request (CA-19).
- CA-07: Given a service in Llegada registrada with its technician, when its scheduled hour ends, then the system sets it to Realizado with the outcome instant and a history entry, and the booking still is not shown as a consultation (D-83).
- CA-08: Given reception, when it opens a service booking, then it sees folio, services, schedule, laboratories, and states, and no clinical field is requested or shown anywhere in the journey.
- CA-09: Given a requested service start before the next 30-minute slot after the booking instant, or more than three months after it, when the patient reaches the review, then the server rejects it and creates nothing; a start in the next 30-minute slot is accepted (RN-48; D-83; three months per D-74).
- CA-10: Given night-shift availability, when bookings starting at 23:30 and at 06:00 are paid, then both are accepted and end one hour later (00:30 of the following day and 07:00); when a start at 06:30 or off the grid such as 10:15 is attempted, then the server rejects it (RN-47).
- CA-11: **Withdrawn by D-78 (2026-11-29):** there are no service cancellation bands; a cancellation attempt is refused at any time (CA-19).
- CA-12: **Withdrawn by D-83 (2026-11-29):** services have no payment deadline or expiration; the payment happens in the review step (CA-02; CA-03).
- CA-13: Given a paid service with scheduled start `s`, when reception records the arrival at exactly `s` − 15 minutes or `s` + 15 minutes, then it is accepted and assigns an active technician of the service's laboratory, which sets Llegada registrada; when it tries just outside either limit or with a technician of another laboratory, then the server rejects it (RN-51; RN-52; D-83).
- CA-14: Given a guardian with an account and a linked minor, when the guardian pays a booking for that minor, then the booking belongs to the minor's patient record and records the guardian as the booking actor; given a selected person who turned 18 without an own account, the persistent notification is shown and the server rejects the booking, creating nothing (RN-55; RN-56; D-67). (Annotated 2026-10-22: D-45 confirms the notice on service and consultation bookings. Annotated 2026-11-26: D-67 decides that the guardian books nothing for that person.)
- CA-15: **Withdrawn by D-83 (2026-11-29):** a night service is booked and paid like any other, online or in the hospital (CA-10).
- CA-16: Given a service in Llegada registrada, when its hour ends, then the simulated result is generated and shown in UI-P11 to the patient, or to the guardian of a linked minor until the minor's adult account exists, and never to reception or the cashier; a service in No acudió has no result (D-45; D-48; D-83; RN-53).
- CA-17: **Withdrawn by D-83 (2026-11-29):** there is no 24-hour minimum; the next 30-minute slot is bookable (CA-09).
- CA-18: Given a paid service without a check-in when its start + 15 minutes passes, then the system sets it to No acudió with no refund, and a request by any role for a free rebooking is rejected, because free rebooking applies to consultations only (D-43; D-83; RN-64).
- CA-19: Given a paid service booking, when the patient, a guardian for a linked minor, or a receptionist tries to cancel it or one of its services, then the server refuses, the booking and its service requests stay unchanged, and no refund request is created (D-78).
- CA-20: Given a specialty service and a general service, when they are booked, then each request freezes its laboratory, the laboratory of the service's specialty or the Laboratorio de Servicios generales, and the receipt and UI-P11 show it (D-83).

## Technical plan and tasks

Pending until the stack is a recorded decision. Known elements: a booking procedure that receives the verified simulated payment event and, in one transaction, checks the grid, the window from the next 30-minute slot to three months, and the patient's overlapping intervals, freezes prices and laboratories, and writes the booking, its requests, the online payment, and the history; an availability read with no capacity limit; a booking lookup for reception that joins no clinical table; check-in and technician-assignment operations shared with SPEC-002 and SPEC-007; and a scheduled operation that sets Realizado with the result at the end of each service hour and No acudió at start + 15 minutes without a check-in. There is no payment reference, deadline, expiration, cancellation, or refund for services (D-78; D-83).

**Built 2026-12-06 (lane servicios-a, `espanol/DB/019_servicios.sql`, routes in `app/server/routes/services.ts`):** the online catalog `vw_servicios_en_linea` (one row per service and laboratory: a general service once, a specialty service once per linked active specialty, D-96); the day's offered starts `usp_horarios_servicio` (`fn_horarios_servicio`: 30-minute grid, one hour, from the next slot strictly after now up to three months, in one shift, no capacity); the purchase `usp_comprar_servicios_en_linea` (internal `_con_referencia`), which validates the JSON lines before any write, locks the idempotency key and then the patient (never `agenda_citas`), checks that the session's account may see the patient (51082) and, outside the own account, only the guardian of a minor buys (51079), checks each line (51160 not bookable online or a specialty that does not offer it; 51161 start rule), writes one `payment_provider_event`, and on approval the booking, its requests in `to_perform` with frozen name, price, shift, and laboratory, the `online_payment`, and the log, in one transaction; a declined payment leaves only the event (D-50); the same key replays the stored purchase and another content with it is 51162; and the reads `usp_servicios_paciente`, `usp_compra_servicio_paciente` (51165 for another patient's folio), and `usp_resultado_servicio_paciente` (51166 until performed with its result), which use the derived payment `fn_pago_solicitud` and the effective state without writing (D-89), except the result read, which applies the sweep to that request first. The completion sweep, the check-in, and the simulated result are those of SPEC-007. Routes: `GET /api/services/catalog`, `GET /api/services/slots?date=`, `POST /api/services/purchases` (header `Idempotency-Key`), `GET /api/services`, `GET /api/services/purchases/:folio`, `GET /api/services/:requestId/result`, all with `?patientId=` or `patientId` among the session's patients.

PROVISIONAL readings used (never decisions): A-1 of the M6 design (the next slot is strictly after the reference instant); P-24 (a start must fit one shift, so 13:30 and 20:30 are not offered); PD-4 of SPEC-012 (51079); RN-36 (the purchase does not read `requiere_receta`, canvas reading PAC-31, and no prescription check is built before performing); P-30 (fixed simulated result shape).

## Verification and result

Not verified: no mockup, simulation, or implementation exists. Design pending in `docs/briefs/online-service-booking.md`, which predates D-83 and is not updated. Open before implementation: P-24 (services spanning two shifts), P-21 (only whether technicians' working schedules are modeled; D-84 settled qualifications, and under D-83 nothing depends on schedules), P-30 (result templates and corrections), P-33 (corrections of a mistaken check-in and night check-in), P-01/P-05 (production provider and boundaries), and IQ-09 (instructor's view of the journey).

**Verified 2026-12-06 (lane servicios-a, branch `servicios-a`):** `espanol/DB/pruebas/prueba_servicios.sql` passes with 133 cases, 0 failures, twice on the same database, and fails against the empty reserved migration; the full SQL suite of the round passes with the new migrations; concurrency: the nine existing scripts pass (prueba_concurrencia 3, caja 3, cancelacion 3, catalogos 8 plus the agenda, creation, and link rounds, consulta 3, identidad 3, inasistencia 4, pagos 10, solicitud 3 rounds); no new concurrency script was written for the services; `npm test` passes (166 tests, 14 of them in `app/server/test/services.test.ts`, in mock mode, which proves the routes, not the database). The routes were not run against a real database. Not built: the overlap rule A-2 between services of the same patient, the doctor's and the administrator's result reads, the result PDF itself (only its simulated reference), and the services branch of `fn_registro_llegadas`.
