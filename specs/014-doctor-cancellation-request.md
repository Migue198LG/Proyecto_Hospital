# SPEC-014 — Doctor cancellation request

Status: draft. Owner: to be assigned.

## Need and scope

A doctor who cannot attend a paid appointment must not cancel it directly (D-36; RN-08). This feature lets the assigned doctor send a cancellation request with a reason, lets reception approve or reject it before the appointment starts, and, on approval, cancels the appointment with status 5 and creates the 100% refund of the verified consultation payment. Observable result: a request row, an appointment that is either unchanged (rejected) or in status 5 (approved), a refund request in processing, and audit rows for every state change.

In scope: the doctor's request screen and its tracking (UI-D06), the reception decision (UI-R05, doctor requests only), the status 5 transition, the creation of the refund request, and the audit trail. Out of scope: patient cancellation and the refund bands (SPEC-013); refund tracking screens and the simulated refund processing (SPEC-013); incomplete consultations, which the doctor declares instead of requesting cancellation (SPEC-006); services, which are not cancelable (D-78); any exceptional post-start cancellation by reception (REC-32: the canvas does not use it). This is module M3 of `plans/2026-12-01-post-entrega-plan.md`, and this spec is the single owner of the doctor-request procedures; the doctor module only consumes them.

## References

- Requirements: RF-09, RF-10, RF-15, RNF-03, RNF-04, RNF-08.
- Rules: RN-08, RN-09, RN-17, RN-58; the "Request cancellation as doctor" and "Approve or reject a doctor's cancellation request" rows of the permission matrix in `docs/03-business-rules.md`. No PRN proposal is accepted for this feature.
- Decisions: D-04, D-24, D-36, D-38, D-41, D-47, D-54, D-51, D-85, D-86. Open questions: P-10 (doctor non-clinical functions and network), P-07 (production refund execution).
- Alignment items (`plans/2026-11-30-artifact-alignment.md`): MED-18 and REC-31 (rejection needs a reason), MED-19 (request only before the start; a sent request is not withdrawn; the case of a request still pending at the start is open), MED-20 (every doctor function only from the hospital network), PAC-15 (refund starts in processing), REC-32. A numbered label on the canvas for the no-withdrawal rule is not a recorded decision and is not cited as one.
- Screens: UI-D06 (Médico D06 Solicitudes de cancelación and Solicitud), UI-R05 (Recepción R05 Cancelaciones), UI-D01 and UI-D02 (marker "Cancelación solicitada"), UI-P08 (the resulting refund, "Cancelada por el médico").

## Actors, permissions, and data

- Doctor: creates a request for their own appointments only; reads their own requests and decisions. Never cancels, never sees refund data, never collects money (D-54). Hospital-network only in this PR. D-99 makes the doctor's request routes reachable from outside with a session; that change lands with PR #9, where sessions and roles exist (here the role check is still a placeholder, so moving the routes off site would expose them without authentication).
- Receptionist: lists pending requests, approves, or rejects. A rejection requires a reason; an approval needs none. Hospital-network only (D-41; RNF-03). Reception gains no payment, refund, or clinical access (D-04; D-35).
- Patient and guardian: do not act here; they see the appointment as "Cancelada por el doctor" and the refund in their tracking (UI-P05, UI-P08). Cashier and administrator: no action; the administrator reads the audit rows (RN-58) and does not validate this cancellation (D-47).
- Inputs: request: appointment folio or id and a reason (up to 300 characters, as `solicitud_cancelacion.motivo`); decision: request id, decision (approve or reject), and a reason when rejecting (up to 300 characters). The actor always comes from the session (SPEC-009), never from the body, and each procedure re-checks the role and active state.
- Outputs: the request with its state (pending, approved, rejected), decision date, receptionist name, and rejection reason; on approval, the appointment in status 5 and one refund request.
- Never exposed: clinical data of any kind, payment references, and the refund amount to the doctor.

## Behavior

Preconditions for a request: the actor is an active doctor; the appointment belongs to that doctor; its status is 2 (paid, MED-19); no prescription exists for it (the consultation has not started); the database clock is earlier than the appointment's start; no request is pending for it.

1. Request: the procedure takes the global applock `agenda_citas` (as the existing booking and expiration procedures do), validates the preconditions, and inserts a pending request. The appointment stays in status 2 and in the doctor's agenda, marked "Cancelación solicitada". A sent request cannot be withdrawn (MED-19).
2. Reject: requires a pending request, the clock earlier than the start, and a non-empty reason (MED-18; REC-31). The request becomes rejected with receptionist, date, and reason; the appointment is unchanged.
3. Approve: requires the same checks and re-reads the appointment under the lock. In one transaction: the request becomes approved; the appointment moves from 2 to 5, with the cancellation date and the refund entitlement equal to the price paid (100%, RN-08; D-36, regardless of the patient bands); one `bitacora_estado_cita` row is inserted with actor type receptionist, the policy and the refunded amount (RN-17); the refund is created by calling `usp_crear_reembolso` (SPEC-013) with origin `doctor_cancellation` for the verified payment, in state processing (PAC-15), simulated online (D-38). Slot, doctor, and patient are freed (RN-03). Nothing leaves status 5 (RN-09).
4. Errors: a missing, foreign, or non-pending request; an appointment no longer in status 2 (for example the patient canceled first); a start already reached; a second pending request; a missing rejection reason. Each maps to a documented error code without leaking SQL details.
5. Request still pending at the start time: open (MED-19; see Open questions). Until the owner decides, the decision procedure refuses any decision once the clock reaches the start, and nothing else changes the appointment automatically.

Boundaries: "before the start" is a strict comparison against the frozen start, `now < start_at`, with the clock read after the locks. A follow-up or replacement appointment (status 2, no payment, D-80) has no payment to refund; D-80 does not decide how a doctor request on it behaves (open, arising from D-80 under P-34). Provisional behavior of the current code, not a rule: the request is accepted and its approval sets status 5 with entitlement 0, creates no refund, and does not restore the free-appointment benefit, so the patient is left with neither a consultation nor a refund.

## Acceptance criteria

- CA-01: Given an active doctor with a status 2 appointment of their own before its start and no pending request, when the doctor sends a request with a reason, then a pending request exists, the appointment stays in status 2, and the agenda shows "Cancelación solicitada".
- CA-02: Given a request without a reason, or with a reason over 300 characters, when it is sent, then it is rejected with a validation error and nothing is stored.
- CA-03: Given an appointment in status 1, 3, 4, 5, 6, 7 or 8, or one with a prescription, or one whose start has been reached, when the doctor requests cancellation, then the request is rejected and nothing is stored.
- CA-04: Given a pending request, when the doctor sends another for the same appointment, then it is rejected and the unique pending index is not violated by a race of two simultaneous requests (exactly one succeeds).
- CA-05: Given an appointment of another doctor, when a doctor requests its cancellation, then it is rejected as not found or forbidden and reveals nothing about the appointment.
- CA-06: Given a pending request and the clock before the start, when reception approves, then the appointment is in status 5, the refund entitlement equals the price paid, one `bitacora_estado_cita` row records the change with receptionist as actor type, one refund request exists with origin `doctor_cancellation` in processing, and the slot is bookable again.
- CA-07: Given a pending request, when reception rejects with a reason, then the request is rejected with that reason and receptionist, the appointment is still status 2, and no refund request exists. Rejecting without a reason is refused and the request stays pending.
- CA-08: Given a pending request whose appointment the patient canceled first (status 4), when reception approves, then the approval fails with a state conflict, no second refund exists, and the status log has no extra row.
- CA-09: Given two receptionists deciding the same request at the same time, when both submit, then exactly one decision is stored and the other receives a conflict; one approval never creates two refund requests.
- CA-10: Given the clock exactly equal to the start, when anyone decides a pending request, then the decision is refused (strict `now < start_at`); one instant earlier it succeeds.
- CA-11: Given a request from a client outside the hospital network, or by a patient, cashier, or administrator session, or an anonymous call, when any request or decision route is called, then it is rejected before reaching the database with `OUTSIDE_HOSPITAL_NETWORK` or a role error, and the application login cannot update `solicitud_cancelacion` or `cita` directly.
- CA-12: Given the audit tables, when any approval has run, then no update or delete is possible on the inserted `bitacora_estado_cita` row (RN-17; RNF-08).
- CA-13: Given a doctor session, when it reads requests, then only its own requests appear and no refund amount, payment reference, or clinical field is returned.

## Technical plan and tasks

Stack per D-85: Node.js, TypeScript, Express, and `mssql`; SQL Server in a local Docker container for development. Existing objects (`espanol/DB/001`–`007`, `app/server`): tables `solicitud_cancelacion` (with the unique index `uq_solicitud_cancelacion_pendiente`), `cita`, `bitacora_estado_cita`, `solicitud_reembolso`, `pago_en_linea`; function `fn_porcentaje_reembolso`; the applock pattern and the wrapper plus `_con_referencia` convention of `usp_agendar_cita`; `requireHospitalNetwork` and `requireStaffRole` in `app/server/network.ts`; the error table in `app/server/errors.ts`. Built in migration `espanol/DB/010_solicitudes_cancelacion.sql` (module b2); the points that differ from the original plan are noted below.

Schema changes (as a migration in `espanol/DB/`, per D-51 and the alignment plan): a CHECK requiring `nota_decision` when `estado = 'rejected'` (MED-18; optional rename to a rejection reason); `solicitud_reembolso.estado` default processing (PAC-15, shared with SPEC-013, one owner for the change). No withdrawn state (MED-19).

Procedures (Spanish names, each granted to the app identity with `EXECUTE` only; wrapper reads the clock, `_con_referencia` takes the reference instant for tests):
- `usp_solicitar_cancelacion_doctor` (and `_con_referencia`): actor account, appointment, reason.
- `usp_resolver_solicitud_cancelacion` (and `_con_referencia`): actor account, request, decision, reason. This single name replaces the variants used in the research notes.

Views (`SELECT` only): `vw_solicitudes_cancelacion_doctor` (own requests, no clinical or payment columns; once decided, the receptionist's name and REC identifier, MED-18) and `vw_solicitudes_cancelacion_recepcion` (pending and decided, with patient name, folio, doctor, start). `vw_agenda_doctor` is unchanged: the marker comes from `isOpen` of `vw_solicitudes_cancelacion_doctor` (a pending request on the appointment). Deciding a request is also refused when the appointment already has a prescription (the consultation started, 51026).

Endpoints (Express, session-authenticated, all behind `requireHospitalNetwork`): `POST /api/doctor/cancellation-requests`, `GET /api/doctor/cancellation-requests`, `GET /api/reception/cancellation-requests`, `POST /api/reception/cancellation-requests/:id/decision`, all under the staff prefix chosen in M0 (the paths here only name the resources). New error codes (not-pending, state conflict, reason required, already requested) are added to `errors.ts`; assigned codes: 51022 (misconfigured demonstration doctor), 51023 (request not allowed), 51024 (already pending), 51025 (not pending), 51026 (appointment changed, including a prescription), 51027 (start reached).

Tasks: (1) migration and permissions; (2) the two procedures with an SQL test in `espanol/DB/pruebas/` covering CA-01 to CA-10, including a concurrency script like `prueba_concurrencia.sh`; (3) views and grants; (4) routes, contract, and error mapping; (5) UI-D06 and UI-R05 wiring. Single owner for these files; SPEC-013 owns the patient cancellation procedure and the refund states.

## Verification and result

Built, with SQL tests (`espanol/DB/pruebas/prueba_solicitudes_cancelacion.sql`) and a concurrency script (`prueba_concurrencia_solicitud.sh`); their results are recorded here once run on a scratch copy. Still pending: UI-D06/UI-R05 wiring, the CA-11 role check (until login exists, D-87), and review. Original plan: the SQL tests and the concurrency script against the Docker SQL Server, then route tests for CA-11 and CA-13. Refund processing is simulated (D-38); nothing here proves production network enforcement or production payment integration (P-07).

Open questions for the owner:
- A request still pending at the start time (MED-19): refuse the late decision and let the appointment follow the normal path, auto-reject the request at the start, or let reception still approve? Not decided here.
- Does a patient's own cancellation close a pending doctor request (moot) or leave it pending until reception answers (CA-08 assumes the latter)?
- A doctor request on a free follow-up or replacement appointment (D-80; arising under P-34, still open): allowed, and what does the patient get when reception approves it? The current code allows it, and approval sets status 5 with entitlement 0, creates no refund and does not restore the follow-up or replacement right, so the patient ends with neither a consultation nor money back, and RN-09 prevents undoing it. Options for the owner: refuse the request on a free appointment, restore the free right, or refund the original payment. Not decided here. The Codex gate (2026-12-02) treats this as a decision blocker for merging PR #5, because an approval loses the patient's free right irreversibly; it suggests refusing requests and approvals on free appointments until the owner decides, which is itself one of the options above.
- Doctor requests and rejections change no appointment status, so they produce no `bitacora_estado_cita` row; is the request row itself the audit record, or is a separate event wanted (RN-17; RF-15)?
- MED-20 extends the hospital-network restriction to every doctor function, while D-41 covers clinical functions and P-10 keeps the rest open; confirm for the request screens.
- Check-in before the decision: the patient may check in from 15 minutes before the start, and reception may still approve then, canceling an appointment of a patient who is already on site. Should a recorded check-in block the decision or ask for a confirmation? The current code allows it.
- A pending request whose appointment the patient or reception canceled stays pending: reception can neither approve nor reject it (51026), and the doctor's list keeps it as pending although `isOpen` is false. Should reception be able to reject (close) it, or should such a request close by itself? Related to the second question.
- Does reception see the outcome amount of an approval (`refundAmount`, `refundState`), as it already does for its own cancellations (SPEC-013), or only the state, the folio and the appointment status (D-04; D-35)?
- Until login exists (D-87) role checks on the staff routes are not enforced, so any client on the hospital network, including the doctor's own screen, can call the decision route. SPEC-014/CA-11's role rejection is pending the login work in `docs/09-roadmap.md`.
