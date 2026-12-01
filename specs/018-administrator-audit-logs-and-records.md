# SPEC-018 — Administrator audit logs and records

Status: draft. Owner: to be assigned.

## Need and scope

The administrator needs to read, on site, the hospital's audit logs and its records, and to see on the home screen how many things are waiting. This spec covers four read-only surfaces of the Administración canvas (D-86): the home summary (UI-A01, alignment item ADM-33), the three audit-log tabs (UI-A06: appointment status, doctor-patient consultation history, activity and accounts; ADM-25, ADM-27) and the hospital records search (UI-A09; ADM-34). It also fixes what these reads must never return: a consultation in progress and the content of an incomplete one (D-42; RN-58).

Out of scope: any write action. The review queue and sale-void decisions belong to SPEC-016, the catalogs to SPEC-017, receptionist accounts to SPEC-004, and login and sessions to SPEC-009. The home screen only counts those items. Insert-only writing of log rows stays inside the operations that cause the events (RN-17; RNF-08); this spec adds no log writer.

## References

- Requirements: RF-15 (record and view audit logs), RF-30 (administrator read access); RNF-03 (hospital network), RNF-04 (server-side authorization), RNF-08 (traceability), RNF-11 (generic failures).
- Rules: RN-17 (logs are read and insert only), RN-21 (hospital network, on site), RN-58 (administrator read scope), RN-59 (incomplete consultation). No PRN-* proposal is accepted for this feature.
- Decisions: D-30 (autosave, in-progress consultation), D-35 (administrator reads all hospital data), D-41 (a VPN is not proof of presence), D-42 (nothing of a consultation in progress or of an incomplete one's content), D-51 (SQL-first, `EXECUTE`/`SELECT` only), D-61 (source labels of health data), D-79 (the incomplete-consultation refund has no administrator step), D-85 (stack), D-86 (canvases are the source).
- Open questions (not decided here): P-12 (who else may view each log; whether the administrator's own reads are logged), P-10 (session details, so the actor identity is a parameter until SPEC-009 exists).
- Screens: UI-A01, UI-A06, UI-A09. Alignment items (`plans/2026-11-30-artifact-alignment.md`): ADM-25, ADM-27, ADM-33, ADM-34, ADM-29, ADM-30, ADM-31, ADM-32. The canvas "Administración" (A06-Bitacoras, A09-Expedientes, Main) is a review candidate under D-86; the errors the alignment plan lists (ADM-29, ADM-30, ADM-31) are not copied.

## Actors, permissions, and data

- Actor: the administrator account only (role 5). No other role reads these views. Reception, the cashier, doctors, and patients receive a permission error. Every route requires the hospital network (RNF-03; RN-21; D-41) and then the administrator role on the server (RNF-04); an unknown URL or id gives the same answer as a forbidden one where it would reveal existence (RNF-11).
- Logs are read-only. No route accepts a write verb under `/api/admin/logs` or `/api/admin/records`; `UPDATE` and `DELETE` on every `bitacora_*` table stay denied (RN-17; `006_permisos.sql`). The application identity keeps `SELECT` on views and `EXECUTE` on procedures only (D-51).
- Data scope: the administrator reads all hospital data (D-35; RF-30) except (a) a consultation in progress and its autosaved content, shown only as the literal row "Consulta en curso — visible solo para el médico asignado", and (b) the autosaved content of an incomplete consultation (D-42; RN-59). Prescriptions appear only in their final issued state. Log views carry no clinical columns (ADM-27). A refund decision shows only decision, reason, actor, time, and outcome (D-42; UI-A06).
- Health data in records shows its source and date: "Reportado por el paciente", "Reportado por el tutor", or "Registrado por el médico en consulta" (D-61; ADM-34).
- Technicians and staff records are readable (RF-30; ADM-32); the Usuarios screen lists staff accounts only and is SPEC-004 territory.
- Whether the administrator's own reads are logged is open (P-12): P-12 stays open, so the build logs none and this is revised when the owner answers P-12.

## Behavior

1. Home summary (UI-A01; ADM-33). One read returns eight counts: items to review, today's appointments by status (local hospital day), open incomplete-consultation cases, today's sales, medications out of stock, catalog sizes, active and inactive reception accounts, and today's log entries. The review count comes from the same view as the review list of SPEC-016, so the count and the list always agree (ADM-30). Items such as incomplete-consultation refunds never count (D-79). Metrics are marked "to validate" in UI-A01; they stay read-only counts.
2. Appointment status log (ADM-25). Lists `bitacora_estado_cita` through `vw_bitacora_estado_cita`: folio, local time, previous and new status ("Sin estatus (cita nueva)" on creation), policy, applied band, refunded amount, derived actor, and reason. Filters: period and new status. Newest first, paged.
3. Doctor-patient history log. Lists `bitacora_historial_consulta`: user, role, folio, patient, prescription folio, doctor, outcome, specialty, and room. It never shows diagnosis, findings, or instructions. The canvas column "Equipo" has no source column (only `ip_cliente`); it is an open question below.
4. Activity and accounts feed (ADM-27). One feed that unions account events (`bitacora_evento_cuenta`), arrivals, incomplete-consultation cases and refund outcomes, service events (`bitacora_solicitud_servicio`), sales, and void decisions, with category, folio, actor, and detail. Filters: period, type, and actor. Events recorded by SPEC-009, SPEC-012 to SPEC-017 appear here once those specs write them.
5. Records (UI-A09). Search by name, folio, or e-mail with a type filter (patient, walk-in customer without account, incomplete consultation, consultation in progress). Opening a record shows appointments, issued prescriptions, service results, payments and refunds, sales, and health data with source labels. A consultation in progress or the content of an incomplete one is replaced by the fixed literal and no content field is sent.
6. Dates and times: stored in UTC, shown in the hospital's local time (`fn_hora_local`). A period filter covers whole local days, both ends inclusive; an end before the start is rejected.
7. Errors: invalid filter or id gives a validation error; outside the hospital network gives the network error; a database failure gives the unavailable error. Messages stay generic (RNF-11).
8. Empty states: a period with no entries returns an empty list, not an error.

## Acceptance criteria

- CA-01: Given an administrator on the hospital network, when the home summary is requested, then eight counts return, and the review count equals the number of rows of the review view.
- CA-02: Given a request from outside the hospital network, even with valid administrator credentials, when any route of this spec is called, then it is rejected before any data is read (RNF-03; D-41), including a forged forwarding header.
- CA-03: Given a receptionist, cashier, doctor, or patient identity, when any route is called directly with a known URL, then it is rejected for role and returns no data (RNF-04).
- CA-04: Given any write verb (`POST`, `PUT`, `PATCH`, `DELETE`) on a log or records route, then it is rejected and nothing changes (RN-17).
- CA-05: Given the application identity, when it attempts `UPDATE` or `DELETE` on each `bitacora_*` table, then SQL Server denies it.
- CA-06: Given a consultation in progress, when records are searched or opened, then the row shows only "Consulta en curso — visible solo para el médico asignado", and no diagnosis, findings, measurements, or prescription entry is in the response (D-30; D-42).
- CA-07: Given an incomplete consultation whose autosaved content exists, when the case is opened, then its status and case data show but the autosaved content never does (D-42; RN-59).
- CA-08: Given a closed consultation, when its prescription is opened, then the final issued prescription is shown read-only with no edit action.
- CA-09: Given an appointment created and later canceled by the patient, when the status log is read, then the creation row reads "Sin estatus (cita nueva)" and the cancellation row shows policy, band, and refunded amount (ADM-25).
- CA-10: Given status log entries on the last evening and the next morning in local time, when filtered by one local day, then each entry appears under its local day, not its UTC day.
- CA-11: Given a period whose end precedes its start, or an unknown status or type, when requested, then the request is rejected as invalid and nothing is returned.
- CA-12: Given a record with a self-reported and a clinician-recorded value of the same measure, when shown, then each carries its source label and the most recent is current (D-61).
- CA-13: Given log rows being inserted while the feed is read, when two reads run in sequence, then the second shows the new row, and neither read blocks the insert.
- CA-14: Given the activity feed, when its columns are checked, then none carries diagnosis, findings, prescription instructions, or result content.
- CA-15: Given P-12 still open, when an administrator reads a record and it finishes, then the build creates no log row; this criterion is revised when the owner answers P-12.

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql` (D-85); SQL Server 2022 in Docker for development, with 2019 or later compatibility. Existing objects: the Spanish database `espanol/DB/001`–`007` (tables `bitacora_evento_cuenta`, `bitacora_solicitud_servicio`, `bitacora_estado_cita`, `bitacora_historial_consulta`; view `vw_bitacora_estado_cita`, built; view `vw_revision_administrador`; functions `fn_hora_local` and `fn_porcentaje_reembolso`), and the server in `app/server` (`network.ts`, `errors.ts`, `routes/`). All items below are planned, not built. Production code under `app/` and `espanol/DB/` is touched only by the owner's work after this spec is agreed.

- Views (planned, `SELECT` only, no clinical columns): `vw_admin_resumen`, `vw_admin_historial_consulta`, `vw_admin_actividad`, `vw_admin_expediente_paciente`, and companions per record type (appointment, issued prescription, service result, payment, sale). Period and status filters are applied in the route with parameters, never concatenated SQL.
- Procedures (planned): `usp_buscar_expedientes(@texto, @tipo)` for the search, returning the fixed literal instead of content for in-progress and incomplete consultations; if the owner answers plan Q-1 with option (b), a configured demo actor is used and the procedure re-checks the role; otherwise the actor comes from the SPEC-009 session.
- Routes (planned, under a new administrator router with `requireHospitalNetwork` and then `requireRole('administrator')` (the SPEC-009 middleware)): `GET /api/admin/summary`; `GET /api/admin/logs/appointment-status`; `GET /api/admin/logs/consultation-history`; `GET /api/admin/logs/activity`; `GET /api/admin/records`; `GET /api/admin/records/patients/:id`; `GET /api/admin/records/prescriptions/:folio`. Errors reuse the shared registry in `errors.ts`; new `THROW` numbers go in that registry, not here.
- Schema changes: none planned for the logs themselves. If the owner decides the "Equipo" column, a nullable device-name column or a derived label is added (open question). `006_permisos.sql` gains `SELECT` on the new views for the application role and keeps `DENY UPDATE, DELETE` on every `bitacora_*`.
- Tasks: (1) views, (2) search procedure, (3) permissions, (4) router and routes, (5) fixtures aligned with the canvas (one deactivation timestamp for DOC-DER-00013, ADM-31; Silvia's refund shown as completed, ADM-29), (6) tests for CA-01 to CA-15, (7) Spanish mirror and `trace_check.py`.
- Dependencies: SPEC-004 and SPEC-009 (identity and role), SPEC-006 (incomplete-consultation case), SPEC-016 (review view), SPEC-017 (catalog change log, if the owner approves it), and the modules that write the events read here.

## Verification and result

Not executed. This is a draft specification; nothing is built, tested, or connected. Verification will record, per CA, the case run against the real database and routes, separating fixtures from real flows. Open questions:

- P-12: who else may read each log, and whether the administrator's reads are logged. The canvases print "por definir".
- The canvas column "Equipo" of the history log has no source column; derive it from `ip_cliente` and role, or add a device-name column. Owner decision.
- Which log tabs show service-payment incidents: none exist since D-83, so the feed omits them unless the owner reverses it (canvas readings C-01 and C-02 of the alignment plan are owner sign-offs).
- Paging size and the retention of old log pages are unspecified.
- Initial threshold and exact metrics of the home cards are marked "to validate" in UI-A01.
