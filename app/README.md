# Hospital app: run it with the real database

> **Front (2026-12-07):** at the owner's request the pages of the second submission were removed and the root `/` opens the final front at `/final/index.html`. Sign-in, account creation, password change, the public home, and the patient portal (`/final/paciente/*`) run on the real API and database; signing in sends each role to its home (reception `/recepcion-llegadas.html`, cashier `/caja-venta.html`, administration `/admin-recepcionistas.html`, doctor `/final/medico/agenda.html`). Reception, cashier, and administration pages are built on the API. The doctor portal (`/final/medico/*`) runs on the API too. Every page follows `teammates/tasks/front-quality.md` (HTML shells, TypeScript modules per page, data only through `web/src/api.ts` and its `api-<area>.ts` modules, light theme only); `python3 scripts/front_quality_check.py` checks the mechanical rules and must print 0 errors. The administrator catalogs are not built, and some doctor sections wait for server routes («Esta función todavía no está disponible.»).

> **Status (2026-12-05):** the database scripts `001`–`025` are on `main` (`025`, the final review, with PR 27); build them with `hospital_completo.sql`. Sign-in (`/login.html`), the identity cutover and the remaining modules (people, arrivals lists, consultations, services, cancellations, payments, cashier, administration) were merged on 2026-12-05 (PR 24). Sections 7 and 8 were written before that and may still describe the older flow (for example the demonstration patient selector); where they disagree with the sign-in screen, sign in with the accounts of "Demo accounts".

## 1. What this is

The hospital web app (D-85): Node.js + TypeScript + Express + `mssql` on the server; HTML + Tailwind CSS + TypeScript in the browser. It runs in two modes: with fake data (`USE_MOCKS=true`, no database needed) or with the real SQL Server database (`USE_MOCKS=false`). The database is built by `espanol/DB/hospital_completo.sql`, which is generated from `001`–`009` with `python3 scripts/db_build_script.py`. Never edit `hospital_completo.sql` by hand.

## Quick start with Docker (one command)

This is the way to run the whole system on another machine that has only **Docker Desktop** (running) and **Node.js**. SQL Server 2019 runs in a container (D-85), so nothing else is installed.

```bash
cd app
npm run demo
```

(`node scripts/demo.mjs` from the repository root does the same.) The first run creates `.env` in the repository root with random passwords for `sa` and for the application login (kept out of Git and never printed), builds the images, builds the `Hospital` database from `espanol/DB/hospital_completo.sql` once, and starts the app. Then open http://localhost:3000 and check http://localhost:3000/api/health (`{"ok":true,"db":"up"}`).

| Command | What it does |
| --- | --- |
| `npm run demo` | Creates `.env` if missing, then builds and starts the stack. The data persist between runs. |
| `npm run demo:down` | Stops the stack and keeps the data. |
| `npm run demo:reset` | Deletes the database volume and builds it again from zero (a clean demonstration). |
| `npm run demo -- stop-app` / `npm run demo -- start-app` | Stops or starts only the app container (the database keeps running), for the SSMS scenarios below. |
| `npm run demo:scenarios` | Stops the app container, prepares the rubric scenarios (`preparar_escenarios_demo.sql`) and prints their table; add `-- --start-app` to start the app again at the end. Each run uses new patients. `npm run demo -- recipes` prepares the 4 recipes of DOC-MGE-00014 (once; `demo:reset` already does it). |
| `npm run demo:local-reset` / `npm run demo:escenarios` | The same reload on a laptop without Docker (D-146), with `scripts/demo-db.mjs`: rebuilds `Hospital` and prepares recipes and scenarios (`-- --ssms` also prints the order of the SSMS scripts), or only prepares the scenarios again. They need `DB_ADMIN_USER` and `DB_ADMIN_PASSWORD` (environment or `app/.env`) or ask for them without echo, and they refuse to run while the app answers `/api/health`. |

The compose file `docker-compose.yml` has three services: `db` (SQL Server 2019 with a health check), `db-init` (runs once: builds the database and sets the password of the login `app_hospital` from `.env`) and `app` (the `app/Dockerfile` image). `COMPOSE_PROJECT_NAME`, `DB_HOST_PORT` (default 1433, published on `127.0.0.1` only) and `APP_HOST_PORT` (default 3000) in the environment or in `.env` change the project name and the host ports. On Apple Silicon the SQL Server image (amd64 only, 2019 and 2022 alike) runs under Docker Desktop's emulation (Rosetta); enable it in Docker Desktop settings if the database does not start. `MSSQL_IMAGE` can select another image.

**Same variables on every command.** `npm run demo:down` and `npm run demo:reset` must receive the same `COMPOSE_PROJECT_NAME`, `DB_HOST_PORT` and `APP_HOST_PORT` (in the environment or in `.env`) as the `npm run demo` that started the stack: with other values they act on a different project and leave yours running or its data in place. If port 1433 is already taken on the computer (for example by a local SQL Server), `up` fails when it publishes the database port; set `DB_HOST_PORT` to a free one (for example `DB_HOST_PORT=14330 npm run demo`) and use that same value afterwards. The app reaches the database inside Docker, so only host tools such as SSMS need that port.

**Network warning.** The app port is published on `127.0.0.1` only (`APP_BIND`, default `127.0.0.1`). Inside Docker Desktop every client reaches the app through the Docker gateway (for example 192.168.65.1), and that address is inside the default `HOSPITAL_NETWORK_CIDRS`, so every client counts as "the hospital network" (D-41) and the staff routes cannot tell computers apart. Setting `APP_BIND=0.0.0.0` to demonstrate from another computer therefore lets anyone on the same Wi-Fi sign in as administrator with the public demonstration password: do it only in a supervised demonstration, and unset it afterwards. The demonstration of the hospital-network denial needs the non-Docker way (section 7) or a narrowed `HOSPITAL_NETWORK_CIDRS`.

**Interrupted build.** If the first start is interrupted while the database is being built, the next run stops with "run npm run demo:reset" instead of using the partial database. Run `npm run demo:reset` (it deletes the demo data and builds it again). If the database was built before this version (a volume created earlier has no build mark), run `npm run demo:reset` once.

Never publish or commit `.env`: the `sa` and application passwords live only there (`.env.example` has markers).

Settings of the stack (all in `.env`; `.env.example` explains them):

| Variable | Meaning |
| --- | --- |
| `HOSPITAL_NETWORK_CIDRS` | Comma-separated addresses and ranges that count as "the hospital network" for the staff routes (D-41; empty denies all). Inside Docker the browser reaches the app through the Docker gateway, so the default lists `127.0.0.1/32`, `::1/128`, `172.16.0.0/12` (Linux and Windows) and `192.168.65.0/24` (Docker Desktop for Mac). To demonstrate the denial, narrow it to a range that is not yours (for example `10.99.99.0/24`) and run `npm run demo` again. |
| `DB_TRUST_SERVER_CERTIFICATE` | `true` by default: the container database uses a self-signed certificate, so the app must trust it. With a database that has a real certificate, set `false`. |

### Demo accounts

All seeded accounts share one public, fictitious demonstration password: **`demo-hospital-2026`**. It is the only credential that may be published; it works only on the seeded accounts of this academic version. The accounts are in `espanol/DB/007_datos_prueba.sql`; each is stored as an Argon2id hash (D-88). An account that reception or the administrator creates during the demonstration starts with a generated password that is shown once; at its first sign-in the person must change it (screen UI-C05, D-150). A temporary password that reception or the administrator issues later for a holder who forgot it is also shown once and also forces that change (D-149). The final front changes the password at `/final/cambiar-contrasena.html`.

| Role | Access value (type it as is) | Notes |
| --- | --- | --- |
| Administrator | `ADM-00001` | Staff routes: hospital network only. |
| Receptionist | `REC-00001`, `REC-00002` | `REC-00003` is inactive (to show the deactivated state). |
| Cashier | `CAJ-00001`, `CAJ-00002` | `CAJ-00003` is inactive. |
| Doctor | `DOC-CAR-00001` to `DOC-CAR-00004` (Cardiología) and the other 36 active doctors, one identifier per specialty code (`DOC-PED-...`, `DOC-DER-...`, and so on) | `DOC-DER-00013` is inactive. |
| Patient | `anapaula.ibanez@correo.demo`, `camila.rios@correo.demo`, `diego.salazar@correo.demo`, `emilio.castaneda@correo.demo`, `fernanda.castaneda@correo.demo`, `hugo.barajas@correo.demo`, `javier.ramirez@correo.demo`, `lucia.hernandez@correo.demo`, `sofia.mendoza@correo.demo` | `rodrigo.paredes@correo.demo` is inactive. Minors have no account of their own: a guardian with an account books for them. |

The people created by `espanol/DB/pruebas/preparar_demo_llegadas.sql` ("Demo Llegada") use the same password. The `acceso_tutor` token hashes in the seed keep their own marker because they are tokens, not passwords.

The accounts of the rubric scenarios ("Demo A Escenario" and so on, created by `preparar_escenarios_demo.sql`) and the "Demo Recetas" patients (`preparar_demo_recetas.sql`) also use this public password. The final table of the scenarios prints, for each one, `acceso_paciente` (the e-mail that signs in as its patient) and `acceso_medico` (the identifier of the appointment's doctor). The map `docs/rubric-3p-map.md` says which route shows each rubric point.

| Scenario | Shows | Who signs in |
| --- | --- | --- |
| A, B, I | Cancellation with 50%, 0%, and 100% refund | The patient (`acceso_paciente` of the printed table) |
| C, C2, C3 | Nonpayment after 8 hours: C and C2 are already expired when prepared and C3 expires about 5 minutes later, in front of the audience | The patient; the timer applies it |
| D | Payment of an unpaid appointment (status 1 to 2), also "Simular pago rechazado" | The patient |
| E, E2 | No-show (status 2 to 7), set by the timer | The patient to look; nobody to trigger it |
| F | Doctor's cancellation request already pending: reception approves it and the refund is 100% | `REC-00001` on site (decision route); the doctor is `acceso_medico` |
| G | Today's paid appointment with its arrival, ready for the prescription | The doctor `acceso_medico` (on site) starts, writes, and closes; the patient receives the prescription printed at closure (D-142) |
| H | Two appointments of two doctors for the same patient, to read the log | The doctor `acceso_medico` of H1 (log route) |

The doctors DOC-ONC-00030 (its deactivation is rejected: it has a future paid appointment) and DOC-ONC-00031 (its deactivation is accepted) are reserved for SSMS script `07_baja_medico.sql`; no preparation picks them, so do not use them for anything else. Seed patients 10 and 12 give the tickets of the rubric, and DOC-MGE-00014 and patient 12 the log and the prescription list.

To make a hash for another password (for example in a scratch copy), run `DEMO_PASSWORD='<password>' npx tsx scripts/hash-demo-password.ts` from `app/`.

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

### Upgrade an existing database

If `Hospital` was built with `001`–`007` and you want to keep it, rerun `espanol/DB/005_procedimientos.sql` first (D-91 changed the booking procedure), then run `espanol/DB/008_llegadas.sql` and then `espanol/DB/009_cancelaciones.sql`, in that order and each one alone, in SSMS or with `sqlcmd -I -i espanol\DB\008_llegadas.sql` and `sqlcmd -I -i espanol\DB\009_cancelaciones.sql` (add `-S`, `-E`, `-C` as above). If the database already has `008` and `009` from before D-91, rerun `005_procedimientos.sql`, `008_llegadas.sql` and `009_cancelaciones.sql`, in that order and each one alone: D-91 changed the booking procedure (005), the check-in procedure (008), and the sweep, views and history (009). Running either again changes nothing. The single script `hospital_completo.sql` refuses to touch an existing database, so it is not the way to upgrade. The other way is to rebuild: run `000_reiniciar_base.sql` (it deletes the database) and then `hospital_completo.sql`. `008_llegadas.sql` defines its views with the pre-D-91 reading of the status and `009_cancelaciones.sql` redefines them, so never rerun 008 without running 009 right after it, and 005 needs 009 because the booking procedure calls its `usp_marcar_inasistencias`. Then run `espanol/DB/010_solicitudes_cancelacion.sql`, alone, after `009`; running it again changes nothing. Skipping `010` makes the doctor-request routes fail with a 500 `INTERNAL_ERROR` because their stored procedures do not exist.

### Demo data for arrivals

Run `espanol/DB/pruebas/preparar_demo_llegadas.sql` only on the database you present from, right before showing arrivals: `sqlcmd -b -I -d Hospital -i espanol\DB\pruebas\preparar_demo_llegadas.sql`. It creates the "Demo Llegada" people and four paid appointments for today, and prints each one's folio, start and arrival window in local time. Running it again the same day does nothing.

## 4. Set the password of the app user

The script creates the login `app_hospital` with a random password that nobody knows. Set your own in SSMS (New Query):

```sql
ALTER LOGIN app_hospital WITH PASSWORD = N'choose-a-password';
```

Never commit the password. This login can only run the app's stored procedures and read the staff views, such as `vw_agenda_doctor` and `vw_seguimiento_recepcion`; since 015 it no longer reads `vw_pacientes_demo`, `vw_citas_paciente` or `vw_reembolsos_paciente` (D-51).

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

Open http://localhost:3000 (it redirects to `/final/index.html`). Check http://localhost:3000/api/health: it must show `{"ok":true,"db":"up"}`.

In database mode the server also runs a sweep every 60 seconds (D-89): it expires unpaid appointments past their 8-hour deadline, marks as No-show the paid consultations with no check-in 15 minutes after their start and no consultation started (D-91; no refund, and reception does not record it), and completes simulated refunds after `REFUND_SIMULATED_DELAY_MINUTES` (default 5; the delay is an open question in SPEC-013). So the database changes on its own while the server runs: a refund shown as "processing" becomes "completed" a few minutes later. Reads and cancellations apply the same no-show on their own, so an appointment past that point already reads as No-show before the sweep runs.

## 7. Show that staff screens work only from the hospital network

D-03, D-09, D-41 and D-122 say that the receptionist, the cashier, the administrator and every doctor function work only from the hospital network, never through remote access or a VPN, and D-134 says that a staff sign-in from outside is refused before the password is checked. The server checks the address of each request on every staff route (`/api/staff/...`) before it reads any data. This check complements the login and role checks and never replaces them; sign-in is implemented (screen `/login.html`, section 10). In mock mode (`USE_MOCKS=true`) sign in with the demo accounts and the demo password of "Demo accounts"; with `HOSPITAL_NETWORK_CIDRS` empty every staff route denies every request, so list the addresses that count as the hospital network (for example `127.0.0.1/32,::1/128` on one laptop) before showing staff screens. Patient routes are not restricted by network.

Configure it in `app/.env`:

```text
HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128,192.168.50.0/24
TRUSTED_PROXIES=
```

- `HOSPITAL_NETWORK_CIDRS` is a comma-separated list of networks that count as "the hospital". `127.0.0.1/32,::1/128` is the laptop itself; add the classroom network (here `192.168.50.0/24`). If the list is empty, every staff route denies everything (fail closed).
- To find the laptop's network on Windows, run `ipconfig` and look at the Wi-Fi or Ethernet adapter: "IPv4 Address" (for example `192.168.50.23`) and "Subnet Mask". With mask `255.255.255.0` the network is the first three numbers plus `/24`, so `192.168.50.0/24`.
- If a reverse proxy sits in front of the server and is **not** listed in `TRUSTED_PROXIES`, every client shares the proxy's address, so the public registration limit (`POST /api/auth/register`, 20 attempts per address in 15 minutes) becomes one bucket for everybody. List only a proxy you control. IPv6 clients are grouped by /64.
- Leave `TRUSTED_PROXIES` empty. Never list a proxy you do not control, because the server would believe the `X-Forwarded-For` header it sends.
- Restart the server (`npm start`) after every change to `app/.env`.
- The first time other devices connect, the Windows firewall may ask to allow Node.js on private networks: allow it for the demonstration.

Use a `doctorId` that exists (`8` is Dra. Treviño; see the demo ids in section 8) and a `<booked-weekday>` date in `YYYY-MM-DD` format that falls on a weekday you booked (the doctors attend Monday to Friday). A date without appointments returns an empty list, which still proves the 200. Below, `<LAN-IP>` is the laptop's IPv4 address.

| # | From | Request | LAN in the list? | Expected |
| --- | --- | --- | --- | --- |
| 1 | The laptop | `http://localhost:3000/api/staff/arrivals` | not needed (loopback is listed) | 401 `SESSION_INVALID`: the network check passed; signed in as reception it is 200 |
| 2 | A phone or another computer on the same Wi-Fi | `http://<LAN-IP>:3000/api/staff/arrivals` | No | 403 `{"code":"OUTSIDE_HOSPITAL_NETWORK","message":"Disponible solo desde la red del hospital."}` |
| 3 | The other computer, with a forged header (below), with the LAN not yet listed | same URL | No | Still 403: the header is trusted only when it comes from a listed proxy |
| 4 | Same as 2, after adding `192.168.50.0/24` to `HOSPITAL_NETWORK_CIDRS` and restarting | same URL | Yes | 200 with JSON |
| 5 | The other computer | `http://<LAN-IP>:3000/api/specialties` | Any | 200: patient routes are not restricted |
| 6 | Cases 1 to 4 again | `/api/staff/reception-follow-up` | as in each case | Same results as `arrivals` (the doctor's agenda is not an exception: it is on site only too, D-122) |
| 7 | A phone on the Wi-Fi, not listed | `POST /api/auth/login` with `{"access":"DOC-CAR-00001","password":"<any>"}` | No | 403 `OUTSIDE_HOSPITAL_NETWORK` before the password is checked, the same for every staff identifier (D-134) |

Run case 3 before case 4. Forged header for case 3, in PowerShell on the other computer:

```bash
Invoke-WebRequest -Uri "http://<LAN-IP>:3000/api/staff/arrivals" -Headers @{"X-Forwarded-For"="127.0.0.1"}
```

PowerShell shows a 403 as an error; the response body carries the code above. This shows that the server-side check works in one setting; it does not prove a hospital's real topology (see `docs/11-hospital-network-access.md`).

## 8. Demo data and validations

Patients to pick in the demo selector:

| Patient | What to show |
| --- | --- |
| Lucía Hernández Ortega | Adult with account: books any specialty except Pediatría. |
| Mateo Hernández Ortega | 8-year-old minor booked by Lucía, his guardian: sees Pediatría and only doctors who attend minors. |
| Rodrigo Paredes Luna | Inactive patient: booking fails with "El paciente no está activo." |

Demo ids (database built from zero; identity values are stable for a build from zero):

| Who | Id | Notes |
| --- | --- | --- |
| Lucía Hernández Ortega (patient) | 12 | Adult with own account. |
| Mateo Hernández Ortega (patient) | 13 | 8-year-old minor; guardian Lucía. |
| Rodrigo Paredes Luna (patient) | 15 | Inactive. |
| Javier Ramírez Soto (patient) | see lookup | Adult with account. |
| Dra. Marisol Treviño Cárdenas (doctor) | 8 | Cardiología, Matutino, Monday–Friday, Consultorio 204. |
| Dr. Ramiro Luna Estrada (doctor) | 45 | Pediatría, Matutino and vespertino, Monday–Friday. |

`vw_pacientes_demo` lists 16 patients. The employee with id 1 is the administrator, so `doctorId=1` does not exist. Dra. Elena Prieto Garza is the Cardiología doctor who attends minors: Mateo sees only her in Cardiología. If the database was not built from zero, the ids may differ; look them up:

```sql
SELECT id, name FROM dbo.vw_pacientes_demo;
SELECT d.id_doctor, dbo.fn_nombre_doctor(d.id_doctor) AS doctor FROM dbo.doctor d ORDER BY doctor;
```

Slots: consultation starts are every 30 minutes (07:00 to 12:00 and 14:00 to 19:00 local time), each consultation lasts 2 hours, and the options overlap. After you book 08:00, the overlapping starts of that doctor disappear from the list.

Valeria Hernández Ortega (18, no own account) is not in the selector because a guardian cannot book for her (D-67).

Suggested booking: Cardiología, Dra. Marisol Treviño Cárdenas (id 8), a weekday at least 48 hours ahead. The confirmation shows: folio `CIT-AAAA-NNNNNN`, status "Agendada pendiente de pago", a 20-digit línea de captura (payment reference), the 8-hour payment deadline and the price.

The 9 validations (messages come from `app/server/errors.ts`):

| Rule | Message | How to trigger it |
| --- | --- | --- |
| Slot already taken | El horario ya fue ocupado. Elige otro horario. | Book the same slot twice (with two different patients). |
| Outside the doctor's schedule | El horario está fuera de la agenda del médico. | Send a direct request with a time outside the doctor's shifts. |
| Less than 48 h | La cita debe agendarse con al menos 48 horas de anticipación. | Direct request with a start less than 48 hours ahead. |
| More than 3 months | La cita no puede agendarse con más de 3 meses de anticipación. | Direct request with a start more than 3 months ahead. |
| Pending appointment with the same doctor | Ya existe una cita pendiente con este médico. | Book the same doctor twice with the same patient. |
| Age vs specialty | La especialidad no corresponde a la edad del paciente. | Adult picks Pediatría via a direct request, or minor with a doctor who does not attend minors. |
| Inactive patient | El paciente no está activo. | Pick Rodrigo Paredes Luna, or send `patientId` 15. |
| Inactive doctor or specialty | El médico o la especialidad no está disponible. | Direct request with the inactive doctor `doctorId` 20 (DOC-DER-00013) and `specialtyId` 2; there is no inactive specialty in the test data. |
| Invalid data | Los datos enviados no son válidos. | Direct request with a missing or malformed field. |

"Direct request" means sending the request without using the screen; the next subsection gives the exact commands.

### Demo without the screens (direct requests)

Use this when the patient screens are not merged yet, or as a backup. The server must be running (section 6). Replace `2026-12-07` with a weekday at least 2 days ahead (the doctors attend Monday to Friday), and use an exact `startAt` returned by step 4. Specialty `1` is Cardiología on a database built from zero (it is the first one inserted in `espanol/DB/002_catalogos.sql`); Dermatología is `2`.

Windows PowerShell:

```bash
Invoke-RestMethod http://localhost:3000/api/demo/patients
Invoke-RestMethod "http://localhost:3000/api/specialties?patientId=12"
Invoke-RestMethod "http://localhost:3000/api/doctors?specialtyId=1&patientId=12"
Invoke-RestMethod "http://localhost:3000/api/doctors/8/slots?date=2026-12-07"
Invoke-RestMethod -Method Post -Uri http://localhost:3000/api/appointments -ContentType 'application/json' -Body '{"patientId":12,"doctorId":8,"specialtyId":1,"startAt":"2026-12-07T08:00:00-06:00"}'
Invoke-RestMethod http://localhost:3000/api/patients/12/appointments
```

macOS or Linux (no `curl`; `node -e` with `fetch`, Node 18 or later). Each command prints the HTTP status and the body:

```bash
node -e "fetch('http://localhost:3000/api/demo/patients').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/specialties?patientId=12').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/doctors?specialtyId=1&patientId=12').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/doctors/8/slots?date=2026-12-07').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/appointments',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({patientId:12,doctorId:8,specialtyId:1,startAt:'2026-12-07T08:00:00-06:00'})}).then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/patients/12/appointments').then(async r=>console.log(r.status,await r.text()))"
```

> Since the identity module (SPEC-009), these requests need a signed-in patient (section 10, "Identity and sessions"): `GET /api/demo/patients` now answers only with `USE_MOCKS=true` (404 with a database), and a `patientId` must be the session's own patient or a linked minor.

1. `GET /api/demo/patients`: the 16 demo patients (mock mode only).
2. `GET /api/specialties?patientId=12`: the specialties Lucía can book.
3. `GET /api/doctors?specialtyId=1&patientId=12`: the Cardiología doctors.
4. `GET /api/doctors/8/slots?date=...`: free slots of Dra. Treviño that day.
5. `POST /api/appointments`: the booking. Expected: 201 with a `folio`, status "Agendada pendiente de pago", a 20-digit `paymentReference`, a `paymentDeadline` and price 850.
6. `GET /api/patients/12/appointments`: the new appointment appears.

To trigger each validation, repeat step 5 with the changes below (the validations run in this order). PowerShell shows a non-2xx answer as an error; to read its body, wrap the call: `try { Invoke-RestMethod ... } catch { $_.ErrorDetails.Message }`. With `node -e` the body is printed already.

| Validation | Change to the step 5 request | Expected |
| --- | --- | --- |
| `PENDING_WITH_SAME_DOCTOR` | Send the same request again after step 5. | 409 |
| `PATIENT_INACTIVE` | `patientId` 15 (Rodrigo). | 403 |
| `DOCTOR_OR_SPECIALTY_INACTIVE` | `doctorId` 20 and `specialtyId` 2: the inactive doctor DOC-DER-00013 (Dermatología). The test data has no inactive specialty. | 422 |
| `AGE_SPECIALTY_MISMATCH` | `patientId` 13 (Mateo, a minor) with `doctorId` 8, who does not attend minors. | 422 |
| `OUTSIDE_DOCTOR_SCHEDULE` | `startAt` at `06:00` on a weekday. | 422 |
| `TOO_SOON_48H` | A `startAt` on tomorrow's date at `08:00` (tomorrow must be a weekday). | 422 |
| `TOO_FAR_3_MONTHS` | A weekday 4 months ahead at `08:00`. | 422 |
| `VALIDATION_ERROR` | `startAt` with minutes off the 30-minute grid, such as `T08:15:00-06:00`. | 400 |
| `SLOT_TAKEN` | After Lucía booked it in step 5, repeat the request with `patientId` 10 (Javier) and the same `startAt`. It works only if Javier has no pending appointment with doctor 8 (otherwise you get `PENDING_WITH_SAME_DOCTOR`); look up his id as in the lookup above. | 409 |

If a result differs, remember that the ids come from a build from zero.

## 9. Show the database parts in SSMS

Open a New Query on the `Hospital` database and run each block.

1. The 4 functions (times are UTC; local time = UTC − 6 h):

```sql
SELECT dbo.fn_edad_paciente('2018-03-15', CAST(SYSUTCDATETIME() AS date)) AS edad;
SELECT dbo.fn_porcentaje_reembolso(SYSUTCDATETIME(), DATEADD(DAY, 3, SYSUTCDATETIME()), 1) AS porcentaje;
SELECT TOP 10 * FROM dbo.fn_horarios_doctor(8, SYSUTCDATETIME(), DATEADD(DAY, 7, SYSUTCDATETIME()), SYSUTCDATETIME());
SELECT dbo.fn_total_venta(1) AS total;
```

The canvas also uses three more functions: `fn_horarios_especialidad` (slots by specialty), `fn_proxima_fecha_doctor` (a doctor's next available date) and `fn_horarios_por_dia` (slots by day).

2. The 3 views:

```sql
SELECT TOP 10 * FROM dbo.vw_agenda_doctor;
SELECT TOP 10 * FROM dbo.vw_citas_paciente;
SELECT TOP 10 * FROM dbo.vw_seguimiento_recepcion;
```

There is also `vw_bitacora_estado_cita` (the appointment status log) and the demo view `vw_pacientes_demo`.

3. Row counts per table. Every table has 10 or more rows except the fixed catalogs `rol`, `turno`, `estado_cita` and `politica_cancelacion` (IQ-06):

```sql
SELECT t.name, SUM(p.rows) AS filas
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name ORDER BY t.name;
```

4. The normalized model: open `espanol/DB/normalizacion.md`.
5. Unpaid appointments expire after 8 hours. Before the demo, run as an administrator (the `sa` login or your Windows login): `EXEC usp_vencer_citas;`. The views already show expired ones as "Cancelada por falta de pago".

**Demonstration scenarios for SSMS.** To show the sweeps, cancellations, status changes and the history triggers with prepared data, run `espanol/DB/pruebas/preparar_escenarios_demo.sql` and then the scripts of `espanol/DB/pruebas/demo_ssms/`; their order, what each one shows and how to run them against the Docker container are in [espanol/DB/pruebas/demo_ssms/README.md](../espanol/DB/pruebas/demo_ssms/README.md). Stop the app first (`npm run demo -- stop-app`): its timer would run the sweeps before the scripts do. For the rubric of the third term, the same folder has scripts 07 to 10 (doctor deactivation, the rubric reads, the sweep of the server, the catalog trigger) and `preparar_demo_recetas.sql`; `npm run demo:scenarios` (Docker) or `npm run demo:local-reset` (laptop, `scripts/demo-db.mjs`) run the preparation in one command. The front runs on the API; only the doctor's list of prescriptions with the whole history and the patient log do not use the new routes yet, so those two points are shown through the API (`app/server/requests.http`) and SSMS: see `docs/rubric-3p-map.md`.

If a function example returns an error, check its parameters with `espanol/DB/glosario.md` or in `espanol/DB/003_funciones.sql`.

## 10. For developers (route mapping)

- The procedure parameters are Spanish; the routes pass them through the `PARAMS` constants of `app/server/dbNames.ts`: `patientId` → `@id_paciente`, `doctorId` → `@id_doctor`, `specialtyId` → `@id_especialidad`, `date` → `@fecha`, `startAt` → `@fecha_inicio`.
- `GET /api/doctors` also forwards an optional `patientId`.
- Result columns already use the contract names (`id`, `code`, `name`, `price`, `shift`, `days`, `startAt`, `endAt`, `folio`, `status`, `paymentReference`, `paymentDeadline`).
- Instants come back from SQL Server as UTC `datetime2`; the routes format them with `toOffsetIso` (`-06:00`).
- Error codes (`app/server/errors.ts`): `51001`–`51009` come from the stored procedures (the 9 validations of section 8), plus `NOT_FOUND` (404, unknown `/api` route), `OUTSIDE_HOSPITAL_NETWORK` (403), `DB_UNAVAILABLE` (503, database down), `AGENDA_BUSY` (503, booking lock busy, SQL 51010) and `INTERNAL_ERROR` (500).
- Staff endpoints (hospital network only for every role, the doctor's included, section 7: D-122): `GET /api/staff/doctor-agenda?doctorId=&date=` (view `vw_agenda_doctor`; a doctor reads the own agenda, on site) and `GET /api/staff/reception-follow-up` (view `vw_seguimiento_recepcion`; receptionist session only, because it lists every doctor's patients; a doctor reads the own agenda).
- Arrivals (module M4, database script `008_llegadas.sql`): `GET /api/staff/arrivals` and `POST /api/staff/arrivals`, from the hospital network only. The caller must be a signed-in receptionist (session and role, SPEC-009); the actor recorded is the session's identifier. Codes: `CHECKIN_NOT_PAID` (51011, 422), `CHECKIN_ALREADY_DONE` (51012, 409), `CHECKIN_WRONG_STATUS` (51013, 422), `CHECKIN_OUTSIDE_WINDOW` (51014, 422), `CHECKIN_GUARDIAN_REQUIRED` (51015, 422); a form error is 51009 (400) and a busy agenda 51010 (503). If the account of the session stops being valid in the middle of the request, 51016 is answered as 401 `SESSION_INVALID`. The Recepción screens are built by block 3.
- Block 6 (migration `043_administracion_bitacoras_busqueda.sql`; administrator only, on site, actor from the session; the examples are in `app/server/requests.http`): catalogs `GET|POST /api/staff/admin/specialties`, `PATCH .../specialties/:id` (never the code), `POST .../specialties/:id/status`; `GET|POST /api/staff/admin/rooms`, `GET .../rooms/occupancy?roomId=`, `PATCH .../rooms/:id`, `POST .../rooms/:id/status` (rooms and medication editing are built ahead of the owner's call on P-02); `GET|POST /api/staff/admin/medications`, `PATCH .../medications/:id`, `POST .../medications/:id/status`, `POST .../medications/:id/stock-entries` (reason optional) and `.../stock-adjustments` (reason mandatory, D-119 point 4; a missing reason is 422 `STOCK_RULE`), `GET .../stock-movements?medicationId=&page=&pageSize=`; `GET|POST /api/staff/admin/services`, `PATCH .../services/:id` (also activates and deactivates; `requiere_receta` is not exposed). Every write answers the full row read again from its view (201 on creation). Reads: `GET /api/staff/admin/logs/account-events?from=&to=&type=&account=&page=&pageSize=` (never the text typed at a failed sign-in), `GET /api/staff/admin/records/search?q=` (2 to 100 characters; patients and customers without an account in two lists, never by the internal number), `GET /api/staff/admin/records/walk-ins/:id` (404 `WALK_IN_RECORD_NOT_FOUND`, 51360) and `guardianLinks` in the patient record. A12: Spanish `*Label` fields travel next to the codes (set by the server, `app/server/adminLabels.ts`). Not built (block 7, 51370-51379 reserved): reception's registration and reuse of customers without an account, the cashier's telephone search and the demonstration data.
- Rubric block (migration `038_rubrica_3p.sql`; all on site, with the actor taken from the session): `GET /api/staff/doctor/patient-log?patientId=` or `?name=` (doctor; `page`, `pageSize`), `GET /api/staff/doctor/prescriptions` (doctor; the whole history, `from`, `to`, `q`, `page`, `pageSize`), `GET /api/staff/tickets/patients/:id` (reception and administrator; `PatientTicket`, 404 `TICKET_PATIENT_NOT_FOUND`), and `POST /api/staff/reception/staff/:employeeId/status` now answers 409 `DOCTOR_DEACTIVATION_BLOCKED` with the blocking `folios`. `GET /api/patients/:id/refunds` no longer runs the sweep before reading: it reads the effective state and asks for a sweep afterwards, so it does not answer 503 while the agenda lock is held. The pool of the database connection was tuned (`max` 20, 15-second timeouts) and `DB_UNAVAILABLE` stays the error for a database that does not answer. Examples of every request: section 4d of `app/server/requests.http`. The doctor's appointments by name stay in SSMS.
- Block 4: doctor, patient and public routes (migration `041_medico_paciente_publico.sql`; SQL errors 51301-51311, code block 51300-51319). Doctor, hospital network only, actor from the session: `GET /api/staff/doctor/profile` (`DoctorProfile`), `GET /api/staff/doctor/patient-file/:folio?date=` (`DoctorPatientFile`, the front contract of Diego's branch, read by the folio of one appointment of this doctor; 404 `RECORD_APPOINTMENT_NOT_FOUND` for a folio that does not exist or is another doctor's, 409 `RECORD_NOT_OPEN` for an own appointment outside its D-24 window), `GET /api/staff/doctor/patients/:patientId/service-results/:requestId` (`PatientServiceResult`; 404 `SERVICE_RESULT_NOT_FOUND`) and `GET /api/staff/doctor/consultations/:folio/incomplete-case` (`IncompleteCaseDetail`; 404 `INCOMPLETE_CASE_NOT_FOUND`); `GET /api/staff/doctor/consultations` also takes `from` and `to` (no day limit) and its rows carry `patientId`; saving a consultation takes `allergies` (400 `ALLERGY_LINE_DUPLICATED`; closing copies the lines last saved and takes none) and the prescription carries `patientId`, `outcome` and `allergies`. Patient: `POST /api/appointments/:folio/incomplete-refund` (`IncompleteRefundResult`; 409 `INCOMPLETE_CASE_NOT_AWAITING`, 409 `INCOMPLETE_CASE_NO_PAYMENT`) and `GET /api/me` (`OwnPatientAccount`, never cached, closed while a password change is pending). Public, no session: `POST /api/public/appointment-payment/lookup` and `/pay` (folio plus 20-digit reference in the body; only amount, currency, deadline and state come back; every failed pair is 404 `PUBLIC_PAYMENT_NOT_FOUND`; `/pay` needs an `Idempotency-Key`; limits `PUBLIC_PAYMENT_MAX_PER_ADDRESS`, `PUBLIC_PAYMENT_MAX_FAILURES_PER_FOLIO` and `PUBLIC_PAYMENT_WINDOW_MINUTES` in `.env.example`, PROVISIONAL; only the per-address limit slows guessing, the per-folio failure counter just turns the 404 of a wrong pair into 429 and never blocks the correct pair), `POST /api/auth/former-minor/lookup` and `/activate` (D-68; 409 `FORMER_MINOR_NOT_ELIGIBLE`). Reception: `POST /api/staff/reception/patients/:patientId/portal-access` (`PortalAccessEnabled`, temporary password shown once, D-150; 409 `PORTAL_ACCESS_NOT_ALLOWED`). Self-registration with the CURP of a record that has no account now answers `CURP_RECORD_WITHOUT_ACCOUNT` (51063, D-137). The appointment list, the free-appointment benefits and the slots gained fields (see `shared/contract.ts`). Examples: `app/server/requests.http`. The doctor's issued prescriptions and the patient log are the rubric block's (`doctorRecords.ts`), not this one's.
- Block 5: reception (migration `042_recepcion_pacientes_registro_bajas.sql`; SQL errors 51340-51344, code block 51340-51349). All under `/api/staff`, so the hospital network applies first, then session and role receptionist; the actor is the session token (these procedures take `@hash_token`; the older reception ones take `@identificador_*`). `GET /reception/patients/search?q=` (3 to 100 characters; CURP, `CIT-`/`SRV-` folio, e-mail, telephone or name, never the internal id; `ReceptionPatientSearchItem[]`), `GET /reception/patients/:patientId` (`ReceptionPatientRecord`, no clinical content), `POST /reception/patients/:patientId/status` (`{active, reason}`; 409 `PATIENT_DEACTIVATION_PENDING` with `folios` or `PATIENT_DEACTIVATION_GUARDIAN`, D-125; a deactivation closes the account's sessions), `POST /reception/patients/:patientId/appointments` (`{doctorId, specialtyId, startAt}`; 201 `BookAppointmentResponse`), `POST /reception/minors` (`{guardianPatientId, curp, names, lastName1, lastName2?, birthDate, gender, relationship}`; 201; 422 `GUARDIAN_NOT_ELIGIBLE`, PROVISIONAL), `POST /reception/technicians/:technicianId/status` (`{active, reason}`; 409 `TECHNICIAN_DEACTIVATION_BLOCKED` with `folios`, D-126; 404 `TECHNICIAN_NOT_FOUND`), `GET /reception/appointments/:folio` (`ReceptionAppointmentDetail` with the status history, without its reason: PROVISIONAL reading, open question 7.6 in `plans/2026-12-09-block-5-open-questions.md`), `GET /reception/service-requests/:id` (`ReceptionServiceDetail`), `GET /reception/free-replacements` (`ReceptionFreeReplacementItem[]`), `GET /reception/specialties?patientId=` and `GET /reception/doctors?specialtyId=&patientId=`. Changed: `GET /arrival-registry` takes `date` or `from`/`to` (at most 93 days), `kind`, `status` and `q` and now includes services; `GET /services/today` adds `isMinor`, `guardianId`, `guardianName` and `windowOpen` (the check-in window of D-83); `GET /reception/consultations-in-progress` also lists a never-started consultation (`startedAt` null, new `arrivedAt`, D-140) and `POST /reception/consultations/:folio/incomplete` accepts it with `careProvided` `none` (PROVISIONAL); `GET /reception/staff?kind=technician` lists technicians, inactive ones too. A blocked deactivation or schedule change (`DOCTOR_DEACTIVATION_BLOCKED`, `SCHEDULE_STRANDS_APPOINTMENTS`, `PATIENT_DEACTIVATION_PENDING`, `TECHNICIAN_DEACTIVATION_BLOCKED`) returns `{code, message, folios}`.
- Cancellations (database script `009_cancelaciones.sql`, SPEC-013). Patient routes, with no network check, need a patient session and take the patient from it (SPEC-009): `GET /api/appointments/:folio/cancellation` (refund preview: `CancellationPreview`), `POST /api/appointments/:folio/cancel` (`CancelAppointmentResponse`) and `GET /api/patients/:id/refunds` (`RefundItem[]`, newest first); a `patientId` in the query or body (or the `:id` of the path) is only a selector and must be the session's own patient or a linked minor, else 403 `PATIENT_ACCESS_DENIED`. Staff routes, from the hospital network only, for a signed-in receptionist: `POST /api/staff/appointments/:folio/cancel` (no body; the actor is the session's receptionist) and `GET /api/staff/cancellations/recent` (`RecentCancellationItem[]`). Refund bands (RN-07): 48 hours or more before the start, 100%; from 24 to less than 48 hours, 50%; less than 24 hours, 0%; at or after the start the appointment cannot be canceled. Free follow-ups and replacements (D-80) give no refund, and reception cannot cancel them. Codes: `CANCEL_NOT_ALLOWED` (51017, 409), `CANCEL_AFTER_START` (51018, 422), `APPOINTMENT_NOT_FOUND` (51019, 404), `REFUND_ALREADY_EXISTS` (51020, 409) and `CANCEL_ACCOUNT_UNAUTHORIZED` (51021, 403).
- Doctor cancellation requests (database script `010_solicitudes_cancelacion.sql`, SPEC-014, D-36): the doctor asks and reception decides; the doctor's routes and reception's work only from the hospital network (D-122). The doctor and reception are the signed-in accounts of each role (SPEC-009). Routes: `POST /api/staff/doctor/cancellation-requests` with `{"folio":"CIT-2026-000001","reason":"..."}` (201, 1 to 300 characters), `GET /api/staff/doctor/cancellation-requests` (`DoctorCancellationRequestItem[]`, `isOpen` drives the agenda marker), `GET /api/staff/reception/cancellation-requests` (`ReceptionCancellationRequestItem[]`, `canDecide`) and `POST /api/staff/reception/cancellation-requests/:id/decision` with `{"decision":"approve"}` or `{"decision":"reject","reason":"..."}` (a rejection needs a reason; an approval cancels the appointment to status 5 and creates the 100% refund in processing; on a free follow-up or replacement appointment (D-80) the request is refused and an approval of a pending one answers `CANCEL_REQUEST_NOT_ALLOWED` (51023), so reception can only reject it: reading of P-34 accepted by the owner on 2026-12-05 for merging, the question stays open). Codes: `CANCEL_REQUEST_NOT_ALLOWED` (51023, 422), `CANCEL_REQUEST_ALREADY_PENDING` (51024, 409), `CANCEL_REQUEST_NOT_PENDING` (51025, 409), `CANCEL_REQUEST_APPOINTMENT_CHANGED` (51026, 409) and `CANCEL_REQUEST_TOO_LATE` (51027, 422); an unknown folio or request is `APPOINTMENT_NOT_FOUND` (51019, 404) with a role-specific text. If the account of the session stops being valid in the middle of the request, 51022 is answered as 401 `SESSION_INVALID`; the roles are enforced, so a doctor cannot approve and reception cannot request.
- Identity and sessions (module M1, database script `013_identidad_sesiones.sql`, SPEC-009): `POST /api/auth/login` (body `{"access":"<e-mail or staff identifier>","password":"..."}`), `POST /api/auth/logout`, `GET /api/auth/session`, `PATCH /api/me/email` and `PATCH /api/me/password` (patient), `PATCH /api/staff/me/contact` and `PATCH /api/staff/me/password` (doctor), `GET /api/staff/admin/receptionist-accounts` with `POST .../:accountId/deactivate` and `/reactivate` (administrator), and `POST /api/staff/reception/staff/:employeeId/status` (reception; deactivating a doctor is rejected until module M2 provides the review of future appointments, REC-35). A new temporary password for an existing account (block 3, `040_contrasena_temporal.sql`, D-136, D-149): `POST /api/staff/reception/staff/:employeeId/temporary-password` (doctor or cashier), `POST /api/staff/reception/patients/:patientId/temporary-password` (patient, or a guardian who is a patient) and `POST /api/staff/admin/receptionist-accounts/:accountId/temporary-password` (administrator, receptionists only); no body, the answer carries the password once with `Cache-Control: no-store`, the account's sessions are revoked and its holder must change it at the next sign-in (D-150); "¿Olvidó su contraseña?" has no server route. The session is an opaque token in an `HttpOnly` cookie; the database keeps only its SHA-256, and passwords are hashed with Argon2id in the server (D-88). Every POST, PATCH, PUT and DELETE needs an `Origin` that is listed in `APP_ORIGIN` or equals the `Host` of the request (a browser on another device over plain HTTP sends no `Sec-Fetch-Site`, so the demo from a LAN address works without listing it; the Vite dev server reached by LAN address must be listed), or `Sec-Fetch-Site: same-origin`, else 403 `ORIGIN_REJECTED`. The order for staff routes is network, then session, then role. Codes (the numbers 51075 to 51083 are a provisional block): `SESSION_INVALID` (51075, 401), `ACCOUNT_INACTIVE` (51076, 403), `PASSWORD_STALE` (51077, 409), `EMAIL_TAKEN` (51078, 409), `ACCOUNT_ACTION_NOT_ALLOWED` (51079, 403), `ACCOUNT_STATE_UNCHANGED` (51080, 409), `ACCOUNT_NOT_FOUND` (51081, 404), `PATIENT_ACCESS_DENIED` (51082, 403) and `TEMPORARY_PASSWORD_ACCOUNT_INACTIVE` (51290, 409, PROVISIONAL; block 51290–51299 of `040`); application-only: `LOGIN_FORMAT_INVALID` (400), `LOGIN_FAILED` (401), `CURRENT_PASSWORD_WRONG` (403), `FORBIDDEN_ROLE` (403), `ORIGIN_REJECTED` (403) and `RATE_LIMITED` (429, the D-103 lock, provisional until Q-2).
- Environment variables of the identity module (all in `app/.env.example`): `APP_ORIGIN`, `SESSION_COOKIE_NAME`, `SESSION_COOKIE_SAMESITE`, `SESSION_COOKIE_SECURE`, `SESSION_IDLE_MINUTES_STAFF` (default 15) and `SESSION_IDLE_MINUTES_PATIENT` (default 30) (idle expiry per role, D-135; empty disables that group, for tests only) and `SESSION_MAX_MINUTES` (absolute lifetime from sign-in, default 480 minutes = 8 hours, D-103; empty means no limit), `PASSWORD_REVOKE_OTHER_SESSIONS`, `LOGIN_THROTTLE_MAX_ATTEMPTS` and `LOGIN_THROTTLE_WINDOW_MINUTES` (defaults 5 and 15, D-103: 5 consecutive failures (since the last success, no time limit) for the same access value, from any address, refuse that value for the full 15 minutes counted from the 5th failure with `RATE_LIMITED`, every 5th failure of the streak starting a new lock; concurrent attempts are serialized per access value inside the process; empty means off). `STAFF_ROLES_NETWORK_ONLY` and `SESSION_IDLE_MINUTES` no longer exist: every staff role is on site only (D-122, D-134) and the server ignores both with a warning at startup if an `app/.env` still has them, so delete them. `DEMO_RECEPTIONIST_LOGIN` and `DEMO_DOCTOR_LOGIN` no longer exist (D-87 ended). The sign-in screen (UI-C01, `/login.html`) and the session functions of `api.ts` are in: every screen shows the name and "Cerrar sesión", a 401 `SESSION_INVALID` sends the browser to the sign-in screen, and signing out clears the patient and the last booking kept in the browser. In mock mode sign in with the demo accounts (for example `paciente.demo@correo.demo` or `REC-00001`, password `demo-hospital-2026`); staff roles also need `HOSPITAL_NETWORK_CIDRS` to include the address of the browser.
- Demo accounts: with `USE_MOCKS=true` there are fictional accounts that follow the same rules as the database ones: `paciente.demo@correo.demo` (patient 1 and the linked minor 2), `otro.demo@correo.demo` (patient 3), `REC-00001`, `REC-00002` (a target for the administrator), `REC-00003` (inactive), `DOC-MGE-00001`, `CAJ-00001`, `CAJ-00002` and `ADM-00001`, all with the fictional demo password `demo-hospital-2026` (it is not a secret). Accounts that the mock registrations create (a receptionist, a cashier, or a patient with a login e-mail) also sign in, with the initial password they were given and the mark of D-150, and appear in the lists. With the database, the seeded accounts carry the Argon2id hash of the public demonstration password (section "Demo accounts" above).
- Node tests: `npm test` in `app/` (mock mode, no database): password hashing, the access format, the client address, the middleware chain network, session and role, the subject taken from the session, and the own-credential and account-state routes.
- At startup the server refuses to start when `USE_MOCKS` is not exactly `true` or `false`, and it warns if the database login is `sysadmin` or `db_owner`.
- Booking tests: `espanol/DB/pruebas/prueba_agendar_cita.sql`. Run it only on a database rebuilt for the rehearsal: it adds rows with the prefix "Prueba".
- Every file in `espanol/DB/pruebas/` except the demonstration files must run on a scratch copy of the database, with `-d <copy>`, and refuses to run on `Hospital`. The exceptions are meant for the database you present from: `preparar_demo_llegadas.sql` (section 3), `preparar_escenarios_demo.sql` and the scripts of `demo_ssms/` (section 9), which run on `Hospital`; the `demo_ssms/` scripts 05 and 06 roll back what they try. The three concurrency scripts, `prueba_concurrencia.sh`, `prueba_concurrencia_cancelacion.sh` and `prueba_concurrencia_solicitud.sh`, take the scratch database name as their first argument.

## 11. Rehearsal checklist

- [ ] SQL Server version is 2019 or later.
- [ ] TCP/IP on port 1433 and mixed authentication are on, and the service was restarted.
- [ ] `hospital_completo.sql` ran without errors.
- [ ] The `app_hospital` password is set.
- [ ] `app/.env` is filled and never committed.
- [ ] `npm install`, `npm run build` and `npm start` work.
- [ ] `/api/health` shows `db` up.
- [ ] One appointment booked (screen, or the direct request) and visible in "Mis citas" or in `GET /api/patients/12/appointments`.
- [ ] At least three validation errors triggered.
- [ ] Functions, views, row counts and the normalization note shown in SSMS.
- [ ] Everyone knows how to rebuild: run `000_reiniciar_base.sql`, then `hospital_completo.sql`.
- [ ] Do not run `espanol/DB/pruebas/` on the database you present from (the tests add "Prueba" rows); rebuild after testing.

## 12. What this academic version does not implement

- The front-end half of the identity cut-over: the server and `espanol/DB/015_corte_identidad.sql` already take the account and the patient from the session (`usp_agendar_cita`, `usp_cancelar_cita` and `usp_vista_previa_cancelacion` require `@id_cuenta_actor`, and the application login cannot read `vw_pacientes_demo`, `vw_citas_paciente` or `vw_reembolsos_paciente`), and the screens now sign in through UI-C01 and take the patients from the session (SPEC-009, "Verification and result"). The final cookie attributes are open (Q-2); the idle expiry follows D-135 (15 minutes for staff, 30 for patients), and the throttle and the 8-hour lifetime are provisional (D-103).
- Protection against abusive or repeated bookings (rate limiting).
- An authenticated actor in the appointment status log: bookings from the app record the session's account (the patient's or the guardian's) through the mandatory `@id_cuenta_actor` of `usp_agendar_cita` (015).
- HTTPS between the browser and the server (`SESSION_COOKIE_SECURE=true` once the site uses it).
- Hardening the security scan of 2026-12-07 left pending (SPEC-021, "Verification and result"): a per-address limit on `POST /api/auth/login` before hashing; a `Host` allowlist built from `APP_ORIGIN` against DNS rebinding; an aggregate limit per IPv6 prefix and a global ceiling on self-registrations; and a `pageshow` handler in `app/web` so a page restored from the back-forward cache after sign-out does not show patient data.
- Points the same scan left to the owner (forcing the change of a generated first password and the own-password change of reception, cashier and administrator are built since D-150): the lock per access value from any address, which lets anyone lock an account for 15 minutes (CA-18 of SPEC-009, D-103); the distinct "CURP taken" and "e-mail taken" answers (D-60); the reception correction of a claimed CURP that D-64 promises; and a cap on held or future appointments per patient.

All of this is deferred to the final submission (`docs/09-roadmap.md`, "Deferred to the final submission: security hardening"). `DB_TRUST_SERVER_CERTIFICATE=true` is acceptable only when the database runs on the same laptop as the server.

## 13. Troubleshooting

| Message or symptom | Likely cause and fix |
| --- | --- |
| "Login failed for user app_hospital" | Mixed mode is off, the password is not set, or the service was not restarted. Repeat sections 2 and 4. |
| "ECONNREFUSED" or "Failed to connect" | TCP/IP is off, the port is not 1433, the SQL Server service is stopped, or the firewall blocks port 1433. |
| `/api/health` answers 503 `{"ok":false,"db":"down"}` and the server console logs a "Health check: database down" warning | The database `Hospital` does not exist (the script was not run) or the connection fails. Run `hospital_completo.sql` or check sections 2, 4 and 5. |
| Msg 1934 (QUOTED_IDENTIFIER) | Run the script from SSMS, or with `sqlcmd -I`. |
| "La base Hospital ya existe" | It already exists. Run `000_reiniciar_base.sql` first only if you want to rebuild (it deletes the data). |
| Accents look wrong | Open the `.sql` file in SSMS: it is UTF-8 with BOM. |
| "Incorrect syntax near '﻿'" | The `.sql` files start with a UTF-8 BOM so SSMS shows accents. Run them with SSMS or `sqlcmd -i file`, never by piping the file into `sqlcmd`. |
| Many "SqlState 24000, Invalid cursor state" lines on a second run with `sqlcmd` | Harmless: the database already exists, the script skips its batches and `sqlcmd` prints those lines (SSMS shows no errors). Only the message "La base Hospital ya existe…" matters. |
| "Port 3000 is already in use" | Another server is running. Close it or set `PORT` in `app/.env`. |
| 403 `OUTSIDE_HOSPITAL_NETWORK` on a staff URL | Your address is not in `HOSPITAL_NETWORK_CIDRS`. Add the network (section 7) and restart the server. |
| 503 `DB_UNAVAILABLE` | SQL Server is stopped, TCP/IP is off, or the port or password in `app/.env` is wrong. |
