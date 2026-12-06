# SPEC-011 — Reception records, staff, and schedules

Status: draft. Owner: to be assigned (module M2 of `plans/2026-12-01-post-entrega-plan.md`; reception front team with the project owner for SQL and `contract.ts`). Date: 2026-12-01. Nothing here is built; criteria are targets, not results.

## Need and scope

Reception is the only role that creates the people the rest of the system reads: patients with or without an account, staff, technicians, doctor schedules, and walk-in customers. Today the fixtures (`espanol/DB/007_datos_prueba.sql`) hold these records and the application has no route that creates or corrects them. This spec delivers the server side of the reception canvases R03 (patients, booking for a patient) and R04 (staff, technicians, schedule), the walk-in record of R07, and the administrator's absences (ADM-10).

In scope:

- Reception registers an adult or a minor patient without an online account, and corrects name, birth date, and CURP with a reason (REC-03, REC-20, REC-21).
- Reception deactivates and reactivates patients (REC-34).
- Reception registers doctors, receptionists, and cashiers (account creation itself is specified in SPEC-004, which owns `usp_crear_cuenta_personal`; this spec adds the staff record and its corrections) and technician records, each with the one laboratory it belongs to (D-33, D-35, D-84; REC-38; REC-36).
- Reception creates and changes a doctor's schedule blocks by whole shift, one room per block (PAC-08/REC-02; D-73), and a doctor reads the own schedule read-only through `vw_horario_doctor` (MED-24).
- The administrator adds a doctor's absence by whole days (ADM-10), gated.
- Reception records and reuses walk-in customers and a walk-in minor's guardian (D-45, D-58, D-72; REC-22).
- Reception books a consultation for a patient and gets the conflicting folio on a rejection (REC-03, REC-44).

Out of scope: sign-in and sessions (SPEC-009, M1; the account-creation procedure is SPEC-004); the patient's own profile and minors in the portal (SPEC-010); payment, cancellation, and refunds (SPEC-012 to SPEC-014); check-in and technician assignment to a service (SPEC-005); service purchase and collection (SPEC-007, parked behind owner gates); administrator catalogs and ending a schedule block (SPEC-017). Reception never collects or refunds money (D-04, D-56).

## References

- Requirements: RF-02, RF-03, RF-25, RF-27; RNF-03, RNF-08.
- Rules: RN-03, RN-04, RN-12, RN-13, RN-14, RN-15, RN-17, RN-21, RN-44, RN-52, RN-55, RN-56, RN-66. PRN-07 (absence against existing appointments) is a proposal, not accepted here.
- Decisions: D-27, D-33, D-35, D-41, D-45, D-47, D-51, D-58, D-60, D-64, D-67, D-68, D-71, D-72, D-73, D-84, D-85, D-86. Open questions: P-02 (absences, who edits what), P-03 (breaks and shifts), P-10 (sessions), P-31, P-35.
- Canvas readings of `plans/2026-11-30-artifact-alignment.md` (D-86): REC-02/PAC-08, REC-03, REC-17, REC-20, REC-21, REC-22, REC-34, REC-35, REC-36, REC-38, REC-44, MED-24, ADM-10, ADM-14, ACC-06 to ACC-09.
- Screens: UI-R03, UI-R04, UI-R07 (walk-in record), UI-A03 (absences); canvases R03-Registro-Paciente, R03-Pacientes, R03-Expediente-Paciente, R03-Agendar-Cita, R04-Personal, R04-Registro-Personal, R04-Ficha-Personal, A03-Catalogos.
- Related specs: SPEC-001, SPEC-004, SPEC-005, SPEC-008, SPEC-009, SPEC-010.

## Actors, permissions, and data

| Actor | Allowed here | Never |
| --- | --- | --- |
| Receptionist | Registers patients, doctors, receptionists, cashiers, technicians; corrects patient name, birth date, CURP and doctor name, CURP, license, employee number, specialty, "Atiende a menores" (only no to yes, RF-03); deactivates and reactivates patients, doctors, cashiers, technicians; creates and changes schedule blocks; records walk-in customers; books for a patient | Deactivates or reactivates a receptionist or administrator, creates an administrator, changes a role (D-35, D-47, D-71); reads prescriptions or clinical content (RN-14); collects or refunds money |
| Administrator | Creates, deactivates, reactivates receptionist accounts (SPEC-004, D-47); adds a doctor absence (ADM-10, gated) | Registers patients or doctors; creates schedule blocks (reception only, REC-02) |
| Doctor, cashier, patient | Nothing here | Any route of this spec |

- Every route sits behind the hospital-network check and then the role check (D-41, RN-21, RNF-03); a request from outside the network is rejected without content. The actor always comes from the session (SPEC-009); a procedure re-checks the actor's role through `@id_cuenta_actor`.
- Patient data: CURP (unique among patients, uppercase, D-60), three name parts, birth date, gender, optional phone and e-mail, and for a minor the guardian (D-67). Reception sees no health record content.
- Staff data: names, CURP, employee number, hire date, contact e-mail and phone, and for a doctor specialty, license, and "Atiende a menores". Technician: no account, no identifier, one laboratory (a specialty other than Medicina general, or Servicios generales; REC-38).
- Walk-in customer: name, gender, birth date, one contact method (RN-66); a minor's record borrows the guardian's contact (D-72).
- Every correction and every status change records actor, time, fields changed, and a reason (RN-17, RNF-08; REC-21); logs are insert-only.

## Behavior

1. **Register a patient without an account (REC-03).** Reception enters the data with the patient's ID present. CURP is checked first, then the rest (D-60); a CURP already registered rejects, pointing to the existing record. The row has no `id_cuenta_usuario`. If the CURP belongs to a former linked minor, the answer names that record instead of creating one (ACC-07). The patient later attaches an account by registering; the procedure of SPEC-009/SPEC-010 attaches it to this row or sends the person to reception, never a second row (ACC-08, P-31 is open on the exact flow).
2. **Register a minor.** Reception registers a minor (D-67) and the guardian: chosen from existing patients, with or without an account (REC-17, RN-55 relaxed). A CURP of someone 18 or older is not a minor. One active guardian per minor.
3. **Correct a patient (REC-20, REC-21, D-64).** Reception changes name, birth date, or CURP only with a reason; the CURP must stay unique and well-formed. The change and its audit row are one transaction. Phone and gender are the patient's to edit (SPEC-010). Reception can read, not change, the login e-mail (ACC-09).
4. **Deactivate and reactivate a patient (REC-34, D-35, D-71).** Deactivation needs a reason and is rejected while the patient has appointments in status 1 or 2, a service request `to_perform` or `arrival_registered`, or is an active guardian. An inactive patient cannot book or sign in. A patient never deactivates their own account.
5. **Register staff.** A doctor needs specialty, license, and employee number; reception sets "Atiende a menores". The identifier is issued by the account procedure of SPEC-004 and never typed. Doctor deactivation is rejected while the doctor has future appointments in status 1 or 2, a consultation in progress, or a pending cancellation request (REC-35); it is enforced by the account-state procedure (SPEC-004 revision), which reads pending requests from `solicitud_cancelacion` of SPEC-014.
6. **Register a technician (D-33, D-84).** The record has no account and no sequence value. The laboratory is required; Medicina general is rejected (REC-38). Changing the laboratory is audited and does not touch past assignments. Deactivation is rejected while the technician holds an `arrival_registered` service whose hour has not ended (REC-36); a technician is never assigned if inactive (RN-52).
7. **Schedule blocks (PAC-08/REC-02, D-73).** A block is a whole shift (morning 7:00 to 14:00 or afternoon 14:00 to 21:00), one weekday, one room, with an effective-from date; a doctor may have both shifts. Creating or changing checks that no other doctor holds the room in an overlapping interval (RN-13). A change closes the open block (`fecha_vigencia_fin`) and inserts the new one; nothing is deleted. It writes a `schedule_changed` event with a reason and does not move existing appointments: if an appointment in status 1 or 2 would fall outside the new block, the change is rejected naming the folios (RN-04; the rule for absences against appointments stays PRN-07, a proposal). Breaks stay open (P-03).
8. **Absences (ADM-10, gated).** The administrator adds a doctor absence by whole local days, "Desde" and "Hasta" inclusive, optional reason; it cannot start in the past nor end before it starts. Availability excludes those days. Existing appointments in the range: PRN-07 is a proposal, so the build rejects the absence and names the folios only if the owner accepts it. Gate: P-02 and the canvas label "propuesta".
9. **Walk-in customer (D-45, D-58, D-72, REC-22).** Reception types name or contact; after 3 name characters or 4 contact characters the system suggests existing records with the last purchase; hovering changes nothing; choosing one reuses it and updates its contact if it changed; a match is never automatic. No suggestions for minors. A minor's record needs the guardian's walk-in record and uses its contact (D-72). No account is created.
10. **Book for a patient (REC-03, REC-44).** Reception books a consultation for a patient present, adult or minor, through the existing booking procedure with a receptionist actor. A patient without an account pays the línea de captura online (how that works without an account is open; see open questions). On the RN-03 rejection the answer returns the conflicting appointment's folio, doctor, and start so the screen can show it. Grid and window rules stay those of SPEC-001; the 30-minute grid vs R03's fixed blocks is the owner's C-03 confirmation.

Errors use stable codes from the shared registry (M0, from 51011 on, plan section 1); texts are Spanish and generic where RNF-11 applies. The registration messages for an existing CURP or e-mail are the ones D-60 accepts.

## Acceptance criteria

- CA-01: Given a receptionist inside the hospital network, when it registers an adult with a new CURP, then the patient exists with no account and one audit event, and a second registration with the same CURP (any case) is rejected naming the existing record without creating a row.
- CA-02: Given a CURP that belongs to a former linked minor, when reception registers it, then it is rejected with the distinct code of ACC-07 and no second row is created.
- CA-03: Given a patient, when reception corrects name, birth date, or CURP with a reason, then the record and a `data_corrected` event (old and new values, reason, actor) commit together; without a reason, or with a CURP already used, nothing changes.
- CA-04: Given a patient with an appointment in status 2, a service `to_perform`, or an active guardian link, when reception deactivates it, then the request is rejected; with none of these and a reason it succeeds, and the patient can no longer book.
- CA-05: Given a receptionist, when it deactivates or reactivates a receptionist or administrator account, or tries to create an administrator or change a role, then it is rejected (D-35, D-47, D-71); the same actions on a doctor, cashier, or technician succeed with a reason.
- CA-06: Given the administrator, when it registers a patient, a doctor, or a schedule block, then it is rejected for its role; given a doctor, cashier, or patient session, every route of this spec answers forbidden.
- CA-07: Given a request from outside the hospital network (remote-access VPN pool, forged `X-Forwarded-For`), when it calls any staff route of this spec with valid credentials, then it is rejected without content (RNF-03).
- CA-08: Given a technician registration with Medicina general as laboratory, then it is rejected; with a valid laboratory it succeeds with no account, identifier, or session; changing the laboratory writes `technician_laboratory_changed`.
- CA-09: Given a technician with an `arrival_registered` service whose hour has not ended, when reception deactivates it, then it is rejected; after the hour ends it succeeds.
- CA-10: Given a doctor with a morning block in room 104 on Monday, when reception creates an afternoon block for another doctor in room 104 on Monday, then it succeeds; when it creates a morning block there, then it is rejected for the room overlap (D-73).
- CA-11: Given a block change that would leave an appointment in status 2 outside the new hours, then it is rejected naming the folio and the old block stays open; a valid change closes the old block and opens the new one with a `schedule_changed` event.
- CA-12: Given two receptionists changing the same doctor's schedule at once, then exactly one succeeds and the other gets the busy or conflict code, never two open blocks for the same doctor, weekday, and shift.
- CA-13: Given an absence whose start is yesterday, or whose end is before its start, then it is rejected; a valid absence makes those whole days unavailable in the next availability query, and the last day is included.
- CA-14: Given walk-in suggestions, when reception types 2 name characters, then none are offered; with 3 they appear; choosing one with a changed phone updates the record; a minor gets none and borrows the guardian's contact.
- CA-15: Given a receptionist booking for a patient who already has a pending appointment with that doctor, then the rejection includes the conflicting folio, doctor, and start (REC-44, RN-03); the existing appointment is unchanged.
- CA-16: Given any rejection above, then no partial data remains and no clinical content appears in any answer (RN-14).

## Technical plan and tasks

Stack of the academic version (D-85): Node.js, TypeScript, Express, and `mssql`; the SQL Server database is built first in Spanish in `espanol/DB/` (objects 001 to 007 exist: `empleado`, `paciente`, `tutor`, `paciente_tutor`, `cliente_sin_cuenta`, `tecnico`, `doctor`, `bloque_horario`, `indisponibilidad_doctor`, `bitacora_evento_cuenta`, and `usp_agendar_cita`, which already accepts a receptionist account). The server is `app/server`: `routes/staff.ts` has the network check and a `requireStaffRole` placeholder (a TODO until SPEC-009). Everything below is planned, not built; this task does not touch `app/` or `espanol/DB/`.

Planned SQL (new numbered migration after 007; names are Spanish):

- Procedures (all `SET XACT_ABORT ON`, applock where concurrent, audit insert in the same transaction, `EXECUTE` only for the application identity, D-51): `usp_registrar_paciente_recepcion`, `usp_corregir_paciente`, `usp_cambiar_estado_paciente`, `usp_registrar_empleado` (shares the account logic of `usp_crear_cuenta_personal` of SPEC-004), `usp_corregir_empleado`, `usp_registrar_tecnico`, `usp_cambiar_laboratorio_tecnico`, `usp_cambiar_estado_tecnico`, `usp_crear_bloque_horario`, `usp_cambiar_horario_doctor`, `usp_agregar_ausencia_doctor` (gated), `usp_registrar_cliente_sin_cuenta`, `usp_agendar_cita` extended to return the conflicting folio.
- Views: `vw_pacientes_recepcion` (lookup, reads the login e-mail but no clinical data), `vw_personal_recepcion`, `vw_horario_doctor`, `vw_sugerencias_cliente_sin_cuenta`.
- Schema changes proposed by the alignment plan, each needing the owner's sign-off before it is built: `bitacora_evento_cuenta` new event type `data_corrected` (`schedule_changed` already exists), with a required reason for `data_corrected` and `schedule_changed` (REC-21); `tutor.id_paciente` nullable and RN-55 relaxed (REC-17, P-31); `bloque_horario` tied to a shift with a unique open block per doctor, weekday, and shift (PAC-08); the CURP CHECK allows `[HMX]` where ACC-05 says `[HM]` (owner call, plan question Q-10).
- Routes under one staff prefix (the single scheme is decided in M0): patients, staff, technicians, schedule blocks, walk-in suggestions, and booking for a patient; the admin absence route behind the administrator role. Contracts in `app/shared/contract.ts` and `mocks.ts` (owned by the project owner).

Tasks (each verifiable, in order): 1) error codes and folio/lock foundation from M0; 2) patient registration, correction, and status procedures with tests of CA-01 to CA-04; 3) staff and technician procedures, CA-05, CA-08, CA-09; 4) schedule procedures, CA-10 to CA-12; 5) walk-in procedures and view, CA-14; 6) booking conflict folio, CA-15; 7) routes and role/network checks, CA-06, CA-07; 8) absence procedure after the owner's answer, CA-13. Tests go in `espanol/DB/pruebas/` plus an end-to-end run as the application identity. Files with one owner: `006_permisos.sql`, `007_datos_prueba.sql`, `contract.ts`, `mocks.ts`, `mapa-nombres.csv`.

## Verification and result

Not started: nothing is implemented, so nothing is verified. Record here the cases run against the real server and database, separated from mocked ones.

Open questions for the owner:

- P-02: who may add absences and change a block (reception only per REC-02, or also the administrator's "Quitar bloque" of SPEC-017); ADM-10 stays gated until answered.
- P-03: breaks and how blocks align with shifts; PRN-07 (absences against existing appointments) is a proposal and needs acceptance.
- P-31 and ACC-08: how an account-less adult registered by reception later attaches an account; the tutor table change (REC-17) and the relaxation of RN-55.
- P-35 and D-72: how a walk-in customer without an account receives a service result.
- How a patient without an account pays the línea de captura online when reception books for them (REC-03), since D-04 keeps payment online.
- C-03: 30-minute grid or R03's fixed two-hour blocks.
- The first password of a new staff account and how it reaches the person with no e-mail (D-76; plan question Q-11).
- The CURP CHECK `[HMX]` against ACC-05 `[HM]` (plan question Q-10); the schema changes above; whether doctor-deactivation rules wait for SPEC-014.

## Build result: registration of people (`016_registro_personas.sql`, lane L2, 2026-12-04)

Firm scope by the owner's order: doctor registration and deactivation. Built and tested, but proposed for cutting by the owner: patient self-registration, patient registration by reception, and registration of receptionists, cashiers, and technicians.

- **SQL objects:** `fn_bloqueos_baja_doctor`, `usp_crear_cuenta_personal` (internal, never granted), `usp_registrar_empleado` (doctor, receptionist, cashier; the administrator only creates receptionist accounts, D-47), `usp_registrar_tecnico`, `usp_registrar_paciente_con_cuenta`, `usp_registrar_paciente_recepcion`, and the views `vw_personal_recepcion` and `vw_pacientes_recepcion`. Each public procedure has its `_con_referencia` twin. Errors 51060 to 51068 (block 51060–51074).
- **Redefined object of 013:** `usp_cambiar_estado_cuenta_personal_con_referencia` keeps its signature, result, grant, and guards. The doctor's deactivation, which 013 always rejected with 51079, now takes `agenda_citas` and `cita_doctor_<id>`, and is rejected with 51066 (folios in the message) while the doctor has appointments in effective state 1 or 2 (`fn_estado_efectivo_cita`, D-91). Otherwise it deactivates the account, the employee and the doctor and revokes the sessions. Nothing is deleted. The exact rule is **PROVISIONAL** until the owner confirms it (the owner's decision of 2026-12-04, whose D number is assigned when it is recorded in `docs/00-context.md`).
- **Routes** (`app/server/routes/people.ts`, behind the hospital network, session, and role): `POST /api/staff/reception/doctors` (the server generates the initial password, hashes it with Argon2id, and returns it once with `Cache-Control: no-store`; PROVISIONAL reading of Q-11 and P-02) and `GET /api/staff/reception/staff?kind=`. The existing `POST /api/staff/reception/staff/:employeeId/status` now answers 409 `DOCTOR_DEACTIVATION_BLOCKED`.
- **Provisional readings:** Q-10 (CURP sex letter H, M or X), C-04 (name in three fields), P-31 (a CURP of an adult registered by reception without an account is rejected with 51063, never linked and never duplicated), Q-11/P-02 (generated initial password), P-10 (password policy stays in the application).
- **Not built:** minors and guardians (REC-17), the patient health data of the registration form, schedules (P-03), absences, corrections of staff data, the laboratory change of a technician.
- **Verification (temporary database, real SQL Server):** `prueba_registro_personas.sql` 196 cases, 0 failures; `prueba_identidad.sql` 270, 0; `prueba_agendar_cita.sql` 71, 0; `prueba_concurrencia_identidad.sql` 3 rounds, 0. Node: 88 tests, 0 failures (11 new in `people.test.ts`).

## Final review fixes (2026-12-05, `025_revision_final.sql`)

- The grants of `016` for the features the owner trimmed are revoked from `rol_portal_paciente`: `usp_registrar_paciente_con_cuenta`, `usp_registrar_paciente_recepcion`, `usp_registrar_tecnico` and `vw_pacientes_recepcion`. The procedures and the view stay, run as `dbo` in the tests, and the application keeps `usp_registrar_empleado` and `vw_personal_recepcion` (`GET /api/staff/reception/staff`). `prueba_registro_personas.sql` checks the missing permissions and that calling them as the application user gives 229.
- Doctor list: a consultation not paid yet (status 1) reads `not_applicable`, not `not_started` (`fn_consultas_doctor`); and `GET /api/staff/doctor/consultations` also returns the `to_close` consultations that started within the last 24 hours when the requested day is today in the hospital's offset (`carryOverSince` in `routes/lists.ts`).
- Verification (temporary database, `025_revision_final.sql` run twice without error): `prueba_corte_identidad` 62, `prueba_listas_llegadas` 54, `prueba_registro_personas` 198, `prueba_administracion_lecturas` 109 cases, 0 failures (2026-12-05, after the D-117 effective-state fix; the other 11 suites also green); Node tests 152 pass.

## Build result: registration routes of staff, technician and patient (lane alta-perfil-paciente, 2026-12-06)

Routes for what `016_registro_personas.sql` already built; no SQL object changes, only the grants of `028_perfil_alta_paciente.sql` (see below). Another lane edits this specification for schedules; this section is separate.

- **Routes** (`app/server/routes/registration.ts`, mounted under `/api/staff/registration/`, so the prefix-level hospital-network check of D-41 applies first, then session and role): `POST .../receptionists` (reception or the administrator; D-35, D-47), `POST .../cashiers`, `POST .../technicians` and `POST .../patients` (reception only). The role of the new account comes from the route and is never read from the body; there is no route that creates an administrator or changes a role (a request for one is 404). The administrator reaching `cashiers`, `technicians` or `patients`, and the cashier, doctor and patient reaching any of them, get 403 `FORBIDDEN_ROLE`; without a session, 401; outside the network, 403 `OUTSIDE_HOSPITAL_NETWORK`.
- **Staff accounts:** same behavior as the doctor's route: the server generates the initial password (PROVISIONAL reading of Q-11/P-02), hashes it with Argon2id, sends the database only the hash and returns the identifier (`REC-NNNNN`, `CAJ-NNNNN`) and the password once with `Cache-Control: no-store`. A repeated CURP or employee number is 409 `STAFF_DUPLICATE`.
- **Technician (D-33, D-84):** a staff record with no account and no password, with its laboratory: `laboratory: "general"` (Laboratorio de Servicios generales) or `"specialty"` with `specialtyId` of an active specialty other than general medicine; any other combination is 422 `TECHNICIAN_LABORATORY_INVALID`. The answer lists the employee, the laboratory and the state.
- **Patient registered by reception (REC-03):** an adult, with or without an account; with `loginEmail` the account is created and its generated password is shown once. These routes are authenticated and inside the hospital, so they show the distinct codes (51060 `CURP_TAKEN`, 51061 `CURP_FORMER_LINKED_MINOR`, 51062 `REGISTRATION_UNDER_18`, 51065 `PATIENT_ALREADY_REGISTERED`, 51078 `EMAIL_TAKEN`); the public self-registration of SPEC-010 hides them.
- **Grants restored:** `025_revision_final.sql` had revoked the `EXECUTE` of `usp_registrar_paciente_recepcion` and `usp_registrar_tecnico` from the application role; `028` grants them again (and the self-registration procedure) because these routes call them. `vw_pacientes_recepcion` stays ungranted: no route of this lane reads it. The case of `prueba_registro_personas.sql` that asserted the revoked state now asserts the restored grants.
- **Not built:** the patients list for reception, minors registered by reception with a guardian (REC-17), corrections of data, the laboratory change of a technician, and the web.
- **Verification:** Node (mock mode) `registration.test.ts`, 19 tests: who creates which account, no administrator and no role from the body, technician laboratory, distinct codes for reception, the network and the roles. The real database is covered by `prueba_registro_personas.sql` (220 cases, 0 failures after the grant change) and the grant case of `prueba_perfil_alta_paciente.sql`. The routes were not run against the real database through the application login.
