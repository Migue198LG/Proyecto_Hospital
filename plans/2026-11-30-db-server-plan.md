# Database and server plan for the second assessment (2026-11-30)

Status: approved by the owner, 2026-11-30 (no commits until asked; Claude deep reviews stand in for codex-gate while its quota is exhausted, and codex-gate reviews the plan and phases once it returns; Spanish procedure parameters; the dictionary's English coded values). Scope: the owner's part of the second assessment (due 2026-12-01): the SQL Server database in `espanol/DB/` (D-59), the server wiring in `app/server/` and `app/shared/contract.ts`, the normalization note, and the startup guide. It follows D-51 (SQL-first), D-59 (Spanish database first), D-85 (stack and database host), D-86 (canvases prevail), and the "sql-conventions" section of `SKILLS.md`. It creates no decision; the choices below marked "for the owner" are asked at the plan gate.

## 1. Deliverables

| File | Content | Rubric item |
| --- | --- | --- |
| `espanol/DB/mapa-nombres.csv` | Final English→Spanish map of the 49 tables and 482 columns of `docs/07-data-model.md` v0.13, one row per column | Traceability (D-59) |
| `espanol/DB/glosario.md` | Naming rules and object names (Spanish only; no English mirror, like the rest of `espanol/DB/`) | Traceability |
| `espanol/DB/000_reiniciar_base.sql` | Opt-in reset for a disposable demo database: drops `Hospital` after closing its connections; never part of the single script; the guide tells when to run it | Rehearsals |
| `espanol/DB/001_tablas.sql` | Creates the `Hospital` database, or refuses when it already exists (it raises an error and sets `NOEXEC ON`, so no later batch of the script runs and the existing data stay intact), the sequences, the 49 tables with named PK, FK, UQ (filtered where the dictionary says), CK, and defaults, the indexes, and the insert-only triggers | `.sql` structure 10% |
| `espanol/DB/002_catalogos.sql` | Fixed catalogs: 5 roles, 3 shifts, 8 appointment statuses, the current cancellation policy, and the 10 specialties of the dictionary (including Pediatría `PED`) | |
| `espanol/DB/003_funciones.sql` | `fn_edad_paciente`, `fn_porcentaje_reembolso`, `fn_horarios_doctor`, `fn_total_venta`, plus the time helpers of §3 | 4 functions 7.5% |
| `espanol/DB/004_vistas.sql` | `vw_agenda_doctor`, `vw_citas_paciente`, `vw_seguimiento_recepcion`, `vw_revision_administrador`, and the helper `vw_pacientes_demo` | 4 views 7.5% |
| `espanol/DB/005_procedimientos.sql` | `usp_agendar_cita_con_referencia` (internal), `usp_agendar_cita` (the app's entry point), `usp_listar_especialidades`, `usp_listar_doctores`, `usp_horarios_doctor` | Appointment from the app 30% |
| `espanol/DB/006_permisos.sql` | Login `app_hospital` (created with a random password only if missing), database user, role `rol_portal_paciente` with only `EXECUTE` and `SELECT` on the objects the app uses (D-51) | Connection 10% |
| `espanol/DB/007_datos_prueba.sql` | At least 10 fictional rows per table, fixed catalogs exempt (IQ-06); dates anchored to the run date; future appointments inserted through the booking procedure | 10+ rows 5% |
| `espanol/DB/hospital_completo.sql` | Generated: 001–007 concatenated in order with a header; never edited by hand | Single deliverable script |
| `espanol/DB/pruebas/prueba_agendar_cita.sql` | One passing and one failing case for every booking rule; prints `OK`/`FALLA` and fails the batch on any failure; run on a fresh build, not part of the deliverable | Evidence |
| `scripts/db_build_script.py` | Re-runnable generator of `hospital_completo.sql`; `--check` fails when the generated file is stale | Tooling |
| `scripts/db_check_map.py` | Checks the built database against `mapa-nombres.csv` and the dictionary types (every table and column present with its type and nullability, nothing extra) | Traceability check |
| `espanol/DB/normalizacion.md` | Spanish normalization note (1FN–3FN with the justification per table group), based on §5 of `docs/07-data-model.md`; `docs/10-repository-structure.md` and its mirror gain this file in the `espanol/DB/` row | Normalized model 10% |
| `app/server/dbNames.ts`, `mocks.ts`, `shared/contract.ts` (owner files) | Final object names; mocks aligned with the database behavior (afternoon starts from 14:00, `MGE` code, status text) | Wiring |
| `app/README.md`, `espanol/app/README.md` | Startup guide for the teammates who present: SSMS on Windows, TCP/IP, mixed authentication, the `app_hospital` password, `.env`, `npm install`, `npm run build`, `npm start`, the route mapping for task 4, and a rehearsal checklist | Connection demo |

Teammates' files (`app/server/routes/*.ts`, `app/web/**`) are not edited. The route changes the Spanish parameters need are written as an exact mapping in the guide and in the pull request description for task 4, together with one contract addition: `GET /api/doctors` accepts an optional `patientId`, which the route passes to `usp_listar_doctores` and the booking wizard sends, so a minor sees only the doctors who may attend them (D-69).

## 2. Naming

- The draft map of the parent session is adopted with its rules (ASCII, `snake_case`, singular tables, `id_<tabla>` keys, `fecha_*` instants, `hora_*` local times, `bitacora_*` logs). The table `doctor` keeps that name (the UI says "Médico"; `fn_horarios_doctor` and `vw_agenda_doctor` already use it). Constraint names follow rule 7 with the Spanish table and column names (`uq_cuenta_usuario_correo_acceso`).
- Sequences: `seq_folio_cita`, `seq_linea_captura`, `seq_folio_receta`, `seq_folio_reserva_servicio`, `seq_folio_recibo_venta`, and one per staff role for login identifiers (`seq_acceso_doctor`, `seq_acceso_administrador`, `seq_acceso_recepcionista`, `seq_acceso_cajero`, D-27).
- Procedure parameters are Spanish (`@id_paciente`, `@id_doctor`, `@id_especialidad`, `@fecha`, `@fecha_inicio`), as task 4 was told to expect (for the owner, §4 question 3). Result columns of the procedures and views the app reads are aliased to the field names of `app/shared/contract.ts` (`id`, `code`, `name`, `price`, `startAt`, …), so the routes change only the parameter names; every other column is Spanish.
- `dbNames.ts` final names: `usp_listar_especialidades`, `usp_listar_doctores`, `usp_horarios_doctor`, `usp_agendar_cita`, `vw_pacientes_demo`, `vw_citas_paciente`.

## 3. Time, money, and identifiers

- Instants are `datetime2(3)` in UTC. Local time is America/Mexico_City, which has been a fixed UTC−06:00 without daylight saving since 2022, the same rule `app/server/time.ts` uses. The conversion lives in one place, `fn_hora_local(@utc)` and `fn_utc_desde_local(@local)`, so it does not depend on the Windows or Linux time-zone database of the presenter's server (`AT TIME ZONE` is not used).
- ISO weekday (1 = Monday) independent of `@@DATEFIRST`: `fn_dia_semana_iso(@fecha) = DATEDIFF(day, '19000101', @fecha) % 7 + 1` (1900-01-01 was a Monday).
- The three-month window of D-74 is computed in local time by one helper, `fn_limite_tres_meses(@referencia_utc)` (local reference + 3 calendar months, back to UTC), used by booking, availability, and the tests, which include a month-end case; `mocks.ts` applies the same local rule.
- Functions never read the clock: each takes the reference instant or date as a parameter. Procedures read `SYSUTCDATETIME()` once, after their locks.
- Money `decimal(12,2)` MXN. Folio `CIT-AAAA-NNNNNN`, the year being the local year of the booking instant and the number from `seq_folio_cita`. Línea de captura of 20 digits: `'9000'` followed by the `seq_linea_captura` value left-padded to 16 digits (AL-06). Payment deadline = booking instant + 8 hours (dictionary CHECK on `cita`).

## 4. Choices for the owner (answered at the plan gate)

Answers of 2026-11-30: 1 approved, no commits until asked; 2 the dictionary's English coded values, so no value map is needed; 3 Spanish parameters with the route mapping; 4 pending the parent session, built with the canvas texts.

1. Approve the plan, and whether scoped local commits per phase are authorized (default: no commits until asked).
2. Coded values inside CHECK lists: Spanish (`pendiente`, `femenino`, `matutino`, recommended for a Spanish database, with `mapa-valores.csv`) or the dictionary's English values. Formats stay as they are (`DOC-`, `ADM-`, blood types, LGS fractions).
3. Procedure parameter names: Spanish with the route mapping for task 4 (recommended, D-59 and task 4's instructions), or the English names the routes send today (no route change, lower risk if task 4 is late).
4. Status text: the canvas and the dictionary say "Agendada pendiente de pago"; `contract.ts` says "Programada, pendiente de pago". Under D-86 the plan seeds the canvas texts (statuses 3–5 as "Cancelada por falta de pago", "Cancelada por el paciente", "Cancelada por el doctor") and changes the contract literal; asked of the parent session too.

## 5. Booking procedure

`usp_agendar_cita(@id_paciente int, @id_doctor int, @id_especialidad smallint, @fecha_inicio datetimeoffset(3))` converts the start to UTC and calls `usp_agendar_cita_con_referencia(..., @fecha_referencia datetime2(3) = NULL, @id_cuenta_agenda int = NULL)`. Only the wrapper is granted to `app_hospital`, so the app can never move the reference instant; tests call the internal procedure as an administrator with fixed reference instants.

One transaction with `SET XACT_ABORT ON`, `TRY`/`CATCH`, rollback, and rethrow. Locks: first `sp_getapplock` (exclusive, transaction owner) on the single resource `agenda_citas`, which every procedure that writes appointments (booking and `usp_vencer_citas`) takes first, so bookings and expirations are serialized and cannot deadlock on each other's rows; then, under it, `cita_doctor_<id>`, `cita_paciente_<id>`, and `cita_consultorio_<id>` once the room is known, in that order. The serialization costs nothing at the academic volume and is the simplest protocol that covers expiration; a two-session test with crossed expired appointments must complete both valid bookings. The filtered unique indexes of the dictionary are the backstop, and a duplicate-key error (2601/2627) inside the procedure is rethrown as 51001. After the locks the reference instant is `ISNULL(@fecha_referencia, SYSUTCDATETIME())`.

Expiration (RN-06; D-24): a payment is accepted while now ≤ deadline, so an unpaid appointment still holds its slot at the exact deadline and is released right after it. `usp_vencer_citas(@fecha_referencia, @id_doctor = NULL, @id_paciente = NULL)` sets every status-1 appointment whose deadline is earlier than the reference (optionally only those of one doctor or patient) to status 3, its línea de captura to expired, and writes `bitacora_estado_cita` with the system actor, in one transaction. The booking procedure calls it inside its own transaction, right after taking the doctor and patient locks and before any check, for the locked doctor and the locked patient; the room's appointments belong to the doctor who owns the block (D-73). `fn_horarios_doctor` and the overlap checks treat a status-1 appointment whose deadline is earlier than the reference as free, so availability never depends on whether the expiration already ran. Tests prove the hold is active at the deadline and released one millisecond later. Reads never wait for a write: `vw_citas_paciente` and `vw_agenda_doctor` show a status-1 appointment whose deadline has passed as status 3 "Cancelada por falta de pago", without its línea de captura or deadline, until the stored transition (status, reference state, and audit row) is written by the next booking that touches the doctor or patient or by `usp_vencer_citas`, which the guide also tells the presenters to run before the demonstration; a history read just before and just after the deadline, with no booking in between, is tested. A scheduled job is out of scope (SQL Server Express has no Agent).

Checks, in this order (the first failure is raised):

| Order | Check | Error |
| --- | --- | --- |
| 1 | Any parameter null; start not on the 30-minute grid (seconds and milliseconds zero); patient, doctor, or specialty not found; the doctor's specialty is not `@id_especialidad`; no booking account (the patient's own; else, only while the patient is under 18 on the local booking date, the account of the active guardian link, since a guardian books nothing from the minor's 18th birthday, D-67) | 51009 |
| 2 | Patient inactive | 51007 |
| 3 | Doctor, the doctor's employee record, or the specialty inactive | 51008 |
| 4 | Age on the local appointment date (D-69): a minor books Pediatría (`PED`) or a doctor with `atiende_menores = 1`; an adult never books Pediatría | 51006 |
| 5 | The two-hour interval lies inside one shift that allows consultations and inside one schedule block of the doctor for that ISO weekday and date (effective dates) whose room is active (an inactive room cannot be scheduled), and overlaps no unavailability of the doctor (D-32; RN-04) | 51002 |
| 6 | Start earlier than reference + 48 hours (inclusive bound allowed) | 51003 |
| 7 | Start later than the three-month cutoff: the reference converted to local time, plus three calendar months with `DATEADD(month, 3, …)` (which clamps to the month's last day), converted back to UTC (D-74) | 51004 |
| 8 | The patient already has an appointment in status 1 or 2 with this doctor | 51005 |
| 9 | An appointment in status 1 or 2 overlaps the interval for the same doctor, the same room, or the same patient | 51001 |

The order matches the mock in `app/server/mocks.ts`, so both modes answer the same error for the same input. Inserts in the same transaction: `cita` (status 1, frozen specialty, room of the block, shift, current policy, price, `fecha_creacion` = reference, deadline = reference + 8 h), `linea_captura` (20 digits, amount = price, expiry = deadline), and `bitacora_estado_cita` (null → 1, actor kind from the booking account's role). The result set is one row: `folio`, `status` (status name), `paymentReference`, `paymentDeadline` (UTC), `price`.

Listing procedures (they may read the clock): `usp_listar_especialidades(@id_paciente int = NULL)` returns active specialties, filtered by D-69 when a patient is given (a minor sees Pediatría and the specialties with an active doctor who attends minors; an adult sees all but Pediatría; an unknown patient raises 51009). Because the appointment date is not known when the lists are shown, the lists keep every choice that can be valid for some start inside the bookable window [reference + 48 hours, local three-month cutoff]: a patient under 18 at the window start sees Pediatría and, in another specialty, only doctors who attend minors; a patient 18 or older at the window end sees every specialty but Pediatría and all its doctors; a patient who turns 18 inside the window sees both sets. The booking procedure applies the exact rule with the age on the appointment date, so a start on the wrong side of the 18th birthday is rejected with 51006. `usp_listar_doctores(@id_especialidad, @id_paciente int = NULL)` returns active doctors with `shift` derived from their blocks (Matutino, Vespertino, or both) and `days` as a comma-separated list of Spanish weekday names in ISO order; with a patient it applies D-69 as below. `usp_horarios_doctor(@id_doctor, @fecha)` returns the free starts of that local date from `fn_horarios_doctor`, every 30 minutes, as the Paciente canvas shows (P03).

## 6. Views and functions

- `fn_edad_paciente(@fecha_nacimiento, @fecha_referencia)`: completed years. `fn_porcentaje_reembolso(@fecha_cancelacion, @fecha_inicio, @id_politica_cancelacion)`: the band percentage (RN-07). `fn_horarios_doctor(@id_doctor, @desde_utc, @hasta_utc, @referencia_utc)`: inline table function of the free two-hour starts (30-minute grid, block with an active room, shift, unavailability, active appointments, 48 hours, the local three-month cutoff); it uses a numbers CTE, not `GENERATE_SERIES`. `fn_total_venta(@id_venta)`: sum of quantity × unit price of the lines.
- `vw_agenda_doctor`: every appointment of each doctor with patient, local date and time, room, status. `vw_citas_paciente`: the app's view, contract aliases plus `id_paciente`; the línea de captura and deadline appear only in status 1. `vw_seguimiento_recepcion`: paid appointments past their end with no outcome and consultations past start + 15 minutes with no check-in (D-24; D-43). `vw_revision_administrador`: pending sale void requests, open sale incidents, and repeated "Servicio personalizado" descriptions (D-47). `vw_pacientes_demo`: active and inactive patients who can book (own account, or an active guardian link while under 18 today), with `birthDate` as `YYYY-MM-DD` text.
- SQL Server 2019 compatibility: no `GREATEST`/`LEAST`, `IS DISTINCT FROM`, `GENERATE_SERIES`, `DATE_BUCKET`, or ordinal `STRING_SPLIT`; `STRING_AGG` (2017) is allowed. Every batch ends with `GO`.

## 7. Test data

The fixtures follow the Paciente canvas: the 10 specialties of the dictionary, four doctors per specialty with the canvas names, shifts, and weekdays (P03), schedule blocks with one room each and no room overlap (D-73), and some doctors who attend minors. Every non-catalog table gets at least 10 coherent rows (people, accounts with fictional hashes, past appointments with check-ins, prescriptions, payments, refunds, services, sales, stock, and logs). Future pending appointments are created through `usp_agendar_cita_con_referencia`. The demo patients (an adult, a minor with a guardian account, an inactive patient, and a former minor with an active link but no own account, who must be rejected) keep free slots with most doctors, and the guide names them.

## 8. Phases and verification

| Phase | Work | Done when |
| --- | --- | --- |
| 1. Schema | Map files, 001, 002, `db_check_map.py` | 001–002 run on an empty server; the map check passes for 49 tables and 482 columns; the audit triggers reject UPDATE and DELETE |
| 2. Programmability | 003, 004, 005, booking tests | Every booking rule has a passing and a failing test on a fresh build, including a former minor booked through a guardian, a block with an inactive room, a month-end three-month cutoff, an unpaid hold at and just after its deadline, a specialty with doctors who do and do not attend minors, and starts on both sides of an 18th birthday; views and functions return the expected rows |
| 3. Permissions, data, single script | 006, 007, generator | `hospital_completo.sql` builds the database from zero, and a second run against the existing database changes nothing; every table except the exempt catalogs has 10 or more rows; `app_hospital` can run only the granted objects |
| 4. Server wiring | `dbNames.ts`, `mocks.ts`, `contract.ts` | `npm run typecheck` and `npm run build` pass; with the route mapping applied in a scratch copy, every endpoint answers in database mode as `app_hospital`, and an appointment is booked |
| 5. Documents | Normalization note, guide in both languages, `docs/10` row | `python3 scripts/trace_check.py` reports 0 errors |

Each phase is built by a fresh builder subagent and reviewed by a deep reviewer and by `codex-gate phase-review`; nothing is committed until the owner asks. Scripts are tested in the Docker container `hospital-sql` (SQL Server 2022 Developer); the guide warns that the presenter's server must be 2019 or later.

## 9. Out of scope

Login, sessions, and the other roles' screens; procedures other than those of §5 (payments, cancellations, check-in, sales); reconciling the documents with the canvases (owned by the parent session through `plans/2026-11-30-artifact-alignment.md`); an English version of the database.

## 10. Changes during execution (2026-11-30)

- Canvas alignment (D-86, `plans/2026-11-30-artifact-alignment.md` section 1): `bloque_horario.id_turno` (whole-shift blocks), `indisponibilidad_doctor` with inclusive local dates, the folio and 20-digit línea de captura CHECKs, `declined` payment events, and the `schedule_changed` account event; recorded in `espanol/DB/ajustes-lienzo.csv` (49 tables, 483 columns). The línea de captura is `048261203301` followed by 8 digits of `seq_linea_captura`, and the three-month cutoff is date-granular: the last bookable local date is the local reference date plus three calendar months (PAC-41), so `fn_limite_tres_meses` returns local midnight of the following day.
- Doctor names carry the title derived from the CURP sex letter (`fn_titulo_personal`, ACC-03); added `fn_horarios_especialidad` (ACC-01), `fn_proxima_fecha_doctor` and `fn_horarios_por_dia` (PAC-09), and `vw_bitacora_estado_cita` (ADM-25).
- A booking lock that times out after 5 seconds raises 51010 (AGENDA_BUSY, HTTP 503); `usp_horarios_doctor` returns no rows outside the bookable window.
- `app_hospital` also reads `vw_agenda_doctor` and `vw_seguimiento_recepcion` for the staff routes, which only answer from the hospital network (D-03/D-09/D-41; `app/server/network.ts`).
- Section 2 items of the alignment plan that change other flows were left out except test data.
