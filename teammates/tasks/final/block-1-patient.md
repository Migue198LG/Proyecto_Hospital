# Final submission, block 1: patient front

> **Mandatory: before writing code, read [front-quality.md](../front-quality.md).** The HTML is only a shell and the whole UI is built in typed TypeScript modules. A PR that breaks that guide is not merged.

## 1. Summary

- What you do: build the complete patient front end of the Hospital Callejas web system, following the six Claude Design canvases (D-86), in the canvas called **Paciente**. That is 17 canvas pages plus one design-system reference page.
- Your branch: `final-1-paciente` (the project owner creates it from `main`).
- Context: the second submission (2026-12-01) shipped the full database, the server, the booking API and a demo front where only "Agendar consulta" is **Final**; every other screen is **Provisional**. The final submission (date to be announced) is the complete system. You turn the patient screens into **Final**.
- What you depend on: the project owner builds the whole database, server and API, module by module. For each module the owner first publishes the API contract (types in `app/shared/contract.ts` and routes) with mock data (`USE_MOCKS=true`), so you never wait for SQL. The modules you need: M1 login and sessions, M2 profile and minors, M3 payment, cancellation and refunds, M5 prescription and incomplete case, M6 services.
- Who depends on you: nobody writes code on top of your pages. Block 4 reconciles the documents with what you built, so keep your PR descriptions clear. The owner adds your pages to the menu and to the "Final" list.
- Booking ("Agendar consulta", `agendar.html`) is already Final (teammate PR #1). You do not rebuild it: you adjust it to the canvas details listed in 2.2, then add the session (M1), the linked minors (M2) and the free follow-up mode (M5) when those modules land.
- Delivery: small PRs, one per screen or per group of screens, in the order of section 5. At the end everyone does full-system tests and a rehearsal, and each person presents their part.

Stack (D-85): Node.js + TypeScript + Express + `mssql` on the server; plain HTML shells + Tailwind CSS v4 + TypeScript + Vite on the front. No React, Vue, Angular, Bootstrap or jQuery. UI text is in Spanish; code, identifiers and comments are in English; commit messages are in Spanish.

## 2. What you deliver

Each canvas page has two names: its name in the canvas page list (for example `Citas · 1 · Citas`) and the title of its board (for example `UI-P05 · Citas y detalle`). Both are quoted below; open the page by either one. The canvas is the source of truth for the patient screens (D-86).

Stage badge: a page becomes **Final** only when every API module it needs (table 2.6) is live and every criterion below holds. Intermediate PRs (a page built with mock data, or with a section hidden until its module arrives) are welcome and leave the page **Provisional**. When a page is complete, its PR asks the project owner to add it to `FINAL_PAGES` in `app/web/src/ui/layout.ts`.

Criteria that apply to EVERY screen (tick them for each one):

- [ ] The HTML file is a bare shell (front-quality.md, rule 1). The UI is built with `el()` in TypeScript modules.
- [ ] It shows four states: loading, empty, error (Spanish message from the API, never a code such as `SLOT_TAKEN`) and success.
- [ ] It can show every example state of its canvas page. Many canvas pages have a selector of example states; this file lists them under "Example states" for each page.
- [ ] Times look like `9:00 a. m.`, money like `$850.00 MXN`, dates like `Jueves 5 de noviembre de 2026`, always through `ui/format.ts`.
- [ ] It works at 320 px width and with the keyboard only; every input has a `<label>`; choice groups use `<fieldset>` and `<legend>`.
- [ ] The text matches the canvas page (Spanish wording, "Leer más" / "Leer menos" toggles, empty-state texts).
- [ ] `npm run typecheck` and `npm run build` pass.

### 2.1 Canvas rules for every patient page

- Navigation bar (the owner's `layout.ts`: ask for it, section 4): Inicio, Agendar consulta, Citas, Servicios, Mis menores (only when the patient has linked minors), Mis datos, and "Cerrar sesión" with the patient's name. "Citas" opens `mis-citas.html`; "Servicios" opens `mis-servicios.html` (UI-P11); buying services is `servicios.html`, reached with "Comprar servicios", "Agendar un servicio" or "Agendar servicio".
- Text in purple with a dashed underline (for example "por definir (P-XX)", and the pending mark inside the detail panel of Citas) is a reminder for the team, not final design: never build it.
- Every name, folio, date and amount on the canvas is fictional sample data. Real values come from the API; the front never computes money, refund bands or totals.
- Every payment and refund is simulated (D-38): the screens say "Pago de demostración académica: no se realiza ningún cargo real." or "Reembolso de demostración académica: no se realiza ningún movimiento real."
- Arrival: between 15 minutes before and 15 minutes after the start, at reception, with an official ID; for a minor, the ID of the guardian who accompanies them. After that the appointment or service becomes "No acudió" with no refund.
- A linked minor who turned 18 shows "Ya cumplió 18 años: debe crear su propia cuenta." with "Leer más" / "Leer menos"; the guardian can still view their information but can no longer book or buy for that person (D-67, D-68).

### 2.2 Already Final: adjust, do not rebuild

- [ ] **UI-P03 step 1 and step 2** (`agendar.html`): `Agendar · 1 · Persona, médico y horario` (board `UI-P03 · Persona, médico y horario`) and `Agendar · 2 · Revisión` (board `UI-P03 · Revisión`). The wizard, its components and its error handling stay. Adjust only what still differs from the canvas:
  - Now: compare wording, order and "Leer más" texts; the step 1 state "especialidad sin médicos activos"; the step 2 states "horario ocupado" ("Ese horario ya no está disponible.", "Elegir otro horario") and "cita rechazada" (one pending appointment per doctor, "Ver mis citas", "Elegir otro médico"); the "Ver política de cancelación" / "Ocultar política de cancelación" toggle with the amounts the API returns.
  - M1: question 1 "¿Para quién es la consulta?" shows the signed-in patient ("Usted, 34 años") instead of the demo patients, and the page stops sending `patientId`.
  - M2: question 1 adds the linked minors ("Menor vinculado a su cuenta, 8 años"); a minor who turned 18 appears with the notice of 2.1 and cannot be chosen.
  - M5: follow-up mode ("cita de seguimiento sin costo", D-80): the steps read "Médico y horario", the person and the specialty come fixed from the case, and the review says "Sin costo: es la cita de seguimiento del caso INC-…" with no línea de captura and no payment deadline. Ask the owner how the contract exposes this mode.
  - Example states: con / sin menores vinculados; consulta nueva / cita de seguimiento sin costo; step 1: normal / especialidad sin médicos activos; step 2: normal / horario ocupado / cita rechazada.

### 2.3 Provisional now: rebuild to the canvas as Final

- [ ] **UI-P01 Inicio del paciente** (`index.html`; `Inicio · 1 · Inicio`, board `UI-P01 · Inicio del paciente`): "Su próxima cita" (specialty, date, doctor, office, pending-payment line, arrival text, "Ver detalle de la cita"), or "No tiene citas próximas" with "Agendar consulta"; quick actions "Agendar consulta" and "Agendar un servicio"; lists "Pendientes de pago" and "Pagadas, por atender" with their count, "Ver detalle" per row, "Ver todas (N) en Citas" and their empty texts; the incomplete-case notice ("Tiene 1 caso de consulta incompleta…", "Ver más" / "Ver menos", case folio, deadline, "Ver detalle"); "Sus menores" (each with "Ver información" and the notice of 2.1), "Próxima cita de sus menores", their pending and paid lists, and a minor's incomplete-case notice. Example states: citas (por pagar y pagadas, solo por pagar, solo pagadas, sin citas), avisos (con consulta incompleta, sin avisos), menores (con / sin menores vinculados), and the same citas and avisos for the minors. Until M1, Inicio keeps the demo-patient selector.
- [ ] **UI-P04 Comprobante y pago** (`comprobante.html`; `Agendar · 3 · Comprobante y pago`, board `UI-P04 · Comprobante y pago en línea (simulado)`): steps header, appointment status and folio, deadline 8 hours after booking, "Línea de captura" (20 digits in groups of four) with a copy button and its messages, "Ver ficha de pago" / "Ocultar ficha de pago", "Cómo pagar", "Pagar en línea" with the simulated-payment notice, "Llegada" with "Leer más", "Ver política de cancelación" / "Ocultar política de cancelación", "Descargar comprobante (PDF)" and "Ir a mis citas". Example states: por pagar, pago no completado, pagada, vencida ("Agendar una nueva cita"), cita de seguimiento sin costo (no línea de captura). Today the folder has only `main.ts`, `reference.ts` and `components/`: add `state.ts` and `view.ts` (front-quality rule 2).
- [ ] **UI-P05 Citas y detalle** (`mis-citas.html`; `Citas · 1 · Citas`, board `UI-P05 · Citas y detalle`): filters Persona, Estado (the eight statuses: Agendada pendiente de pago, Pagada pendiente por atender, Cancelada por falta de pago, Cancelada por el paciente, Cancelada por el doctor, Atendida, No acudió, Atención incompleta), Desde and Hasta (with the message "La fecha «Desde» es posterior a la fecha «Hasta»…") and "Quitar filtros"; lists "Próximas" and "Anteriores"; per-row actions "Ver detalle", "Pagar en línea", "Cancelar cita", "Ver receta", "Descargar PDF", "Ver caso", "Seguimiento del reembolso", "Ver cita original"; the note on a minor's appointment; the detail panel with the cancellation policy and "Descargar comprobante (PDF)"; the link "Seguimiento de reembolsos". Example states: normal, cargando ("Cargando sus citas…"), sin citas ("Aún no tiene citas"), no se pudo cargar ("Intentar de nuevo"), sesión vencida ("Su sesión venció." with "Iniciar sesión"); with filters and no result, "No hay citas con estos filtros". Today the folder has only `main.ts` and `components/`: add `state.ts` and `view.ts`.

### 2.4 Not built yet: build new

- [ ] **UI-P02 Mis datos** (`mis-datos.html`; `Inicio · 2 · Mis datos`, board `UI-P02 · Mis datos`): "Datos personales": name, birth date and CURP read-only (corrections at reception); phone (10 digits) and gender (Femenino, Masculino, Otro, Prefiero no decir) edited in place with "Editar" / "Guardar" / "Cancelar", validation and saved messages. "Correo y contraseña": "Cambiar correo" and "Cambiar contraseña", both asking for the current password. "Datos de salud": height and weight with their source ("Reportado por el paciente" or "Registrado por el médico"), date and previous values; allergies with "Agregar alergia" and "Eliminar" through a dialog with a mandatory reason (the allergy stays in the history); conditions read-only (D-61, D-66). Example states: normal, datos guardados, estatura o peso no válidos, sin datos reportados; when saving e-mail or password: cambio exitoso, correo ya registrado, contraseña actual incorrecta, contraseñas no coinciden.
- [ ] **UI-P05 Receta emitida** (`receta.html`; `Citas · 2 · Receta`, board `UI-P05 · Receta emitida`): "Volver a Citas"; the prescription fixed when issued (folio, issue date, doctor with specialty and professional licence, patient with age, weight and height, Hallazgos, Diagnóstico, Tratamiento, Medicamentos, Servicios, Observaciones); "Descargar PDF"; "Comprar medicamentos y servicios" (optional; the cashier sees only the folio and the medicine names; "Reservar servicios" opens `servicios.html`). Example states: receta propia; sin acceso ("Receta no disponible", "No puede ver esta receta.", "Ir a Citas", no prescription data shown); no se pudo generar el PDF.
- [ ] **UI-P06 Confirmar cancelación** (`cancelar.html`; `Citas · 3 · Confirmar cancelación`, board `UI-P06 · Confirmar cancelación`): appointment data; "Reembolso" with the band by anticipation (100% with 48 hours or more, 50% from 24 to less than 48 hours, 0% under 24 hours; D-75), which band applies now and the amount, both from the API; "Al cancelar" consequences; "Cancelar cita" and "Volver sin cancelar"; the done message with "Ver seguimiento del reembolso" or "Volver a Citas". Example states: consulta sin pagar (nothing to refund), consulta pagada al 100%, al 50%, al 0%, la cita ya empezó ("No se puede cancelar: la cita empezó…", nothing changed), cita sin costo (follow-up: no refund and the free appointment is lost). The canvas still holds texts for cancelling a service ("¿Cancelar este servicio?"): do not build them, services are never cancelled (D-78).
- [ ] **UI-P08 Seguimiento de reembolsos** (`reembolsos.html`; `Citas · 4 · Seguimiento de reembolsos`, board `UI-P08 · Seguimiento de reembolsos`): the demo notice; "Sus reembolsos" with the filter "Origen" (Todos, Cancelada por usted, Cancelada por el médico, Consulta incompleta) and "No hay reembolsos con este origen."; "Ver detalle" with the data, the "Seguimiento" steps, "Ver caso INC-…" for an incomplete-case refund and "Volver a sus reembolsos"; "No tiene reembolsos" with the no-show note and "Ver mis citas". Example states: reembolsos de la paciente, consulta cancelada: en proceso, consulta cancelada: realizado, consulta incompleta: en proceso, consulta incompleta: realizado, no acudió: sin reembolso.
- [ ] **UI-P10 Comprar servicios** (`servicios.html`, four canvas pages: three steps plus the receipt; the booking and the payment happen in the same step, and services are never cancelled or refunded; D-78, D-83):
  - `Servicios · 1 · Persona y servicios` (board `UI-P10 · Persona y servicios`): "¿Para quién son los servicios?" (the patient and the linked minors; a minor who turned 18 cannot be chosen); "¿Qué servicios necesita?" (several at once, filter "Área", price per 1-hour service, "Elija al menos un servicio para continuar."); total; the "Su compra" summary (folio assigned on payment); "Ver mis servicios". Example states: con / sin menores vinculados; normal / falta elegir servicio.
  - `Servicios · 2 · Fecha y horario` (board `UI-P10 · Fecha y horario`): for each chosen service, "¿De qué servicio elige el horario?", the day (from the next free slot today up to 3 months ahead, month selector and calendar), "¿En qué turno?" and "¿A qué hora?"; the summary adds the place (laboratory) and keeps the total; "Cambiar servicios". Example states: normal, horario nocturno elegido.
  - `Servicios · 3 · Revisión y pago` (board `UI-P10 · Revisión y pago`): sections "Servicios, horarios y lugar" (each service with "Cambiar horario") and "Antes de pagar" (Llegada, Técnico, Sin cancelación); "Pagar en línea" with the simulated-payment notice; after payment, "Ver comprobante" and "Ir a Servicios". Example states: por pagar, pago no completado ("No se pudo completar el pago.", nothing bought), pagada.
  - `Servicios · 4 · Comprobante` (board `UI-P10 · Comprobante de compra`): "Su compra está hecha", folio `SRV-…`, "Pagada", each service "Por realizar" with its laboratory and "Técnico: se asigna al registrar su llegada", the arrival reminder, "Descargar comprobante (PDF)" and "Ir a Servicios".
- [ ] **UI-P11 Servicios** (`mis-servicios.html`; `Servicios · 5 · Servicios`, board `UI-P11 · Servicios`): "Comprar servicios"; filters Persona, Realización (Todas, Por realizar, Llegada registrada, Realizado, No acudió), Desde and Hasta (with the invalid-range message) and "Quitar filtros"; lists "Próximos" and "Anteriores"; detail panel (folio, technician, realization, result, payment, arrival) with "Descargar comprobante (PDF)"; "Ver resultado (PDF)" only for a performed service. Example states: con / sin menores vinculados; con servicios / sin servicios ("Aún no tiene servicios"); with filters and no result, "No hay servicios con estos filtros".
- [ ] **UI-P12 Mis menores** (`menores.html`; `Inicio · 3 · Mis menores`, board `UI-P12 · Mis menores`): linked minors (birth date, relationship, next appointment, "Vínculo activo" or the notice of 2.1); "Ver información", "Agendar consulta", "Agendar servicio" (or "Ya no puede agendar por ella."); "Desvincular" with a confirmation dialog (the record is kept); the form "Agregar o vincular menor" (CURP, which also relinks a minor unlinked by mistake; full name; birth date; gender; relationship: Madre, Padre, Tutor legal, Otro familiar; D-67/D-68). Example states: normal, confirmar desvinculación, desvinculación hecha, acceso terminado, sin menores vinculados; form: menor agregado, menor revinculado, CURP de un adulto, ya vinculado a otro tutor.
- [ ] **UI-P12 Información del menor** (`menor.html`; `Inicio · 4 · Información del menor`, board `UI-P12 · Información del menor`): "Volver a Mis menores"; "Datos" read-only (corrections at reception); "Datos de salud" with the same editing as UI-P02, labelled "Reportado por el tutor"; "Citas"; "Recetas" with "Ver receta" and "Descargar PDF"; "Servicios y resultados"; "Agendar consulta para …" and "Agendar servicio para …". Example states: a minor (Mateo) and one who turned 18 (Valeria: the guardian still sees the information but can no longer book or report health data); con acceso / acceso terminado ("El acceso a este expediente terminó", no information shown).
- [ ] **UI-P13 Consulta incompleta** (`consulta-incompleta.html`; `Citas · 5 · Consulta incompleta`, board `UI-P13 · Consulta incompleta`): "Datos del caso" (case folio, patient, appointment, specialty, doctor, date, reason, opened, verified payment, appointment status "Atención incompleta", case status) and never clinical content; "¿Qué prefiere?" with two exclusive options: "Continuar seguimiento" (a new free consultation, bookable within 48 hours of the case opening, D-80) or "Solicitar reembolso" (100% of the consultation payment, the case closes, D-79); "Elija una opción para continuar."; the confirmation dialog and the result messages. Example states: en espera de la elección, plazo vencido: solo reembolso, cita de seguimiento creada ("Ver en Citas"), reembolso en proceso, reembolso realizado ("Ver seguimiento del reembolso").

### 2.5 Reference only

- **Sistema de diseño** (board `Sistema de diseño «Clínica blanca» v0.1`): the design system. Read it for colors, spacing, components and text rules; build nothing from it.

### 2.6 API module of each page and what it shows before the module

The owner publishes each module first as a contract with mock data (`USE_MOCKS=true`). Until a module's contract is in `main`, the part that needs it stays hidden; never invent its data in the front.

| Page | Modules | Before the module's contract |
| --- | --- | --- |
| UI-P01 Inicio (`index.html`) | existing API, M1, M2, M5, M6 | next appointment and the two lists with the demo patient; the minors' summary waits for M2, the case notice for M5, "Agendar un servicio" for M6 |
| UI-P03 Agendar (`agendar.html`) | existing API, M1, M2, M5 | works as today with the demo patient; minors wait for M2, follow-up mode for M5 |
| UI-P04 Comprobante (`comprobante.html`) | existing API, M3, M5 | every state except a working "Pagar en línea" and the PDF (M3); the free follow-up variant waits for M5 |
| UI-P05 Citas (`mis-citas.html`) | existing API, M2, M3, M5 | list, filters, detail and states; the Persona filter waits for M2, the payment, cancellation and refund actions for M3, "Ver receta", "Descargar PDF" and "Ver caso" for M5 |
| UI-P02 Mis datos (`mis-datos.html`) | M2, M1 | not started; e-mail and password changes wait for M1 |
| UI-P12 Mis menores (`menores.html`) | M2 | not started; "Agendar servicio" waits for M6 |
| UI-P12 Información del menor (`menor.html`) | M2, M3, M5, M6 | built with M2; prescriptions wait for M5, services and results for M6 |
| UI-P06 Confirmar cancelación (`cancelar.html`) | M3, M5 | not started; the free follow-up variant waits for M5 |
| UI-P08 Seguimiento de reembolsos (`reembolsos.html`) | M3, M5 | not started; incomplete-case refunds appear with M5 |
| UI-P05 Receta emitida (`receta.html`) | M5 | not started |
| UI-P13 Consulta incompleta (`consulta-incompleta.html`) | M5 | not started |
| UI-P10 Comprar servicios (`servicios.html`) | M6 | not started |
| UI-P11 Servicios (`mis-servicios.html`) | M6 | not started |

## 3. Resource map

```text
READ (do not edit)
  teammates/tasks/front-quality.md             mandatory quality guide (14 rules)
  teammates/tasks/setup-demo.md                run the app with the real database
  app/README.md                                how to start the app
  app/shared/contract.ts                       API types (owner only edits)
  app/web/src/api.ts                           typed client, the only place with fetch (owner only edits)
  app/web/src/ui/dom.ts                        el() helper (owner)
  app/web/src/ui/format.ts                     formatTime, formatMoney, formatDate (owner)
  app/web/src/ui/layout.ts                     header, menu, stage badge, FINAL_PAGES (owner)
  app/web/src/shared/session.ts                demo patient now, session after M1 (owner)
  app/web/src/style.css                        Tailwind theme tokens (owner)
  docs/04-view-design.md                       UI-P01 to UI-P13 text rules
  docs/02-requirements.md                      RF/RNF (Spanish: espanol/docs/02-requirements.md)
  docs/03-business-rules.md                    RN (Spanish: espanol/docs/03-business-rules.md)
  plans/2026-12-01-post-entrega-plan.md        module order M0 to M9
  plans/2026-11-30-artifact-alignment.md       where documents differ from the canvases
  specs/001-schedule-appointment.md            booking
  specs/003-service-only-booking.md            services
  specs/006-incomplete-consultation-follow-up.md  incomplete case
  specs/008-minor-adult-account-transition.md  minors turning 18
  specs/009-sessions-and-login.md              M1
  specs/010-patient-registration-profile-and-minors.md  M2
  specs/012-online-payment-and-expiration.md   M3 payment
  specs/013-patient-cancellation-and-refund-tracking.md  M3 cancellation and refunds

EDIT (existing pages you own)
  app/web/index.html          + app/web/src/inicio/**
  app/web/agendar.html        + app/web/src/agendar/**
  app/web/comprobante.html    + app/web/src/comprobante/**
  app/web/mis-citas.html      + app/web/src/mis-citas/**

CREATE (new pages you own; each HTML is a bare shell, each folder has main.ts, state.ts, view.ts, components/;
        comprobante/ and mis-citas/ also gain state.ts and view.ts when you rebuild them)
  app/web/mis-datos.html            + app/web/src/mis-datos/
  app/web/receta.html               + app/web/src/receta/
  app/web/cancelar.html             + app/web/src/cancelar/
  app/web/reembolsos.html           + app/web/src/reembolsos/
  app/web/servicios.html            + app/web/src/servicios/
  app/web/mis-servicios.html        + app/web/src/mis-servicios/
  app/web/menores.html              + app/web/src/menores/
  app/web/menor.html                + app/web/src/menor/
  app/web/consulta-incompleta.html  + app/web/src/consulta-incompleta/
```

Canvas **Paciente** (anyone with the link can open it): https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW . Open each page by its name in the canvas page list or its board title, both quoted in section 2. Other canvases you may need to look at: Acceso al sistema https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs (login page, block 2 builds it; you only link to it). The canvas is a visual reference: never paste its HTML or CSS (rule 11).

## 4. Files you may touch and files you may NOT

You may touch only:

- `app/web/index.html`, `app/web/agendar.html`, `app/web/comprobante.html`, `app/web/mis-citas.html` and the new pages of section 3 (`mis-datos.html`, `receta.html`, `cancelar.html`, `reembolsos.html`, `servicios.html`, `mis-servicios.html`, `menores.html`, `menor.html`, `consulta-incompleta.html`).
- `app/web/src/inicio/**`, `agendar/**`, `comprobante/**`, `mis-citas/**` and the new folders of section 3.

You may NOT touch (these belong to the project owner; ask in your PR description or in the team chat):

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `espanol/DB/**`, `app/package.json`, `app/vite.config.ts`.
- `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts`.
- The documents under `docs/`, `specs/`, `plans/` (block 4 and the owner handle them).
- The pages of other blocks: `medico.html`, `recepcion.html`, `caja.html`, `admin.html`, login and access pages, and their `src/` folders.

Things you ask the owner in the PR description (never edit them yourself):

1. Add each new page to `app/vite.config.ts` (the build only includes listed pages).
2. Add the menu links to `ui/layout.ts`. The canvas menu is: Inicio, Agendar consulta, Citas (`mis-citas.html`), Servicios (`mis-servicios.html`), Mis menores (only with linked minors), Mis datos, "Cerrar sesión" with the patient's name.
3. Add the page to `FINAL_PAGES` in `ui/layout.ts` when it is Final.
4. Any new API field or route you need: open an issue or write in the team chat with the screen and the field.
5. Before the first new page that shows ages ("Usted, 34 años", "8 años"): moving `ageOn` from `agendar/format.ts` to `ui/format.ts`, so every page takes it from `ui/` (front-quality, section 2). Never compute ages or dates in your own page.

## 5. Step by step

Work in this order. It follows the API modules, so each step has what it needs. Always start with the owner's mock data (`USE_MOCKS=true`).

0. Prepare (once):
   1. Follow [setup-demo.md](../setup-demo.md) and [app/README.md](../../../app/README.md), or only `npm install` and `npm run dev` (port 5173) if you use mocks.
   2. Read [front-quality.md](../front-quality.md) fully.
   3. Switch to your branch, which the owner creates (section 7).
1. Screens that use the API that already exists (no module needed):
   1. Rebuild **Inicio** (UI-P01) with the demo patient. Leave the incomplete-case notice and the minors' summary hidden until M5 and M2 publish their contract (table 2.6).
   2. Adjust **Agendar consulta** to the canvas details marked "Now" in 2.2.
   3. Rebuild **Comprobante** (UI-P04): everything except the working "Pagar en línea" (it waits for M3).
   4. Rebuild **Mis citas** (UI-P05): list, filters, detail, empty and error states. The actions "Cancelar cita", "Ver receta", "Ver caso" and "Seguimiento del reembolso" appear when their module lands.
2. **M1 login and sessions** (spec 009; decisions D-87 and D-88):
   1. Until M1 is live, the demo patient chosen on Inicio is the actor (the demo-patient selector that M1 replaces; D-87 sets the demo actors of staff). Keep using `getDemoPatientId()`.
   2. When the owner announces M1, the server reads the patient from the session. Remove every `patientId` you send (Agendar included: question 1 shows "Usted"), handle the "Su sesión venció" state with a link "Iniciar sesión" to the login page (block 2 builds it), and ask the owner for the "Cerrar sesión" action (the header is the owner's).
3. **M2 profile and minors** (specs 010 and 008):
   1. Build **Mis datos** (UI-P02), **Mis menores** (UI-P12), **Información del menor** (UI-P12).
   2. Turn on the minors' summary in Inicio, the person filter in Mis citas, and the linked minors in question 1 of Agendar.
   3. Email and password changes in Mis datos wait for M1.
4. **M3 payment, cancellation and refunds** (specs 012 and 013):
   1. Connect "Pagar en línea" in Comprobante and in Mis citas (simulated, no real charge).
   2. Build **Confirmar cancelación** (UI-P06) and **Seguimiento de reembolsos** (UI-P08).
   3. Show the refund band exactly as the API returns it; never compute money in the front.
5. **M5 prescription and incomplete case** (spec 006):
   1. Build **Receta emitida** (UI-P05) and connect "Ver receta" and "Descargar PDF" in Mis citas.
   2. Build **Consulta incompleta** (UI-P13), turn on the case notice in Inicio and "Ver caso" in Mis citas, and the prescriptions in Información del menor.
   3. The follow-up appointment is booked through `agendar.html` in follow-up mode (2.2, D-80); ask the owner how the contract exposes it.
6. **M6 services** (spec 003):
   1. Build **Comprar servicios** (UI-P10, four views in `servicios.html`) and **Servicios** (UI-P11).
   2. Turn on the "Agendar un servicio" action in Inicio, the link "Agendar servicio" in Mis menores, and "Servicios y resultados" in Información del menor.
7. Finish: with the real database (`USE_MOCKS=false`) run all the tests of section 6, then ask for the Final badge of each page whose modules are all live (section 2).

For each screen the cycle is the same:

1. Open the canvas page and list its states (empty, loading, error, success, and each example state quoted in section 2).
2. Create the folder with `main.ts`, `state.ts`, `view.ts`, `components/`.
3. Call only functions of `api.ts`. If the function or type does not exist yet, wait for the owner's contract; do not invent it.
4. Run `npm run typecheck` and `npm run build`.
5. Test (section 6), commit, open the PR.

## 6. How to test

1. Start the app: `cd app`, `npm install`, `npm run dev`, open http://localhost:5173 (mock data) or the demo way of [setup-demo.md](../setup-demo.md) (`npm run build`, `npm start`, http://localhost:3000) with `USE_MOCKS=false`.
2. For each screen, check the states: loading (slow network in the browser tools), empty (a demo patient without data), error (stop the server and reload), success. Ask the owner which demo patient shows each case.
3. Resize the window to 320 px: no horizontal scroll, nothing cut.
4. Use only the keyboard (Tab, Enter, Space, Esc): every action works and the focus ring is visible.
5. Compare the page with its canvas page: wording, order, buttons, empty-state texts.
6. Run from `app`:

```bash
npm run typecheck
npm run build
```

Both must finish without errors. Paste the output in the PR.

7. Final tests with the whole team: the full patient path (book, pay, check "Mis citas", cancel, see the refund, see the prescription, buy services, see the minor, see the incomplete case) on the presenting laptop.

## 7. Git for your branch

Run these from the `Proyecto_Hospital` folder (the repository root).

The first time (the owner creates the branch on GitHub; if `git switch` says it does not exist, ask the owner):

```bash
git fetch origin
git switch final-1-paciente
```

Start of each day:

```bash
git switch final-1-paciente
git pull
```

Bring updates from `main` (never `rebase`, never `--force`):

```bash
git fetch origin
git merge origin/main
```

Save your work: add only your files. Example for the Mis datos screen:

```bash
git status
git add app/web/mis-datos.html app/web/src/mis-datos
git commit -m "Agregar la pantalla Mis datos del paciente"
git push
```

Rules:

- Commit messages are in Spanish and describe one small change.
- Never `git add -A`. Never commit `.env`, `node_modules` or `dist`.
- Before `git commit`, `git status` must show only your files under "Changes to be committed".

Pull request on GitHub, from `final-1-paciente` into `main`:

1. Open https://github.com/Migue198LG/Proyecto_Hospital and press "Compare & pull request".
2. In the description write: which screens, which canvas pages, the owner requests of section 4 (vite entries, menu links, `FINAL_PAGES`), how you tested it, and screenshots at desktop and 320 px.
3. Ask another teammate to review it.
4. Merge only when `npm run typecheck` and `npm run build` pass and the review is done.
5. If there are conflicts, keep both changes and run the checks again. If something breaks, do not force anything: tell the project owner.

## 8. If you use AI

Rules:

- Paste the prompt below into the AI and give it the files it must read.
- Never accept code that touches files outside your list or adds libraries.
- Test everything yourself in the browser.
- Do not let the AI invent business rules or API fields: rules come from the canvas page and the documents.

Ready-to-paste prompt (replace the part in angle brackets):

```text
You are my assistant for the final submission of the Proyecto_Hospital project (Hospital Callejas web system), block 1, patient front end. I work on the branch final-1-paciente.

First read, in full: teammates/tasks/front-quality.md (mandatory: follow all 14 rules), teammates/tasks/final/block-1-patient.md, app/shared/contract.ts, app/web/src/api.ts, app/web/src/ui/dom.ts, app/web/src/ui/format.ts, app/web/src/ui/layout.ts, app/web/src/shared/session.ts, app/web/src/style.css, and the existing page I am changing. Then read the Claude Design canvas page for this screen: <canvas page title and UI id>, from the canvas Paciente (https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW). If you cannot open the link, I will paste the page text and a screenshot. Do not write any code before you have read these files and summarized to me the states of the page (loading, empty, error, success, variants).

Stack: plain HTML + Tailwind CSS v4 + TypeScript + Vite. UI text is in Spanish; code, identifiers and code comments are in English.

Task: build <screen name> in <page file>.html and app/web/src/<folder>/. The HTML is a bare shell (<div id="app"></div> and one <script type="module">). All UI is built in TypeScript with el() (never innerHTML), strict types (no any), data only through functions of api.ts with types from app/shared/contract.ts, formatting only through ui/format.ts, Tailwind theme classes only (no hex colors), a label on every input, fieldset and legend on choice groups, an aria-live status element, 320 px width, keyboard support, and the four states. Do not paste the canvas HTML or CSS: rebuild it.

You may only modify these files: <list of your page .html and src folders>.

Forbidden: modifying any other file (especially app/shared/contract.ts, app/server/**, app/web/src/api.ts, app/web/src/ui/**, app/web/src/style.css, app/web/src/shared/session.ts, app/vite.config.ts, app/package.json, docs, specs, plans, and the pages of other blocks), adding libraries or npm dependencies, using React, Vue, Angular, Bootstrap or jQuery, inventing business rules, endpoints or fields that are not in contract.ts, computing money or refund amounts in the front, and committing or pushing. If you need a change in a forbidden file, tell me exactly what to ask the project owner.

When you finish, run from the app folder: npm run typecheck and npm run build, and show me the complete output. If something fails, fix it before saying you are done. Give me the exact list of files you changed.
```

Free chatbots cannot read the repository: paste the content of each file the prompt names (or the part that matters), and paste the canvas page text and a screenshot of it.

Claude Code tools (only if you use Claude Code with a paid plan; they may not be on your plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when it is stuck, and before saying it is done. It is experimental and counts toward your plan limits.
- Pull requests with Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` pushes, opens the PR, reviews it and works on feedback. It is for Team and Enterprise plans; if you do not have it, open the PR by hand as in section 7. `/code-review` reviews your current diff before the PR.
- Codebase scan with Claude Security (https://code.claude.com/docs/en/claude-security): install with `/plugin install claude-security@claude-plugins-official` and, before opening the PR, run `/claude-security scan my branch`. It needs a paid plan, uses many tokens, and never applies patches automatically.

## 9. Common mistakes

- Editing `api.ts`, `contract.ts`, `layout.ts`, `style.css` or the server because "a field is missing" or "the badge is wrong". Do not: ask the owner.
- Creating a new page and forgetting to ask the owner for its entry in `vite.config.ts`: `npm run build` will not include it.
- Rebuilding Agendar consulta from zero. It is Final: only adjust details.
- Computing the refund, the price or the total in the front. Show what the API returns.
- Calling `fetch` outside `api.ts`, using `innerHTML`, `any` or hex colors.
- Showing 24-hour times (`14:00`) or money as `850`. Always `2:00 p. m.` and `$850.00 MXN`.
- Showing an error code instead of the Spanish message.
- Leaving a page blank when there is no data. Every page needs its empty, loading and error state.
- Showing clinical content in the incomplete-case page (UI-P13) or any diagnosis outside the prescription.
- Building the purple dashed-underline reminders of the canvas, or the service-cancellation texts left in UI-P06 (services are never cancelled, D-78).
- Still sending `patientId` after M1 lands.
- Copying the canvas HTML or CSS.
- Committing `.env`, `node_modules` or `dist` by using `git add -A`.
- Testing only one demo patient: also test one with no data and one with a minor.
