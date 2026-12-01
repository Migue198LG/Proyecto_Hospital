# Instructions: prepare the laptop for the demo

These instructions prepare a Windows laptop to present the app with the real database. Do each step in order. The complete guide is in [app/README.md](../../app/README.md).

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

Do not run the files in `espanol/DB/pruebas/` on this database. They change the demo data.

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

To edit code, use `npm run dev` instead of `npm run build` and `npm start`, and open http://localhost:5173. Changes appear automatically, without a restart.

## 7. If something fails

| Problem | Solution |
| --- | --- |
| `"db":"down"` | Check that the SQL Server service is running, that TCP/IP uses port 1433, and that the password in `.env` is correct. |
| The page says "base de datos: mock" | Set `USE_MOCKS` to `false` in `app/.env`. |
| `npm` does not work in PowerShell | Use "Command Prompt" (cmd) instead of PowerShell. |
| A booking gives an error | Create the database again (step 4). Use a date from 48 hours to 3 months in the future. |
