# Instructions: prepare the laptop for the demo

These instructions prepare a Windows laptop to present the app with the real database. Do each step in order. The complete guide is in [app/README.md](../../app/README.md).

## Fastest way: Docker (recommended)

Needs only **Docker Desktop** (open and running) and **Node.js LTS**; no SQL Server, SSMS or manual database steps.

1. Get the project (section 2 of the manual way below).
2. Type: `cd app`
3. Type: `npm run demo` (the first run downloads SQL Server 2019 and builds everything; it takes a few minutes).
4. Open http://localhost:3000/api/health. It must show `"db":"up"`, and then http://localhost:3000.
5. Sign in with the accounts and the public demonstration password in [app/README.md](../../app/README.md), section "Demo accounts" (for example `REC-00001`).

`npm run demo:down` stops it and `npm run demo:reset` rebuilds the database from zero. The command creates `.env` with random database passwords; never push `.env`. On Apple Silicon the SQL Server image runs under Docker Desktop's emulation (Rosetta); enable it in Docker Desktop settings if the database does not start. Warning: the app port is open only on this computer (`127.0.0.1`). Inside Docker Desktop every client counts as the hospital network, so do not set `APP_BIND=0.0.0.0` on a shared Wi-Fi: anyone could sign in as administrator with the public demonstration password. For the hospital-network denial demonstration use the manual way (section 7) or see app/README.md, "Quick start with Docker". If the first start is interrupted and the next run says to run `npm run demo:reset`, do that. If the database was built before this version (a volume created earlier has no build mark), run `npm run demo:reset` once. `npm run demo:down` and `npm run demo:reset` must get the same `COMPOSE_PROJECT_NAME`, `DB_HOST_PORT` and `APP_HOST_PORT` as the `npm run demo` that started it. If port 1433 is already taken, `up` fails: set `DB_HOST_PORT` to a free port (for example `DB_HOST_PORT=14330 npm run demo`). If Docker fails, use the manual way below.

**Demonstration scenarios for SSMS.** To show the sweeps, cancellations, status changes and the history triggers with prepared data, use `espanol/DB/pruebas/preparar_escenarios_demo.sql` and the scripts of `espanol/DB/pruebas/demo_ssms/`; the steps, including how to run them against the Docker container, are in [espanol/DB/pruebas/demo_ssms/README.md](../../espanol/DB/pruebas/demo_ssms/README.md). Stop the app first with `npm run demo -- stop-app`.

## Manual way (without Docker)

The numbered sections below are the manual way: they prepare a Windows laptop to present the app with the real database.

## 1. Install these (one time)

1. Git: https://git-scm.com/downloads
2. Node.js, LTS version: https://nodejs.org/
3. SQL Server 2019 or later, Developer or Express edition.
4. SQL Server Management Studio (SSMS).

## 2. Get the project

1. Open PowerShell.
2. Type: `git clone https://github.com/Migue198LG/Proyecto_Hospital.git`
3. Type: `cd Proyecto_Hospital`
4. If you already have the project, type: `git switch main` and then `git pull`

## 3. Prepare SQL Server (one time)

1. Open **SQL Server Configuration Manager**.
2. Enable **TCP/IP** in "SQL Server Network Configuration".
3. Open TCP/IP > "IP Addresses" > "IPAll". Clear "TCP Dynamic Ports". Type `1433` in "TCP Port".
4. In SSMS, open the server properties > "Security". Select **SQL Server and Windows Authentication mode**.
5. Restart the SQL Server service.

## 4. Create the database

1. In SSMS, open `espanol/DB/000_reiniciar_base.sql` and run it (F5). This step deletes the `Hospital` database if it exists.
2. Open `espanol/DB/hospital_completo.sql` and run it (F5).
3. Check the "Messages" tab. It must show no red errors.
4. In a new query, type and run: `ALTER LOGIN app_hospital WITH PASSWORD = N'your-password';`

Do not run the test files in `espanol/DB/pruebas/` on this database: they change the demo data. The only files of that folder meant for it are `preparar_demo_llegadas.sql`, `preparar_escenarios_demo.sql` and the scripts of `demo_ssms/`.

## 5. Configure the app

1. Copy `app/.env.example` to `app/.env`.
2. In `app/.env`, set these values:
   - `USE_MOCKS=false`
   - `DB_PASSWORD=your-password` (the one from step 4)
   - Keep the other values.
3. Never push the `.env` file to GitHub.

## 6. Run the app

1. Type: `cd app`
2. Type: `npm install`
3. Type: `npm run build`
4. Type: `npm start`
5. Open http://localhost:3000/api/health. It must show `"db":"up"`.
6. Open http://localhost:3000 and select a test patient.

There are two ways to start. Both need `npm install` first.

| Way | Commands | Port | Use |
| --- | --- | --- | --- |
| Demo | `npm run build` and then `npm start` | 3000 | The presentation. It is the only way that demonstrates hospital-network-only access. |
| Development | `npm run dev` | 5173 | Editing code. Changes appear automatically, without a restart. |

In development, Vite sends the requests to the server from the same laptop. So the server always sees them as coming from the hospital network, and another computer cannot open port 5173. For the presentation, always use the demo way.

## 7. Demonstrate hospital-network-only access

The Recepción and Administración screens, and the doctor's consultation functions, use staff routes (`/api/staff/...`) that answer only from the hospital network; the doctor's agenda, profile and cancellation requests work from outside with a session (D-99), so this demonstration uses the Recepción screen. The server compares the requester's address with the `HOSPITAL_NETWORK_CIDRS` list in `app/.env`. If the address is not in the list, it answers 403 "Disponible solo desde la red del hospital" and reads no data. The patient screens have no such restriction.

**Way A: with two laptops (recommended).**

1. On the presenting laptop, keep in `app/.env`: `HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128`. This way, only this laptop is "the hospital network".
2. Start the demo way: `npm run build` and then `npm start`.
3. If Windows asks about the firewall for Node.js, allow access on private networks.
4. Find this laptop's IP: type `ipconfig` and copy "IPv4 Address" (for example `192.168.1.20`).
5. On this laptop, open http://localhost:3000/recepcion.html. The reception screen works.
6. On ANOTHER laptop on the same Wi-Fi, open `http://<IP from step 4>:3000/recepcion.html`. It must say "Disponible solo desde la red del hospital".
7. On that other laptop, open `http://<IP from step 4>:3000/`. The patient screens work.

**Way B: with one laptop.**

1. Stop the server (Ctrl+C).
2. In `app/.env`, change the line to `HOSPITAL_NETWORK_CIDRS=10.99.99.0/24` (a network that is not yours).
3. Type `npm start` again and open http://localhost:3000/recepcion.html. It must say "Disponible solo desde la red del hospital".
4. Set the line back to `HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128` and start again.

What to say: "Staff functions only answer from the hospital network. The server checks the requester's address before reading any data. A VPN does not count as being in the hospital (decision D-41)."

## 8. If something fails

| Problem | Solution |
| --- | --- |
| `"db":"down"` | Check that the SQL Server service is running, that TCP/IP uses port 1433, and that the password in `.env` is correct. |
| The page says "base de datos: mock" | Set `USE_MOCKS` to `false` in `app/.env`. |
| `npm` does not work in PowerShell | Use "Command Prompt" (cmd) instead of PowerShell. |
| A booking gives an error | Create the database again (step 4). Use a date from 48 hours to 3 months in the future. |

## 9. What works and what is missing (2026-12-05)

**Works (on main, with the real database):**
- Complete database: scripts `001`–`024` (tables, functions, views, procedures for booking, arrivals, cancellations, consultations, services, payments, cashier, identity and administration, `app_hospital` permissions, and test data).
- Sign-in and sessions (`/login.html`), the identity cutover and the remaining modules, merged on 2026-12-05 (PR 24). Sign in with the accounts and the public demonstration password in [app/README.md](../../app/README.md), section "Demo accounts".
- Hospital-network-only access on staff routes (section 7).
- Demonstration scenarios for SSMS (`espanol/DB/pruebas/demo_ssms/`).

**Still provisional or missing:** the production network design and payment integration (the online payment is simulated), and the points that the owner documents keep open (P-* and Q-*). The final front end of every screen and the final security review are not claimed as done here: check app/README.md, section 12, before saying a function works.

In the demo, say so if a function marked "Vista provisional" is not connected to the database when the instructor asks.
