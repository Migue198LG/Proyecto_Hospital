# Hospital app: run it with the real database

> **Status (checkpoint of 2026-11-30, 21:00):** the database scripts `001`–`005` (tables, catalogs, functions, views, procedures) are finished and tested; `006` (the `app_hospital` permissions) and `007` (test data) are **still pending**. Until they arrive, `hospital_completo.sql` builds the database without the `app_hospital` login and without test data, so sections 4, 7 and 8 below do not work yet: keep `USE_MOCKS=true` and wait for the owner's announcement.

## 1. What this is

The hospital web app (D-85): Node.js + TypeScript + Express + `mssql` on the server; HTML + Tailwind CSS + TypeScript in the browser. It runs in two modes: with fake data (`USE_MOCKS=true`, no database needed) or with the real SQL Server database (`USE_MOCKS=false`). The database is built by `espanol/DB/hospital_completo.sql`, which is generated from `001`–`007` with `python3 scripts/db_build_script.py`. Never edit `hospital_completo.sql` by hand.

## 2. Prepare SQL Server on Windows (once)

1. Open **SQL Server Configuration Manager** → SQL Server Network Configuration → Protocols for `<your instance>` → right click **TCP/IP** → Enable.
2. Double click **TCP/IP** → tab IP Addresses → scroll to **IPAll**: clear "TCP Dynamic Ports" (leave it empty) and write `1433` in "TCP Port" → OK.
3. SQL Server Services → right click **SQL Server (<your instance>)** → Restart.
4. In SSMS: right click the server → Properties → Security → choose **SQL Server and Windows Authentication mode** → OK. Restart the service again (step 3). This lets the app sign in with a SQL user.
5. Check the version in a New Query: `SELECT @@VERSION;` It must say 2019 or later.

SQL Server Express uses the instance name `SQLEXPRESS`, but the app connects by port (`DB_SERVER=localhost`, `DB_PORT=1433`), so the instance name is not used. With a fixed port, the SQL Server Browser service is not needed.

## 3. Build the database

1. In SSMS: File → Open → File → `espanol/DB/hospital_completo.sql` → **Execute (F5)**.
2. The Messages tab must end without red errors. It creates the database `Hospital` with tables, catalogs, functions, views, procedures, permissions and test data.
3. If `Hospital` already exists, the script stops at the start and changes nothing (message "La base Hospital ya existe…"). To rebuild for a rehearsal, first open and run `espanol/DB/000_reiniciar_base.sql`. **It DELETES the Hospital database and all its data.** Then run `hospital_completo.sql` again.

With `sqlcmd` instead of SSMS (`-I` is required: it turns on QUOTED_IDENTIFIER):

```bash
sqlcmd -S localhost -E -C -I -i espanol\DB\hospital_completo.sql
```

## 4. Set the password of the app user

The script creates the login `app_hospital` with a random password that nobody knows. Set your own in SSMS (New Query):

```sql
ALTER LOGIN app_hospital WITH PASSWORD = N'choose-a-password';
```

Never commit the password. This login can only run the app's stored procedures and read two views (D-51).

## 5. Configure the app

Copy the example file and edit it (Windows PowerShell):

```bash
Copy-Item app\.env.example app\.env
```

Set these values in `app/.env`:

```text
USE_MOCKS=false
DB_SERVER=localhost
DB_PORT=1433
DB_NAME=Hospital
DB_USER=app_hospital
DB_PASSWORD=<the password from step 4>
DB_TRUST_SERVER_CERTIFICATE=true
```

## 6. Run

From the repository folder, run these commands one by one (PowerShell 5 does not accept `&&`):

```bash
cd app
npm install
npm run build
npm start
```

Open http://localhost:3000. Check http://localhost:3000/api/health: it must show `{"ok":true,"db":"up"}`.

## 7. Demo data and validations

Patients to pick in the demo selector:

| Patient | What to show |
| --- | --- |
| Lucía Hernández Ortega | Adult with account: books any specialty except Pediatría. |
| Mateo Hernández Ortega | 8-year-old minor booked by Lucía, his guardian: sees Pediatría and only doctors who attend minors. |
| Rodrigo Paredes Luna | Inactive patient: booking fails with "El paciente no está activo." |

Valeria Hernández Ortega (18, no own account) is not in the selector because a guardian cannot book for her (D-67).

Suggested booking: Cardiología, Dra. Marisol Treviño Cárdenas, a weekday at least 48 hours ahead. The confirmation shows: folio `CIT-AAAA-NNNNNN`, status "Agendada pendiente de pago", a 20-digit línea de captura (payment reference), the 8-hour payment deadline and the price.

The 9 validations (messages come from `app/server/errors.ts`):

| Rule | Message | How to trigger it |
| --- | --- | --- |
| Slot already taken | El horario ya fue ocupado. Elige otro horario. | Book the same slot twice (with two different patients). |
| Outside the doctor's schedule | El horario está fuera de la agenda del médico. | Send a direct request with a time outside the doctor's shifts. |
| Less than 48 h | La cita debe agendarse con al menos 48 horas de anticipación. | Direct request with a start less than 48 hours ahead. |
| More than 3 months | La cita no puede agendarse con más de 3 meses de anticipación. | Direct request with a start more than 3 months ahead. |
| Pending appointment with the same doctor | Ya existe una cita pendiente con este médico. | Book the same doctor twice with the same patient. |
| Age vs specialty | La especialidad no corresponde a la edad del paciente. | Adult picks Pediatría via a direct request, or minor with a doctor who does not attend minors. |
| Inactive patient | El paciente no está activo. | Pick Rodrigo Paredes Luna. |
| Inactive doctor or specialty | El médico o la especialidad no está disponible. | Direct request with an inactive doctor or specialty id. |
| Invalid data | Los datos enviados no son válidos. | Direct request with a missing or malformed field. |

"Direct request" means sending the booking request without using the screen, for example from the browser console or a REST client; ask the person in charge of the API task (task 4) to show how.

## 8. Show the database parts in SSMS

Open a New Query on the `Hospital` database and run each block.

1. The 4 functions:

```sql
SELECT dbo.fn_edad_paciente('2018-03-15', CAST(SYSUTCDATETIME() AS date)) AS edad;
SELECT dbo.fn_porcentaje_reembolso(SYSUTCDATETIME(), DATEADD(DAY, 3, SYSUTCDATETIME()), 1) AS porcentaje;
SELECT * FROM dbo.fn_horarios_doctor(1, SYSUTCDATETIME(), DATEADD(DAY, 7, SYSUTCDATETIME()), SYSUTCDATETIME());
SELECT dbo.fn_total_venta(1) AS total;
```

2. The 4 views:

```sql
SELECT TOP 10 * FROM dbo.vw_agenda_doctor;
SELECT TOP 10 * FROM dbo.vw_citas_paciente;
SELECT TOP 10 * FROM dbo.vw_seguimiento_recepcion;
SELECT TOP 10 * FROM dbo.vw_revision_administrador;
```

3. Row counts per table. Every table has 10 or more rows except the fixed catalogs `rol`, `turno`, `estado_cita` and `politica_cancelacion` (IQ-06):

```sql
SELECT t.name, SUM(p.rows) AS filas
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name ORDER BY t.name;
```

4. The normalized model: open `espanol/DB/normalizacion.md`.
5. Unpaid appointments expire after 8 hours. Before the demo, run as an administrator (the `sa` login or your Windows login): `EXEC usp_vencer_citas;`. The views already show expired ones as "Cancelada por falta de pago".

If a function example returns an error, check its parameters with `espanol/DB/glosario.md` or in `espanol/DB/003_funciones.sql`.

## 9. For developers (route mapping)

- The procedure parameters are Spanish; the routes pass them through the `PARAMS` constants of `app/server/dbNames.ts`: `patientId` → `@id_paciente`, `doctorId` → `@id_doctor`, `specialtyId` → `@id_especialidad`, `date` → `@fecha`, `startAt` → `@fecha_inicio`.
- `GET /api/doctors` also forwards an optional `patientId`.
- Result columns already use the contract names (`id`, `code`, `name`, `price`, `shift`, `days`, `startAt`, `endAt`, `folio`, `status`, `paymentReference`, `paymentDeadline`).
- Instants come back from SQL Server as UTC `datetime2`; the routes format them with `toOffsetIso` (`-06:00`).
- Booking tests: `espanol/DB/pruebas/prueba_agendar_cita.sql`. Run it only on a database rebuilt for the rehearsal: it adds rows with the prefix "Prueba".

## 10. Rehearsal checklist

- [ ] SQL Server version is 2019 or later.
- [ ] TCP/IP on port 1433 and mixed authentication are on, and the service was restarted.
- [ ] `hospital_completo.sql` ran without errors.
- [ ] The `app_hospital` password is set.
- [ ] `app/.env` is filled and never committed.
- [ ] `npm install`, `npm run build` and `npm start` work.
- [ ] `/api/health` shows `db` up.
- [ ] One appointment booked and visible in "Mis citas".
- [ ] At least three validation errors triggered.
- [ ] Functions, views, row counts and the normalization note shown in SSMS.
- [ ] Everyone knows how to rebuild: run `000_reiniciar_base.sql`, then `hospital_completo.sql`.

## 11. Troubleshooting

| Message or symptom | Likely cause and fix |
| --- | --- |
| "Login failed for user app_hospital" | Mixed mode is off, the password is not set, or the service was not restarted. Repeat sections 2 and 4. |
| "ECONNREFUSED" or "Failed to connect" | TCP/IP is off, the port is not 1433, the SQL Server service is stopped, or the firewall blocks port 1433. |
| "Cannot open database Hospital" | The script was not run. Run `hospital_completo.sql`. |
| Msg 1934 (QUOTED_IDENTIFIER) | Run the script from SSMS, or with `sqlcmd -I`. |
| "La base Hospital ya existe" | It already exists. Run `000_reiniciar_base.sql` first only if you want to rebuild (it deletes the data). |
| Accents look wrong | Open the `.sql` file in SSMS: it is UTF-8 with BOM. |
