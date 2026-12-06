# Task 4: API and database connection

> **Update 2026-12-01 (for the presentation):** this task is merged into main (PR #2). To run the demo and to demonstrate hospital-network-only access, follow [setup-demo.md](setup-demo.md), sections 6 and 7. Use `npm run build` and `npm start` (port 3000), not `npm run dev`: through Vite on port 5173 every request reaches the server from the same laptop, so the network check always allows it. The presenter note is in the description of PR #2. What works and what is missing: [setup-demo.md](setup-demo.md), section 9.

## 1. Summary

- What: you make the API routes safe and tested, and you connect the app to the real SQL Server database when it is ready.
- Rubric weight: this task supports "DB connection demo" (10%) and "inserting an appointment from the app with validations" (30%). Without a working API there is no demo.
- Branch: `tarea-4-api`.
- You depend on: the project owner (branch `bd-servidor`: SQL scripts in `espanol/DB/` and the server core files). The real-database part starts only when the owner announces that the database is merged into `main`.
- Who depends on you: tasks 2 and 3 (the front pages call your routes and your client `app/web/src/api.ts`).
- Delivery: before the final rehearsal that the team agrees on. The mock-mode work (steps 1 to 7 of section 5) should be done well before the database arrives.

Project: Hospital Callejas web system, Databases course, second assessment due 2026-12-01. Decisions to respect: D-85 (Node.js + TypeScript + Express with the `mssql` package; SQL Server is the academic requirement) and D-86 (the Claude Design canvases are the source of what is built). Do not add npm packages without the owner's OK.

## 2. What you deliver

- [ ] Every route validates its input and answers `VALIDATION_ERROR` (HTTP 400) for bad input: ids are positive integers, `date` is `YYYY-MM-DD` and a real calendar date, `startAt` is ISO 8601 with offset `-06:00`, and all body fields of `POST /api/appointments` are present and of the right type.
- [ ] `app/server/requests.http` exists, with one request per endpoint and one per error case, and it works in mock mode and in database mode.
- [ ] `app/web/src/api.ts` still compiles and matches [the contract](../../app/shared/contract.ts).
- [ ] After the owner announces the database: you merged `origin/main`, set `USE_MOCKS=false`, adjusted the code that maps inputs and outputs to the real names, and ran every request of `requests.http` against the real database. The results are written in the PR.
- [ ] The PR description has the Windows connection checklist (step 9), tested on a real Windows laptop with SQL Server.
- [ ] `npm run typecheck` and `npm run build` pass.
- [ ] You lead the technical part of the final rehearsal.

## 3. Resource map

Legend: READ = you only read it; EDIT = the file already exists and you change it; CREATE = you create it.

```text
Proyecto_Hospital/
├── README.md                                  READ    (general git rules)
├── plans/2026-11-30-artifact-alignment.md     READ    (differences between docs and canvases, D-86)
├── espanol/DB/                                READ    (owner's SQL scripts, names in Spanish; the folder appears only after the owner merges the database into main)
├── app/
│   ├── .env.example                           READ    (copy to .env, never commit .env)
│   ├── shared/contract.ts                     READ    (types, error codes; do not edit)
│   ├── server/
│   │   ├── index.ts                           READ    (mounts routes, final error handler)
│   │   ├── config.ts                          READ    (USE_MOCKS and DB_* variables)
│   │   ├── db.ts                              READ    (execProc and query)
│   │   ├── dbNames.ts                         READ    (owner updates it with the real names)
│   │   ├── errors.ts                          READ    (THROW numbers to codes)
│   │   ├── mocks.ts                           READ    (fake data and its rules)
│   │   ├── time.ts                            READ    (toOffsetIso: turns a Date into text with offset -06:00)
│   │   ├── requests.http                      CREATE
│   │   └── routes/
│   │       ├── appointments.ts                EDIT
│   │       ├── catalog.ts                     EDIT
│   │       └── patients.ts                    EDIT
│   └── web/src/api.ts                         EDIT
```

Design canvases (Claude Design; anyone with the link can open them). You only need them to understand the flow; the screen names to look at are in the Paciente canvas.

| Canvas | Link | Pages relevant to this task |
| --- | --- | --- |
| Paciente | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW | "UI-P03 · Persona, médico y horario" (booking step 1), "UI-P03 · Revisión" (booking step 2), "UI-P04 · Comprobante y pago en línea (simulado)" (receipt), "UI-P05 · Citas y detalle" (Mis citas) |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs | not needed |
| Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK | not needed |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 | not needed |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu | not needed |
| Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL | not needed |

Doc references: D-85, D-86, D-51 (the app logs in with a user that only has `EXECUTE` and `SELECT`), D-59 (database identifiers in Spanish), D-69 (age rule for specialties).

## 4. Files you may touch and files you may NOT

You may edit or create only:

- `app/server/routes/appointments.ts`
- `app/server/routes/catalog.ts`
- `app/server/routes/patients.ts`
- `app/web/src/api.ts`
- `app/server/requests.http` (new)

You may NOT touch:

- The owner's files (the owner changes them through a reviewed PR): `app/shared/contract.ts`, `app/server/index.ts`, `app/server/config.ts`, `app/server/db.ts`, `app/server/dbNames.ts`, `app/server/errors.ts`, `app/server/mocks.ts`, `app/server/time.ts`, `app/package.json`, `app/vite.config.ts`, `app/tsconfig*.json`, `app/.env.example`.
- The front files of task 2: `app/web/agendar.html`, `app/web/src/agendar/**`.
- The front files of task 3: `app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`, `app/web/src/inicio/**`, `app/web/src/comprobante/**`, `app/web/src/mis-citas/**`, `app/web/src/ui/**`, `app/web/src/shared/session.ts`, `app/web/src/style.css`.
- Anything outside `app/`.

Your local `app/.env` is not tracked by Git; you edit it freely but never commit it. If you need a change in a file that is not yours, tell the owner or the owning team and ask.

First comment line of each file says its owner. Keep that line.

## 5. Step by step

1. Install Node.js 20 or newer (LTS) and Git. Then set up:

   ```bash
   git clone https://github.com/Migue198LG/Proyecto_Hospital.git
   cd Proyecto_Hospital
   git switch tarea-4-api
   cd app
   npm install
   ```

   Copy the environment file. macOS or Linux:

   ```bash
   cp .env.example .env
   ```

   Windows PowerShell:

   ```powershell
   Copy-Item .env.example .env
   ```

   Keep `USE_MOCKS=true` for now.

2. Read the code in this order: [contract.ts](../../app/shared/contract.ts), [errors.ts](../../app/server/errors.ts), [db.ts](../../app/server/db.ts), [dbNames.ts](../../app/server/dbNames.ts), then your three routes and [api.ts](../../app/web/src/api.ts).

3. Understand how a route reaches the database. This is how it works today:
   - `execProc(name, inputs)` in `db.ts` calls a stored procedure. Each input is `{ type: sql.Int, value: 5 }` and the key is the parameter name without `@`. It returns the list of result sets, so `const [rows] = await execProc(...)` gives the first result set.
   - `query(text)` runs a `SELECT` on a view and takes no parameters, so use it only when nothing in the SQL text comes from the user (as `catalog.ts` does for the demo patients). Never build the SQL text with user input. When you filter by a user value, do what `patients.ts` does: `(await getPool()).request().input('patient_id', sql.Int, id).query(...)`, with `@patient_id` inside the SQL text.
   - Procedure and view names live only in `dbNames.ts`. Do not write them inside the routes.
   - When mock mode is on (`config.useMocks`), the route returns data from `mocks.ts` and never touches the database.
   - A route throws `new AppError('CODE')` for bad input. The final handler in `index.ts` calls `toApiError` and answers with the right HTTP status and a safe Spanish message.
   - When the stored procedure fails with `THROW 51001` to `51009`, SQL Server sends an error with `number` set. `errors.ts` finds the code whose `sqlNumber` matches: 51001 SLOT_TAKEN, 51002 OUTSIDE_DOCTOR_SCHEDULE, 51003 TOO_SOON_48H, 51004 TOO_FAR_3_MONTHS, 51005 PENDING_WITH_SAME_DOCTOR, 51006 AGE_SPECIALTY_MISMATCH, 51007 PATIENT_INACTIVE, 51008 DOCTOR_OR_SPECIALTY_INACTIVE, 51009 VALIDATION_ERROR. A body that is not valid JSON (Express reports it as `entity.parse.failed`) also becomes VALIDATION_ERROR there. Any other error becomes INTERNAL_ERROR (HTTP 500) and is logged on the server only.
   - Routes are `async` and Express 5 sends a thrown error to the final handler, so you do not need `try/catch` for it.

4. Review and harden validation (mock mode). Check every route against this table and fix what is missing. Keep the error always `VALIDATION_ERROR`.

   | Route | Valid input | Invalid examples to test |
   | --- | --- | --- |
   | `GET /api/specialties?patientId=` | `patientId` optional, positive integer | `abc`, `0`, `-1`, `1.5`, empty |
   | `GET /api/doctors?specialtyId=` | `specialtyId` required, positive integer | missing, `abc`, `0` |
   | `GET /api/doctors/:id/slots?date=` | `:id` positive integer, `date` real date `YYYY-MM-DD` | `:id` = `abc`, `date` missing, `2026-13-40`, `2026-02-30`, `30-11-2026` |
   | `POST /api/appointments` | the four fields; ids positive integers; `startAt` like `2026-12-09T13:00:00-06:00` with a real date | missing field, id as text (`"1"`), `startAt` without offset, `startAt` with `Z`, `startAt` with a fake date (`2026-02-30T09:00:00-06:00`), invalid JSON |
   | `GET /api/patients/:id/appointments` | `:id` positive integer | `abc`, `0`, `1.5` |

   Note: in Node, `Date.parse('2026-02-30')` returns a number (it rolls over to March 2), so the current `Number.isNaN(Date.parse(date))` check in `catalog.ts` accepts that fake date. Build the date from the text, then compare its year, month and day with the numbers in the text you received; apply the same check to the date part of `startAt`.

5. Create `app/server/requests.http` (format of the VS Code extension "REST Client"). Start it like this and keep going until every endpoint and every error case is covered:

   ```http
   @base = http://localhost:3000/api

   ### Health
   GET {{base}}/health

   ### Specialties for an adult (patient 1)
   GET {{base}}/specialties?patientId=1

   ### Booking: OK
   POST {{base}}/appointments
   Content-Type: application/json

   {"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T13:00:00-06:00"}
   ```

   Then add one request per row of this table, in this order, each with a comment line above it (for example `# Expected: 409 SLOT_TAKEN`). The bodies work in mock mode (mock data: patient 1 adult, patient 2 minor, patient 3 inactive; doctor 2 works Monday, Wednesday and Friday at 1:00, 3:00 and 5:00 p. m.; doctor 1 works Monday to Friday at 7:00, 9:00 and 11:00 a. m.; doctor 99 is inactive). Restart the server (`Ctrl+C`, then `npm run dev`) before running the list, because mock bookings are kept in memory.

   | Expected | Body of `POST {{base}}/appointments` | Why |
   | --- | --- | --- |
   | 201 | `{"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T13:00:00-06:00"}` | Wednesday 1:00 p. m., inside the schedule |
   | 409 PENDING_WITH_SAME_DOCTOR | `{"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-11T15:00:00-06:00"}` | patient 1 already has a pending appointment with doctor 2 (run it after the 201) |
   | 409 SLOT_TAKEN | `{"patientId":1,"doctorId":1,"specialtyId":1,"startAt":"2026-12-08T09:00:00-06:00"}` | mock rule: doctor 1 at 9:00 a. m. is always taken |
   | 422 OUTSIDE_DOCTOR_SCHEDULE | `{"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T09:00:00-06:00"}` | doctor 2 does not work at 9:00 a. m. |
   | 422 TOO_SOON_48H | `{"patientId":1,"doctorId":1,"specialtyId":1,"startAt":"2026-12-01T07:00:00-06:00"}` | less than 48 hours ahead (any past date also gives this) |
   | 422 TOO_FAR_3_MONTHS | `{"patientId":1,"doctorId":1,"specialtyId":1,"startAt":"2027-03-10T07:00:00-06:00"}` | more than 3 months ahead |
   | 422 AGE_SPECIALTY_MISMATCH | `{"patientId":2,"doctorId":4,"specialtyId":3,"startAt":"2026-12-09T13:00:00-06:00"}` | patient 2 is a minor and specialty 3 is Ginecología |
   | 422 DOCTOR_OR_SPECIALTY_INACTIVE | `{"patientId":1,"doctorId":99,"specialtyId":1,"startAt":"2026-12-09T13:00:00-06:00"}` | doctor 99 is inactive |
   | 403 PATIENT_INACTIVE | `{"patientId":3,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T15:00:00-06:00"}` | patient 3 is inactive |
   | 400 VALIDATION_ERROR | one request per invalid example of the table in step 4 | bad input |

   Also add one request for each `GET` endpoint of the contract: `/health`, `/specialties` (with `patientId=1` and `patientId=2`), `/doctors?specialtyId=1`, `/doctors/2/slots?date=2026-12-09`, `/demo/patients`, `/patients/1/appointments`. These dates were chosen on 2026-11-30: the 201 row works until 2026-12-07; after that, move the dates of the 201, 409 and 422 rows to a later day with the same weekday and keep them less than 3 months ahead. In database mode the ids are the real ones: take them from the answers of `GET /api/demo/patients`, `GET /api/specialties?patientId=...` and `GET /api/doctors?specialtyId=...`, ask the owner which test rows are inactive, and get SLOT_TAKEN by booking the same doctor and time twice with two different patients.

6. Check `app/web/src/api.ts`: every function must match a route of the contract, the URL parameters must be encoded safely (use `encodeURIComponent` or numbers), and errors must arrive as `ApiClientError` with the server's `code` and `message`. Do not change the exported names (`api.health`, `api.specialties`, `api.doctors`, `api.slots`, `api.demoPatients`, `api.patientAppointments`, `api.bookAppointment`, `ApiClientError`): tasks 2 and 3 use them. If you must change one, tell those teams first.

7. Run the checks and open a first PR with the mock-mode work (see section 7).

8. Wait for the owner's announcement that the database is merged into `main`. Then:

   ```bash
   git fetch origin
   git merge origin/main
   ```

   Read the `.sql` scripts in the folder `espanol/DB/` (it exists only after that merge) and compare them with what the routes send and read. The owner updates `dbNames.ts` with the real object names. You update the route code: the procedure parameter names (today `patient_id`, `specialty_id`, `doctor_id`, `date` and `start_at`), the column names that come back (the front expects exactly the names of `contract.ts`; rename columns in the route's mapping when they differ), the columns `id, name, birthDate` read for the demo patients in `catalog.ts`, and the TODO in `patients.ts` about the patient id column (`id_paciente`) and the `ORDER BY startAt`. Then, in `app/.env`, set `USE_MOCKS=false` and fill the `DB_*` values (step 9) and restart `npm run dev`. If a real name needs a change in a file that is not yours, ask the owner.

9. Windows connection checklist (copy it to the PR description and mark each item when you really did it on a Windows laptop with SQL Server):

   - [ ] SQL Server 2019 or newer and SQL Server Management Studio (SSMS) are installed.
   - [ ] In SQL Server Configuration Manager, "SQL Server Network Configuration" > "Protocols for SQLEXPRESS" (or "Protocols for MSSQLSERVER" if you installed the full edition): "TCP/IP" is Enabled (Express ships it off).
   - [ ] In the TCP/IP properties, tab "IP Addresses", section "IPAll": "TCP Dynamic Ports" is empty and "TCP Port" is `1433`.
   - [ ] The SQL Server service was restarted after that change: SQL Server Configuration Manager > "SQL Server Services" > right-click "SQL Server (SQLEXPRESS)" > Restart.
   - [ ] SQL Server authentication is enabled (mixed mode): in SSMS, right-click the server, Properties, Security, "SQL Server and Windows Authentication mode", OK; then restart the service as in the previous item.
   - [ ] In SSMS, you ran the owner's `.sql` script(s) from `espanol/DB/` in the order the owner says, with no errors, and the database `Hospital` exists.
   - [ ] The login `app_hospital` exists with `EXECUTE` and `SELECT` only (D-51); check it in SSMS under Security > Logins. It comes from the owner's scripts; if it is missing, ask the owner and do not create it yourself or give it more rights. Ask the owner in private how its password is set.
   - [ ] `app/.env` has: `USE_MOCKS=false`, `DB_SERVER=localhost` (the app and SQL Server on the same laptop; do not add `\SQLEXPRESS`, the port is enough), `DB_PORT=1433`, `DB_NAME=Hospital`, `DB_USER=app_hospital`, `DB_PASSWORD=` followed by the password, `DB_TRUST_SERVER_CERTIFICATE=true`. The password is only in your local `.env`.
   - [ ] With `npm run dev` running, `GET http://localhost:3000/api/health` answers `{"ok":true,"db":"up"}` (if it answers HTTP 503 `{"ok":false,"db":"down"}`, recheck the previous items).
   - [ ] Every request of `requests.http` was run and the result (code and HTTP status) is written in the PR.
   - [ ] Only if SQL Server runs on a different computer from the app: Windows Defender Firewall on that computer allows inbound TCP port 1433, and `DB_SERVER` is that computer's IP address.

10. Lead the technical part of the final rehearsal on the presenting laptop, in this order: (a) in SQL Server Configuration Manager > "SQL Server Services", "SQL Server (SQLEXPRESS)" shows Running (if not, right-click > Start); (b) `app/.env` has the values of step 9; (c) inside `app/`, run `npm run build` and then `npm start`; (d) open http://localhost:3000/api/health and see `"db":"up"`; (e) open http://localhost:3000/ and do the full flow: pick a test patient, book, see the receipt, open "Mis citas". The team agrees on the date. Each person presents their own part.

## 6. How to test

Run the app in mock mode:

From the repository folder `Proyecto_Hospital`:

```bash
cd app
npm run dev
```

Open http://localhost:5173/ for the pages (if that port is busy, Vite prints another address; use that one) and http://localhost:3000/api/health for the API. Quick checks from a terminal (bash, macOS, Linux or Git Bash):

```bash
curl -i http://localhost:3000/api/health
curl -i "http://localhost:3000/api/specialties?patientId=abc"
curl -i "http://localhost:3000/api/doctors/1/slots?date=2026-02-30"
curl -i -X POST http://localhost:3000/api/appointments -H "Content-Type: application/json" -d '{"patientId":"1"}'
```

After your fix, the last three must answer HTTP 400 with `{"code":"VALIDATION_ERROR", ...}` (today the slots request with `2026-02-30` is accepted; that is one of the bugs of step 4). The main way to test is `requests.http` (install the VS Code extension "REST Client", click "Send Request" above each request). Test the same flow in the browser: pick a test patient, book, see the receipt, open "Mis citas".

Before every PR, inside `app/`:

```bash
npm run typecheck
npm run build
```

Both must finish without errors. To try the built app: `npm start` and open http://localhost:3000/.

## 7. Git for your branch

General rules are in the [README](../../README.md). Commands for this branch:

```bash
git switch tarea-4-api
git pull
```

Work, then commit small changes with messages in Spanish. Run these commands from the repository folder `Proyecto_Hospital`, not from `app/` (if you are in `app/`, run `cd ..` first). Add only your files, never `git add -A`:

```bash
git status
git add app/server/routes/appointments.ts app/server/routes/catalog.ts app/server/routes/patients.ts app/web/src/api.ts app/server/requests.http
git commit -m "Validar entradas de las rutas y agregar requests.http"
git push
```

To bring updates from `main`:

```bash
git fetch origin
git merge origin/main
```

Never use rebase or `--force`. Never commit `.env`, `node_modules` or `dist`. Never commit to `main`. Then open a Pull Request on GitHub from `tarea-4-api` into `main`, with a description: what you changed, how you tested it (commands and results), and for the database part the checklist of step 9. At least one other teammate reviews. Merge only when `npm run typecheck` and `npm run build` pass. If a conflict appears, keep both changes and run the checks again. If something breaks, do not force anything: ask the owner.

## 8. If you use AI

Rules: paste the prompt below into the chatbot, give it the files it must read, and never accept code that touches files outside your list or adds libraries. Test everything yourself in the browser and with `requests.http`. Do not let the AI invent business rules: rules come from the canvas and from this file.

```text
I am working on the Node.js + TypeScript + Express app in the folder app/ of the repository Proyecto_Hospital (hospital appointment booking, SQL Server, package mssql).
Read these files first, in full: app/shared/contract.ts, app/server/errors.ts, app/server/db.ts, app/server/dbNames.ts, app/server/mocks.ts, app/server/routes/appointments.ts, app/server/routes/catalog.ts, app/server/routes/patients.ts, app/web/src/api.ts.
My task: make the input validation of every route strict. Any invalid input must throw new AppError('VALIDATION_ERROR'): ids are positive integers, date is a real calendar date in YYYY-MM-DD, startAt is ISO 8601 with offset -06:00, and the POST /api/appointments body needs patientId, doctorId, specialtyId and startAt. Then create app/server/requests.http (VS Code REST Client format) with one request per endpoint and one per error code of contract.ts, each with a comment of the expected code and HTTP status.
You may modify ONLY: app/server/routes/appointments.ts, app/server/routes/catalog.ts, app/server/routes/patients.ts, app/web/src/api.ts and create app/server/requests.http.
Forbidden: editing any other file, adding npm packages, changing contract.ts or error codes, writing procedure or view names inside the routes (they live in dbNames.ts), building SQL text with user input, putting passwords in files, inventing business rules, using React, Vue, Angular, Bootstrap or jQuery.
Code and comments in English, user-facing text in Spanish. Keep the first comment line of each file.
When you finish, run npm run typecheck and npm run build inside app/ and show me the complete output. If either fails, fix it and run it again.
```

Claude Code tools (only if you use Claude Code with a paid plan; some may not be on your plan):

- Advisor ([docs](https://code.claude.com/docs/en/advisor)): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when it is stuck, and before saying it is done. It is experimental and counts toward your plan limits.
- Pull requests with Claude Ship ([article](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` pushes, opens the PR, reviews it and works on feedback. It was announced for Team and Enterprise on GitHub and may not be on your plan; if not, open the PR by hand as in section 7. `/code-review` reviews the current diff before the PR.
- Codebase scan with Claude Security ([docs](https://code.claude.com/docs/en/claude-security)): install with `/plugin install claude-security@claude-plugins-official`, then run `/claude-security scan my branch` before opening the PR. It needs a paid plan, uses many tokens, and never applies patches automatically. This task matters for it: it handles input validation and database access.

## 9. Common mistakes

- Editing a file that is not yours (`errors.ts`, `contract.ts`, `dbNames.ts`, `mocks.ts`): the PR will be rejected. Ask the owner.
- Writing a procedure or view name inside a route instead of importing it from `dbNames.ts`.
- Building SQL text by joining user input. Always use parameters.
- Accepting `Number('')` or `Number(null)` as an id (they give 0 or valid-looking numbers). Validate the text first, then convert.
- Accepting a fake date like `2026-02-30` or a `startAt` with `Z` instead of `-06:00`.
- Forgetting that the server must be restarted to reset mock bookings: the second booking of the same patient and doctor gives PENDING_WITH_SAME_DOCTOR.
- On Windows, forgetting to restart the SQL Server service after enabling TCP/IP or mixed mode, or using the wrong port: the health check shows `"db":"down"`.
- Committing `.env` with the password, or pasting the password in the PR or in a chat with the AI.

## 10. Presenter note: new routes

The base presenter note is in the description of PR #2. This section adds the routes that arrived after it. Each route has requests in `app/server/requests.http`; the section number is in parentheses.

Staff routes (section 4 of `requests.http`). They work only from the hospital network (D-03, D-09, D-41). Exception: a doctor session also reaches the doctor's agenda, profile and cancellation requests off site (D-99). Every staff route needs a session of the right role (SPEC-009); the accounts and the demo password are in `app/README.md`, "Demo accounts". Sign in before each row: as reception (`REC-00001`) for the doctor agenda and the follow-up list, as administrator (`ADM-00001`) for the review list. "Booking OK" needs a patient session (`paciente.demo@correo.demo` in mock mode, `lucia.hernandez@correo.demo` in database mode). Do not send "Sign out" of section 3b before these rows. The server checks the network, the session and the role before it reads data.

| Route | What it does | How to show it | Expected answer |
| --- | --- | --- | --- |
| `GET /api/staff/doctor-agenda?doctorId=8&date=2026-12-16` | Shows the appointments of one doctor on one day. | First send "Booking OK" (section 2). Then send "Doctor agenda for one day". | 200 and a list. The list has the folio of the booking, the patient Lucía Hernández Ortega, 08:00, Consultorio 204. |
| `GET /api/staff/reception-follow-up` | Shows the paid appointments with no outcome that reception must follow. Since D-91, a paid appointment with no check-in 15 minutes after the start is an automatic no-show. | Send "Reception follow-up list". | 200 and a list. |
| `GET /api/staff/admin-review` | Shows the items that wait for the administrator: sale void requests, sale incidents, repeated custom services. | Send "Administrator review list". | 200 and a list. |
| Any staff route with bad input | Checks the data. | Send "doctor-agenda: doctorId is text". | 400 `VALIDATION_ERROR`. |
| Any staff route from outside the hospital network | Refuses the request before it reads data. | Stop the server. Start it with `HOSPITAL_NETWORK_CIDRS=10.0.0.0/8`. Send "Staff route from outside the hospital network". Put the old value back. Or use a phone on the same Wi-Fi (`app/README.md`, section 7). | 403 `OUTSIDE_HOSPITAL_NETWORK`, "Disponible solo desde la red del hospital." |

What to say: "The patient routes work from any network. The staff routes work only from the hospital network. The server checks the address of each request before it reads data."

If every staff request answers 403 on the laptop, `app/.env` has no `HOSPITAL_NETWORK_CIDRS` line. Copy the line from `app/.env.example` and restart the server.

### Reception arrivals (section 4b of `requests.http`)

Staff routes: hospital network only. First send "Sign in as reception" (`REC-00001`). The receptionist who registers the arrival is the account of the session.

Prepare (database mode): rebuild the database. Then run `espanol/DB/pruebas/preparar_demo_llegadas.sql` (`app/README.md`, "Demo data for arrivals"). Do this right before you show arrivals: the script runs only once a day, and the window of the minor's appointment closes 15 minutes after its start. The script makes up to four paid appointments for today and prints the arrival window of each one. In mock mode skip this: the minor is "Paciente Demo Menor" (id 6, guardian 1), and the variables already hold these values.

| Route | What it does | How to show it | Expected answer |
| --- | --- | --- | --- |
| `GET /api/staff/arrivals` | Shows the appointments of today for the arrival desk: patient, guardian of a minor, doctor, room, paid or not, window open or not. | Send "Arrivals of today". Find "Demo Llegada Menor". Put its `appointmentId` in `@arrivalMinor` and its `guardianId` in `@arrivalGuardian`. Check that its `windowOpen` is `true`. If it is `false` and the start is still ahead, wait (at most 10 minutes). | 200 and a list with the "Demo Llegada" appointments. |
| `POST /api/staff/arrivals` | Registers the arrival. The procedure checks the payment, the status, the window (from 15 minutes before to 15 minutes after the start, D-43) and the guardian of a minor (D-70). | Send "Minor without the guardian". Then send "Arrival OK: minor with the guardian present". Then send "Same arrival again". | 422 `CHECKIN_GUARDIAN_REQUIRED`. Then 201 with the folio, the patient, the doctor, the room and the arrival time. Then 409 `CHECKIN_ALREADY_DONE`. |

What to say: "Reception registers an arrival only for a paid appointment and only inside the window. A minor arrives only with the guardian of the link. The rules are in the stored procedure."

### Cancellations and refunds (section 4c of `requests.http`)

The patient routes work from any network. First send "Sign in as the patient" (`lucia.hernandez@correo.demo` in database mode). The patient comes from the session (SPEC-009); a patient who is not in the session answers 403 `PATIENT_ACCESS_DENIED`. The reception routes are staff routes: send "Sign in as reception again" before them. The database-mode values below are true during the first 20 hours after the build.

| Route | What it does | How to show it | Expected answer |
| --- | --- | --- | --- |
| `GET /api/appointments/:folio/cancellation` | Shows if the patient can cancel, the refund bands (RN-07) and the refund now. It changes nothing. | Send "Cancellation preview: refund bands and estimate". | 200. `cancelable` is `true`. For CIT-2026-000075: `currentPercent` 100, `estimatedRefund` 500. |
| `POST /api/appointments/:folio/cancel` with `{}` (the patient of the session) | Cancels the appointment and makes the refund. | Send "Patient cancels the paid appointment". Then send "Cancel the same appointment again". | 200: "Cancelada por el paciente", `refundPercent` 100, `refundAmount` 500, `refundState` "processing". Then 409 `CANCEL_NOT_ALLOWED`. |
| `GET /api/patients/:id/refunds` | Shows the refunds of the patient. The refund is simulated (D-38). | Send "Refunds of the patient". Send it again after 5 minutes, before "Sign in as reception again" (with a reception session it answers 403 `FORBIDDEN_ROLE`). | 200. First `state` is "processing". After `REFUND_SIMULATED_DELAY_MINUTES` (default 5) it is "completed". |
| `POST /api/staff/appointments/:folio/cancel` | Reception cancels for the patient. Reception cannot cancel a free follow-up or a free replacement (D-80). | Send "Reception cancels on the patient's behalf". Then send "Reception cancels a free replacement (database) or a canceled appointment (mock)". | 200 with the refund (CIT-2026-000064: 700). Then 409 `CANCEL_NOT_ALLOWED`. |
| `GET /api/staff/cancellations/recent` | Shows the cancellations of the last 30 days, with no clinical data. | Send "Reception: cancellations of the last 30 days". | 200 and a list. The first two items are the two cancellations above. |

What to say: "The refund depends on the time before the start: 48 hours or more, 100%; from 24 to 48 hours, 50%; less than 24 hours, 0%. After the start, the patient cannot cancel. The procedure cancels, writes the log and makes the refund in one transaction."

In database mode the server runs a sweep every 60 seconds (D-89). The sweep expires unpaid appointments after their 8-hour deadline, sets the automatic no-show 15 minutes after the start (D-91), marks a consultation incomplete when the 24-hour clinical window ends (D-57) and completes the simulated refunds. Thus the data change while the server runs.
