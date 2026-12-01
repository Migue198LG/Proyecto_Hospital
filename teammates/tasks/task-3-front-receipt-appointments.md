# Task 3: visual base, receipt and My appointments

> **Mandatory: before writing code, read [front-quality.md](front-quality.md).** The HTML is only a shell and the whole UI is built in typed TypeScript modules. A PR that breaks that guide is not merged. Task 3 also creates `ui/dom.ts` and `ui/format.ts` for everyone.

## 1. Summary

- What you do: the visual base of the whole app (Tailwind theme, header, home page with a test patient selector), the appointment receipt (UI-P04) and the My appointments list (UI-P05).
- Rubric weight: it has no line of its own. It is the visible part of "inserting an appointment from the app with validations" (30%) and of the database connection demo (10%).
- Your branch: `tarea-3-front-comprobante` (already on GitHub, created from `main` at commit `a864adc`).
- What you depend on:
  - The server and the database (project owner): until they are ready, the app works with fake data (`USE_MOCKS=true`).
  - Task 4 (API): `app/web/src/api.ts` is the typed client you use to call the server.
  - Task 2 (booking): it saves the appointment with `saveLastBooking` and you read it in the receipt.
- Who depends on you: task 2 uses your `app/web/src/style.css` and your `app/web/src/ui/layout.ts`. That is why the first PR is small and fast.
- Delivery: PR 1 (visual base) within the first hour of work. PR 2 (receipt and My appointments) before the final rehearsal the team agrees on.
- At the end, the whole team does one full rehearsal on the presenting laptop, and each person presents their own part.

Project context: Hospital Callejas web system for the Databases course. Second assessment due: 2026-12-01. Repository: https://github.com/Migue198LG/Proyecto_Hospital (default branch `main`).

## 2. What you deliver

PR 1 (small, first hour):

- [ ] `app/web/src/style.css` has an `@theme` block with the colors and font from the design rules (section 4 and step 7).
- [ ] The Rubik font is loaded with an `@import` at the top of `style.css`, and the pages render in Rubik.
- [ ] `app/web/src/ui/layout.ts` draws the header and navigation as in the canvas (Hospital Callejas, Inicio, Agendar consulta, Citas) and marks the current page in mint. It is rewritten with `el()` (no `innerHTML`) with the signature `renderHeader(root: HTMLElement): void`, which appends the header to `root`, as in [front-quality.md](front-quality.md) section 1; the shells no longer have `<header id="app-header">`.
- [ ] `app/web/src/ui/dom.ts` (`el()` helper) and `app/web/src/ui/format.ts` (`formatTime`, `formatDate`, `formatBirthDate`, `formatMoney`) are created exactly as in sections 4.1 and 4.2 of [front-quality.md](front-quality.md), so task 2 can import them.
- [ ] Your 3 HTML pages (`index.html`, `comprobante.html`, `mis-citas.html`) are bare shells: `<div id="app"></div>` plus one `<script type="module" src="/src/<page>/main.ts">`, with no inline script, `style=` or `on*` attributes. `agendar.html` belongs to task 2, which converts its own to the same shell.
- [ ] `app/web/src/inicio/main.ts`: the home page calls `GET /api/demo/patients`, shows the test patients as rows, stores the choice with `setDemoPatientId`, and clearly shows who is selected. The server status line ("Servidor conectado…") stays.
- [ ] `npm run typecheck` and `npm run build` pass.

PR 2 (receipt and My appointments):

- [ ] `comprobante.html` reads `getLastBooking()` and shows: folio, status, línea de captura (payment reference) with a "Copiar" button, payment deadline, price formatted as `$850.00 MXN`, and the "Ir a mis citas" button.
- [ ] If `getLastBooking()` returns nothing (`undefined`), the receipt shows an empty state with a link to "Agendar consulta" (it is never blank and never throws).
- [ ] The "Copiar" button copies the 20 digits of the línea de captura; the button then reads "Copiada" and the visible text "Línea de captura copiada." appears (not just a color change).
- [ ] The online payment button is optional. If you build it, it must visibly say the payment is simulated and charges nothing.
- [ ] `mis-citas.html` lists the selected patient's appointments using `GET /api/patients/:id/appointments`, in the order the API returns them (latest appointment date first).
- [ ] Each appointment shows folio, specialty, doctor, full date, start and end time in 12-hour format, room (only when `room` is not `null`), status (the Spanish text the API returns), price and, when `paymentReference` is not `null`, the línea de captura and the payment deadline.
- [ ] Empty state ("Aún no tiene citas" with a link to book), loading state and error state with an "Intentar de nuevo" button.
- [ ] If no test patient is selected, My appointments says so and links to Inicio. (The receipt does not need a patient: it only depends on `getLastBooking()`.)
- [ ] The pages look right from 320 px wide, have visible focus, and every input has a label.
- [ ] `npm run typecheck` and `npm run build` pass.
- [ ] The HTML is a shell only; the UI of Home, receipt and My appointments is built in TypeScript modules following the layout of [front-quality.md](front-quality.md) (`main.ts`, `state.ts`, `view.ts`, `components/` in each page folder).
- [ ] No `innerHTML` (or `outerHTML`, `insertAdjacentHTML`, `document.write`), no `any`, no `@ts-ignore`, and no `fetch` outside `api.ts`.
- [ ] Checked with the keyboard only and at 320 px.
- [ ] Screenshots (desktop and 320 px) are in the PR description.

## 3. Resource map

Legend: LEES = you only read it; EDITAS = the file already exists and you change it; CREAS = you create it.

```text
Proyecto_Hospital/
├── README.md                                      LEES  (Git rules)
├── plans/2026-11-30-artifact-alignment.md         LEES  (differences between documents and canvases)
├── docs/04-view-design.md                         LEES  (UI-P01, UI-P04, UI-P05)
├── app/
│   ├── shared/contract.ts                         LEES  (API types; NOT edited)
│   ├── web/
│   │   ├── index.html                             EDITAS (bare shell only)
│   │   ├── comprobante.html                       EDITAS (bare shell only)
│   │   ├── mis-citas.html                         EDITAS (bare shell only)
│   │   └── src/
│   │       ├── style.css                          EDITAS (Tailwind theme with @theme)
│   │       ├── api.ts                             LEES  (task 4 client; NOT edited)
│   │       ├── shared/session.ts                  EDITAS (only if needed)
│   │       ├── ui/dom.ts                          CREAS (el() helper; early PR; task 2 imports it)
│   │       ├── ui/format.ts                       CREAS (time, money and date formatters; early PR)
│   │       ├── ui/layout.ts                       EDITAS (rewrite with el(), no innerHTML; receives the root)
│   │       ├── inicio/main.ts                     EDITAS (entry: mounts and wires only)
│   │       ├── comprobante/main.ts                EDITAS (same)
│   │       ├── mis-citas/main.ts                  EDITAS (same)
│   │       └── inicio/, comprobante/, mis-citas/  CREAS in each: state.ts (typed state), view.ts (render(state)), components/ (one file per UI piece)
└── teammates/tasks/task-3-front-receipt-appointments.md   LEES (this document)
```

Claude Design canvases (anyone with the link can open them):

| Canvas | Link |
| --- | --- |
| Paciente (the one you use most) | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs |
| Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu |
| Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL |

Exact pages of the Paciente canvas you use (page title, and in parentheses the name in the canvas page menu):

- "UI-P01 · Inicio del paciente" ("Inicio · 1 · Inicio"): reference for the header and the home page.
- "UI-P04 · Comprobante y pago en línea (simulado)" ("Agendar · 3 · Comprobante y pago"): receipt reference.
- "UI-P05 · Citas y detalle" ("Citas · 1 · Citas"): My appointments reference.
- "Sistema de diseño «Clínica blanca» v0.1" ("Sistema de diseño"): colors, typography and components.

Documents with identifiers:

- D-85 (technology stack) and D-86 (the canvases are the source of what is built): in [docs/00-context.md](../../docs/00-context.md) and [plans/2026-11-30-artifact-alignment.md](../../plans/2026-11-30-artifact-alignment.md).
- UI-P01, UI-P04 and UI-P05: [docs/04-view-design.md](../../docs/04-view-design.md). If the document and the canvas disagree, the canvas wins (D-86).
- API contract: [app/shared/contract.ts](../../app/shared/contract.ts).

## 4. Files you may touch and files you may NOT

You may touch (they are yours):

- `app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`
- `app/web/src/inicio/**`, `app/web/src/comprobante/**`, `app/web/src/mis-citas/**`
- `app/web/src/ui/**` (`layout.ts`, `format.ts` and any shared helper you create)
- `app/web/src/shared/session.ts`
- `app/web/src/style.css`

Do NOT touch (another team owns them; they change only through a reviewed PR, and only after you ask first):

- `app/shared/contract.ts`, `app/server/index.ts`, `app/server/config.ts`, `app/server/db.ts`, `app/server/dbNames.ts`, `app/server/errors.ts`, `app/server/mocks.ts`, `app/server/time.ts`, `app/package.json`, `app/vite.config.ts`, `app/tsconfig.json`, `app/tsconfig.server.json`, `app/.env.example`: project owner.
- `app/server/routes/appointments.ts`, `app/server/routes/catalog.ts`, `app/server/routes/patients.ts` and `app/web/src/api.ts`: task 4.
- `app/web/agendar.html` and `app/web/src/agendar/**`: task 2.
- Everything in `espanol/DB/`: project owner.
- Documentation `.md` files: the owner's agent finishes them.

Also not allowed: installing new libraries (without the owner's OK), or using React, Vue, Angular, Bootstrap or jQuery. The stack is plain HTML + Tailwind CSS v4 + TypeScript (D-85).

"Clínica blanca" design rules (mandatory; the "Sistema de diseño" canvas page shows them):

| Rule | Value |
| --- | --- |
| Background | White `#FFFFFF` |
| Main text | Ink `#102A26` |
| Secondary text | `#4B5F5B` |
| Mint | `#156B63`, only for actions, the selected option and the current location |
| Selected background | `#E9F4F1` |
| Amber | `#7A4200`, only as urgency text (for example, the payment deadline) |
| Dark red | `#8A1F17`, only for errors |
| Font | Rubik |
| Base size | 17 px; help text 15 px, gray (`#4B5F5B`) |
| Forbidden | Cards, shadows, gradients, emoji, uppercase labels |
| Separation | Sections separated by 2 px `#7A918B` lines; rows inside a list by 1 px `#C9D6D2` lines |
| Times | 12-hour: `9:00 a. m.`, `12:00 p. m.` |
| Money | `$850.00 MXN` |
| Dates | Full: `Jueves 5 de noviembre de 2026` |
| "Continuar" buttons | Always enabled: if a choice is missing, a red error next to the question and focus moves there |
| Width | Responsive down to 320 px |
| Accessibility | A label on every input, visible focus (3 px mint outline), error text linked with `aria-describedby` |
| Lists | People and specialties as rows; doctors and time slots as tiles |

UI text is in Spanish. Code, identifiers and code comments are in English.

## 5. Step by step

Part A: set up your computer (once)

1. Install Node.js 20 or newer (LTS) and Git.
2. Clone the repository and switch to your branch (run this in the folder where you keep your projects):

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git switch tarea-3-front-comprobante
cd app
npm install
```

3. Copy the configuration file (your terminal is now in `Proyecto_Hospital/app`). macOS or Linux:

```bash
cp .env.example .env
```

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

4. Keep `USE_MOCKS=true` in `.env` until the database is ready.
5. Start the app:

```bash
npm run dev
```

Open http://localhost:5173/ . If port 5173 is busy, Vite uses another one and prints it in the terminal (for example `http://localhost:5174/`): open the address it prints. Press `Ctrl+C` in that terminal to stop the app.

Part B: PR 1, visual base (first hour)

6. Open the Paciente canvas, page "Sistema de diseño «Clínica blanca» v0.1", and look at the colors, typography, focus and list styles.
7. Replace the content of `app/web/src/style.css` with this (the `@import url(...)` line for Rubik must stay first, before `@import "tailwindcss"`):

```css
@import url("https://fonts.googleapis.com/css2?family=Rubik:wght@400;500;600&display=swap");
@import "tailwindcss";

@theme {
  --color-ink: #102A26;
  --color-ink-soft: #4B5F5B;
  --color-mint: #156B63;
  --color-mint-bg: #E9F4F1;
  --color-line: #7A918B;
  --color-line-soft: #C9D6D2;
  --color-error: #8A1F17;
  --color-amber: #7A4200;
  --font-sans: "Rubik", sans-serif;
}

@layer base {
  body {
    background-color: #FFFFFF;
    color: var(--color-ink);
    font-size: 17px;
  }
  :focus-visible {
    outline: 3px solid var(--color-mint);
    outline-offset: 2px;
  }
}
```

   Each `--color-NAME` becomes Tailwind classes such as `text-NAME`, `bg-NAME` and `border-NAME` (for example `text-ink`, `bg-mint-bg`, `border-line`, `text-amber`, `text-error`). Help text uses `text-[15px] text-ink-soft`. The values come from the "Sistema de diseño" page; do not change them.
8. Replace your three HTML files (`app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`) with the bare shell of [front-quality.md](front-quality.md) section 3, changing only `<title>` and the script path. That removes the body classes, `<header id="app-header">`, `<main>` and the placeholder paragraphs: `style.css` (step 7) now sets the body colors, and everything else is created in TypeScript inside `#app`, including the server status line of `index.html` (used in the connection demo). `agendar.html` is task 2's file: it converts its own.
9. Rewrite `renderHeader()` in `app/web/src/ui/layout.ts` so the header resembles the one in the canvas page "UI-P01 · Inicio del paciente":
   - On the left, "Hospital Callejas" as a link to `/`.
   - Three links: "Inicio" (`/`), "Agendar consulta" (`/agendar.html`) and "Citas" (`/mis-citas.html`; the canvas calls it "Citas").
   - The current page in mint (`text-mint`) and marked with `aria-current="page"`. Treat `/` and `/index.html` as Inicio.
   - A 2 px bottom line (`border-b-2 border-line`). No shadows or cards.
   - Do not add the other canvas links (Servicios, Mis menores, Mis datos, Cerrar sesión): those screens are not built and there is no login. Where the canvas shows the patient's name, you may show the selected test patient's name.
   - At 320 px the links may wrap onto a second line; the canvas "Menú" button is optional.
   - Build it with `el()` with exactly the signature `renderHeader(root: HTMLElement): void` (it appends the header to `root`); `innerHTML` is forbidden. Task 2 already codes against that signature, so do not change it.
10. Create `app/web/src/ui/dom.ts` and `app/web/src/ui/format.ts` by copying sections 4.1 and 4.2 of [front-quality.md](front-quality.md) as they are (tested on 2026-11-30: `9:00 a. m.`, `12:00 p. m.`, `$850.00 MXN`, `Jueves 5 de noviembre de 2026`, `15 de mayo de 1990`, the same on laptops in any time zone). `format.ts` exports:
    - `formatTime(iso)` → `9:00 a. m.` / `2:00 p. m.` / `12:00 p. m.`, in hospital time.
    - `formatDate(iso)` → `Jueves 5 de noviembre de 2026` (weekday with a capital letter, no comma).
    - `formatBirthDate(date)` for `birthDate` (`'1990-05-15'`, no time) → `15 de mayo de 1990`. Do not use `new Date('1990-05-15')` with local methods: in Mexico it shows the day before.
    - `formatMoney(price)` → `$850.00 MXN`.
11. In `app/web/src/inicio/main.ts`:
    - Keep the current `api.health()` call; its status line is now an element you create in TypeScript (no `#status` in the HTML).
    - Add the heading "Paciente de prueba" and one sentence: "Esta versión no tiene inicio de sesión: elija un paciente de prueba."
    - Call `api.demoPatients()` (that is `GET /api/demo/patients` in `app/web/src/api.ts`). Draw a `<fieldset>` with the `<legend>` "Paciente de prueba" and one row per patient: a radio button `<input type="radio" name="patient">` inside a `<label>` with the name and the birth date (`formatBirthDate`). Rows separated by 1 px `border-line-soft` lines; the selected row with `bg-mint-bg`.
    - When a patient is chosen, call `setDemoPatientId(id)` and update a line that is always visible above the list: "Paciente de prueba seleccionado: NAME". If none is selected yet, that line says "Aún no ha elegido un paciente de prueba."
    - On load, if `getDemoPatientId()` returns an id, mark that radio button.
    - If `api.demoPatients()` fails, show the error's `message` in dark red (`text-error`).
    - Add an "Agendar consulta" link styled as a mint button that goes to `/agendar.html`.
12. Run the checks from section 6, open PR 1 (section 7) and tell the team as soon as it is merged, because task 2 needs it.

Part C: PR 2, receipt (UI-P04)

13. Open the Paciente canvas, page "UI-P04 · Comprobante y pago en línea (simulado)". Elements to reproduce:
    - Browser tab title (`<title>` in `comprobante.html`): "Agendar consulta: comprobante y pago".
    - Heading `<h1>`: "Su cita está agendada: falta pagarla". Below it: "Folio CIT-2026-000123." (field `folio`) and the status (field `status`, shown as the API sends it; see the note in step 20).
    - Pending-payment notice with the deadline in amber text (`text-amber`): "Pago pendiente: pague hoy antes de las 6:24 p. m." and below it "Tiene 8 horas desde que agendó. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre." The time comes from `paymentDeadline` (`formatTime`). If the deadline is not today (booked after 4:00 p. m.), replace "hoy antes de las 6:24 p. m." with the full date and time, for example "pague antes del Martes 3 de noviembre de 2026 a las 1:10 a. m.".
    - "Consulta" with the amount `$850.00 MXN` (field `price`, `formatMoney`).
    - "Línea de captura": the 20 digits of `paymentReference` shown in groups of 4 (`0482 6120 3301 7745 9921`) and the "Copiar" button. Inside the button add `<span class="sr-only"> línea de captura</span>` so screen readers hear "Copiar línea de captura".
    - Under it, a text with `aria-live="polite"` that says "Línea de captura copiada." after copying, or "No se pudo copiar. Anote los 20 números de arriba." if copying fails.
    - "Pagar en línea" button (optional) and the "Ir a mis citas" button.
    - "Cómo pagar" section, only if you build "Pagar en línea": three steps "Revise que el importe y la cita sean correctos.", "Pulse «Pagar en línea».", "Espere el aviso «Pago verificado» sin cerrar esta página." and the note "Pago de demostración académica: no se realiza ningún cargo real."
    - Canvas parts you do NOT build: the step indicator at the top, "Ver ficha de pago", the arrival reminder, the cancellation policy, the right-hand "Comprobante de cita" summary (specialty, doctor, date: the booking response does not carry them, and they appear in Citas), and the paid, no-cost, cancelled-for-non-payment and "Descargar comprobante (PDF)" states.
14. In `app/web/src/comprobante/main.ts`: call `renderHeader(root)` and read `getLastBooking()`. If it returns `undefined`, show the empty state: the text "No hay una cita reciente." and a link "Agendar consulta" to `/agendar.html`. If it exists, draw the screen with the fields `folio`, `status`, `paymentReference`, `paymentDeadline` and `price` (exact names in `BookAppointmentResponse` in [contract.ts](../../app/shared/contract.ts)).
15. "Copiar" button: call `navigator.clipboard.writeText(paymentReference)` (the 20 digits without spaces). When it succeeds, change the button text to "Copiada" and show "Línea de captura copiada."; if it fails (for example, no permission), show "No se pudo copiar. Anote los 20 números de arriba." The digits stay on screen as normal text so they can be selected by hand.
16. If you build the simulated payment, do not call any payment service and do not call the API: on click the button says "Verificando su pago…" and then the screen shows "Pago simulado: no se realizó ningún cargo." Keep "Pago de demostración académica: no se realiza ningún cargo real." visible the whole time. Nothing is stored: there is no endpoint for payments, so after reloading the page the appointment shows as pending again.
17. "Ir a mis citas" is a link to `/mis-citas.html`.

Part D: PR 2, My appointments (UI-P05)

18. Open the Paciente canvas, page "UI-P05 · Citas y detalle". Elements to reproduce:
    - Browser tab title (`<title>` in `mis-citas.html`): "Citas". Heading `<h1>` "Citas" and, below, today's full date (`Lunes 30 de noviembre de 2026`).
    - Loading state: "Cargando sus citas…".
    - Error state (text in `text-error`): "No se pudo cargar su historial de citas." with the text "Sus citas no cambiaron. Intente de nuevo en unos minutos." and the "Intentar de nuevo" button, which calls the API again without reloading the page.
    - Empty state: "Aún no tiene citas" with an "Agendar consulta" link to `/agendar.html`.
    - Appointment list (rows separated by 1 px `border-line-soft` lines, no cards). Each row:
      - Title line: specialty and doctor, for example "Cardiología con Dra. Demo Cinco" (fields `specialty` and `doctor`).
      - Date and time: "Martes 15 de diciembre de 2026, 7:00 a. m. a 9:00 a. m." (`startAt` and `endAt` with `formatDate` and `formatTime`).
      - Room (field `room`, for example "Consultorio 5"); if `room` is `null`, leave that line out.
      - Status (field `status`), "Folio CIT-2026-000110" and the price (`formatMoney`).
      - When `paymentReference` is not `null`: the línea de captura in groups of 4 and, in amber text, "Pague hoy antes de las 6:24 p. m.; si no, la cita se cancela." (same rule as step 13 when the deadline is not today; time from `paymentDeadline`).
    - Optional: split the list into "Próximas" (start later than now) and "Anteriores", keeping the API order inside each group. The canvas filters (person, status, dates) are also optional.
    - NOT built: "Ver detalle", "Pagar en línea", "Cancelar cita", "Ver receta", "Descargar PDF", "Ver caso", "Seguimiento del reembolso", the "Seguimiento de reembolsos" link and the "Su sesión venció" state (there is no login).
19. In `app/web/src/mis-citas/main.ts`: call `renderHeader(root)` and read `getDemoPatientId()`. If it returns `undefined`, show "No ha elegido un paciente de prueba." with a link "Ir a Inicio" to `/`. If there is an id, show the loading state, call `api.patientAppointments(id)` (that is `GET /api/patients/:id/appointments`), then show the list, or the empty state when the list is empty; if the call fails, show the error state.
20. Status text: show `status` exactly as the API sends it and do not invent other states. A new appointment comes back as "Agendada pendiente de pago"; with fake data you will also see "Programada, pagada", "Completada" and "Cancelada". The canvas writes "Agendada pendiente de pago": that wording is decided in the database, not in the front end.
21. The API already returns the appointments ordered by date, latest first: do not reorder them in the front end.
22. Test with the three test patients (section 6), open PR 2 and ask for a review.

## 6. How to test

Start (development), from the `Proyecto_Hospital/app` folder:

```bash
npm run dev
```

Open http://localhost:5173/ (Express runs on port 3000 and Vite on 5173; if Vite prints another address, use that one).

Mandatory checks before every PR, from the `Proyecto_Hospital/app` folder (both must pass with no errors):

```bash
npm run typecheck
npm run build
```

To see the built app: stop `npm run dev` with `Ctrl+C` (it also uses port 3000), run `npm run build`, then `npm start` and open http://localhost:3000/.

Manual test with `USE_MOCKS=true`:

1. At http://localhost:5173/ pick patient 1 ("Paciente Demo Adulto"). "Paciente de prueba seleccionado: Paciente Demo Adulto" must appear, and after reloading the page it must still be marked.
2. Open http://localhost:5173/comprobante.html in a new tab without having booked: the empty state must show.
3. Book an appointment from http://localhost:5173/agendar.html (when task 2 is ready) and confirm you reach the receipt with folio, línea de captura and deadline.
4. Press "Copiar" and paste into a notepad: it must be 20 digits with no spaces.
5. Open http://localhost:5173/mis-citas.html: patient 1 shows three fixed appointments plus the ones you booked, ordered by date, latest first. Bookings made with fake data are lost when the server restarts.
6. Switch to patient 2 ("Paciente Demo Menor"): one completed Pediatría appointment. Switch to patient 3 ("Paciente Demo Inactivo"): the empty state "Aún no tiene citas" (the error for an inactive patient appears when booking, in task 2's screen).
7. Error state: in Chrome or Edge, on My appointments press F12, open the "Network" tab, reload the page, right-click the `appointments` row and choose "Block request URL". Reload: the error state with "Intentar de nuevo" must appear. Then right-click the row again, choose "Unblock", and press "Intentar de nuevo": the list must come back.
8. Shrink the window to 320 px wide (F12 → device toolbar, width 320): nothing may overflow the screen. Navigate with the Tab key: focus must always be visible.

If task 2 is not merged yet, you can simulate a recent booking: open http://localhost:5173/comprobante.html, press F12, go to "Console", paste this, press Enter, and reload the page (F5) in that same tab:

```javascript
sessionStorage.setItem('lastBooking', JSON.stringify({
  folio: 'CIT-2026-000123',
  status: 'Agendada pendiente de pago',
  paymentReference: '04826120330177459921',
  // 8 hours from now, written with offset -06:00 like the API
  paymentDeadline: new Date(Date.now() + 2 * 3600 * 1000).toISOString().replace(/\.\d{3}Z$/, '-06:00'),
  price: 850
}));
```

When the server uses the real database, the project owner will announce it and task 4 will switch to `USE_MOCKS=false`. Then repeat the test.

## 7. Git for your branch

General rules: [README.md](../../README.md). Summary for your branch. Run these commands from the `Proyecto_Hospital` folder (the repository root); if your terminal is in `Proyecto_Hospital/app`, run `cd ..` first.

Before starting each day:

```bash
git switch tarea-3-front-comprobante
git pull
```

Bring updates from `main` (never `rebase`, never `--force`):

```bash
git fetch origin
git merge origin/main
```

Save your work (add only your files; never `git add -A` blindly; never commit `.env`, `node_modules` or `dist`):

```bash
git status
git add app/web/index.html app/web/comprobante.html app/web/mis-citas.html app/web/src/style.css app/web/src/ui app/web/src/inicio app/web/src/comprobante app/web/src/mis-citas app/web/src/shared/session.ts
git commit -m "Agregar tema Tailwind y selector de paciente de prueba"
git push
```

Commit messages are in Spanish and describe one small change. Before `git commit`, check in `git status` that only your files are under "Changes to be committed".

Pull Request on GitHub, from `tarea-3-front-comprobante` into `main`:

1. Open https://github.com/Migue198LG/Proyecto_Hospital and press "Compare & pull request". If that button does not appear, open the "Pull requests" tab, press "New pull request", and choose base `main` and compare `tarea-3-front-comprobante`.
2. In the description write what you did, how you tested it, and paste screenshots (desktop and 320 px).
3. Ask at least one other teammate to review it.
4. Merge only when `npm run typecheck` and `npm run build` pass.
5. If your PR touches a file another team owns, ask that team first.
6. If there are conflicts, keep both changes and re-run the checks.
7. If something breaks, do not force anything: tell the project owner.

## 8. If you use AI

Rules:

- Paste the prompt below into the AI, and give it the files it must read.
- Never accept code that touches files outside your list or adds libraries.
- Test everything yourself in the browser.
- Do not let the AI invent business rules: rules come from the canvas and this document.

Ready-to-paste prompt:

```text
You are my assistant for task 3 of the Proyecto_Hospital project (Hospital Callejas web system). I work on the branch tarea-3-front-comprobante.

First read, in full: teammates/tasks/front-quality.md (mandatory: follow all 14 rules and its prompt), app/shared/contract.ts, app/web/src/api.ts, app/web/src/shared/session.ts, app/web/src/ui/layout.ts, app/web/src/style.css, app/web/index.html, app/web/comprobante.html, app/web/mis-citas.html, app/web/src/inicio/main.ts, app/web/src/comprobante/main.ts, app/web/src/mis-citas/main.ts and teammates/tasks/task-3-front-receipt-appointments.md.

Stack: plain HTML + Tailwind CSS v4 + TypeScript. UI text is in Spanish; code, identifiers and code comments are in English.

Task: (1) Tailwind theme with @theme and the Rubik font exactly as in step 7 of the task file, header in ui/layout.ts (rewrite it with el() with exactly the signature renderHeader(root: HTMLElement): void, which appends the header to root; no innerHTML), helpers in ui/dom.ts and ui/format.ts exactly as in the guide, and the test patient selector on the home page; (2) appointment receipt (comprobante.html) that reads getLastBooking() (it returns undefined when there is no booking); (3) My appointments list (mis-citas.html) that calls api.patientAppointments(id). Show the status text exactly as the API returns it and keep the API order. Clínica blanca design rules: white background, ink #102A26, secondary text #4B5F5B, mint #156B63 only for actions/selection/current location, amber #7A4200 only for urgency text, dark red #8A1F17 only for errors, no cards, shadows, gradients, emoji or uppercase, Rubik font 17 px, times like "9:00 a. m.", money like "$850.00 MXN", full dates like "Jueves 5 de noviembre de 2026", responsive down to 320 px, a label on every input, visible focus. Those hex values live only in style.css: in TypeScript use the theme classes (text-ink, text-ink-soft, bg-mint, bg-mint-bg, border-line, border-line-soft, text-error, text-amber).

Build the whole UI in TypeScript modules with el() (never innerHTML), strict types (no any), no fetch outside api.ts, in the folder layout of front-quality.md (main.ts, state.ts, view.ts, components/ in each page folder). The .html files must stay bare shells: do not edit them beyond the shell (<div id="app"></div> and one <script type="module">); never add markup, inline script, style= or on* attributes. Before answering, check your code against the 14 rules.

You may only modify these files: app/web/index.html, app/web/comprobante.html, app/web/mis-citas.html, app/web/src/style.css, app/web/src/shared/session.ts, and everything inside app/web/src/ui/, app/web/src/inicio/, app/web/src/comprobante/ and app/web/src/mis-citas/.

Forbidden: modifying any other file (especially app/shared/contract.ts, app/server/**, app/web/src/api.ts, app/web/agendar.html, app/web/src/agendar/**, package.json, vite.config.ts), adding libraries or npm dependencies, using React, Vue, Angular, Bootstrap or jQuery, inventing business rules, endpoints or fields that are not in contract.ts, and committing or pushing.

When you finish, run from the app folder: npm run typecheck and npm run build, and show me the complete output. If something fails, fix it before saying you are done. Give me the exact list of files you changed.
```

Claude Code tools (only if you use Claude Code with a paid plan; they may not be on your plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when it is stuck, and before saying it is done. It is experimental and counts toward your plan limits.
- Pull requests with Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` pushes, opens the PR, reviews it and works on feedback. It was announced for Team and Enterprise on GitHub and may not be on your plan; if not, open the PR by hand as described in section 7. `/code-review` reviews your current diff before the PR.
- Codebase scan with Claude Security (https://code.claude.com/docs/en/claude-security): install with `/plugin install claude-security@claude-plugins-official` and, before opening the PR, run `/claude-security scan my branch`. It needs a paid plan, uses many tokens, and never applies patches automatically.

## 9. Common mistakes

- Editing `app/web/src/api.ts` or `app/shared/contract.ts` because "a field is missing": do not. Ask task 4 or the project owner for the change.
- Giving `renderHeader` a signature other than `renderHeader(root: HTMLElement): void`: task 2 codes against it, and its page stops compiling.
- Using mint to decorate. It only goes on actions, the selected option and the current location.
- Showing time in 24-hour format (`14:00`) or money as `850`. Always `2:00 p. m.` and `$850.00 MXN`.
- Formatting `birthDate` with `new Date('1990-05-15')` and local methods: in Mexico it shows 14 de mayo. Use `formatBirthDate` from step 10.
- Leaving the receipt blank when there is no `lastBooking`. There must always be an empty state with a link.
- Showing the user a technical error text (`SLOT_TAKEN`, stack traces). Show the Spanish `message` the API sends.
- Reordering appointments in the front end or inventing states the API does not return.
- Committing `.env`, `node_modules` or `dist` by using `git add -A`.
- Testing only with patient 1: also check the minor (2), the inactive patient (3), and the error state (section 6, test 7).
