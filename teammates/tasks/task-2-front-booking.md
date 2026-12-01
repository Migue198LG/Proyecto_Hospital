# Task 2: "Agendar consulta" screen (two-step wizard)

Read this whole file before you start. If something is not here, do not invent it: ask the project owner.

> **Mandatory: before writing code, read [front-quality.md](front-quality.md).** The HTML is only a shell and the whole UI is built in typed TypeScript modules. A PR that breaks that guide is not merged.

## 1) Summary

- What you build: the page `agendar.html`, the wizard for booking a consultation. Step 1: person, specialty, doctor, day, and 2-hour time slot. Step 2: review and confirmation.
- Weight in the rubric: it is the visible part of the item "inserting an appointment from the app with validations" (30%). The real validation lives in the server and the database; your screen must display each result correctly.
- Branch: `tarea-2-front-agendar`.
- You depend on:
  - Task 4 (API): `app/web/src/api.ts` and the server routes. They already work with fake data when `USE_MOCKS=true`.
  - Task 3 (visual base): the Tailwind theme in `app/web/src/style.css`, `app/web/src/ui/layout.ts` (`renderHeader(root)`), `ui/dom.ts` and `ui/format.ts`. Until it is merged, use the theme class names anyway (section 5.2) and temporary copies of `dom.ts` and `format.ts` (section 3).
- Who depends on you: Task 3 (the receipt reads what you store with `saveLastBooking`) and the final rehearsal.
- Delivery: before the final rehearsal the team agrees on.

## 2) What you deliver

Tick each item only after you tested it yourself in the browser.

- [ ] `http://localhost:5173/agendar.html` shows step 1 with five questions, in this order: person, specialty, doctor, day, time.
- [ ] Each question unlocks when the previous one is answered. Changing an answer clears the later ones.
- [ ] The specialty list changes with the test patient (an adult does not see Pediatría; a minor does). The server filters it: you only pass `patientId`.
- [ ] The calendar shows one month at a time, only allows navigating within the next 3 months, and disables days outside the range or days the doctor does not work.
- [ ] Time slots are 2-hour tiles in 12-hour format (`9:00 a. m.`).
- [ ] The "Su cita" summary beside the questions (below them on narrow screens) updates with every answer and shows `Sin elegir` for what is missing.
- [ ] The step 1 footer shows the total (`$850.00 MXN`) and the buttons "Volver al inicio" and "Continuar a revisión". "Continuar a revisión" is always enabled: if a choice is missing, it shows a red error next to the question and moves focus there.
- [ ] Step 2 shows the "Antes de confirmar" section, the "Su cita" summary (patient, specialty, doctor, date, time, fee), and the buttons "Anterior: persona, médico y horario" and "Confirmar cita".
- [ ] On success (201 response): `saveLastBooking(response)` and redirect to `/comprobante.html`.
- [ ] All 10 error codes of the contract appear with their Spanish text (section 5.5, error table).
- [ ] There are loading, empty (no doctors, no slots), and network-failure states.
- [ ] It works down to 320 px wide, with the keyboard, and with labels on every field.
- [ ] The HTML is a bare shell: `agendar.html` has only `<div id="app"></div>` and one `<script type="module">`, with no inline script, `style=` or `on*` attributes. The whole UI is built in TypeScript modules inside `app/web/src/agendar/` (`main.ts`, `state.ts`, `view.ts`, `components/`) as in [front-quality.md](front-quality.md).
- [ ] No `innerHTML` (or `outerHTML`, `insertAdjacentHTML`, `document.write`), no `any`, no `@ts-ignore`, and no `fetch` outside `api.ts`.
- [ ] Checked with the keyboard only and at 320 px, with screenshots (desktop and 320 px) in the PR.
- [ ] `npm run typecheck` and `npm run build` pass without errors.
- [ ] Pull Request opened into `main`, with screenshots (desktop and 320 px) and reviewed by at least one other teammate.

## 3) Resource map

```text
Proyecto_Hospital/
├── README.md                                   READ (general Git rules)
├── plans/2026-11-30-artifact-alignment.md      READ (differences between documents and canvases)
├── docs/04-view-design.md                      READ (UI-P03, UI-P04)
├── docs/00-context.md                          READ (D-85, D-86, D-69)
├── docs/03-business-rules.md                   READ (RN-01 to RN-04, RN-07, RN-47, RN-63)
└── app/
    ├── shared/contract.ts                      READ (API types; NOT edited)
    ├── .env.example                            READ (copied to .env)
    └── web/
        ├── agendar.html                        EDIT (bare shell only: #app and the script)
        └── src/
            ├── agendar/
            │   ├── main.ts                     EDIT (entry: finds #app, loads data, calls render)
            │   ├── state.ts                    CREATE (typed state + functions that change it)
            │   ├── view.ts                     CREATE (render(state))
            │   └── components/                 CREATE (one file per UI piece: specialty-list.ts, doctor-list.ts, day-picker.ts, ...)
            ├── api.ts                          READ (API client; NOT edited)
            ├── shared/session.ts               READ (NOT edited)
            ├── ui/dom.ts, ui/format.ts         READ (el() and formatters; task 3 creates them; NOT edited)
            ├── ui/layout.ts                    READ (header; NOT edited)
            └── style.css                       READ (task 3 theme; NOT edited)
```

Shared helpers: use `ui/dom.ts` (`el()`) and `ui/format.ts` once task 3's early PR is merged (first hour). Until then, keep temporary local copies inside `src/agendar/` (for example `src/agendar/dom.ts` and `src/agendar/format.ts`, copied from the guide), and delete them and switch the imports to `../ui/` as soon as that PR is merged. Add the `renderHeader(root)` call at the same time (front-quality.md, section 4.6); before that, leave it out.

Design canvases (Claude Design). Anyone with the link can open them.

- Canvas "Paciente": https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
  - Page "UI-P03 · Persona, médico y horario" (step 1).
  - Page "UI-P03 · Revisión" (step 2).
  - Page "Sistema de diseño «Clínica blanca» v0.1" (colors, typography, rules).
  - Page "UI-P01 · Inicio del paciente" (where you come from) and "UI-P04 · Comprobante y pago en línea (simulado)" (where you go; that is task 3).
- You do not need the other canvases: Acceso al sistema https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs, Médico https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK, Recepción https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1, Caja https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu, Administración https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL.

Documents (links from this folder):

- [Repository README](../../README.md): general Git and project rules.
- [API contract](../../app/shared/contract.ts)
- [API client](../../app/web/src/api.ts)
- [Session helpers](../../app/web/src/shared/session.ts)
- [View UI-P03 in the view design](../../docs/04-view-design.md)
- [Decisions D-85 (stack), D-86 (the canvases rule), and D-69 (age and specialty)](../../docs/00-context.md)
- [Business rules for the appointment](../../docs/03-business-rules.md)
- [Canvas alignment plan](../../plans/2026-11-30-artifact-alignment.md)

Golden rule (D-86): the canvases are the source of what is built. If a document and the canvas disagree, follow the canvas.

## 4) Files you may touch and files you may NOT

You may touch only:

- `app/web/agendar.html`
- `app/web/src/agendar/**` (you may create more `.ts` files inside that folder)

Do NOT touch (they change only through a Pull Request reviewed by their team):

- `app/shared/contract.ts`, `app/server/**`, `app/package.json`, `app/vite.config.ts`, `app/tsconfig*.json`, `app/.env.example`: server and database owner.
- `app/web/src/api.ts`, `app/server/routes/**`: task 4.
- `app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`, `app/web/src/inicio/**`, `app/web/src/comprobante/**`, `app/web/src/mis-citas/**`, `app/web/src/ui/**`, `app/web/src/shared/session.ts`, `app/web/src/style.css`: task 3.
- Any file outside `app/`.

If you need a change in someone else's file (for example a new color in `style.css`), ask the owning team or open a PR they review. Do not install new libraries: the stack is HTML + Tailwind CSS v4 + TypeScript, with no React, Vue, Angular, Bootstrap, or jQuery (D-85).

## 5) Step by step

Language: text the person sees is in Spanish; code, names, and code comments are in English.

### 5.1 Prepare the environment

1. Install Node.js 20 or newer (LTS) and Git.
2. Clone the repository, switch to your branch, install, and start the app (full commands in section 6).
3. Open `http://localhost:5173/agendar.html`. You will see the text "Pendiente: lo construye el equipo front-agendar".

### 5.2 Visual design ("Clínica blanca")

These rules are mandatory. See them in the "Paciente" canvas, page "Sistema de diseño «Clínica blanca» v0.1".

- White background. Main text `#102A26`; secondary text `#4B5F5B`.
- Mint `#156B63` only for actions, the selected option, and the current location. Selected option background: `#E9F4F1`.
- Amber only as urgency text. Dark red for errors.
- Font Rubik. Base size 17 px; help text 15 px, gray.
- No cards, shadows, gradients, emoji, or uppercase labels.
- Sections separated by 2 px `#7A918B` lines.
- Times in 12-hour format: `9:00 a. m.`, `12:00 p. m.`. Amounts: `$850.00 MXN`. Full dates: `Jueves 5 de noviembre de 2026`.
- Doctors and time slots as tiles; people and specialties as rows.
- Responsive down to 320 px. A label on every field, visible focus, error text linked with `aria-describedby`.

Use the theme classes of task 3 from the start, never hex values in TypeScript: `text-ink` (`#102A26`), `text-ink-soft` (`#4B5F5B`), `bg-mint` and `text-mint` (`#156B63`), `bg-mint-bg` (`#E9F4F1`), `border-line` (`#7A918B`), `border-line-soft` (`#C9D6D2`), `text-error`, `text-amber`. Until task 3's PR 1 is merged the page shows default colors; the colors appear on their own when it is merged.

### 5.3 Step 1: "Persona, médico y horario"

Heading: `Agendar consulta`. Indicator: `Paso 1 de 2` and, next to it, `Paso 2: Revisión` (pending). Each question carries its number ("Pregunta 1") and a title. Each question is a section separated from the next by the 2 px line.

Layout (the same in steps 1 and 2): on the left, the questions followed by the footer; on the right, the "Su cita" summary. When the screen is too narrow for both columns, the summary goes below. The summary has the title `Su cita`, the text `Folio: se asigna al confirmar`, and these label and value pairs: `Paciente`, `Especialidad`, `Médico`, `Fecha`, `Horario`; then `Consulta` with the total, the line `Tendrá 8 horas para pagarla.`, and "Leer más sobre el pago" (texts in section 5.4). In step 1 it updates with every answer; a value not chosen yet reads `Sin elegir`.

**Question 1: "¿Para quién es la consulta?"**

- List of rows (native radio inputs in a `fieldset` with a `legend`, styled as rows as in front-quality.md section 4.4) with the patients from `api.demoPatients()`.
- Each row: name and, below, the age computed from `birthDate` (`34 años`). There is no login: whoever runs the demo picks the test person.
- Initial value: `getDemoPatientId()`. If it exists, that row is selected. When another is chosen, call `setDemoPatientId(id)` and request the specialties again.
- Error if nothing is chosen: `Elija para quién es la consulta.`

**Question 2: "¿Qué especialidad necesita?"**

- Help text: `Precio por consulta de 2 horas.` and, under "Leer más", `El precio ya no cambia cuando reciba su línea de captura (referencia de pago).`
- Only when the chosen person is a minor (under 18 by `birthDate`), add this help text: `Para <first name> se muestra Pediatría y, si requiere un pediatra especializado, las especialidades con médicos que también atienden a menores.`
- List of rows from `api.specialties(patientId)`: name and, on the right, the price (`$850.00 MXN`). The canvas also shows how many doctors each specialty has; the contract does not provide it: leave it out.
- Choosing one requests the doctors with `api.doctors(specialtyId)`.
- Error if nothing is chosen: `Elija una especialidad para continuar.`

**Question 3: "¿Con qué médico?"**

- Help: `Médicos de <specialty>.` and under "Leer más": `Cada médico atiende en un turno y días fijos. Al elegirlo, abajo verá sus días y horarios libres.`
- Tiles from `api.doctors(...)`: name, shift (`shift`, for example `Matutino`), and days (`days`). `days` arrives as a list of full weekday names with a capital letter and accents, for example `["Lunes", "Miércoles", "Viernes"]`; show them joined with commas (`Lunes, Miércoles, Viernes`). You can see the real data in the browser at `http://localhost:5173/api/doctors?specialtyId=1`.
- The selected tile has the `#E9F4F1` background and the text `Su elección`.
- Before a specialty is chosen: `Elija primero una especialidad en la pregunta 2. Aquí aparecerán sus médicos.`
- Error if nothing is chosen: `Elija un médico para continuar.`
- Empty state (empty list): `Esta especialidad no tiene médicos disponibles por ahora. Elija otra especialidad.`
- The canvas shows "Próxima fecha disponible" on each tile. The contract does not provide it: do not invent it, leave it out.

**Question 4: "¿Qué día?"**

- Help: `Elija el día de su consulta.` and `Puede agendar con al menos 48 horas y hasta 3 meses de anticipación.` Under "Leer más": `Los días apagados no tienen horarios: faltan menos de 48 horas, el médico no atiende ese día o ya no hay lugar.`
- Month selector: a list (`<select>`) with the label `Mes` whose options are only the months that contain bookable days, written like `Diciembre de 2026`. Below it, the title `Días de <month> de <year>` and a grid with one visible month at a time and the headers `Lun Mar Mié Jue Vie Sáb Dom` (the week starts on Monday).
- A day is enabled only if: (a) its date is today + 2 days or later (if today is Monday, the first possible day is Wednesday), (b) its date is today + 3 months or earlier, (c) its weekday name is in the doctor's `days`. The others look dimmed and cannot be chosen.
- Choosing a day shows `Día elegido: <full date>.` (`formatDate('YYYY-MM-DDT12:00:00-06:00')`, front-quality.md section 4.2) and requests `api.slots(doctorId, 'YYYY-MM-DD')`.
- Before a doctor is chosen: `Elija primero un médico en la pregunta 3. Aquí aparecerán sus días con horarios libres.`
- Error if nothing is chosen: `Elija un día para continuar.`
- The minimal version does not compute the free slots of each day (the canvas counts them under each day). That is optional; do it only after everything else is finished.
- Even though your screen already filters the days, the server validates everything again. Do not trust your filter.

**Question 5: "¿A qué hora?"**

- Help: `Cada consulta dura 2 horas.`
- Tiles with the range of each block from `api.slots(...)`, for example `9:00 a. m. a 11:00 a. m.`. The selected tile has the `#E9F4F1` background and the text `Su elección`.
- Important tip: `startAt` arrives as `2026-12-10T09:00:00-06:00`. Show it with `formatTime(startAt)` from `ui/format.ts`, which always uses hospital time; never `new Date(startAt).getHours()`, which changes the hour on a laptop in another time zone.
- Before a day is chosen: `Elija primero un día en la pregunta 4. Aquí aparecerán sus horarios libres.`
- Empty state (empty list): `Ese día ya no tiene horarios libres. Elija otro día.`
- Error if nothing is chosen: `Elija un horario para continuar.`

**Step 1 footer** (after question 5; on screens narrower than 700 px it stays fixed at the bottom of the screen while scrolling)

- On the left: `Consulta` and the total, for example `$850.00 MXN`. With no specialty: `Por calcular`.
- Buttons: `Volver al inicio` (link to `/`) and `Continuar a revisión`.
- `Continuar a revisión` is never disabled. If something is missing, find the first unanswered question, show its error in red next to it, link it with `aria-describedby`, and move focus there (`element.focus()`).
- If everything is chosen, go to step 2 without reloading the page.

### 5.4 Step 2: "Revisión"

Heading `Revisión` and the text `Revise los datos de su consulta y confirme la cita.` Indicator: `Paso 1, hecho` and `Paso 2 de 2`.

On the right, the "Su cita" summary (same layout as step 1, `Folio: se asigna al confirmar`), now complete, with these label and value pairs:

| Label | Value |
| --- | --- |
| Paciente | name of the chosen person |
| Especialidad | name |
| Médico | name |
| Fecha | full date, for example `Jueves 5 de noviembre de 2026` |
| Horario | `10:00 a. m. a 12:00 p. m.` |
| Consulta | price, for example `$850.00 MXN` |

Below it: `Tendrá 8 horas para pagarla.` and, under "Leer más sobre el pago": `Al confirmar recibirá una línea de captura (referencia de pago) para pagar en línea. Las 8 horas cuentan desde que confirma la cita. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre para otra persona. La consulta no se paga en caja.`

On the left, section "Sección 1 · Antes de confirmar", four short blocks, each with its bold title, its short text, and a hidden "Leer más" / "Leer menos" text. The values in angle brackets come from the chosen appointment; the examples are the canvas ones (appointment on Thursday 5 November at 10:00 a. m. for `$850.00 MXN`):

1. Title `Pago`. Text: `Tendrá 8 horas para pagar en línea.` Leer más: `Al confirmar recibirá una línea de captura. Si no paga a tiempo, la cita se cancela.`
2. Title `Llegada`. Text: `<Jueves 5 de noviembre>, de <9:45 a. m.> a <10:15 a. m.>, en recepción.` (from 15 minutes before to 15 minutes after the start). Leer más: `Registre su llegada en ese horario y presente una identificación oficial. Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor. Después de las <10:15 a. m.> la cita se marca como «No acudió» y no hay reembolso.`
3. Title `Si cancela`. Text: `Le devolvemos según la anticipación con que cancele.` Link "Ver política de cancelación" / "Ocultar política de cancelación" that shows: `Puede cancelar en línea antes de la consulta. De la consulta se le devuelve:` and three lines: `Hasta el <martes 3 de noviembre> a las <10:00 a. m.>: <$850.00 MXN> (100%).` (48 hours before the start), `Después, hasta el <miércoles 4 de noviembre> a las <10:00 a. m.>: <$425.00 MXN> (50%).` (24 hours before the start, half the price), and `Después de esa hora y antes de la consulta: puede cancelar, pero sin reembolso.`
4. Title `Cambio de fecha`. Text: `Las citas no se cambian de fecha.` Leer más: `Si necesita otra fecha, cancele esta cita y agende una nueva.`

Below the section, the text `Al confirmar se crea la cita y su línea de captura. Todavía no se cobra nada.` and then the place for the error panel (section 5.5).

Step 2 footer (same position and behavior as in step 1): `Consulta` and the total; buttons `Anterior: persona, médico y horario` (back to step 1, keeping the answers) and `Confirmar cita`.

Confirming:

1. Disable `Confirmar cita` while waiting (prevents double clicks) and show `Confirmando...`.
2. Call `api.bookAppointment({ patientId, doctorId, specialtyId, startAt })`. `startAt` is the exact value the server returned for that slot.
3. On 201: `saveLastBooking(response)` and `location.href = '/comprobante.html'`.
4. On failure: catch `ApiClientError` and show the error according to the table below.

The canvas also shows the "no-cost follow-up appointment" variant and services. They are not part of this task: ignore them.

### 5.5 Server errors (step 2)

Errors appear in a panel with `role="alert"` between the text `Al confirmar se crea la cita...` and the step 2 footer: dark red text on a light background with a thin border (no shadow). When it appears, move focus to the panel (give it `tabindex="-1"` and call `focus()`). The panel starts with the title in bold, followed on the same paragraph by the body text. The HTTP status is in parentheses. When the panel is showing, the `Confirmar cita` button of the footer is replaced by the button in the "Footer button" column; `Anterior: persona, médico y horario` stays.

The canvas draws the first two rows exactly; follow their texts word for word, filling the values in angle brackets with the chosen appointment. For the other codes the body is the server's `message` (it already arrives in Spanish and is safe to show) followed by `No se creó ninguna cita ni se generó un pago.` That sentence is true: if there is an error, nothing was saved.

| Code (HTTP) | Title (bold) | Body | Links inside the panel | Footer button |
| --- | --- | --- | --- | --- |
| `SLOT_TAKEN` (409) | `Ese horario ya no está disponible.` | `Otra persona agendó el <jueves 5 de noviembre> de <10:00 a. m.> a <12:00 p. m.> mientras usted revisaba. No se creó ninguna cita ni se generó un pago. Elija otro horario.` Also, in "Su cita", the `Horario` value gets ` (ya no disponible)` at the end. | none | `Elegir otro horario` (back to step 1 with the person, specialty, doctor, and day kept, the time cleared, and the slots requested again) |
| `PENDING_WITH_SAME_DOCTOR` (409) | `No se pudo agendar esta cita.` | `Usted ya tiene una cita pendiente con <doctor's name>, y solo puede tener una cita pendiente con cada médico. No se creó ninguna cita. Puede cancelar la otra en «Mis citas» o elegir otro médico.` (the canvas says «Citas»; in this app the page is "Mis citas") | `Ver mis citas` (to `/mis-citas.html`), `Elegir otro médico` (back to step 1 with the doctor, day, and time cleared) | `Ver mis citas` |
| `OUTSIDE_DOCTOR_SCHEDULE` (422) | `Ese horario está fuera del horario del médico.` | server `message` + fixed sentence | none | `Elegir otro horario` |
| `TOO_SOON_48H` (422) | `La cita debe agendarse con al menos 48 horas de anticipación.` | server `message` + fixed sentence | none | `Elegir otro día` (back to step 1 with the day and time cleared) |
| `TOO_FAR_3_MONTHS` (422) | `La cita no puede agendarse con más de 3 meses de anticipación.` | server `message` + fixed sentence | none | `Elegir otro día` |
| `AGE_SPECIALTY_MISMATCH` (422) | `Esta especialidad no corresponde a la edad de la persona.` | server `message` + fixed sentence | none | `Elegir otra especialidad` (back to step 1 with the specialty and everything after it cleared) |
| `DOCTOR_OR_SPECIALTY_INACTIVE` (422) | `El médico o la especialidad ya no está disponible.` | server `message` + fixed sentence | none | `Elegir otro médico` |
| `PATIENT_INACTIVE` (403) | `Esta cuenta está inactiva y no puede agendar citas.` | server `message` + fixed sentence | none | `Volver al inicio` (to `/`) |
| `VALIDATION_ERROR` (400) | `Faltan datos o no son válidos.` | server `message` + fixed sentence | none | `Volver al paso 1` (back to step 1 keeping the answers) |
| `INTERNAL_ERROR` (500) and network failure | `No se pudo agendar la cita. Intente de nuevo.` | server `message` + fixed sentence | none | `Intentar de nuevo` (sends the same request again) |

Two server messages repeat the title word for word (`TOO_SOON_48H` and `TOO_FAR_3_MONTHS`). In those two cases show only the title and the fixed sentence.

### 5.6 States you must cover

| Where | State | What is shown |
| --- | --- | --- |
| Questions 1, 2, 3, and 5 (the ones that call the API) | Loading | Text `Cargando...` inside the question, and the same text in the page's single `aria-live` element (front-quality.md, rule 9) |
| Question 1 | Network failure | `No se pudieron cargar las personas de prueba. Intente de nuevo.` and a `Reintentar` button |
| Question 2 | Failure or empty list | `No se pudieron cargar las especialidades. Intente de nuevo.` with `Reintentar` |
| Question 3 | Network failure | `No se pudieron cargar los médicos. Intente de nuevo.` with `Reintentar` |
| Question 3 | Empty list | See section 5.3 |
| Question 5 | Network failure | `No se pudieron cargar los horarios. Intente de nuevo.` with `Reintentar` |
| Question 5 | Empty list | See section 5.3 |
| Step 2 | Sending | Disabled button with `Confirmando...` |
| Step 2 | Error | Panel from section 5.5 |
| Success | 201 | Save and redirect to `/comprobante.html` |

## 6) How to test

Install and start (only once; afterwards just `npm run dev`):

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git switch tarea-2-front-agendar
cd app
npm install
cp .env.example .env
npm run dev
```

On Windows PowerShell, instead of `cp`, use:

```powershell
Copy-Item .env.example .env
```

Keep `USE_MOCKS=true` in `.env` until the owner announces that the database is ready.

`npm run dev` starts two programs in the same terminal: Express (the API) on port 3000 and Vite (the pages, with live reload) on port 5173. Leave that terminal open; to stop both, press Ctrl+C in it.

- Inicio: `http://localhost:5173/`.
- Your page: `http://localhost:5173/agendar.html`.
- API check: `http://localhost:5173/api/health` must answer `{"ok":true,"db":"mock"}` (Vite forwards every `/api/...` address to Express on port 3000).

Mandatory checks before every Pull Request:

```bash
cd app
npm run typecheck
npm run build
```

Both must finish without errors. To see the built version: stop `npm run dev` (Ctrl+C), run `npm start`, and open `http://localhost:3000`.

The fake data: patients 1 "Paciente Demo Adulto" (adult), 2 "Paciente Demo Menor" (minor), and 3 "Paciente Demo Inactivo" (inactive); specialties Medicina General $450.00, Pediatría $550.00, Ginecología $650.00, and Cardiología $800.00 (the canvas uses $850.00 only as an example); doctor 1 "Dr. Demo Uno" (Medicina General, Matutino, Monday to Friday, slots at 7:00, 9:00, and 11:00 a. m.). The fake data remembers the appointments you book only while the server is running: stopping `npm run dev` or saving a file in `app/server/` erases them.

Trick to test each error with the fake data (`USE_MOCKS=true`). Some rows ask you to change your own code for a moment: undo that change before every commit.

| You want to see | Do this |
| --- | --- |
| Success (201) | Patient 1, Medicina General, doctor 2 "Dra. Demo Dos" (Monday, Wednesday, and Friday), a day 3 or more days ahead, and any slot. |
| `SLOT_TAKEN` | Patient 1, Medicina General, doctor 1, a valid day, and the 9:00 a. m. slot; the server rejects it on purpose. If patient 1 already has an appointment booked with doctor 1 in this run, you get `PENDING_WITH_SAME_DOCTOR` instead: stop and start `npm run dev` and try again. |
| `PATIENT_INACTIVE` | Patient 3, any specialty, doctor, day, and slot. |
| `PENDING_WITH_SAME_DOCTOR` | After the success test, go back to `agendar.html` and book again with patient 1 and doctor 2 on another day or slot. The second one fails. |
| `TOO_SOON_48H` | Choose the first enabled day (today + 2 days) and its earliest slot when the time of day is already later than that slot (for example 7:00 a. m. slot, and you test at 10:00 a. m.). If it is too early in the day, temporarily remove filter (a) of question 4, choose tomorrow, and confirm. |
| `TOO_FAR_3_MONTHS` | Temporarily remove filter (b) of question 4, choose a day after today + 3 months, and confirm. |
| `OUTSIDE_DOCTOR_SCHEDULE` | Temporarily change in your code the `startAt` you send so the minutes are `30` (for example `...T09:30:00-06:00`), and confirm. |
| `AGE_SPECIALTY_MISMATCH` | Your screen normally prevents it because the server already filters the specialties. With patient 1 and a valid day and slot, temporarily send `specialtyId: 2` (Pediatría) and `doctorId: 3` ("Dra. Demo Tres", Pediatría), and confirm. Also check that changing the person after choosing a specialty clears the specialty. |
| `DOCTOR_OR_SPECIALTY_INACTIVE` | Doctor 99 is inactive and does not appear in the lists. With patient 1, temporarily send `doctorId: 99`, and confirm. |
| `VALIDATION_ERROR` | With patient 1, temporarily send `specialtyId: 0`, and confirm. |
| `INTERNAL_ERROR` / network | Reach step 2, stop `npm run dev` with Ctrl+C, and press `Confirmar cita`. Then start `npm run dev` again. |

Minimum manual tests:

1. Keyboard: go through the whole wizard using only Tab, arrows, Enter, and Space.
2. 320 px screen: open the browser developer tools and reduce the width; no horizontal scrollbar may appear.
3. Press `Continuar a revisión` without answering: the error of the first unanswered question must appear in red and focus must go there (question 1 if no person is chosen; question 2 if you came from Inicio with a person already chosen).
4. Full success: you must end at `/comprobante.html` (if task 3 is not ready yet you will see its placeholder screen; check that `sessionStorage` has the key `lastBooking`).

## 7) Git for your branch

General rules: [repository README](../../README.md). Summary: never commit to `main`; you work only on your branch; never use `--force` or `rebase`.

Before starting each day:

```bash
git switch tarea-2-front-agendar
git pull
```

Save your work (small commits, Spanish message, only your files):

```bash
git status
git add app/web/agendar.html app/web/src/agendar
git commit -m "Agregar el paso 1 del asistente para agendar consulta"
git push
```

Never use `git add -A` or `git add .`. Never commit `.env`, `node_modules`, or `dist`.

Bring new changes from `main` into your branch:

```bash
git fetch origin
git merge origin/main
```

If there are conflicts, keep both changes and run `npm run typecheck` and `npm run build` again. If something breaks, do not force anything: ask the owner.

Pull Request:

1. On GitHub open a Pull Request from `tarea-2-front-agendar` into `main`.
2. In the description write: what you did, how you tested it (the cases in section 6), and screenshots (desktop and 320 px).
3. Ask at least one other teammate for review.
4. Merge only when `npm run typecheck` and `npm run build` pass.
5. If your PR touches a file owned by another team, ask them first.

## 8) If you use AI

Rules:

- Give the chatbot the prompt below and the files it must read.
- Do not accept code that touches files outside your list (section 4) or adds libraries.
- Test everything yourself in the browser.
- Do not let the AI invent business rules: the rules come from the canvas and this file.
- If the free chatbot cannot read files, paste the content of each file into the conversation.

Ready-to-paste prompt:

```text
You are my assistant for building the "Agendar consulta" screen of a school project (Hospital Callejas).
First read these files completely, in this order:
0. teammates/tasks/front-quality.md (mandatory: follow all of its rules and its prompt, no exceptions)
1. teammates/tasks/task-2-front-booking.md (or its Spanish version, espanol/teammates/tasks/task-2-front-booking.md)
2. app/shared/contract.ts
3. app/web/src/api.ts
4. app/web/src/shared/session.ts
5. app/web/agendar.html and app/web/src/agendar/main.ts
6. app/web/src/ui/layout.ts and app/web/src/style.css

Stack: HTML + Tailwind CSS v4 + TypeScript. Forbidden: React, Vue, Angular, Bootstrap, jQuery, and any new npm dependency.

You may only modify or create these files:
- app/web/agendar.html (only as the bare shell from front-quality.md: head, <div id="app"></div> and one <script type="module">; never add markup, inline script, style= or on* attributes to the HTML)
- app/web/src/agendar/** (new files only inside that folder: main.ts, state.ts, view.ts, components/)

Modifying any other file is forbidden. If you think a change outside that list is needed, tell me and do not do it.

Rules:
- Build the whole UI in TypeScript with el() (never innerHTML), strict types (no any), and follow the 14 rules of front-quality.md. Before answering, check your code against them.
- Use only the client app/web/src/api.ts and the helpers in app/web/src/shared/session.ts. Do not call fetch directly.
- Text the person sees is in Spanish; code, names, and comments are in English.
- Do not invent business rules, endpoints, error codes, or texts: use only what the task file and the contract say.
- Show times, dates and money only with formatTime, formatDate and formatMoney from ui/format.ts; never getHours() or toLocaleString() on a Date.
- Follow the "Clínica blanca" design described in the task file (no cards, shadows, gradients, or emoji).
- First line of every new .ts file: // Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.

After each change, run in the app folder:
  npm run typecheck
  npm run build
and show me the complete output of both commands. If they fail, fix it and run them again. Do not say something works if you did not run it.
Finish by listing exactly which files you modified.
```

Claude Code tools (only if you use Claude Code on a paid plan; they may not be available on your plan):

- Advisor ([documentation](https://code.claude.com/docs/en/advisor)): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when it is stuck, and before saying it is done. It is experimental and counts toward your plan limits.
- Pull Requests with Claude Ship ([announcement](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` pushes, opens the Pull Request, reviews it, and works on feedback. It was announced for Team and Enterprise plans on GitHub; your plan may not have it. If not, open the PR by hand as in section 7. `/code-review` reviews your current changes before the PR.
- Codebase scan with Claude Security ([documentation](https://code.claude.com/docs/en/claude-security)): install with `/plugin install claude-security@claude-plugins-official` and run `/claude-security scan my branch` before opening the PR. It needs a paid plan, uses many tokens, and never applies patches automatically.

## 9) Common mistakes

- Testing on `localhost:3000` during development. The live-reload page is at `http://localhost:5173/agendar.html`; during `npm run dev`, port 3000 only answers the `/api/...` addresses, and it serves pages only with `npm start` (the built version, without your latest changes until you run `npm run build` again).
- Showing the time with `new Date(startAt).getHours()`. On a computer in another time zone it changes the hour. Use `formatTime(startAt)` from `ui/format.ts`.
- Disabling `Continuar a revisión` until everything is chosen. The design wants it always enabled, with a red error next to the missing question.
- Not clearing later answers when an earlier one changes (for example changing the doctor and keeping the old slot). It causes `SLOT_TAKEN` and `OUTSIDE_DOCTOR_SCHEDULE` for no reason.
- Sending a hand-built `startAt`. Use the exact value returned by `api.slots(...)`.
- Allowing two clicks on `Confirmar cita`. Disable the button while waiting for the response.
- Forgetting `saveLastBooking(...)` before redirecting. Without it, task 3's receipt comes out empty.
- Editing `style.css`, `api.ts`, or `contract.ts` "just a little". It is not your file: ask the owning team for the change.
- Trusting your 48-hour and 3-month filter as if it were the rule. The rule lives in the server and the database; your filter only helps the person.
