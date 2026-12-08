# SPEC-013 — Patient cancellation and refund tracking

Status: **draft**, partly built. Owner: project owner with Claude/Codex. Date: 2026-12-01. Part of milestone M3 of `plans/2026-12-01-post-entrega-plan.md`. The database part is built in `espanol/DB/009_cancelaciones.sql` and the demo routes in `app/server/routes/cancellations.ts`; what was run and what is unmet is in "Verification and result". Proposals are labeled as such and decide nothing.

## Need and scope

A patient, or the guardian of a linked minor, must be able to cancel a consultation appointment online before it starts, see beforehand how much will be refunded, and then follow each refund from entitlement to realized execution. Reception may cancel on the patient's behalf. The observable results are an appointment in status 4 "Cancelada por el paciente", a recorded entitlement (including an explicit zero), a refund request in `processing` when the entitlement is above zero, an audit row, and the refund visible in UI-P08.

In scope: the cancellation preview (UI-P06), the cancellation transaction, the refund bands (RN-07; D-75), the single internal refund helper that every refund origin reuses (patient cancellation here, doctor cancellation in SPEC-014, the incomplete-consultation choice in SPEC-006, a late payment in SPEC-012), the refund processing states (PAC-15), the simulated completion, and the patient refund tracking views (UI-P08, "Seguimiento de reembolsos").

Out of scope: the doctor's request and reception's decision (SPEC-014); the payment button and expiration (SPEC-012); the incomplete-consultation case itself (SPEC-006); services, which are never canceled or refunded (D-78); the exceptional post-start cancellation by reception (RN-07 "Exact boundaries"; IQ-08, not built); real refund execution in production (P-07).

## References

- Requirements: RF-09, RF-10, RF-28; RNF-* as applicable to transport and authorization (no new RNF).
- Rules: RN-03, RN-05, RN-07 (and its "Exact boundaries" table), RN-08, RN-09, RN-17, RN-21, RN-55, RN-59, RN-63.
- Decisions: D-04, D-24, D-38, D-51, D-75, D-78, D-79, D-80, D-81, D-82, D-85, D-86; open: P-07 (production refund mechanism and timing), P-28 (what D-79–D-81 leave open), P-10 (session and network policy).
- Alignment items (`plans/2026-11-30-artifact-alignment.md`): PAC-15 (refund steps and default state), PAC-40 (no reason asked of the patient), REC-32 and REC-33 (reception cancels only before the start and has no button for a free follow-up).
- Screens: UI-P05, UI-P06, UI-P08, UI-P13, UI-R05 (patient cancellations read-only list and cancel on the patient's behalf), UI-K05 (retired). Canvases "Paciente" P06 and P08 and "Recepción" R05 prevail over the documents (D-86).
- Related specifications: SPEC-004 and SPEC-009 (session and actor), SPEC-006, SPEC-012, SPEC-014.

## Actors, permissions, and data

- **Patient, or guardian with an account for a linked minor (Internet, authenticated, RN-55; D-41):** previews and cancels their own appointments and the minor's; lists and opens their own refunds. The actor always comes from the session, never from the request body or a caller-supplied patient id.
- **Receptionist (hospital network, on site, RN-21; D-41):** cancels on the patient's behalf through a separate staff route with the same procedure, only before the start and following the patient bands (RN-08 note in "Exact boundaries"); never executes or approves a refund (D-04); has no button for a free follow-up (REC-33).
- **Doctor, cashier, administrator:** no cancellation or refund action. The cashier never sees consultation payments or refunds (D-04). The administrator reads appointment status history and refunds read-only through the administration views.
- Inputs: appointment folio; optional reason, which the patient is never asked for (PAC-40: stored as NULL or the fixed text "Cancelada en línea por el paciente"). Outputs: bands with local cutoff instants, current band, estimated amount, resulting status, entitlement, refund state.
- Never exposed: another patient's appointments or refunds, diagnosis, prescription content, or payment-provider internals. The refund list shows folio, specialty, doctor, paid amount, percentage, amount, origin tag, and the three steps.

## Behavior

**Preview (UI-P06).** For an appointment in status 1 or 2 with `now` before the frozen start and an authorized actor, return the three bands (`t ≥ 48 h` 100%, `24 h ≤ t < 48 h` 50%, `0 < t < 24 h` 0%), their cutoff instants in local time, the current band, and the estimate from the verified payment (0 for status 1 or a free appointment). Otherwise return the reason it cannot be canceled. The text states that the cancellation cannot be undone and that appointments are not rescheduled (RN-05).

**Cancellation.** One transaction, after the global applock `agenda_citas`: re-read the status, require status 1 or 2 and `t > 0` using the database clock at commit, authorize the actor, compute the percentage with `fn_porcentaje_reembolso` from the policy frozen on the appointment, and compute the entitlement as the verified payment times the percentage, rounded to two decimals with ties away from zero (D-24). Set status 4, cancellation date and account, release the doctor, patient, and slot (RN-03), cancel the línea de captura when the status was 1, and insert the status-log row with actor type, policy, and refunded amount, recording a zero explicitly (RN-07; RN-17). When the entitlement is above zero, call the refund helper with origin `patient_cancellation`. Status 1 and free follow-up or replacement appointments give zero entitlement and no refund; canceling a free appointment forfeits its benefit (D-80).

**Refund helper (internal, not granted to the application).** The only place that inserts a refund request: one refund per verified online payment (the implementation's provisional reading of open question (4); D-82 only says that a chain refunds the original payment once), amount rounded as above, state `processing`, request time stamped, creator recorded. SPEC-006 (D-79: 100%, no administrator validation), SPEC-014 (100% on approval), and SPEC-012 (late payment) call it, so every origin follows the same states.

**Processing states (PAC-15).** A refund is created in `processing`. A simulated runner moves requests older than a configured delay to `completed`, setting execution date, provider refund id, and evidence reference (D-38). The patient sees three steps: Derecho a reembolso, En proceso, Reembolso realizado. `pending` and `failed` are never shown to the patient; whether they stay in the check constraint is open. Production timing and execution remain P-07.

**Tracking (UI-P08).** List "Sus reembolsos" for the patient and linked minors, with the filter "Origen" (Todos, Cancelada por usted, Cancelada por el médico, Consulta incompleta) and "Ver detalle". A no-show has no entry (RN-63).

**Errors.** Not cancelable status (terminal or already canceled), cancellation at or after the start, appointment not owned by the actor, refund already created, unknown folio.

## Acceptance criteria

- CA-01: Given a paid appointment 72 h before its start, when its patient cancels, then status becomes 4, the entitlement is 100% of the verified payment, one refund exists in `processing`, and the log row records the percentage and amount.
- CA-02: Given the cancellation committed exactly 48 h before the start, then 100%; 47 h 59 min 59 s before, then 50%; exactly 24 h before, then 50%; 1 s before the start, then 0% and the cancellation is accepted with no refund request and an explicit zero in the log.
- CA-03: Given a cancellation at or after the start, when the patient tries, then it is rejected with CANCEL_AFTER_START and nothing changes; reception on the patient's behalf is rejected equally (REC-32).
- CA-04: Given a payment of an odd amount canceled in the 50% band, then the entitlement is rounded to two decimals with ties away from zero.
- CA-05: Given an appointment in status 1, when canceled, then status 4, the línea is canceled, entitlement is 0, and no refund is created.
- CA-06: Given a free follow-up or replacement appointment (status 2, no payment), when the patient cancels, then status 4, entitlement 0, no refund, and the benefit is forfeited (D-80).
- CA-07: Given an appointment in status 3, 4, 5, 6, 7, or 8, when a cancellation is attempted, then it is rejected with CANCEL_NOT_ALLOWED (RN-09).
- CA-08: Given a patient who is not the owner and not the linked guardian, when previewing, canceling, or opening a refund, then the request is rejected and no data of the appointment is returned; the patient id is never taken from the body.
- CA-09: Given a request to the staff cancel route from outside the hospital network, or by a non-receptionist, then it is rejected before any procedure runs; the patient route stays reachable from the Internet with authentication (RN-21; D-41).
- CA-10: Given two concurrent cancellations of the same appointment, then exactly one succeeds, one refund exists, and the other receives CANCEL_NOT_ALLOWED; the same holds for a cancellation racing a doctor-request approval and a payment racing a cancellation, all serialized by the same lock.
- CA-11: Given a refund in `processing` older than the configured delay, when the runner executes, then it becomes `completed` with execution date, provider id, and evidence; running it twice changes nothing more; `failed` never appears in the patient list.
- CA-12: Given the refund helper called twice for the same payment, then the second call is rejected and a single refund exists.
- CA-13: Given a refund created by the incomplete-consultation choice, then it appears in UI-P08 with the tag "Consulta incompleta" and the same three steps.
- CA-14: Given a guardian, then the refunds of the linked minor are listed; given an unlinked minor's refund, then it is not returned.
- CA-15: The application login can execute the wrappers and select the views but cannot run the internal helper, the reference-instant variants, or any direct write; audit rows cannot be updated or deleted (D-51; RN-17).

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql` over SQL Server (D-85); SQL-first access (D-51). Objects it builds on: tables `cita`, `solicitud_reembolso`, `pago_en_linea`, `bitacora_estado_cita`, `politica_cancelacion`, `linea_captura`; function `fn_porcentaje_reembolso` (003); view `vw_citas_paciente` (004); procedures and fixtures with refunds in every state (005, 007); grants (006); routes, `errors.ts`, `network.ts`, and `mocks.ts` in `app/server`. The numbered tasks keep the planned names; migration 009 builds the schema, functions, procedures, and views, and the notes below record where the routes differ.

1. Schema (new migration after 007, in `espanol/DB/`): default of `solicitud_reembolso.estado` becomes `processing` (PAC-15) and fixtures align; a unique index so one verified payment is refunded at most once (provisional; open question (4), because D-82 covers only a chain); optional index on `(id_cita)`.
2. Functions: `fn_monto_reembolso`, `fn_bandas_cancelacion` (inline, no clock read).
3. Procedures: `usp_vista_previa_cancelacion`, `usp_cancelar_cita` plus `usp_cancelar_cita_con_referencia` (reference instant for tests), `usp_crear_reembolso` (internal), `usp_procesar_reembolsos` plus a parameterless wrapper. Each takes the applock `agenda_citas` and re-checks the actor's role and active state, because the application uses one login.
4. Views: `vw_reembolsos_paciente`, `vw_cancelaciones_recientes`; extend `vw_citas_paciente` with `puedeCancelar`, estimate, band, and cancellation data.
5. Endpoints: `GET /api/appointments/:folio/cancellation`, `POST /api/appointments/:folio/cancel`, `GET /api/me/refunds` (own patient plus actively linked minors, taken from the session; built as `GET /api/patients/:id/refunds`), `GET /api/refunds/:id` (not built), `POST /api/staff/appointments/:folio/cancel` (hospital network), `GET /api/staff/cancellations/recent` (hospital network). Error codes continue after 51010 and map in `errors.ts`; contract types in `shared/contract.ts`; matching behavior in `mocks.ts`. Route prefixes follow the single scheme chosen in M0. The refund runner is called by the server timer and on reads (on the refund list, no longer before the read: see "Rubric block" below) as a provisional reading of D-89 (the sweep list does not name refund completion; see open question (2)), not exposed over HTTP. The same sweep, `usp_ejecutar_barridos`, also sets the automatic consultation no-show of D-91 (a paid appointment with no check-in and no consultation started once `now > s + 15 min`, with no refund) and returns `expiredCount`, `noShowCount`, and `completedRefunds`.
6. Tests: `espanol/DB/pruebas/prueba_pago_cancelacion.sql` (every band boundary, rounding, statuses 1 and free, helper idempotency) and concurrency cases added to `prueba_concurrencia.sh`.

## Verification and result

Database tests in `espanol/DB/pruebas/prueba_cancelaciones.sql` cover CA-01 to CA-08, CA-10 (two concurrent cancellations, with `prueba_concurrencia_cancelacion.sh`), CA-11, CA-12, and CA-15; they run on a scratch copy of the database, and the run results are the PR's report, not recorded here. Unmet: CA-08 and CA-14 at the route level (no session supplies the patient; SPEC-009), and CA-10 for a payment racing a cancellation. CA-09 and CA-13 have no test of their own in this module. No manual use of UI-P06 or UI-P08 is recorded. Nothing is marked verified while a criterion is unmet.

Open questions for the owner (none decided here): (1) keep `pending` and `failed` as internal values of the refund state or drop them (PAC-15 leaves it open); (2) the simulated refund delay and its trigger; the implementation runs the simulated runner inside the D-89 sweep (timer plus application on reads), which also marks the automatic consultation no-show of D-91, as a provisional reading, since D-89 lists expiration, no-show, the clinical window and service realization but not refund completion; production timing stays in P-07; (3) whether the patient or reception may record the refund choice on the patient's behalf (P-28); (4) the exact uniqueness rule for one refund per payment (D-82 covers only a chain; migration 009 builds an unconditional unique index on `online_payment_id` as a provisional reading, which also blocks a new refund row after a `failed` one and so touches questions (1) and (8)); (5) confirmation of the planned error-code numbers.

Implementation notes (module b1, not an approval): the error names are `CANCEL_NOT_ALLOWED` (51017), `CANCEL_AFTER_START` (51018), `APPOINTMENT_NOT_FOUND` (51019), `REFUND_ALREADY_EXISTS` (51020), and `CANCEL_ACCOUNT_UNAUTHORIZED` (51021), registered in `espanol/DB/glosario.md`; CA-07 and CA-10 use `CANCEL_NOT_ALLOWED`. Route deviations: the refund list is `GET /api/patients/:id/refunds` (not `/api/me/refunds`) and there is no refund detail route; "Ver detalle" of UI-P08 has no endpoint yet. CA-08 and CA-14 are unmet until login (SPEC-009) supplies the patient from the session: the demo routes take `patientId` from the query and the body, as booking does, and the refund list returns only the given patient, not linked minors; this goes on the security backlog with the booking route. Reception cannot cancel a free follow-up or a free no-show replacement (REC-33); the patient does, forfeiting the benefit (D-80).

Open questions added by the module b1 review (for the owner; none decided here): (6) whether cancelling should close or mark obsolete a pending doctor cancellation request (`solicitud_cancelacion`) on the same appointment, and how SPEC-014 approval re-checks the appointment status; (7) whether an appointment may still be canceled after its arrival was registered (today it can, and the `llegada` row stays on a status-4 appointment); (8) what happens to the hidden seed refund in `failed` (the simulated runner completes `pending` and `processing` rows and never touches `failed`).

## Rubric block: the refund list without a sweep (2026-12-07, `038_rubrica_3p.sql`)

Reading `GET /api/patients/:id/refunds` used to run the whole sweep first, which waited for the global applock `agenda_citas` and answered 503 `DB_UNAVAILABLE` while another transaction held it. Now:

- `usp_listar_reembolsos_paciente` gains a last parameter `@retraso_minutos int = NULL` (1 to 1440, otherwise 51009). It neither writes nor takes the lock: a refund appears `completed` when it already is, or when it is still `pending` or `processing` and its request is older than the delay, which is the same condition the sweep uses to complete it. With `NULL` it returns what it returned before; the columns and the 51082 check do not change.
- The route passes the simulated delay, reads, and answers the same `RefundItem[]`; after responding it asks for a sweep without waiting (`requestSweep()`, skipped when one is running or one succeeded less than 15 seconds ago, and it never throws). The sweep that stores the completion is still the timer's (every 60 seconds), so D-89's "applied when read" holds for what the patient sees, and the stored time (`executedAt`, provider id, evidence) can be up to 60 seconds after the time shown. `usp_procesar_reembolsos` is not redefined.
- Reported checks: 40 parallel reads of the refund list with `agenda_citas` held for 9 seconds gave no 503 and a median of 83 ms (maximum 106 ms); `prueba_concurrencia_reembolsos.sh` covers only that the procedure does not take the `agenda_citas` lock, and `app/server/test/refundsRead.test.ts` covers that the route neither calls nor waits for the sweep procedure. This does not change any CA above; CA-11 keeps its meaning for the sweep.
