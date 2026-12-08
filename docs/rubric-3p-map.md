# Third-term rubric map: where each point is shown

Status: draft, 2026-12-07. Maps each of the 11 rows of the third-term rubric (`contexto/Rúbrica_Eval_Proyecto_3P.pdf`; the weights add up to 100) to the route, the SQL object, and the demonstration that shows it, as built by migration `espanol/DB/038_rubrica_3p.sql` and the server of the rubric block. It complements `../plans/2026-12-06-final-delivery-rubric.md`, which holds what the rubric asks and the decisions that cover it, and it decides nothing: every D-*, RN-*, and UI-* is cited, never defined, here. The file name breaks the `docs/NN-<slug>.md` pattern on purpose (see `10-repository-structure.md`).

**Note on the front.** The front runs on the API (PR 41): the patient, reception, cashier, administration, and doctor pages read the real server. The two doctor screens of the rubric, the list of prescriptions with the whole history and the patient log, use `GET /api/staff/doctor/prescriptions` (page "Recetas") and `GET /api/staff/doctor/patient-log` (page "Bitácora de citas", by full name or patient number) since PR 45; the same points can also be shown through the API (`app/server/requests.http`) and in SSMS (`espanol/DB/pruebas/demo_ssms/`). Since 2026-12-08 the doctor's medical record (UI-D03) and "Mi perfil" (D-121) read the database too, through `usp_expediente_doctor` and `usp_perfil_doctor` of migration `040_expediente_perfil_medico.sql` (`GET /api/staff/doctor/patient-file/:folio` and `GET /api/staff/doctor/profile`, on site only); `espanol/DB/pruebas/preparar_demo_expediente.sql` gives the seed patient Lucía Hernández a paid appointment with DOC-MGE-00014 now, with her arrival registered, to show it. Migration `041_reembolso_caso_pago_publico_alergias.sql` adds three more: the patient chooses the refund of an incomplete-consultation case online (D-79), a patient without an account pays the appointment that reception booked on the public "Pagar con línea de captura" page (D-139), and the doctor records allergies during the consultation in progress (MED-04). Reception still has no screen to book an appointment for a patient without an account.

Staff routes work from the hospital network only; the doctor's routes listed here are on site only too (D-122), except that today `POST` and `GET /api/staff/doctor/cancellation-requests`, `GET /api/staff/doctor-agenda`, `PATCH /api/staff/me/contact`, and `PATCH /api/staff/me/password` are still reachable off site through `DOCTOR_OFF_SITE` in `app/server/network.ts` (the consultation, prescription, and patient-log routes are already on site only): a difference with D-122 that block 2, still pending, closes in `app/server/network.ts`. The demonstration data come from `espanol/DB/pruebas/preparar_escenarios_demo.sql` (its final table gives `acceso_paciente` and `acceso_medico` for each scenario), `preparar_demo_recetas.sql`, and the seed, which migration `039_datos_rubrica_minimos.sql` (data only, 2026-12-08) completes so that every table the rubric reads holds at least 10 rows (prescription verifications of sales, catalog change log, and past sessions); every demo account signs in with the public demonstration password of `app/README.md`.

## Map

| Rubric point | Points | Screen or route (role and network) | SQL object | How it is shown | Decisions |
| --- | --- | --- | --- | --- | --- |
| Cancel an appointment | 15 | `GET /api/appointments/:folio/cancellation` and `POST /api/appointments/:folio/cancel` (patient); `POST /api/staff/doctor/cancellation-requests` (doctor; today also reachable off site, see the note above); `POST /api/staff/reception/cancellation-requests/:id/decision` (reception, on site); the 8-hour term, by the timer | `fn_porcentaje_reembolso`, `fn_bandas_cancelacion`, `usp_vista_previa_cancelacion`, `usp_cancelar_cita`, `usp_vencer_citas`, `usp_solicitar_cancelacion_doctor`, `usp_resolver_solicitud_cancelacion` | Scenarios A (50%), B (0%), I (100%), C and C2 (8 hours), and F (doctor, 100%) of `preparar_escenarios_demo.sql`; the API with the `acceso_paciente` of its table; SSMS `03_cancelaciones.sql` | RN-06, RN-07, RN-08, D-36, D-75, D-132 |
| Update the appointment status | 15 | `POST /api/appointments/:folio/payment` (patient; with "Simular pago rechazado", D-138); No-show, by the timer every 60 seconds | `usp_pagar_cita_simulado`, `usp_marcar_inasistencias`, `usp_ejecutar_barridos` | Scenario D (1 to 2) and E and E2 (2 to 7); SSMS `04_estatus.sql` and `09_barrido_servidor.sql`; the server log shows "Sweep: …" | D-38, D-89, D-131, D-148 |
| Register and deactivate a doctor | 5 | `POST /api/staff/reception/doctors` and `POST /api/staff/reception/staff/:employeeId/status` (reception, on site) | `fn_bloqueos_baja_doctor`, `usp_cambiar_estado_cuenta_personal`; the account is marked inactive and never deleted | SSMS `07_baja_medico.sql`: DOC-ONC-00030 is rejected (51066 with the folios) and DOC-ONC-00031 is accepted and keeps its history; API 409 and 200 | D-35, D-116, D-126 |
| Show only the doctor's appointments | 5 | SSMS only (no route) | `usp_citas_por_nombre_medico` (redefined in 038) | SSMS `08_lecturas_rubrica.sql` with `N'Dr. Andrés Salas Quiroga'`: attended and pending-care appointments | D-122 |
| Generate a prescription | 10 | `POST /api/staff/doctor/consultations/:folio/start`, `PUT …`, `POST …/close`, `GET /api/staff/doctor/prescriptions/:folio` and `…/pdf` (doctor, on site) | `usp_iniciar_consulta`, `usp_guardar_consulta`, `usp_cerrar_consulta`, `usp_obtener_receta_doctor`, `usp_resultado_receta`, `fn_inicio_consulta_permitido` | Scenario G (today's appointment with its arrival; the doctor is the `acceso_medico` of the table): start, write 2 or 3 medications and the duration, close (the appointment becomes "Atendida"), and open the view and the PDF | D-30, D-55, D-57, D-112, D-120 |
| Issue the patient's total (ticket) | 10 | `GET /api/staff/tickets/patients/:id` (reception and administrator, on site) | `usp_emitir_ticket_paciente`, `fn_ticket_paciente`, `fn_total_ticket_paciente`; `usp_ticket_paciente` (administrator, SSMS) | Seed patients 10 (2555.00 in 5 lines) and 12 (1080.00 in 5 lines); API and SSMS `08_lecturas_rubrica.sql` | D-113, D-144, D-147 |
| Show every prescription the doctor issued | 10 | `GET /api/staff/doctor/prescriptions` (the signed-in doctor, the whole history, on site); by name or license, in SSMS | `usp_listar_recetas_doctor` (app), `usp_recetas_emitidas_medico` (SSMS, accent-insensitive) | SSMS `08_lecturas_rubrica.sql` by the doctor's license (read from the database) and by `N'andres salas quiroga'`; the API with DOC-MGE-00014, after `preparar_demo_recetas.sql` (4 prescriptions added to the 2 of the seed) | D-122, D-142 |
| Show the doctor the log of their patients | 10 | `GET /api/staff/doctor/patient-log?patientId=` or `?name=` (doctor, on site) | `usp_listar_bitacora_citas_paciente`, `vw_doctor_bitacora_citas` | DOC-MGE-00014 with patient 12: 14 movements of 4 doctors (confirmed over 001–038), the diagnosis only on the doctor's own appointments and "—" on the rest; DOC-CAR-00001 gives 0 rows; SSMS `08` | D-114, D-117 |
| Two stored procedures | 5 | SQL Server (the server also runs them through `usp_ejecutar_barridos`) | `usp_vencer_citas`, `usp_marcar_inasistencias` | SSMS `01_sp_vencer_citas.sql` and `02_sp_marcar_inasistencias.sql`, before and after | D-51, D-89 |
| Two triggers (INSERT and UPDATE) | 10 | SQL Server | `trg_bitacora_estado_cita_valida_insercion` (AFTER INSERT), `trg_bitacora_estado_cita_solo_insercion` (INSTEAD OF UPDATE, DELETE); extra: `trg_servicio_bitacora_catalogo` (AFTER INSERT, UPDATE, records) | SSMS `06_trigger_insert.sql` (51090) and `05_trigger_update.sql` (51100); extra `10_trigger_bitacora_catalogo.sql` | D-115 |
| Patient's appointment history | 5 | `GET /api/patients/:id/appointments` (the patient or the guardian); by name, in SSMS | `usp_listar_citas_paciente` (app), `usp_historial_citas_paciente` (SSMS) | Patient 12 (Lucía Hernández Ortega): 5 appointments in 4 statuses; SSMS `08` by id and by name | UI-P05 |

Total: 100.

## Differences between the rubric and the decisions

To mention to the instructor; none is changed here.

1. **No-show.** The system marks "No acudió" at start + 15 minutes without an arrival (D-131, D-148), earlier than the rubric's "once the appointment day has passed". There is no late arrival.
2. **Ticket.** The rubric asks for "the total to pay"; the ticket adds up what is **already paid** in services and finished sales, with no debts (D-113). Reception and the administrator issue it, and reception sees only the ticket (D-147).
3. **Prescription, "only on the appointment date".** The system is stricter: it requires the registered arrival (D-55) and does not let the consultation start before the scheduled time (a provisional rule of the consultation procedures). In turn it allows closing up to start + 24 hours (D-57), even when that falls on the next day.
4. **Band limits.** At exactly 48 hours 100% is refunded and at exactly 24 hours 50%. From the start on, the appointment can no longer be canceled (RN-07, D-75).
5. **Doctor unavailability.** It is not a recorded absence (D-132) but the doctor's request with a reason, approved by reception before the start, with 100% (RN-08, D-36, D-122).
6. **8-hour payment term.** It runs from booking and is applied by a server sweep every 60 seconds (it can arrive up to 60 seconds late) and by every read or write of the patient's appointments. It does not use SQL Server Agent (D-89). The refund list reads the effective state without a sweep, and the time the sweep stores for a completed refund can be up to 60 seconds after the time shown.
7. **Prescriptions "by full name or license".** In the app the doctor sees only their own, by session (D-142). The search by name or license is shown in SSMS.
8. **Doctor's appointments by name.** They are shown in SSMS. The doctor's app has the agenda and the consultations by session (D-122).
9. **Log.** The diagnosis comes only from the prescriptions issued by the consulting doctor, and "—" on the others (D-114). The doctor sees only patients with whom they have an appointment in status 2, 5, 6, or 8 (D-117). The diagnosis repeats on every movement of the same appointment.
10. **Doctor deactivation.** Besides assigned appointments, a consultation to close and a pending cancellation request block it (D-126). It is a deactivation; nothing is ever deleted.
11. **UPDATE trigger.** It is INSTEAD OF UPDATE, DELETE and *rejects* the change, so that the log is insert-only. The INSERT one validates the row (D-115). As an extra there is a trigger that *records* in the catalog log.
12. **Patient's history.** The patient sees it in the app by session. The search by id or full name is shown in SSMS.

## Demonstration script

Rehearsed on 2026-12-08 on a database built from `main` (f3136cc, plus PR 46): every row of the map worked in the app and in SSMS. Follow it in this order on one database, so that no scenario is used twice. Take the e-mails, the doctors' identifiers, and the folios from the final table of `preparar_escenarios_demo.sql` (columns `folio`, `acceso_paciente`, and `acceso_medico`); the ones named here are those of a first run and change with every run. The numbers in "What to say" are those of "Differences between the rubric and the decisions" above.

### Before the class

1. Build the database the same day: `npm run demo:local-reset` on the presenter's laptop or `npm run demo:reset` with Docker (`espanol/DB/pruebas/demo_ssms/README.md`). Prepare the scenarios less than 2 hours before the class and inside the doctors' working hours; otherwise G is inserted directly and cannot start before its time, and the refund bands of A, B, and I move.
2. Leave the application server stopped until step 3 below.
3. Staff screens work only from the addresses in `HOSPITAL_NETWORK_CIDRS` (`app/README.md`); check that the browser's address is listed.

### In front of the instructor

| Step | Rubric point | Who | What to do | What is seen | What to say |
| --- | --- | --- | --- | --- | --- |
| 1 | Two stored procedures | SSMS, server stopped | Run `01_sp_vencer_citas.sql` (C) and `02_sp_marcar_inasistencias.sql` (E) | Before and after: C becomes "Cancelada por falta de pago" and E "No acudió" | 6 and 1 |
| 2 | Two triggers | SSMS, server stopped | Run `06_trigger_insert.sql` and `05_trigger_update.sql` (H; both roll back); optionally `10_trigger_bitacora_catalogo.sql` | Errors 51090 and 51100; the log is unchanged | 11 |
| 3 | Update the status (timer) | Server | Start the server; do not run `03` or `04`, which consume A, B, I, C2, F, D, and E2 | Within a minute the log shows "Sweep: …"; C3 expires about 5 minutes after the preparation | 6 |
| 4 | Cancel an appointment | Patient A | "Citas", "Cancelar cita" | The 50% preview with the three bands, then "Cancelada por el paciente" and the refund in process | 4 |
| 5 | Cancel an appointment | Patients B and I | The same | B: 0%. I: 100%, and "Ver seguimiento del reembolso" | 4 |
| 6 | Cancel an appointment (doctor) | `REC-00001` | "Cancelaciones", F's request with its reason, "Aprobar", "Confirmar aprobación" | "Cancelada por el doctor", 100% refund | 5 |
| 7 | Update the status | Patient D | "Citas", "Pagar en línea", "Pagar en línea" | "Pago verificado": status 1 to 2 | — |
| 8 | Update the status and 8 hours (timer) | SSMS | Run `09_barrido_servidor.sql` | The changes to 3 and 7 written by the system (C2, C3, E2) with the local time | 6 and 1 |
| 9 | Register and deactivate a doctor | `REC-00001` | "Personal", "Registrar personal", "Médico"; fill with fictional data, "Registrar" | The generated identifier and a temporary password shown once | — |
| 10 | Register and deactivate a doctor | `REC-00001` | "Personal": "Desactivar" DOC-ONC-00030 with a reason, then DOC-ONC-00031 | 00030 is rejected with "Cita que impide la baja" and its folio; 00031 "Se desactivó la cuenta" | 10 |
| 11 | Generate a prescription | G's doctor (`acceso_medico`) | "Agenda", "Ir a consultas", "Iniciar consulta"; write weight, height, findings, diagnosis, treatment, its duration, 2 or 3 medications with instructions, and the result; wait for "Guardado"; "Cerrar consulta y emitir receta", "Cerrar y emitir receta" | The RCT- folio, the appointment "Atendida", "Ver receta" and "Imprimir receta" (PDF) | 3; the patient receives it printed and does not see it in the portal (D-142) |
| 12 | Issue the patient's total | `REC-00001` | "Ticket del paciente": 10, then 12 | $2,555.00 and $1,080.00 in 5 lines each | 2 |
| 13 | Show every prescription the doctor issued | DOC-MGE-00014 | "Recetas" | 6 prescriptions, newest first; SSMS `08` (b) by license and by name | 7 |
| 14 | Show the doctor the log of their patients | DOC-MGE-00014 | "Bitácora de citas": "Nombre completo" `lucia hernandez ortega`, or "Número de paciente" 12 | 14 movements of 4 doctors; the diagnosis only on the doctor's own appointments; SSMS `08` (a) | 9 |
| 15 | Show only the doctor's appointments | SSMS | `08_lecturas_rubrica.sql`, part (e) | The appointments of Dr. Andrés Salas Quiroga | 8 |
| 16 | Patient's appointment history | `lucia.hernandez@correo.demo` | "Citas", "Persona": Lucía Hernández Ortega | 5 appointments in 4 statuses; SSMS `08` (h) | 12 |
| 17 | Register and deactivate a doctor (database) | SSMS | `07_baja_medico.sql` | 51066 with the folio; 00031 deactivated with its history kept, then reactivated | 10 |

### Known rough spots

- The consultation screen shows "Esta función todavía no está disponible." in the blocks of conditions and allergies, previous consultations, and service results. They are not rubric points.
- If step 10 already deactivated DOC-ONC-00031, `07_baja_medico.sql` reactivates it first and prints a notice; the run is still valid.
- "Llegadas de hoy" lists the "Demo Llegada" appointments; any arrival not registered within 15 minutes of its start becomes "No acudió".

## Not shown yet

- The database reload of `scripts/demo-db.mjs` (the presenter's laptop, D-146) has been tried on SQL Server 2022 in a disposable container; its run on SQL Server 2025 Express with TCP 1433 and mixed mode is still to be done by the presenter.
