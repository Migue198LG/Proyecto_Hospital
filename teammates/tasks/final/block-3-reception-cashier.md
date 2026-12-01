# Block 3 (final submission): Reception and cashier front end

> **Mandatory: before writing code, read [front-quality.md](../front-quality.md).** The HTML is only a shell and the whole interface is built in typed TypeScript modules. A PR that breaks that guide is not merged.

## 1. Summary

- What you do: every screen of the Recepción canvas (15 pages) and the Caja canvas (5 pages), connected to the owner's API.
- Your branch: `final-3-recepcion-caja`. The owner creates it from `main`; do not create it yourself.
- Context: Hospital Callejas web system, Databases course. In the second submission only "Agendar consulta" shipped as Final; every other screen is Provisional. The final submission (date to be announced) must be the complete system described in `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`.
- Split: the owner builds all of the database, server, API and security, module by module. You build the reception and cashier front end. There are 4 front-end blocks:
  - Block 1: Patient front end (`final-1-paciente`).
  - Block 2: Doctor front end and access (`final-2-medico-acceso`).
  - Block 3: this one (`final-3-recepcion-caja`).
  - Block 4: Administration front end and final documentation (`final-4-admin-docs`).
- What you depend on:
  - The owner: for each module they first publish the API contract (types in `app/shared/contract.ts` and routes) with mock data (`USE_MOCKS=true`) so you never wait, then the real procedures, and they announce it.
  - The modules that concern you, in order: M2 (people, records and schedules, including reception booking on a patient's behalf and walk-in customer records), M3 (cancellations), M4 (check-in and no-shows), M5 (incomplete consultations and free replacement or follow-up appointments, for the R08 pages), M6 (same-day services) and M7 (cashier: sales, tickets, prescription verification, void requests).
  - The visual base already built: `app/web/src/ui/**` and `app/web/src/style.css` (owner files).
- Who depends on you: block 4 reads your screens to update the use-case and sequence diagrams, and the final rehearsal uses your screens.
- In-hospital service purchase and collection is **parked** until the owner answers questions C-01, C-02 and C-27 in section 4 of [the canvas alignment plan](../../../plans/2026-11-30-artifact-alignment.md). That covers the page "Servicios y cancelaciones · 1 · Compra de servicios" (UI-R07), the "Compras de servicios por cobrar" list of "1 · Inicio de caja" (UI-K01) and the services part of "2 · Venta" (UI-K03). Build those parts with mock data only and keep them Provisional until the owner says otherwise.
- At the end the whole team runs full-system tests and a rehearsal, and each person presents their own part.

## 2. What you deliver

Each screen ends with its stage badge set to Final. The badge (next to the hospital name) comes from `FINAL_PAGES` in `app/web/src/ui/layout.ts`, an owner file: when a screen meets its list, write in the PR description "Ask the owner: add /<page>.html to FINAL_PAGES". The HTML page names below are suggestions; every new page starts with `recepcion-` or `caja-` so it never clashes with another block's pages (block 1 already uses `servicios.html`). New pages are also added by the owner to `app/vite.config.ts` and their navigation links to `layout.ts` (ask for it in the PR). The `?folio=` or `?id=` parameter in a page name is a suggestion too: use whatever the module's contract defines.

Criteria shared by every screen (each one meets these plus its own):

- [ ] The `.html` is a shell (`<div id="app"></div>` and one `<script type="module">`), with no inline script, `style=` or `on*`.
- [ ] The UI lives in `main.ts`, `state.ts`, `view.ts` and `components/` in the page folder (`app/web/src/recepcion/<page>/` or `app/web/src/caja/<page>/`, section 5); no `innerHTML`, no `any`, no `fetch` outside `api.ts`.
- [ ] Loading, empty, error (with "Intentar de nuevo") and success states; error texts are the API's Spanish `message`.
- [ ] Looks right from 320 px wide; every field has a label; choice groups use `fieldset` and `legend`; status messages go in one `aria-live` element; focus is visible and everything works by keyboard.
- [ ] Times in 12-hour format (`9:00 a. m.`), money as `$850.00 MXN`, full dates, all through `ui/format.ts`; interface text in Spanish.
- [ ] Works only from the hospital network; if the server refuses, the screen shows the API message (the canvas shows "Disponible solo desde la red del hospital" with "Intentar de nuevo").
- [ ] `npm run typecheck` and `npm run build` pass; screenshots (desktop and 320 px) in the PR.

### 2.1 Reception (Recepción canvas)

Reception does not collect payments or execute refunds and cannot view prescriptions, clinical records or service results. No screen may show them. The canvas wins over the documents when they disagree (D-86).

- [ ] **"Inicio y llegadas · 1 · Inicio"** (UI-R01), `recepcion.html` (exists): "Llegadas por registrar" with each window ("Registro de llegada disponible de 9:45 a. m. a 10:15 a. m." for a 10:00 a. m. appointment); "Citas con «No acudió» de hoy", which the system marks (read-only, with "Crear reposición sin costo"); "Consultas incompletas con seguimiento" with "Crear cita de seguimiento sin costo"; pending "Solicitudes de cancelación" from doctors; "Agenda de hoy" by shift; the "Registrar compra de servicios" button (goes to the parked R07 page). The provisional version already reads `GET /api/staff/reception-follow-up` (`api.receptionFollowUp()`): reuse what matches the canvas. API: M4, M3 and M5.
- [ ] **"Inicio y llegadas · 2 · Detalle de cita o servicio"** (UI-R06), `recepcion-detalle.html?folio=`: administrative data of the appointment or service, its state and state history, arrival record and the assigned technician's name, the link to the original appointment of a free appointment; no clinical content. API: M4.
- [ ] **"Inicio y llegadas · 3 · Registro de llegada"** (UI-R06), `recepcion-llegadas.html`: list of consultations and services (Hoy, Próximos, Anteriores, Todos) searchable by folio or name, with filters by type and state; each row opens "Registrar llegada" (consultation) or "Registrar llegada y asignar técnico" (service), or "Ver detalle". A row before its window shows "Aún no se puede registrar". API: M4 (SPEC-005).
- [ ] **"Inicio y llegadas · 4 · Registrar llegada y técnico"** (UI-R06), `recepcion-llegada.html?folio=`: the arrival form for a consultation or a service: which official ID was presented (patient, or the guardian present with a minor; confirm or correct the guardian's data when the purchase captured it), and for a service the technician of its laboratory. Blocked states: "Aún no se puede registrar la llegada" before the window, "Tolerancia de 15 minutos vencida" after it, no official ID ("No se registró la llegada"), inactive technician rejected by the server. A registered arrival is final: no correction or undo. API: M4.
- [ ] **"Pacientes y personal · 1 · Pacientes"** (UI-R03), `recepcion-pacientes.html`: search by name, e-mail or phone; filters by state and record type (with online account, without one, linked minors); "Registrar paciente" and "Ver expediente". API: M2 (SPEC-011).
- [ ] **"Pacientes y personal · 2 · Registrar paciente"** (UI-R03), `recepcion-paciente-registro.html`: register an adult or a minor without an online account (the contact is for reaching the person, it creates no account); name in three fields; a minor needs their CURP and one guardian who is already a registered patient, with the relationship. Errors stay in the form ("Corrija estos datos e intente de nuevo"). API: M2.
- [ ] **"Pacientes y personal · 3 · Expediente administrativo"** (UI-R03), `recepcion-paciente.html?id=`: administrative data; "Corregir datos" (name, birth date, CURP) with a required reason; linked guardians and minors (a minor who turned 18 shows "Ya cumplió 18 años: debe crear su propia cuenta"); appointments; arrival records with the verified ID; "Desactivar paciente" and "Reactivar paciente" with a reason and a confirmation; "Agendar cita" (an inactive patient cannot book). No prescriptions, medical record or results. API: M2.
- [ ] **"Pacientes y personal · 3 · Agendar cita"** (UI-R03), `recepcion-paciente-agendar.html?id=`: book a consultation on the patient's behalf in three steps ("Datos de la cita", "Revisión", "Cita agendada"); taken slots show "Ocupado"; the result shows "Pendiente de pago", the 20-digit línea de captura, "Pagar antes de" (8 hours), who booked it ("a nombre del paciente") and "Imprimir comprobante con línea de captura". Reception does not collect. It is the same booking the patient does in the Final `agendar.html` (Paciente canvas pages "Agendar · 1 · Persona, médico y horario" and "Agendar · 2 · Revisión", with the receipt of "Agendar · 3 · Comprobante y pago"): use it as the reference for quality and behavior, but do not import from or edit `app/web/src/agendar/` (block 1); if you need a shared piece, ask the owner to move it to `ui/`. Slots: show the ones the API returns and never hard-code a grid; consultations last two hours, and this canvas page shows fixed two-hour blocks while the other booking pages use the 30-minute grid (alignment plan C-03, pending the owner's confirmation). API: M2.
- [ ] **"Pacientes y personal · 4 · Personal"** (UI-R04), `recepcion-personal.html`: accounts of doctors, receptionists, cashiers and administrators with their institutional identifier, and the technicians table (by name, no identifier); search and filters by type, state and specialty or laboratory; "Registrar" (Médico, Recepción, Caja, Técnico); deactivate and reactivate doctor and cashier accounts and technician records with a reason. Receptionist and administrator accounts have no such action here (D-35, D-47). API: M2.
- [ ] **"Pacientes y personal · 5 · Registrar personal"** (UI-R04), `recepcion-personal-registro.html`: register a doctor, receptionist, cashier or technician; the institutional identifier is generated on save and shown read-only; "Atiende a menores" for a doctor (cannot be removed once set); a technician has no account and carries one laboratory. API: M2.
- [ ] **"Pacientes y personal · 6 · Ficha del personal"** (UI-R04), `recepcion-personal-ficha.html?id=`: the person's data; "Corregir datos" with a required reason; "Cambiar horario" by whole shift for each day (Matutino, Vespertino or Sin turno, with its consulting room); "Cambiar laboratorio" for a technician; deactivate or reactivate as in "Personal". API: M2.
- [ ] **"Servicios y cancelaciones · 1 · Compra de servicios"** (UI-R07), `recepcion-servicios.html`: register a service purchase for a person in the hospital, registered patient or "Cliente sin cuenta" (a minor with the guardian present); the result says "Compra registrada: por cobrar en caja". PARKED until the owner answers C-01, C-02 and C-27: mock data only and Provisional stage. API: M6 (SPEC-007) and M2 for the walk-in customer record.
- [ ] **"Servicios y cancelaciones · 2 · Inasistencias y citas de reposición"** (UI-R08), `recepcion-inasistencias.html`: three sections. "Consultas en curso", with "Declarar consulta incompleta" when the doctor cannot (administrative reason, no clinical data). "Citas con «No acudió» de hoy": the system marks them 15 minutes after the start when no arrival was registered, with no refund; reception does not record it, so this list has no "No acudió" button, only "Crear cita de reposición sin costo". "Consultas incompletas" whose patient chose follow-up, with "Agendar a nombre del paciente". This automatic marking follows the canvas reading PAC-01, MED-01, REC-13 of the alignment plan, which the owner is recording against D-43 in M4. API: M4 and M5 (SPEC-005, SPEC-006).
- [ ] **"Servicios y cancelaciones · 3 · Cita sin costo"** (UI-R08), `recepcion-cita-sin-costo.html?folio=`: create the free replacement or follow-up appointment on the patient's behalf, linked to the original appointment (one per original appointment, same specialty, the original doctor preselected and changeable, 48 hours to 3 months ahead, two-hour consultations on the 30-minute grid). It shows "Sin costo. Sin línea de captura ni fecha límite de pago" and starts as "Pagada pendiente por atender". API: M5.
- [ ] **"Servicios y cancelaciones · 4 · Cancelaciones"** (UI-R05), `recepcion-cancelaciones.html`: consultations only. Doctors' cancellation requests (approve, or reject with a required reason, before the appointment starts, each with a confirmation); "Cancelar a nombre del paciente" by folio or patient, before the start, with a confirmation that states the refund percentage (after the start it says so and changes nothing; a free follow-up appointment loses its free status and has no refund); the read-only list "Cancelaciones recientes de pacientes" with the refund band (100%, 50% or 0%), processed online. No refunds and no service cancellation in reception. API: M3 (SPEC-013, SPEC-014).

### 2.2 Cashier (Caja canvas)

The cashier collects medications only (and, once the owner approves, the services that reception registers). Never consultations. When verifying a hospital prescription, the cashier sees only its folio and medication names: never diagnosis, findings or instructions. Where the canvas shows "está por definir (P-07)", "(P-08)" or "(P-26)", those are open questions: do not invent the rule; list it under "Ask the owner" in the PR.

- [ ] **"1 · Inicio de caja"** (UI-K01), `caja.html` (exists): "Nueva venta"; "Buscar receta por folio" (folio and medication names only) and "Iniciar venta con esta receta"; "Mis solicitudes de anulación". The "Compras de servicios por cobrar" list is PARKED (C-01, C-02, C-27): mock data and Provisional. Today's provisional page shows a fixed sample sale (`SAMPLE_LINES` in `app/web/src/caja/state.ts`), not API data: replace it. API: M7.
- [ ] **"2 · Venta"** (UI-K03), `caja-venta.html`: sale to a registered patient or a named customer without an account, with no payment-order cart; optional hospital prescription by folio (buying is optional); quantities in boxes; the prescription-verification step when a medication requires one (with the simulated extra check for antibiotics); "Cobrar y emitir ticket"; stock decreases. The services part (today's services to collect, the services menu, custom service) is PARKED (C-01, C-02, C-27): mock data and Provisional. API: M7 (SPEC-015).
- [ ] **"3 · Tickets"** (UI-K04), `caja-tickets.html`: search by folio or customer, filters by date and state (Cobrada, Anulación solicitada, aprobada, rechazada); "Ver ticket" to retrieve it again; "Solicitar anulación" from a finalized sale. A sale is never edited or deleted. API: M7.
- [ ] **"4 · Existencias"** (UI-K06), `caja-existencias.html`: catalog medications in their sellable unit, with the LGS art. 226 fraction, the prescription-required and antibiotic marks, price and stock ("Sin existencias" at 0); filters by prescription and fraction; no clinical content. API: M7.
- [ ] **"5 · Solicitudes de anulación"** (UI-K07), `caja-anulaciones.html`: request the void of a finalized sale by its folio with a required reason and optional evidence; list of own requests with request and sale folio, date, amount, reason and evidence, status (pending, approved, rejected) and who decided and when. API: M7 (SPEC-016).

## 3. Resource map

Key: READ = you only read it; EDIT = the file exists and you change it; CREATE = you create it.

```text
Proyecto_Hospital/
├── README.md                                          READ   (Git rules)
├── plans/2026-12-01-post-entrega-plan.md              READ   (modules M0 to M9 and their order)
├── plans/2026-11-30-artifact-alignment.md             READ   (document vs canvas differences; section 4: C-01, C-02, C-03, C-27)
├── docs/04-view-design.md                             READ   (UI-R01 to UI-R08, UI-K01 to UI-K07)
├── docs/03-business-rules.md                          READ   (RN-07/08, RN-31, RN-51/52, RN-60 to RN-63)
├── specs/005-check-in-and-consultation-no-show.md     READ   (SPEC-005)
├── specs/006-incomplete-consultation-follow-up.md     READ   (SPEC-006)
├── specs/007-same-day-service-booking-and-results.md  READ   (SPEC-007)
├── specs/011-reception-records-staff-and-schedules.md READ   (SPEC-011)
├── specs/013-patient-cancellation-and-refund-tracking.md  READ (SPEC-013)
├── specs/014-doctor-cancellation-request.md           READ   (SPEC-014)
├── specs/015-medication-sale-and-prescription-verification.md  READ (SPEC-015)
├── specs/016-sale-void-request-and-review-queue.md    READ   (SPEC-016)
├── teammates/tasks/front-quality.md                   READ   (mandatory)
├── teammates/tasks/setup-demo.md                      READ   (set up your computer)
├── teammates/tasks/final/README.md                    READ   (shared team guide)
├── app/
│   ├── README.md                                      READ
│   ├── shared/contract.ts                             READ   (API types; NOT edited)
│   └── web/
│       ├── recepcion.html                             EDIT   (shell)
│       ├── caja.html                                  EDIT   (shell)
│       ├── recepcion-*.html, caja-*.html              CREATE (section 2; shells)
│       ├── agendar.html                               READ   (block 1; reference for the reception booking)
│       └── src/
│           ├── api.ts                                 READ   (typed client; NOT edited)
│           ├── ui/dom.ts, ui/format.ts, ui/layout.ts  READ   (you use them; NOT edited)
│           ├── style.css                              READ   (theme tokens)
│           ├── agendar/                               READ   (block 1; do not import from it or edit it)
│           ├── recepcion/                             EDIT and CREATE (Inicio: main.ts, state.ts, view.ts, errors.ts, components/; plus one subfolder per new page)
│           └── caja/                                  EDIT and CREATE (Inicio de caja, plus one subfolder per new page)
└── teammates/tasks/final/block-3-reception-cashier.md READ   (this document)
```

Claude Design canvases (anyone with the link can open them). Page titles are those of the canvas page menu:

| Canvas | Link | Pages |
| --- | --- | --- |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 | The 15 in section 2.1 |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu | The 5 in section 2.2 |
| Paciente (the booking that reception repeats on the patient's behalf) | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW | "Agendar · 1 · Persona, médico y horario", "Agendar · 2 · Revisión", "Agendar · 3 · Comprobante y pago" |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs | reference only (the "solo red del hospital" state) |

Documents with identifiers:

- D-85 (stack) and D-86 (canvases rule): [docs/00-context.md](../../../docs/00-context.md) and [the alignment plan](../../../plans/2026-11-30-artifact-alignment.md).
- UI-R01 to UI-R08 and UI-K01 to UI-K07: [docs/04-view-design.md](../../../docs/04-view-design.md). If the document and the canvas disagree, the canvas wins (D-86).
- API contract: [app/shared/contract.ts](../../../app/shared/contract.ts).
- Specifications: [SPEC-005](../../../specs/005-check-in-and-consultation-no-show.md), [SPEC-006](../../../specs/006-incomplete-consultation-follow-up.md), [SPEC-007](../../../specs/007-same-day-service-booking-and-results.md), [SPEC-011](../../../specs/011-reception-records-staff-and-schedules.md), [SPEC-013](../../../specs/013-patient-cancellation-and-refund-tracking.md), [SPEC-014](../../../specs/014-doctor-cancellation-request.md), [SPEC-015](../../../specs/015-medication-sale-and-prescription-verification.md), [SPEC-016](../../../specs/016-sale-void-request-and-review-queue.md).
- Server plan: [post-submission plan](../../../plans/2026-12-01-post-entrega-plan.md).

## 4. Files you may touch and files you may NOT

You may touch (they are yours):

- `app/web/recepcion.html`, `app/web/caja.html` and the new `recepcion-*.html` and `caja-*.html` pages from section 2.
- `app/web/src/recepcion/**` and `app/web/src/caja/**` (including the new per-page subfolders).

Do NOT touch (ask the owner in the PR description, in an issue or in the team chat):

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts`, `app/vite.config.ts`, `app/package.json`, `espanol/DB/**` and the English source documents (`docs/`): project owner.
- Adding your new pages to `app/vite.config.ts`, their navigation links to `layout.ts` and their Final badge to `FINAL_PAGES`: ask the owner in the PR.
- Other blocks' pages and folders: `index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html`, the new patient pages and their folders (block 1); `medico.html`, the new doctor pages, the access pages and their folders (block 2); `admin.html`, the new administration pages and `app/web/src/admin/**` (block 4).
- If you need a new API field or route, ask the owner (issue or chat). Never edit server files.

Also not allowed: installing new libraries, using React, Vue, Angular, Bootstrap or jQuery. The stack is plain HTML + Tailwind CSS v4 + TypeScript with Vite (D-85).

Permission rules the interface respects (D-35, D-47, D-56):

- Reception registers patients, doctors, receptionists, technicians and cashiers; deactivates and reactivates patients, doctors, cashiers and technicians; never acts on receptionist or administrator accounts and never changes roles.
- Reception does not collect, does not refund and does not see prescriptions or results.
- There is no in-hospital payment order; buying prescribed medications is optional.

## 5. Step by step

Part A: set up your computer (once)

1. Follow [setup-demo.md](../setup-demo.md) until `npm run dev` works, with `USE_MOCKS=true` in `app/.env`.
2. Read [front-quality.md](../front-quality.md) completely.
3. Open the Recepción and Caja canvases and go through all their pages.

Part B: your branch (once, after the owner tells you it exists)

```bash
git fetch origin
git switch final-3-recepcion-caja
```

If `git switch` says the branch does not exist, ask the owner; do not create it yourself.

Part C: build with mock data (the owner publishes each module's contract and mock data before the real procedures)

Work in this order. For each step, before writing the screen, look in `app/shared/contract.ts` for the module's types and in `app/web/src/api.ts` for the method. If they do not exist yet, work on another screen and ask the owner when they are coming.

1. M2 (people, records and schedules): screens "Pacientes", "Registrar paciente", "Expediente administrativo", "Agendar cita" (reception), "Personal", "Registrar personal" and "Ficha del personal".
2. M3 (cancellations): screen "Cancelaciones".
3. M4 (check-in and no-shows): "Inicio", "Detalle de cita o servicio", "Registro de llegada" and "Registrar llegada y técnico".
4. M5 (incomplete consultations and free appointments): "Inasistencias y citas de reposición" and "Cita sin costo".
5. M6 (same-day services): "Compra de servicios" (parked: mock data and Provisional).
6. M7 (cashier): "Inicio de caja", "Venta", "Tickets", "Existencias" and "Solicitudes de anulación".

For each new screen:

1. Create its subfolder inside your folder, with `main.ts`, `state.ts`, `view.ts` and `components/`: reception pages in `app/web/src/recepcion/<page>/` (for example `app/web/src/recepcion/pacientes/`), cashier pages in `app/web/src/caja/<page>/` (for example `app/web/src/caja/venta/`). The Inicio pages keep `app/web/src/recepcion/main.ts` and `app/web/src/caja/main.ts`. From a subfolder the shared imports go two levels up (`../../ui/dom.js`, `../../api.js`).
2. Turn the `.html` into a shell (copy `recepcion.html`, change the `title` and the script `src`, for example `/src/recepcion/pacientes/main.ts`).
3. Write the state (loading, empty, error, ready) and the views with `el()`.
4. Call the API only through `api.<method>()`.
5. Validate on screen what the canvas shows (required fields, required reason, 15-minute window); the server validates again.
6. Test with the keyboard and at 320 px.
7. When the screen meets its list in section 2, open the PR and ask the owner to add it to `FINAL_PAGES`.

The shell check in section 5 of front-quality.md only accepts `/src/<folder>/main.ts` with one folder, so it prints your subfolder pages' script line. For your pages run this variant from the `app/` folder instead (it must print nothing):

```bash
grep -HnviE '^[[:space:]]*(<!doctype html>|<html lang="es">|</html>|</?head>|</?body>|<meta charset="utf-8" ?/?>|<meta name="viewport" content="[^"]*" ?/?>|<title>[^<]*</title>|<div id="app"></div>|<script type="module" src="/src/(recepcion|caja)(/[a-z-]+)?/main\.ts"></script>)?[[:space:]]*$' web/recepcion*.html web/caja*.html
```

Part D: switch to real data

1. When the owner announces a module is live, run `git fetch origin` and `git merge origin/main`, set `USE_MOCKS=false` in your `app/.env` and repeat that module's tests.
2. If something does not match the contract, tell the owner; do not "fix" it in the front end.

## 6. How to test

Development, from the `Proyecto_Hospital/app` folder:

```bash
npm run dev
```

Open http://localhost:5173/recepcion.html and http://localhost:5173/caja.html (Vite on 5173, Express on 3000). Your new pages open the same way (for example http://localhost:5173/recepcion-pacientes.html).

Mandatory checks before every PR (both without errors):

```bash
npm run typecheck
npm run build
```

`npm run build` only compiles the pages listed in `app/vite.config.ts`; until the owner adds your new pages, test them with `npm run dev`.

Compiled demo: stop `npm run dev` with `Ctrl+C`, then:

```bash
npm run build
npm start
```

and open http://localhost:3000/recepcion.html and http://localhost:3000/caja.html.

Manual tests per screen:

1. Happy path with mock data.
2. Every canvas validation (empty field, empty reason, outside the 15-minute window): the error shows next to the field and focus moves there.
3. Empty state, error state (in the browser, F12, Network tab, block the request URL and reload) and "Intentar de nuevo".
4. That no clinical content ever appears in reception or cashier.
5. Keyboard only (Tab, Enter, Space) and 320 px width.

## 7. Git for your branch

General rules in [README.md](../../../README.md). Run the commands from `Proyecto_Hospital` (the repository root).

Before starting each day:

```bash
git switch final-3-recepcion-caja
git pull
```

Bring in news from `main` (never `rebase`, never `--force`):

```bash
git fetch origin
git merge origin/main
```

Save your work in small commits with a Spanish message (add only your files; never `git add -A`; never commit `.env`, `node_modules` or `dist`):

```bash
git status
git add app/web/recepcion.html app/web/caja.html app/web/src/recepcion app/web/src/caja
git commit -m "Agregar la pantalla de pacientes de recepción"
git push -u origin final-3-recepcion-caja
```

If you created new `.html` pages, add them by name in the `git add` (for example `app/web/recepcion-pacientes.html`). Before committing, check in `git status` that "Changes to be committed" lists only your files.

Pull Request from `final-3-recepcion-caja` to `main`:

1. Open https://github.com/Migue198LG/Proyecto_Hospital and press "Compare & pull request".
2. Describe which screens you built and how you tested them, paste screenshots (desktop and 320 px), paste the output of `npm run typecheck` and `npm run build`, and write an "Ask the owner" section: new pages for `app/vite.config.ts`, links for `layout.ts` and pages for `FINAL_PAGES`.
3. Ask another teammate to review it.
4. Merge only when `npm run typecheck` and `npm run build` pass.
5. If there are conflicts, keep both changes and repeat the checks; if something breaks, do not force anything: tell the owner.

## 8. If you use AI

Rules:

- Paste the prompt below and the files it must read.
- Do not accept code that touches files outside your list or adds libraries.
- Test everything yourself in the browser.
- Do not let the AI invent business rules, routes or fields: they come from the canvas, `contract.ts` and this document.

Ready-to-paste prompt (change only the "Today's screen" line):

```text
You are my assistant for block 3 of the final submission of the Proyecto_Hospital project (Hospital Callejas web system): the reception and cashier front end. I work on branch final-3-recepcion-caja.

First read, completely: teammates/tasks/front-quality.md (mandatory: follow its rules and its prompt), teammates/tasks/final/block-3-reception-cashier.md, app/shared/contract.ts, app/web/src/api.ts, app/web/src/ui/dom.ts, app/web/src/ui/format.ts, app/web/src/ui/layout.ts, app/web/src/style.css, app/web/recepcion.html, app/web/caja.html and the folders app/web/src/recepcion and app/web/src/caja. If I give you the HTML or text of a canvas page, use it only as a visual reference and rebuild it with TypeScript components; do not copy it.

Stack: plain HTML + Tailwind CSS v4 + TypeScript with Vite. Interface text is in Spanish; code, identifiers and code comments are in English.

Today's screen: <exact canvas page title, for example "Pacientes y personal · 1 · Pacientes" (UI-R03)>, page <file, for example app/web/recepcion-pacientes.html>, folder <for example app/web/src/recepcion/pacientes/>.

Rules: the .html is a shell; the whole UI in TypeScript modules using el() (never innerHTML); no any; no fetch outside api.ts; main.ts, state.ts, view.ts and components/ in the page's subfolder inside app/web/src/recepcion/ or app/web/src/caja/; loading, empty, error and success states; a label on every field, fieldset and legend on choice groups, one aria-live status element, visible focus, keyboard and 320 px; times, money and dates through ui/format.ts. Reception never shows clinical content, payments or refunds; the cashier never shows a prescription's diagnosis or instructions, only its folio and medication names. Before answering, check your code against the rules in front-quality.md.

You may only modify: app/web/recepcion.html, app/web/caja.html, the new app/web/recepcion-*.html and app/web/caja-*.html pages and everything inside app/web/src/recepcion/ and app/web/src/caja/.

Forbidden: modifying any other file (especially app/shared/contract.ts, app/server/**, app/web/src/api.ts, app/web/src/ui/**, app/web/src/style.css, app/web/src/agendar/**, app/vite.config.ts, app/package.json), importing from other blocks' folders, adding libraries or npm dependencies, using React, Vue, Angular, Bootstrap or jQuery, inventing business rules, endpoints or fields that are not in contract.ts, and committing or pushing. If something is missing from the API, tell me so I can ask the owner.

When you finish, run from the app folder: npm run typecheck and npm run build, and show me the complete output. If anything fails, fix it before saying you are done. Give me the exact list of files you changed.
```

Claude Code tools (only if you use Claude Code on a paid plan; they may not be in your plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when stuck and before saying it is done. It is experimental and counts toward your plan limits.
- `/code-review` reviews your changes before the PR. Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` pushes the changes, opens the PR, reviews it and handles the comments; it is for Team and Enterprise and may not be in your plan; if not, open the PR by hand as in section 7.
- Claude Security (https://code.claude.com/docs/en/claude-security): install with `/plugin install claude-security@claude-plugins-official` and before the PR run `/claude-security scan my branch`. It needs a paid plan, uses many tokens and never applies patches automatically.
- With a free chatbot: paste the prompt above and, in the same message, the files it says to read (copy their contents).

## 9. Common mistakes

- Editing `api.ts`, `contract.ts` or `layout.ts` because "something is missing": do not; ask the owner.
- Showing reception or the cashier clinical content (diagnosis, full prescription, results). The cashier sees only the folio and medication names.
- Adding a collect, refund or "payment order" button in reception.
- Building "Compra de servicios", the cashier's "Compras de servicios por cobrar" or the services part of "Venta" as final: they are parked (C-01, C-02, C-27); mock data and Provisional.
- Adding a "Registrar No acudió" button: the canvas says the system marks it and reception does not record it.
- Naming a new page without the `recepcion-` or `caja-` prefix, or creating its folder outside `app/web/src/recepcion/` or `app/web/src/caja/`.
- Importing or copying files from `app/web/src/agendar/` for the reception booking: rebuild it in your folder.
- Showing 24-hour times or money as `850`: always `2:00 p. m.` and `$850.00 MXN`.
- Showing the user a technical error text (`SLOT_TAKEN`, traces): show the API's Spanish `message`.
- Setting `USE_MOCKS=false` before the owner announces the module.
- Forgetting to ask in the PR that the owner add the page to `app/vite.config.ts`, `layout.ts` and `FINAL_PAGES`.
- Committing `.env`, `node_modules` or `dist` by using `git add -A`.
- Testing only the happy path: also check errors, the empty state, the keyboard and 320 px.
