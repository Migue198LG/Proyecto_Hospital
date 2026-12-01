# Team tasks for the second assessment

This folder explains what each person on the team does, which branch they work on, and how to use Git without breaking anyone else's work. Read it once, fully. After that, open only your own task file.

Project: Hospital Callejas web system, Databases course. Second assessment due 2026-12-01. Repository: https://github.com/Migue198LG/Proyecto_Hospital (default branch: `main`).

## 1. The tasks

Second-assessment rubric: use-case diagram 10%, sequence diagrams 10%, normalized relational model 10%, `.sql` structure script 10%, database connection demo 10%, at least 10 rows per table 5%, 4 views 7.5%, 4 functions 7.5%, and inserting an appointment from the app with validations 30%.

| Task | Rubric weight | Branch | What it does (one line) | File |
| --- | --- | --- | --- | --- |
| 1. Diagrams | 20% (use cases 10% + sequence 10%) | `tarea-1-diagramas` | Brief, content tables and draw.io XML for the use-case and sequence diagrams. | [task-1-diagrams.md](task-1-diagrams.md) |
| 2. Front: booking wizard | Part of the 30% for the appointment from the app | `tarea-2-front-agendar` | `agendar.html` screen: specialty, doctor, day, 2-hour slot, review and confirmation. | [task-2-front-booking.md](task-2-front-booking.md) |
| 3. Front: receipt, My appointments and visual base | Part of the 30% for the appointment from the app | `tarea-3-front-comprobante` | Tailwind theme, shared layout, session helpers, Home, receipt and My appointments. | [task-3-front-receipt-appointments.md](task-3-front-receipt-appointments.md) |
| 4. API and connection | 10% connection + part of the 30% appointment | `tarea-4-api` | Express routes, the front's typed client, and the switch from fake data to the real database. | [task-4-api.md](task-4-api.md) |
| Project owner: server and database | 10% model + 10% script + 5% rows + 7.5% views + 7.5% functions + part of the 30% | `bd-servidor` | SQL scripts in `espanol/DB/`, the `usp_agendar_cita` procedure, 4 functions, 4 views and the server core. | handled by the owner |

All branches already exist on GitHub and were created from `main` at commit `a864adc`.

Mandatory reading for tasks 2 and 3 (everyone who builds a page): [front-quality.md](front-quality.md), the front-end quality guide (bare HTML shells, UI in typed TypeScript modules, safe DOM, accessibility, folder layout and a prompt for your AI). It is read together with your task file, and it wins over it on code quality.

What we are building: the application lives in the [app/](../../app/) folder. It already works with fake data when `USE_MOCKS=true`. The decisions that rule:

- D-85: back end in Node.js + TypeScript + Express with the `mssql` package. Front end in plain HTML + Tailwind CSS v4 + TypeScript. No React, Vue, Angular, Bootstrap or jQuery. No new npm dependencies without the owner's OK. SQL Server is the academic requirement.
- D-86: the six Claude Design role canvases are THE SOURCE of what is built. Where documents disagree, follow the canvas. The differences are listed in [plans/2026-11-30-artifact-alignment.md](../../plans/2026-11-30-artifact-alignment.md).
- UI text is in Spanish. Code, identifiers and code comments are in English. Commit messages are in Spanish.

Canvases (anyone with the link can open them):

- Acceso al sistema: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs
- Paciente: https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
- Médico: https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK
- Recepción: https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1
- Caja: https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu
- Administración: https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL

## 2. Timeline and dependencies for tonight

Every task is due before the final rehearsal; the team agrees on its date and time in the team chat. This is the order:

1. First hour: task 3 opens an early, small Pull Request with the Tailwind theme (`style.css`), the shared header (`ui/layout.ts`, `renderHeader(root)`), the `ui/dom.ts` and `ui/format.ts` helpers of [front-quality.md](front-quality.md), and the session helpers (`shared/session.ts`). That way task 2 can use them. Until it is merged, task 2 works with temporary copies of `dom.ts` and `format.ts` inside its own folder and without the header, and then switches to the shared files.
2. Tasks 2, 3 and 4 work on fake data (`USE_MOCKS=true`). Nobody needs SQL Server to make progress.
3. Task 1 is independent of the code: it only touches documents and diagram XML.
4. The owner finishes the database, merges it into `main` and announces it to the team.
5. When the owner announces it, task 4 switches to `USE_MOCKS=false` and the owner updates `app/server/dbNames.ts`.
6. Final rehearsal: everyone does one full rehearsal on the presenting laptop, and each person presents their own part (section 8).

## 3. Set up your computer

You need to install two programs: Node.js 20 or newer (LTS version) and Git.

Step by step (same on Windows and macOS, except copying the `.env` file):

1. Install Node.js LTS from https://nodejs.org/ and Git from https://git-scm.com/downloads (on Windows accept the installer defaults). Close and reopen the terminal (Windows: PowerShell; macOS: Terminal), then check the versions:

```bash
node --version
git --version
```

`node --version` must show `v20` or higher.

2. Tell Git your name and the e-mail of your GitHub account (only once per computer; without this `git commit` fails):

```bash
git config --global user.name "Your Name"
git config --global user.email "your-github-email@example.com"
```

You must also be a collaborator on the repository: ask the owner for the invitation and accept it at https://github.com/notifications or from the e-mail GitHub sends you. The first `git push` asks you to sign in to GitHub. On Windows a browser window opens; sign in there. On macOS, if the terminal asks for a password, your GitHub account password does not work: create a token at github.com → your photo → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token (classic), tick the `repo` box, copy the token and paste it as the password.

3. Clone the repository and enter the folder:

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
```

4. Switch to your branch (replace `<your-branch>` with your task's branch, for example `tarea-2-front-agendar`):

```bash
git switch <your-branch>
```

5. Enter the app folder and install the dependencies:

```bash
cd app
npm install
```

6. Copy the example variables file.

macOS or Linux:

```bash
cp .env.example .env
```

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

If PowerShell refuses to run `npm` with a message that running scripts is disabled on this system, open "Command Prompt" (cmd) instead, go to the same `app` folder with `cd`, and run the same commands there; in Command Prompt the copy command is `copy .env.example .env`.

7. Keep `USE_MOCKS=true` in `.env` until the database is ready. Never commit `.env` to Git.

8. Start the application:

```bash
npm run dev
```

This starts Express on port 3000 and Vite on its dev port (default 5173). Open http://localhost:5173/ in the browser. If port 5173 is busy, Vite uses another one and prints it in the terminal (for example `http://localhost:5174/`): open the address it prints. To stop the application press `Ctrl+C` in that terminal.

Pages: `/` (`index.html`, Home), `/agendar.html`, `/comprobante.html` and `/mis-citas.html`.

Mandatory checks before every Pull Request (if they fail, do not open the PR):

```bash
npm run typecheck
npm run build
```

`npm start` serves the already-built application on http://localhost:3000 (run `npm run build` first).

Server fake data (`USE_MOCKS=true`): patient 1 is an adult, patient 2 a minor, patient 3 inactive; doctor 1 at 09:00 returns `SLOT_TAKEN` on purpose; doctor 99 is inactive.

Connecting to SQL Server on Windows (only when the owner announces the database is ready; task 4 does this):

- Enable TCP/IP in SQL Server Configuration Manager (the Express edition ships with it off) and restart the service.
- Enable SQL Server authentication (mixed mode).
- The app logs in as `app_hospital`, which only has `EXECUTE` and `SELECT` (D-51).
- `.env` values: `DB_SERVER`, `DB_PORT=1433`, `DB_NAME=Hospital`, `DB_USER`, `DB_PASSWORD`, `DB_TRUST_SERVER_CERTIFICATE=true`.
- The SQL runs on SQL Server 2019 or newer.

## 4. Git and Pull Requests for beginners

### Concepts

- Branch: a working copy of your task. What you do on your branch does not affect the others.
- Commit: a saved snapshot of your changes, with a short message in Spanish.
- Push: upload your commits from your computer to GitHub.
- Pull Request (PR): a request on GitHub for your changes to enter `main`. Someone else reviews them first.
- Merge: combine the changes of one branch into another. An approved PR is merged into `main`.

### Fixed rules

- Never commit directly to `main`.
- Work only on your branch.
- Make small commits with Spanish messages.
- Add only the files that are yours. Do not use `git add -A` or `git add .` blindly.
- Never commit `.env`, `node_modules` or `dist`.
- If something breaks, do not force anything: ask the owner.

### The daily loop

Run the Git commands in this guide from the repository folder `Proyecto_Hospital`, not from `app/`: the paths in `git add` start with `app/`. If your terminal is inside `app/`, run `cd ..` first. Run the `npm` commands inside `app/`.

1. Before starting, pull the latest of your branch:

```bash
git switch <your-branch>
git pull
```

2. Work and test. See what changed:

```bash
git status
git diff
```

3. Add only your files (example with task 2 paths):

```bash
git add app/web/agendar.html app/web/src/agendar/
```

4. Commit with a Spanish message:

```bash
git commit -m "Agregar el paso de selección de médico"
```

5. Push your branch:

```bash
git push
```

Repeat 2 to 5 several times a day. A small commit is easier to review and to undo.

### Bring main into your branch

Do this when the owner or another team merges something you need (for example the Tailwind theme or the database):

```bash
git fetch origin
git merge origin/main
```

If Git opens a text editor asking for a merge message, keep the proposed message, save and close it (in Vim, the usual default editor of Git: type `:wq` and press Enter). If Git reports a conflict, follow "If there is a merge conflict" below.

Then, inside `app/`, run `npm install` (in case dependencies changed), `npm run typecheck` and `npm run build`, and push the merge with `git push`. Do not use `git rebase`.

### Open a Pull Request on github.com

1. Make sure `npm run typecheck` and `npm run build` pass and that you ran `git push`.
2. Open https://github.com/Migue198LG/Proyecto_Hospital in the browser.
3. GitHub shows a yellow banner with your branch and the "Compare & pull request" button. Click it. If it does not appear, go to the "Pull requests" tab, click "New pull request" and pick your branch.
4. Check at the top: base: `main`, compare: your branch.
5. Write a short title in Spanish, for example "Agregar asistente para agendar cita".
6. In the description paste this template and fill it in:

```markdown
## What changes
(One or two sentences: what this PR adds or fixes.)

## How I tested it
- [ ] npm run typecheck passes
- [ ] npm run build passes
- [ ] I tested it in the browser with USE_MOCKS=true (steps: ...)

## Screenshots (required if it touches the front)
(Paste one desktop image and one at 320 px width.)

## Files from another team it touches
(None / list, and whom I asked.)

## AI use
(I did not use it / I used ... and I reviewed all the code myself.)
```

7. Click "Create pull request".
8. In the right column, under "Reviewers", pick a teammate and tell them in the team chat.
9. When at least one other teammate approved and `npm run typecheck` and `npm run build` pass, the PR author clicks the green "Merge pull request" button (if it offers options, choose "Create a merge commit") and then "Confirm merge". Do not click "Delete branch" afterwards: you keep working on the same branch and open a new PR for the next changes.

### Review someone else's PR

1. Open the PR on GitHub and go to the "Files changed" tab.
2. Check that it only touches files from its owner's list (section 5). If it touches another team's files, ask that team.
3. Download their branch and test it on your computer. First commit and push your own changes: `git status` must say "nothing to commit, working tree clean". From the repository folder `Proyecto_Hospital`:

```bash
git fetch origin
git switch <the-other-persons-branch>
cd app
npm install
npm run typecheck
npm run build
npm run dev
```

4. Then return to your branch with `git switch <your-branch>`.
5. On GitHub click "Review changes", choose "Approve" or "Request changes" and write what you saw and tested.
6. Merge only when at least one other person approved and `npm run typecheck` and `npm run build` pass.

### If there is a merge conflict

A conflict happens when two people changed the same lines. Git marks the file with `<<<<<<<`, `=======` and `>>>>>>>`.

1. Open the marked file in the editor.
2. Keep both changes (yours and the one from `main`), delete the markers and leave the code working.
3. Save, then:

```bash
git add <resolved-file>
git commit -m "Resolver conflicto con main"
```

4. Run `npm run typecheck` and `npm run build` again.
5. If you do not understand the conflict, do not guess: ask the owner.

### Forbidden commands

| Do not | Why |
| --- | --- |
| `git push --force` (or `-f`) | Erases other people's work on GitHub. |
| `git rebase` | Rewrites history and breaks shared branches. |
| `git reset --hard` on a shared branch | Destroys commits that are hard to recover. |
| `git add -A` or `git add .` blindly | Commits files that are not yours, `.env`, `node_modules` or `dist`. |
| Committing `.env`, `node_modules` or `dist` | They hold passwords or huge generated files. |
| `git push origin main` or committing straight to `main` | `main` only receives changes through a reviewed Pull Request. |

## 5. Who owns each file

The first comment line of each file in `app/` says who owns it. Another team changes a file it does not own only through a reviewed PR, and only after asking the owning team.

| Team | Files |
| --- | --- |
| Server and database (project owner) | [app/shared/contract.ts](../../app/shared/contract.ts), [app/server/index.ts](../../app/server/index.ts), [config.ts](../../app/server/config.ts), [db.ts](../../app/server/db.ts), [dbNames.ts](../../app/server/dbNames.ts), [errors.ts](../../app/server/errors.ts), [mocks.ts](../../app/server/mocks.ts), [time.ts](../../app/server/time.ts), [package.json](../../app/package.json), [vite.config.ts](../../app/vite.config.ts), `tsconfig*.json`, [.env.example](../../app/.env.example) |
| Task 4 (API) | [app/server/routes/appointments.ts](../../app/server/routes/appointments.ts), [catalog.ts](../../app/server/routes/catalog.ts), [patients.ts](../../app/server/routes/patients.ts), [app/web/src/api.ts](../../app/web/src/api.ts) (typed client used by the front); may create `app/server/requests.http` |
| Task 2 (front-agendar) | [app/web/agendar.html](../../app/web/agendar.html), `app/web/src/agendar/**` (may create more files inside that folder) |
| Task 3 (front-base) | [app/web/index.html](../../app/web/index.html), [comprobante.html](../../app/web/comprobante.html), [mis-citas.html](../../app/web/mis-citas.html), `app/web/src/inicio/**`, `comprobante/**`, `mis-citas/**`, `app/web/src/ui/**` ([layout.ts](../../app/web/src/ui/layout.ts) and any shared UI helpers), [app/web/src/shared/session.ts](../../app/web/src/shared/session.ts), [app/web/src/style.css](../../app/web/src/style.css) (Tailwind theme with `@theme`) |
| Task 1 (diagrams) | Does not touch `app/`. Works in `espanol/docs/briefs/`, `espanol/docs/diagrams/` and `espanol/diagramas/`. |

API contract: [app/shared/contract.ts](../../app/shared/contract.ts) is the shared reference for routes, bodies and error codes. If you need a contract change, ask the owner.

## 6. Rules for using AI

You will probably work with a free chatbot. That is fine if you follow these rules:

1. Paste it the ready prompt from your task file and give it the files it must read (paste their contents into the conversation).
2. Never accept code that touches files outside your list (section 5) or that adds libraries.
3. Test everything yourself in the browser. The AI saying "it works" does not count.
4. Do not let the AI invent business rules. Rules come from the canvas and from the facts in this document and the contract.
5. Run `npm run typecheck` and `npm run build` yourself and check they pass before each PR.
6. Front tasks (2 and 3): also give the AI [front-quality.md](front-quality.md) and paste its prompt (section 6 of that guide); refuse any code that breaks its rules (HTML beyond the shell, `innerHTML`, `any`, `fetch` outside `api.ts`).

Claude Code tools (only if you use Claude Code with a paid plan; they may not be on your plan):

- Advisor ([documentation](https://code.claude.com/docs/en/advisor)): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when stuck, and before saying it is done. It is experimental and counts toward your plan limits.
- Pull requests with Claude Ship ([announcement](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` pushes, opens the PR, reviews it and works on feedback. It was announced for Team and Enterprise on GitHub; your plan may not include it. If you do not have it, open the PR by hand as in section 4. `/code-review` reviews your current diff before the PR.
- Codebase scan with Claude Security ([documentation](https://code.claude.com/docs/en/claude-security)): install with `/plugin install claude-security@claude-plugins-official`, then run `/claude-security scan my branch` before opening the PR. It needs a paid plan, uses many tokens and never applies patches automatically.

## 7. Where to ask

Ask the project owner in the team chat. Ask them before:

- changing a file that is not yours,
- adding a library,
- resolving a conflict you do not understand,
- changing the API contract,
- doing anything that seems to need `--force`.

The owner finishes the Spanish and English versions of the documents.

## 8. Final rehearsal

Everyone does it together on the laptop that will be used for the presentation, once the owner has merged the database into `main`.

1. Put the laptop on the updated `main` branch (`git switch main`, then `git pull`). Open in SQL Server Management Studio (SSMS) the SQL script in `espanol/DB/` that the owner names when he announces the database, run it with "Execute" (F5) and check that the `Hospital` database is created without errors in the "Messages" tab.
2. In `app/.env` set `USE_MOCKS=false`, `DB_SERVER`, `DB_PORT=1433`, `DB_NAME=Hospital`, `DB_USER=app_hospital`, `DB_PASSWORD` (the owner gives it to you; never commit it) and `DB_TRUST_SERVER_CERTIFICATE=true`. Then, from the repository folder `Proyecto_Hospital`, run these commands one by one (Windows PowerShell 5 does not accept `&&`):

```bash
cd app
npm run build
npm start
```

3. Open http://localhost:3000/, pick an active adult test patient and book an appointment until you see the receipt with a folio.
4. Trigger an error on purpose: book again with the same patient and the same doctor at another free slot. The first appointment is still pending payment, so the app must show the Spanish message of `PENDING_WITH_SAME_DOCTOR`. Check that it is clear and that it appears next to the confirmation.
5. Open http://localhost:3000/mis-citas.html (on the receipt it is the "Ir a mis citas" button) and see the new appointment at the top.
6. Each person presents their own part: diagrams (task 1), wizard steps (task 2), receipt and My appointments (task 3), API and connection (task 4), database (owner).
