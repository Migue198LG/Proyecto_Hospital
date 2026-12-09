# SPEC-012 — Online payment and expiration

Status: **draft**. Owner: to be assigned. Date: 2026-12-01. Milestone M3 of `plans/2026-12-01-post-entrega-plan.md`. Nothing in this specification is implemented yet.

## Need and scope

A consultation appointment is born in status 1 (pending payment) with a línea de captura and an 8-hour deadline (RN-06; D-24). Today nothing moves it forward: there is no payment procedure, no expiration runner, and no receipt. This specification covers three things.

1. The simulated "Pagar en línea" button and the server-side verification that moves status 1 to 2 (D-38; D-50), including the declined outcome (PAC-14).
2. The expiration of an unpaid appointment: status 1 to 3 after the deadline, performed by a periodic sweep over `usp_vencer_citas` and by the same rule applied lazily on reads and writes (RN-06; D-24).
3. The payment states of the línea de captura and the appointment receipt as a PDF in the portal (D-52).

Out of scope: patient cancellation and refund tracking (SPEC-013), the doctor's cancellation request (SPEC-014), the incomplete-consultation refund (SPEC-006), and service purchases, which use the same simulator and event log but have no línea and no deadline (D-83; SPEC-003). Sessions and the actor identity come from SPEC-004/SPEC-009. Booking itself is SPEC-001 and is already built.

## References

- Requirements: RF-06, RF-07, RNF-08.
- Rules: RN-06 and its section "Payment expiration" (inclusive deadline, strict expiration, late event goes to reconciliation, never reactivated); RN-03 (a status 1 or 2 appointment is pending, so expiration frees the doctor, patient, and slot); RN-17 (audit rows are insert-only); RN-21 (hospital-network restriction of staff functions). PRN-04 is a proposal and is not relied on; the deduplication rests on D-50 and RF-07.
- Decisions: D-04 (consultation payments are online; reception and cashier collect nothing), D-24, D-38, D-41, D-50, D-51, D-52, D-85, D-86. Open questions: P-01/P-05 (production provider and timestamp verification), P-07 (refund execution), P-10 (sessions).
- Alignment plan items: PAC-14 (declined attempt), PAC-04 (20-digit línea), ADM-25 (status-log labels), in `plans/2026-11-30-artifact-alignment.md`.
- Screens: UI-P04 (confirmation and payment), UI-P05 (appointments and receipt), UI-A06 (status log). Canvas: Paciente P04, P05.
- Related specifications: SPEC-001, SPEC-004, SPEC-006, SPEC-013.

## Actors, permissions, and data

- The patient, or the guardian with an account for a linked minor (RN-55), pays online. These routes are reachable from the Internet with authentication (D-41). The actor always comes from the session, never from the request body.
- Reception shows the línea but never pays or collects (D-04). The cashier never sees consultation payments (D-04; D-38). No staff role confirms a consultation payment.
- The expiration sweep runs as the system; its audit rows carry the actor "system" (RN-17).
- Inputs of a payment: the folio, a client idempotency key, and the simulated outcome. Reading the outcome from the client is a demonstration control only (see open questions). Output: outcome, folio, status, payment time, amount, and transaction id. The línea code is a reference, never a credential, and the raw event payload is never returned to the patient.
- The application login holds only `EXECUTE` and `SELECT` (D-51); because one login serves every role, each procedure re-checks the actor's role, active state, and relationship to the appointment.

## Behavior

**Payment (status 1 to 2).**
1. The procedure takes the global lock `agenda_citas`, then the appointment lock, and only then reads the clock, so that payment, expiration, and cancellation serialize.
2. It finds the línea by its reference and inserts exactly one `evento_proveedor_pago` per use of the button (D-50), with the reference, amount, simulated payment time, reception time, verification time, deduplication key, and match result.
3. Outcomes: `matched` (verified at or before the deadline, status 1, amount and currency equal): inserts `pago_en_linea`, sets the línea to `paid`, sets the appointment to status 2, and writes the status-log row (1 to 2, actor "system", label "Verificación del pago en línea", ADM-25). `declined`: the event is stored with no verification time, nothing is charged, and the appointment stays in status 1 (PAC-14). `duplicate`: the same deduplication key returns the stored result; a different key on an already paid línea is stored as `duplicate` and charges nothing. `unmatched`: unknown reference, stored without a línea. `untrusted`: amount or currency mismatch, retained for reconciliation with no payment time invented (D-24). `late`: verified after the deadline (see below).
4. Business outcomes are returned as a result row and never raised as errors, so the event always commits. Only authorization and technical failures raise errors.

**Deadline.** The deadline is the booking's `created_at` plus 8 hours exactly. A payment verified at `verified_at <= deadline` is accepted; the appointment expires only when `now > deadline` (D-24). Payments are compared with the verification time, not with the time the simulator reports.

**Expiration (status 1 to 3).** `usp_vencer_citas` sets status 3, sets the línea to `expired`, zeroes the refund entitlement, and writes the status-log row (actor "system", label "Proceso automático"). The sweep runs through the M0 scheduler (mechanism open, plan Q-5) and calls a parameterless wrapper; the same rule also runs lazily at the start of the pay, cancel, booking, and patient-list operations, so a stopped job never blocks a slot (the periodic job and lazy check are proposed in RN-06 and are adopted here for the academic version only if the owner confirms; see open questions). An expired or canceled appointment is never reactivated (3 to 2 is forbidden; RN-09).

**Late payment.** A payment verified after the deadline is stored as `late` with resolution `refund_requested`, never reactivates the appointment, and is returned through the online refund workflow with origin `unapplied_payment` (D-24; RN-06; execution P-07). This reading follows D-24 and the existing fixtures; the P04 expired state says nothing was charged, which is an open question.

**Payment states of the línea:** `issued`, `paid`, `expired`, `canceled` (the last by SPEC-013). A free follow-up or replacement appointment has no línea and no payment (RN-06; D-80).

**Receipt.** Once paid, the patient views and downloads the appointment receipt as a PDF from UI-P05 ("Descargar comprobante"; D-52), generated on demand from the stored appointment, policy, and payment data; the system sends no e-mail (D-76). A guardian downloads it for a linked minor. An unpaid or expired appointment shows no receipt, only its status.

## Acceptance criteria

- CA-01: Given an appointment in status 1 and an approved attempt verified before the deadline, when the patient presses "Pagar en línea", then one `matched` event and one `pago_en_linea` exist, the línea is `paid`, the appointment is in status 2, and one status-log row (1 to 2, actor "system") exists.
- CA-02: Given an attempt verified exactly at the deadline, then it is accepted; given one verified 1 ms later, then the event is `late`, the appointment is not paid, and a refund of 100% with origin `unapplied_payment` is requested.
- CA-03: Given a declined attempt (PAC-14), then one event with `declined`, no verification time, and resolution `discarded` exists, no `pago_en_linea` is created, and the appointment stays in status 1 and can be paid before its deadline.
- CA-04: Given the same idempotency key sent twice, then the second call returns the stored result and inserts no second payment; given a different key on a paid línea, then a `duplicate` event is stored and nothing is charged.
- CA-05: Given an unknown reference, or an amount or currency that does not match, then the event is stored as `unmatched` or `untrusted`, the appointment does not change, and no payment time is invented.
- CA-06: Given a patient who is neither the appointment's patient nor an active guardian of that minor, when the payment route is called, then the request is rejected with a 403-class error and no event changes the appointment; reception and cashier accounts cannot pay.
- CA-07: Given an appointment in status 1 whose deadline has passed, when the sweep or any lazy check runs, then it becomes status 3, its línea is `expired`, the slot is free to book, and one status-log row labeled "Proceso automático" exists; the sweep run twice produces the same result.
- CA-08: Given a payment and the sweep racing for the same appointment, then they serialize on the lock and exactly one wins: either status 2 with a payment, or status 3 with a `late` event; never both, and never a paid appointment with an expired línea.
- CA-09: Given an appointment in status 2, 3, 4, 5, 6, 7, or 8, when a payment is attempted, then no status changes and a `duplicate` or `late` outcome is recorded as applicable.
- CA-10: Given a paid appointment, then the receipt PDF downloads for the patient and the linked guardian only, contains the folio, patient, date, doctor, amount, payment time, and policy, and contains no clinical data; given an unpaid or expired appointment, then no receipt is offered and the route rejects the request.
- CA-11: Given the application login, then it cannot run the `_con_referencia` procedures, insert into `pago_en_linea` or `evento_proveedor_pago` directly, or update or delete audit rows (D-51; RN-17).
- CA-12: Given a failure while applying a payment, then the transaction rolls back as a whole: no `pago_en_linea` without a status change, and the deduplication key allows a safe retry.
- CA-13: Given the appointment folio and the 20-digit payment reference together, when the public page looks them up (`POST /api/public/appointment-payment/lookup`, no session), then only the amount, currency, deadline, and status (`pending`, `paid`, `expired`, `canceled`) are returned, never a name, doctor, specialty, or time (D-139); every failed pair (unknown folio, wrong reference, bad format, free appointment) answers the same 404 `PUBLIC_PAYMENT_NOT_FOUND` (51307) with the same body, and the attempts are limited per address, which is what slows guessing (PROVISIONAL limit); a per-folio counter of failed attempts only turns the 404 of a wrong pair into 429 once exhausted, because the pair is always looked up first so the real payer is never blocked (open question 17). (041; block 4)
- CA-14: Given a matching pair and an `Idempotency-Key`, when the public page pays (`POST /api/public/appointment-payment/pay`), then the simulated payment is applied once and a repeat with the same key returns the same answer; the answer has only outcome, status, amount, currency, and paid instant; `simulate: declined` reads the state and writes nothing (D-138); a missing or malformed key is `VALIDATION_ERROR`. (041; block 4)

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql` (D-85); the database is built first in Spanish in `espanol/DB/` (D-59). Existing objects: tables `linea_captura`, `evento_proveedor_pago`, `pago_en_linea`, `bitacora_estado_cita`, and `solicitud_reembolso` in 001; the status catalog in 002; `usp_vencer_citas` (strict `<` on the deadline, takes `agenda_citas`) and `usp_agendar_cita` in 005; `fn_porcentaje_reembolso` in 003; fixtures with declined, duplicate, late, and unmatched events in 007; `app/server` with `errors.ts`, `network.ts`, `mocks.ts`, and the routes. All names below are planned, not built.

1. **Procedures (new numbered migration after 007).** `usp_pagar_cita_simulado` (wrapper granted to the app, reads the clock) and `usp_pagar_cita_simulado_con_referencia` (internal, takes the reference instant, not granted); `usp_vencer_citas_ahora` (parameterless wrapper, granted); it consumes `usp_crear_reembolso` (owned by SPEC-013; internal helper shared with SPEC-006, only place that inserts a refund). Lock order: `agenda_citas`, then appointment, then request, then medication; one reference-instant convention.
2. **Views and functions (same new migration).** Extract the effective-status rule of `vw_citas_paciente` into a function used by every view and procedure; add `vw_estado_pago_cita` (payment state per appointment, never granted to the cashier); extend `vw_bitacora_estado_cita` with the ADM-25 labels.
3. **Schema (same new migration).** Planned: align `solicitud_reembolso` default state with PAC-15 (owned by SPEC-013); optional CHECK "declined implies no verification time". No new table.
4. **Permissions and fixtures (changes to 006/007 go through their single owner).** `EXECUTE` on the new wrappers and `SELECT` on the new views; never on `_con_referencia` or `usp_crear_reembolso`. One owner for 006, 007, `contract.ts`, `mocks.ts`, and the `hospital_completo.sql` regeneration.
5. **Server.** `POST /api/appointments/:folio/payment` (header `Idempotency-Key`), `GET /api/appointments/:folio` (detail and receipt data), `GET /api/appointments/:folio/receipt` (PDF); patient routes need authentication and no network gate, per D-41. The sweep is scheduled by the M0 scheduler (mechanism open, plan Q-5), stops with the existing graceful shutdown, and logs failures without credentials. Error codes are not fixed here: they come from the single registry in `errors.ts`, `contract.ts`, `mocks.ts`, and `glosario.md` (continuing after 51010) to be agreed before any module builds; only "not your appointment" plus authorization and technical errors are raised; already paid, appointment expired, and payment declined are result values, not errors (behavior 4).
6. **Receipt PDF.** Generated on demand from stored data; the library is open (Q-4; D-85 names none), shared with the doctor's prescription PDF (UI-D08) and the service result.
7. **Test script.** `espanol/DB/pruebas/prueba_pago_vencimiento.sql` in the style of `prueba_agendar_cita.sql` (OK/FALLA): payment exactly at the deadline and 1 ms later, declined, duplicate, unmatched, race with the sweep (extend `prueba_concurrencia.sh`), double sweep.

Built on the branch `bd-pagos` (module M3, 2026-12-02), steps 1-5 of the M3 design; steps 6 (receipt PDF) and the declined-payment trigger wait on the owner. `espanol/DB/014_pagos_en_linea.sql` (number PROVISIONAL: the integrator renumbers it if M2's migration merges first): `vw_estado_pago_cita` (it reads the effective status through `fn_estado_efectivo_cita` of `009`, which since D-91 also returns No-show) (not granted to the application), `usp_pagar_cita_simulado` and its internal `_con_referencia` (the payer is the session's account and must be able to see the patient, `fn_cuenta_puede_ver_paciente` of 013), `usp_detalle_pago_cita`, `usp_datos_comprobante_cita`, two CHECKs on `evento_proveedor_pago` (a declined event is not verified; matched and late events are), errors 51110-51112 and internal 50012 (PROVISIONAL block 51110-51119). A payment verified after the deadline follows D-24: the event is `late`, the payment is recorded and refunded at 100 % through `usp_crear_reembolso` (`unapplied_payment`). Server: `app/server/routes/payments.ts` behind `requirePatient`, contract, mocks, error maps, and `app/server/test/payments.test.ts`. Provisional readings, not decisions: a guardian does not pay for a patient aged 18 or more (51079, PD-4 of the design); the simulated button only sends approved (PAC-14 open).

## Verification and result

Verified on 2026-12-02 against a scratch copy built from the single script (14 files): `prueba_pagos_en_linea.sql` 218 cases (every rejection or rolled-back block compares a SHA-256 snapshot of the persisted rows of the appointment, payment-line, event, payment, refund, and status-log tables, and a self-test proves the comparison fails on deliberate changes) and `prueba_concurrencia_pagos.sh` 10 rounds (every session is judged by its exit code, success marker, and exact error number; the lock holder must confirm the lock before the contenders start; TC-03 (d) also compares the snapshot hash of the payment tables), all passing; the existing tests also pass (`prueba_agendar_cita` 71, `prueba_llegadas` 66, `prueba_cancelaciones` 168, `prueba_solicitudes_cancelacion` 139, `prueba_catalogos_admin` 409, `prueba_ventas_caja` 277, `prueba_identidad` 271, cancellation concurrency 3 rounds); map check 51 tables and 495 columns; app typecheck and build; `npm test` 82 tests, 0 failures (mock mode). The simulated payment demonstrates the flow only; it proves no real provider integration (D-38). Fix of the Codex review of PR #10 (2026-12-04): a repeated idempotency key returns the stored result of the original attempt, taken from a snapshot saved with the event (status, payment state, paid-at) and only the refund that attempt created, so paying, canceling, and repeating the key changes only `replayed` (`prueba_pagos_en_linea` CA-04 (e), which failed before the fix); the in-memory mock keeps the payment line apart from the appointment status (a paid appointment that is canceled and paid again is a duplicate) and an expired booking paid late frees its slot and pending mark (5 new Node tests (4 regressions that fail without their fix, plus 1 control case that passes on its own)). Re-verified on a scratch copy: `prueba_pagos_en_linea` 218, `prueba_cancelaciones` 168, `prueba_agendar_cita` 71, `prueba_inasistencia` 35, `prueba_identidad` 271, payment concurrency 10 rounds.


Open questions for the owner (none is decided here):

- Late simulated payment: follow D-24 (charge, then refund through `unapplied_payment`) or reject without charge, as the P04 expired state reads.
- How the demo produces a declined payment (PAC-14): hidden demo parameter, special reference, or failure rate; adopting one needs the next free D-*.
- The periodic sweep and the lazy check are proposals in RN-06: confirm them; the mechanism follows plan Q-5.
- Pay-by-reference for an adult registered by reception without an account (REC-03): who pays online, since reception collects nothing (D-04).
- Receipt PDF library (Q-4) and the error-code registry.
- P-01/P-05 and P-07 stay open for production.

### Receipt PDF (built 2026-12-04, provisional reading of the rest of Q-4, PD-6 and PD-7)

`GET /api/appointments/:folio/receipt.pdf?patientId=` returns the receipt of a paid appointment as a PDF (D-52, D-76, UI-P05) for the patient, or the guardian of a linked minor, from `usp_datos_comprobante_cita` (014); a foreign folio is 404 (51019), an unpaid appointment is 409 `RECEIPT_NOT_AVAILABLE` (51112). The PDF is drawn with `pdfkit` in the shared module `app/server/pdf.ts` (`renderPdf`, `pdfHeader`, `pdfFieldTable`, `pdfNote`), which other documents reuse. It shows payment data and the cancellation policy, never clinical data. A paid-then-canceled appointment shows its receipt only while its payment line is `paid` (PD-6). Node tests check the `%PDF` header and the folio in the text (`app/server/test/lists.test.ts`).
