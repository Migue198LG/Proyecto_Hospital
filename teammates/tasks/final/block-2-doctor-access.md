# Final submission, block 2: doctor front end and access screens

Read this whole file before you start. If something is not here, do not invent it: ask the project owner.

> **Mandatory: before writing code, read [front-quality.md](../front-quality.md).** The HTML is only a shell and the whole UI is built in typed TypeScript modules. A PR that breaks that guide is not merged.

## 1) Summary

- What you build: all the pages of the canvas "Médico" and all the pages of the canvas "Acceso al sistema", in their final version.
- Branch: `final-2-medico-acceso`. The owner creates it from `main`; until the owner announces it, it does not exist on GitHub. Do not create it yourself.
- What you depend on:
  - The owner's API modules. For every module the owner first publishes the contract (types in `app/shared/contract.ts` and routes) with mock data (`USE_MOCKS=true`), so you never wait for the database. Later the same routes answer with real data.
  - M1 Identity (login and sessions, SPEC-009 and SPEC-004): the access screens, the doctor's header and `Cerrar sesión`, and in "Mi perfil" the contact and password changes.
  - M2 People, records and schedules: patient registration and "Active su cuenta" (SPEC-010, SPEC-008), and the doctor data and weekly schedule in "Mi perfil" (SPEC-011).
  - M3 Payment and appointment lifecycle: the doctor's cancellation requests (SPEC-014).
  - M4 Check-in and no-shows: the arrival state shown in the agenda and in "Consultas" (SPEC-005).
  - M5 Consultation, prescription and follow-up: agenda, consultations, consultation with autosave and closure, record, prescriptions, incomplete consultation (SPEC-002, SPEC-006; D-30, RN-45).
  - M6 Services: the service results shown read-only in the consultation and the record.
  - The base of the second submission: the demo front, the existing `medico.html` page (provisional agenda) and the stage badge.
- Who depends on you:
  - Block 1 (patient) uses your login and "Crear cuenta" screens for its own sign-in flow.
  - Block 3 (reception and cashier) uses your "Disponible solo desde la red del hospital" screen as the model for its own network-only state.
  - Block 4 (administration and documentation) documents what you build.
- Delivery date: to be announced by the owner. Open your PR early (draft) and finish screen by screen.

## 2) What you deliver

Rules for every screen:

- [ ] The screen follows its canvas page: same sections, same Spanish texts, same states. Every canvas board has a "Tweaks" button with a list "Estado de ejemplo"; each value listed below for a page is a state your screen must be able to show.
- [ ] Texts with a number in the canvas are examples of a count or a time: `Tiene 1 consulta por cerrar` or `Revise 7 datos antes de continuar` show the real number; `Guardado a las 10:41 a. m.` shows the real time.
- [ ] When the screen is finished and reviewed, you ask the owner in the PR description to add its path to `FINAL_PAGES` in `app/web/src/ui/layout.ts`, so its badge next to the hospital name changes from `Provisional` to `Final`. You never edit `layout.ts`.
- [ ] It works at 320 px, with the keyboard only, with a label on every field, and with visible focus.
- [ ] The HTML is a bare shell, there is no `innerHTML`, no `any`, and no `fetch` outside `api.ts` ([front-quality.md](../front-quality.md)).

Each canvas page has a name in the page list of the canvas and a board title. Both are quoted below as "page name" / board "board title".

### 2.1 Canvas "Médico" (all pages)

Every doctor page: the header with the doctor name and identifier, the menu `Agenda`, `Consultas`, `Recetas`, `Solicitudes de cancelación`, `Mi perfil`, and `Cerrar sesión`. The header is the owner's (`renderHeader` in `layout.ts`, M1); you do not build it, you ask the owner for it in your PR. Every doctor page also has the network-only state (example state `fuera de la red del hospital`): when the server answers `OUTSIDE_HOSPITAL_NETWORK`, the page shows the title `Disponible solo desde la red del hospital`, the two canvas paragraphs, and `Intentar de nuevo`, with no patient or clinical content.

- [ ] **UI-D01 · Agenda** (page "Agenda y consulta · 1 · Agenda" / board "UI-D01 · Agenda"), existing file `medico.html`. API: M5 (agenda), M4 (arrival state).
  - Switch `Hoy` and `Semana`; the week has `Esta semana` and `Semana siguiente`.
  - Only what is still pending is listed, in time order; each row shows time, patient, appointment folio, the `Sin costo` mark for follow-up or replacement appointments, the arrival or consultation state, and its link (`Ir a consultas`, or `Ver solicitud` when the appointment has a cancellation request).
  - The next consultation ready to start is marked `Siguiente: lista para iniciar` (marked the same way in "Consultas").
  - The notice `Tiene 1 consulta por cerrar` (with the patient, the date and the limit) appears when a consultation is past its two hours; its link `Ir a consultas` opens "Consultas".
  - The section "Qué significa cada estado" lists the states (`Pendiente de llegada`, `Llegada registrada`, `Siguiente`, `Sin costo`, `En curso`, `Por cerrar`).
  - Example states: `normal`, `hoy sin consultas pendientes` (empty state `No tiene consultas pendientes hoy`), `fuera de la red del hospital`.
  - The doctor never registers arrivals or no-shows here.
- [ ] **UI-D02 · Consultas** (page "Agenda y consulta · 2 · Consultas" / board "UI-D02 · Consultas"), new file `medico-consultas.html`. API: M5, M4 (arrival state).
  - Notice `consulta por cerrar` with the 24-hour limit text.
  - Filter: `Paciente o folio de cita`, `Estado`, `Desde`, `Hasta`.
  - Section `Hoy` (all of today's consultations, including attended ones) and section `Anteriores`.
  - A row shows `Iniciar consulta` only when reception recorded the arrival; otherwise the state text.
  - Empty states `Ninguna consulta de hoy coincide con el filtro.` and `Ninguna consulta anterior coincide con el filtro.`
  - Footer notes that only the assigned doctor sees a consultation in progress.
  - Example states: `normal`, `llegada aún no registrada`, `sin consultas por cerrar`, `plazo de 24 horas vencido`, `fuera de la red del hospital`.
- [ ] **UI-D02 · Consulta** (page "Agenda y consulta · 3 · Consulta" / board "UI-D02 · Consulta"), new file `medico-consulta.html`. API: M5 (consultation), M6 (service results). This is the hardest screen; read section 5.3.
  - Patient panel: allergies (`Reportado por el paciente` and `Registrado en consulta` as separate sources), conditions (`Padecimientos`), link `Ver el panel completo del paciente`.
  - Read-only history: last 3 attended consultations, a date picker `Ver otras consultas`, and the selected prescription with `Descargar PDF`.
  - Read-only service results: last 3 services, a date picker, and the result with `Descargar PDF`.
  - Section `Receta en curso` with: `Peso y estatura`, `Alergias registradas en consulta (opcional)`, `Hallazgos y diagnóstico` (`Diagnóstico` and `Tratamiento` are required), `Medicamentos` (text lines with instructions, add and `Quitar`), `Servicios` (text lines; not linked to the catalog and not booked here, D-77), `Observaciones`, and `Resultado de la consulta` (required).
  - The save indicator, `Guardar ahora`, and the save states of section 5.3.
  - `Cerrar consulta y emitir receta` and `No se pudo completar` (dialog with `Motivo administrativo (obligatorio)` and `Atención brindada (obligatorio)`: `Sin atención` or `Atención parcial`).
  - After closure: the issued prescription read-only, with its download.
  - Notice `Consulta por cerrar.` when the two hours passed; state "plazo de 24 horas vencido" when the window ended.
  - Dialog `¿Salir con cambios sin guardar?`.
  - Example states: `guardado`, `guardando`, `no se pudo guardar`, `conflicto con otra pestaña`, `guardado rechazado fuera de la red`, `cierre bloqueado por campos faltantes`, `aviso al salir sin guardar`, `confirmar cierre`, `cerrada`, `consulta por cerrar`, `plazo de 24 horas vencido`, `declarar incompleta`, `declarada incompleta`, `fuera de la red del hospital`.
- [ ] **UI-D03 · Expediente** (page "Agenda y consulta · 4 · Expediente" / board "UI-D03 · Expediente"), new file `medico-expediente.html`. API: M5, M6 (service results).
  - Read-only. Sections: `Datos del paciente`, `Alergias, estatura y peso` (each value shows who recorded it and when; the latest is the current one), `Consultas`, `Resultados de servicios`.
  - Link `Volver a la consulta`.
  - The closing note: this record is not edited here.
  - Example states: `con antecedentes y resultados`, `sin antecedentes`, `fuera de la red del hospital`.
- [ ] **UI-D04 · Recetas** (page "Agenda y consulta · 5 · Recetas" / board "UI-D04 · Recetas"), new file `medico-recetas.html`. API: M5.
  - Search by `Folio, paciente o cita`, filters `Desde` and `Hasta`, table `Historial de recetas` with `Ver receta`.
  - Empty states `Ninguna receta coincide con la búsqueda.` and `Aún no ha emitido recetas` (example state `sin recetas emitidas`).
  - Example states: `normal`, `sin recetas emitidas`, `fuera de la red del hospital`.
- [ ] **UI-D04 · Receta** (page "Agenda y consulta · 6 · Receta" / board "UI-D04 · Receta"), new file `medico-receta.html` (block 1 owns `receta.html`, the patient's prescription). API: M5.
  - The issued prescription, read-only: folio, patient, date, weight and height, diagnosis, treatment, medications, services, observations, `Descargar PDF`.
  - The note: an issued prescription is final; the system does not send it by e-mail (D-76).
  - Example states: `normal`, `fuera de la red del hospital`.
- [ ] **UI-D05 · Mi perfil** (page "Perfil y solicitudes · 1 · Mi perfil" / board "UI-D05 · Mi perfil"), new file `medico-perfil.html`. API: M2 (data and schedule, SPEC-011), M1 (contact and password, SPEC-009).
  - Read-only institutional identifier with `Leer más` / `Leer menos`; read-only doctor data; the weekly schedule table (`Día`, `Turno`, `Horario`, `Consultorio`).
  - Editable contact: `Correo de contacto` and `Teléfono`, each with `Editar`, `Guardar`, `Cancelar` and its own error text.
  - `Cambiar contraseña` with `Contraseña actual`, `Nueva contraseña`, `Confirmar nueva contraseña`.
  - Loading state, and `No se pudo cargar su perfil.` with `Intentar de nuevo`.
  - Example states: `normal`, `contacto guardado`, `correo no válido`, `contraseña cambiada`, `contraseña actual incorrecta`, `contraseñas no coinciden`, `no se pudo cargar`, `fuera de la red del hospital`.
- [ ] **UI-D06 · Solicitudes de cancelación** (page "Perfil y solicitudes · 2 · Solicitudes de cancelación" / board "UI-D06 · Solicitudes de cancelación"), new file `medico-solicitudes.html`. API: M3 (SPEC-014).
  - Explanation: the doctor does not cancel, the doctor sends a request and reception decides.
  - `Próximas citas` with `Solicitar cancelación` or `Ver solicitud` per row.
  - The dialog with `Motivo (obligatorio)`, `Enviar solicitud`, `Volver`.
  - `Mis solicitudes` with the filter `Estado` (`Todas`, `Pendientes`, `Aprobadas`, `Rechazadas`).
  - Errors: consultation already started (the request is not sent) and `No se pudieron cargar sus citas ni sus solicitudes.`
  - Example states: `normal`, `solicitud enviada`, `falta el motivo`, `solicitud aprobada`, `solicitud rechazada`, `la consulta ya empezó`, `sin solicitudes`, `no se pudo cargar`, `fuera de la red del hospital`.
- [ ] **UI-D06 · Solicitud de cancelación** (page "Perfil y solicitudes · 3 · Solicitud de cancelación" / board "UI-D06 · Solicitud de cancelación"), new file `medico-solicitud.html`. API: M3 (SPEC-014).
  - Detail: the appointment data, `Su solicitud` (sent date, reason), and `Respuesta de recepción` (pending, approved with who answered, or rejected with the reason).
  - The note that a sent request cannot be withdrawn.
  - Example states: `normal`, `fuera de la red del hospital`.
- [ ] The doctor menu links all work between these pages. You ask the owner for the links in `layout.ts` (see section 4).

### 2.2 Canvas "Acceso al sistema" (all pages)

- [ ] **UI-C01 · Iniciar sesión** (page "2 · Iniciar sesión" / board "UI-C01 · Iniciar sesión"), new file `login.html`. API: M1 (SPEC-009, SPEC-004).
  - One field that accepts the patient e-mail or a staff identifier (for example `DOC-CAR-00001`); the screen recognizes a staff identifier by its format and changes the field label.
  - Password field with the `Bloq Mayús está activado` warning.
  - Button `Iniciar sesión` and link `Crear cuenta`.
  - Every failure shows one alert with `Ver qué hacer`. The canvas cases ("Al presionar «Iniciar sesión»"): `correo o contraseña incorrectos (paciente)`, `identificador o contraseña incorrectos (personal)`, `correo con formato inválido`, `identificador con formato inválido`, `cuenta desactivada (paciente)`, `cuenta desactivada (personal)`, `rol no autorizado`, `solo red del hospital`, `falla general`.
  - A non-existent account and a wrong password show the same message. Never reveal whether an account exists.
  - After a successful sign-in the page goes to the home of the role.
- [ ] **UI-C02 · Crear cuenta de paciente** (page "3 · Crear cuenta de paciente" / board "UI-C02 · Crear cuenta de paciente"), new file `crear-cuenta.html`. API: M2 (SPEC-010, SPEC-008).
  - Three sections: `Sus datos` (name, birth date as day / month / year, CURP, optional phone), `Datos para entrar` (e-mail, password, confirm password), `Datos de salud (opcional)` (allergies with `Quitar` and add, height in cm, weight in kg).
  - The error summary `Revise 7 datos antes de continuar` on submit with errors (the real number of errors).
  - Duplicate states: CURP already registered and e-mail already registered, each with a way out to `Iniciar sesión`.
  - The block `¿Fue menor vinculado a un tutor y ya cumplió 18 años?` / `Active su cuenta`: the person enters only the CURP and gets one outcome (`cuenta activable`, `CURP no encontrada`, `CURP con cuenta`, `aún no cumple 18`, `no fue menor vinculado`); when it can be activated, name and birth date arrive locked from the record.
  - The success state with `Iniciar sesión`.
  - Example states: `adulto nuevo` and `menor vinculado que cumplió 18`; `formulario`, `con errores`, `CURP ya registrada`, `correo ya registrado`, `cuenta creada`.
- [ ] **UI-C03 · Disponible solo desde la red del hospital** (page "4 · Solo red del hospital" / board "UI-C03 · Disponible solo desde la red del hospital"), new file `solo-red.html`. API: M1.
  - Title, explanation, help, and note; buttons `Iniciar sesión de nuevo`, `Intentar de nuevo`, `Volver a iniciar sesión`, `Ir al inicio del hospital`, chosen by the case (example states `fuera de la red`, `la sesión salió de la red`, `sesión vencida`).
  - No patient or clinical content. No message mentions a VPN, IP addresses, or a workaround.
  - The same state is shown inside the doctor pages (2.1): build it once as a component in `app/web/src/acceso/solo-red/components/` and import it from the doctor pages.
- [ ] **Inicio público del hospital** (page "1 · Inicio del hospital" / board "Inicio público del hospital (vista propuesta, sin identificador UI)"), new file `publico.html`. API: the catalog route that already exists.
  - Hero, `Agendar cita`, `Especialidades`, `Su visita`, `Preguntas`, buttons `Iniciar sesión` and `Crear cuenta`, the three-step timeline, the specialties and some services with prices, and the frequently asked questions.
  - Specialties come from `api.specialties()`. There is no services-with-prices route yet: ask the owner for it (issue or chat). Until it exists, leave that list out and say so in the PR; never write prices into the code.
  - It is a proposed view. Block 1 owns `index.html` (the patient home). Ask the owner in your PR whether `index.html` becomes this public home; until the owner answers, build it as `publico.html`.

## 3) Resource map

Key: READ = you only read it; EDIT = the file exists and you change it; CREATE = you create it.

```text
Proyecto_Hospital/
├── teammates/tasks/
│   ├── README.md                                   READ (Git for beginners, section 4)
│   ├── front-quality.md                            READ (mandatory)
│   ├── setup-demo.md                               READ (how to start the demo)
│   └── final/
│       ├── README.md                               READ (shared guide of the four blocks)
│       └── block-2-doctor-access.md                READ (this file)
├── plans/
│   ├── 2026-12-01-post-entrega-plan.md             READ (module order M0 to M9)
│   └── 2026-11-30-artifact-alignment.md            READ (differences between documents and canvases)
├── docs/
│   ├── 00-context.md                               READ (D-03, D-09, D-27, D-30, D-36, D-41, D-43, D-55, D-57, D-64, D-65, D-76, D-77, D-81, D-85, D-86, D-87)
│   ├── 03-business-rules.md                        READ (RN-45, RN-08, RN-40, RN-41, RN-43)
│   └── 04-view-design.md                           READ (UI-D01 to UI-D06, UI-C01 to UI-C03)
├── specs/
│   ├── 002-consultation-service-order.md           READ (consultation closure and prescription, M5)
│   ├── 004-authentication-and-staff-identifiers.md READ (M1)
│   ├── 005-check-in-and-consultation-no-show.md    READ (M4)
│   ├── 006-incomplete-consultation-follow-up.md    READ (M5)
│   ├── 008-minor-adult-account-transition.md       READ ("Active su cuenta", M2)
│   ├── 009-sessions-and-login.md                   READ (M1)
│   ├── 010-patient-registration-profile-and-minors.md  READ (UI-C02, M2)
│   ├── 011-reception-records-staff-and-schedules.md    READ (UI-D05 data and schedule, M2)
│   └── 014-doctor-cancellation-request.md          READ (UI-D06, M3)
└── app/
    ├── README.md                                   READ (how to start the app, mocks or database)
    ├── shared/contract.ts                          READ (types; the owner edits it)
    ├── .env.example                                READ (copy to .env)
    └── web/
        ├── medico.html                             EDIT (bare shell)
        ├── medico-consultas.html, medico-consulta.html,
        │   medico-expediente.html, medico-recetas.html,
        │   medico-receta.html, medico-perfil.html,
        │   medico-solicitudes.html, medico-solicitud.html   CREATE (doctor pages)
        ├── login.html, crear-cuenta.html,
        │   solo-red.html, publico.html             CREATE (access pages)
        └── src/
            ├── medico/                             EDIT and CREATE (the agenda exists in main.ts, state.ts, view.ts, errors.ts, components/; add one folder per new page: consultas/, consulta/, expediente/, recetas/, receta/, perfil/, solicitudes/, solicitud/)
            ├── acceso/                             CREATE (login/, crear-cuenta/, solo-red/, publico/)
            ├── api.ts                              READ (the owner adds the functions of each module)
            ├── shared/session.ts                   READ
            ├── ui/dom.ts, ui/format.ts, ui/layout.ts   READ
            └── style.css                           READ
```

Canvases (anyone with the link can open them):

- Canvas "Médico": https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK
  - Pages: "Agenda y consulta · 1 · Agenda", "Agenda y consulta · 2 · Consultas", "Agenda y consulta · 3 · Consulta", "Agenda y consulta · 4 · Expediente", "Agenda y consulta · 5 · Recetas", "Agenda y consulta · 6 · Receta", "Perfil y solicitudes · 1 · Mi perfil", "Perfil y solicitudes · 2 · Solicitudes de cancelación", "Perfil y solicitudes · 3 · Solicitud de cancelación" (boards "UI-D01 · Agenda" to "UI-D06 · Solicitud de cancelación", as in 2.1).
- Canvas "Acceso al sistema": https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs
  - Pages: "1 · Inicio del hospital", "2 · Iniciar sesión", "3 · Crear cuenta de paciente", "4 · Solo red del hospital" (boards as in 2.2).
- Canvas "Paciente" (only for the design rules, board "Sistema de diseño «Clínica blanca» v0.1"): https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
- Other canvases (you do not need them): Recepción https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1, Caja https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu, Administración https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL.

Documents (links from this folder):

- [Git for beginners](../README.md) and [shared guide of the final blocks](README.md)
- [Front quality guide](../front-quality.md), [demo setup](../setup-demo.md) and [app README](../../../app/README.md)
- [Post-submission plan: module order](../../../plans/2026-12-01-post-entrega-plan.md)
- [Canvas alignment plan](../../../plans/2026-11-30-artifact-alignment.md)
- [Decisions D-*](../../../docs/00-context.md)
- [Business rules](../../../docs/03-business-rules.md)
- [View design UI-D01 to UI-D06 and UI-C01 to UI-C03](../../../docs/04-view-design.md)
- [API contract](../../../app/shared/contract.ts) and [API client](../../../app/web/src/api.ts)

Golden rule (D-86): the canvases are the source of what is built. If a document and a canvas disagree, follow the canvas and tell the owner.

## 4) Files you may touch and files you may NOT

You may touch only:

- `app/web/medico.html` and the new doctor pages: `medico-consultas.html`, `medico-consulta.html`, `medico-expediente.html`, `medico-recetas.html`, `medico-receta.html`, `medico-perfil.html`, `medico-solicitudes.html`, `medico-solicitud.html` (all in `app/web/`).
- The access pages: `app/web/login.html`, `crear-cuenta.html`, `solo-red.html`, `publico.html`.
- `app/web/src/medico/**` and `app/web/src/acceso/**` (create as many `.ts` files and folders as you need there).

Do NOT touch (they change only by a reviewed PR of the owner):

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts`, `app/vite.config.ts`, `app/package.json`, `espanol/DB/**`, and the English documents in `docs/`.
- Pages and folders of other blocks: `index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html` and the new patient pages such as `receta.html` (block 1); `recepcion.html`, `caja.html` and their new pages (block 3); `admin.html` and its new pages (block 4).
- Any new npm library. The stack is HTML + Tailwind CSS v4 + TypeScript (D-85).

Things you ask the owner in your PR description or in the chat. Never do them yourself:

- Add each new page to `app/vite.config.ts` (otherwise `npm run build` does not include it).
- The doctor header and menu links (`Agenda`, `Consultas`, `Recetas`, `Solicitudes de cancelación`, `Mi perfil`, `Cerrar sesión`) and the login link in `app/web/src/ui/layout.ts`.
- Switch the stage badge of each finished page to `Final` (`FINAL_PAGES` in `layout.ts`).
- A new API field or route: open an issue or write in the chat with the screen, the field, and an example. The owner updates `contract.ts` and the mocks. You never edit server files.

## 5) Step by step

Language: text the person sees is in Spanish; code, names, and code comments are in English. The first line of every new `.ts` file is `// Owner: team front-2 (doctor and access). Other teams change this file only through a reviewed PR.`

### 5.1 Prepare

1. Install Node.js 20 or newer (LTS) and Git.
2. Follow [setup-demo.md](../setup-demo.md) and use the commands of sections 6 and 7 below.
3. Open `http://localhost:5173/medico.html`. You see the provisional agenda of the second submission. It is your starting point.
4. Open the two canvases and read their pages one by one (section 3).
5. Keep `USE_MOCKS=true` in `app/.env` until the owner announces a module is live.

Build one page at a time. Each page has its own folder with `main.ts`, `state.ts`, `view.ts`, `errors.ts` and `components/`, as in [front-quality.md](../front-quality.md); for your block the folder is inside `src/medico/` or `src/acceso/`, so the shell loads, for example, `<script type="module" src="/src/medico/consulta/main.ts"></script>` or `/src/acceso/login/main.ts`. For the doctor pages, reuse what already exists in `src/medico/` (filters, error titles, state handling) instead of copying it.

### 5.2 Visual design ("Clínica blanca")

Mandatory rules (see the board "Sistema de diseño «Clínica blanca» v0.1" of the canvas "Paciente"):

- White background, mint only for actions and the current place, amber only as urgency text, dark red for errors, doc-ref purple only for prescription references.
- No cards, shadows, gradients, or emoji. Times in 12-hour format (`9:00 a. m.`). Amounts like `$850.00 MXN`. Long help texts go under `Leer más` / `Leer menos`.
- Use the Tailwind theme tokens of `style.css`, never hex values in TypeScript.
- Labels on every field, `fieldset` and `legend` for groups, errors linked with `aria-describedby`, visible focus, 320 px.

### 5.3 The autosave of the consultation (UI-D02 · Consulta)

This is the behavior to reproduce (D-30, RN-45; SPEC-002). Read these rules before you write code. Compare each state with the example states of the board "UI-D02 · Consulta".

1. The consultation in progress is the prescription in its in-progress state. It is saved on the server while the doctor writes. It is not a draft prescription: it is not issued, not sent, the patient does not see it, and the cashier does not see it. Only the assigned doctor sees it.
2. The screen holds a `revision` number given by the server. Every save sends the fields and the last revision the screen knows. The server answers with the new revision. The route and the field names come from the contract the owner publishes in M5; do not invent them.
3. Saving starts by itself a few seconds after the doctor stops typing (about 3 seconds). The button `Guardar ahora` saves immediately.
4. A save indicator is always visible and announced with `aria-live="polite"` (one live element created once in `main.ts`). These are its states and the exact texts:
   - Saved: `Guardado a las 10:41 a. m.` (the real time, in 12-hour format, from the server answer) with `Se guarda en el servidor mientras escribe.`
   - Unsaved changes: `Cambios sin guardar` with `Se guardarán en unos segundos.`
   - Saving: `Guardando…`
   - Failed: `No se pudo guardar`, with the text `Sus cambios siguen en esta pantalla. Intente de nuevo; mientras tanto no puede cerrar la consulta.` and the button `Intentar de nuevo`.
   - Revision conflict: `No se guardó: hay una versión más reciente`, with the canvas text: the consultation was saved at that time in another tab or device, nothing was overwritten, and the doctor should copy what they wrote before loading the latest version, because what they wrote here was not saved and will be replaced. The button is `Cargar la versión más reciente`. Never overwrite silently.
   - Rejected outside the network: see point 5.
5. A save rejected because the computer left the hospital network (`OUTSIDE_HOSPITAL_NETWORK`) shows `No se pudo guardar. Disponible solo desde la red del hospital`, the text asking to reconnect to the hospital network, and `Intentar de nuevo`. The closure stays blocked and nothing is shown that was not already on screen.
6. The button `Cerrar consulta y emitir receta` is marked `aria-disabled="true"` (not `disabled`, so it keeps the focus) while a save is pending or failed, after a conflict, outside the network, or while `Diagnóstico`, `Tratamiento` or `Resultado de la consulta` is empty. The reason is written next to the button and linked with `aria-describedby`, with the canvas texts: `Para cerrar, complete: …` (the missing fields), `Para cerrar, cargue la versión más reciente.`, `Para cerrar, vuelva a la red del hospital y guarde.`, `Para cerrar, el último cambio debe estar guardado.` If the doctor presses it with missing fields, the screen shows the required-field errors and moves focus to the first one; if the last change is not saved, it shows the reason and does not close.
7. Closure is explicit and atomic. The screen asks for confirmation (`¿Cerrar la consulta y emitir la receta?`), sends one closure request, and waits. If it succeeds, the screen shows the issued prescription read-only with its download. If it fails, the consultation stays open and nothing changes. Never mark it closed before the server answers.
8. `No se pudo completar` opens a dialog with `Motivo administrativo (obligatorio)` (no clinical data) and `Atención brindada (obligatorio)`: `Sin atención` or `Atención parcial`. After sending, the appointment shows `Atención incompleta` and no prescription is issued (D-81).
9. If the doctor leaves with changes not saved, the dialog `¿Salir con cambios sin guardar?` appears with `Quedarme en la consulta` and `Salir sin guardar`. Also use the browser warning when the tab is closed.
10. If the two hours ended, the screen shows `Consulta por cerrar.` with the limit (24 hours after the start). If the limit passed, the consultation is incomplete and the screen is read-only with that explanation (D-57).
11. Test every state with the mocks. Ask the owner how to force each mock answer (failed, conflict, network-only) in M5; until then, build the states from the types and test them with a temporary change in your own code that you undo before the commit.

### 5.4 Order of work

Follow the order of the owner's modules. Start each module with the mocks. When the owner announces the module is live, set `USE_MOCKS=false` locally only if the owner tells you how (see [app/README.md](../../../app/README.md)), and test again.

1. **M1 Identity** (access screens, SPEC-009 and SPEC-004).
   1. Build `solo-red.html` (UI-C03) first: it is a small screen and the doctor pages reuse its component.
   2. Build `login.html` (UI-C01) with all failure states. Until M1 is live, the owner keeps demo actors (D-87): the screen can call the mock login the owner publishes; do not store a password or a token in the browser yourself.
   3. Build `publico.html` (the public home), with the specialties from `api.specialties()` (section 2.2).
   4. In the doctor pages, replace the demo doctor selector with the signed-in doctor when the owner announces it. `Cerrar sesión` lives in the owner's header; test that it works from every doctor page and tell the owner if it does not.
2. **M2 People, records and schedules** (SPEC-010, SPEC-008, SPEC-011).
   1. Build `crear-cuenta.html` (UI-C02) with its three sections and the "Active su cuenta" flow.
   2. Build `medico-perfil.html` (UI-D05): data and schedule table. The contact edit and the password change use M1 routes (SPEC-009); build them with the M1 mocks.
   3. Show the schedule exactly as returned by the server; never compute it.
3. **M3 Payment and appointment lifecycle** (cancellation requests, SPEC-014).
   1. Build `medico-solicitudes.html` (UI-D06) and `medico-solicitud.html`.
   2. Test the error "the consultation already started": the request is not sent and nothing changes.
4. **M4 Check-in and no-shows** (arrival state, SPEC-005).
   1. Extend `medico.html` (UI-D01) with the arrival states. The route `GET /api/staff/doctor-agenda` already exists with mock data; the owner extends its contract.
   2. Build `medico-consultas.html` (UI-D02 · Consultas) with filters, today and earlier sections, and `Iniciar consulta` only when the arrival is recorded.
5. **M5 Consultation, prescription and follow-up** (SPEC-002, SPEC-006 and the D-30 behavior).
   1. Finish `medico.html`: `Hoy` and `Semana`, `En curso`, `Por cerrar`, `Sin costo`, the notice of the consultation to close, and the legend of states.
   2. Build `medico-consulta.html` following section 5.3.
   3. Build `medico-expediente.html` (UI-D03) and `medico-recetas.html` / `medico-receta.html` (UI-D04).
   4. Test closure, incomplete declaration, conflict, failed save and network-only state.
6. **M6 Services**: when the owner announces it, show the service results in the consultation and the record with real data.
7. **M9 Security** (end): when the owner announces it, test that every page shows the network-only state and nothing clinical when the server rejects the request.

Mark each screen in your PR description with its UI id and the stage you request (`Final`).

## 6) How to test

```bash
cd app
npm install
cp .env.example .env
npm run dev
```

On Windows PowerShell use `Copy-Item .env.example .env` instead of `cp`.

- Development pages (live reload): `http://localhost:5173/medico.html`, `.../medico-consultas.html`, `.../medico-consulta.html`, `.../login.html`, and so on.
- API check: `http://localhost:5173/api/health` must answer `{"ok":true,"db":"mock"}`.
- Built demo: stop `npm run dev` (Ctrl+C), then `npm run build` and `npm start`, and open `http://localhost:3000`. A new page appears there only after the owner adds it to `vite.config.ts`.

Mandatory checks before every Pull Request:

```bash
cd app
npm run typecheck
npm run build
```

Both must finish without errors.

For every screen test by hand:

1. Happy path with mock data.
2. Every example state of its canvas page listed in section 2, including empty, error, and network-only (`OUTSIDE_HOSPITAL_NETWORK`).
3. Keyboard only: Tab, Shift+Tab, Enter, Escape closes dialogs and returns focus to the button that opened them.
4. 320 px wide and desktop. Attach both screenshots to the PR.
5. Compare it with its canvas page: texts, order, and states.

At the end, everyone runs the full-system tests and the rehearsal. You present your part: login, the doctor's day (agenda, consultation with autosave, closure, prescription, cancellation request, profile).

## 7) Git for your branch

General rules: [Git for beginners](../README.md), section 4. Never commit to `main`. Never use `--force` or `rebase`. Never use `git add -A` or `git add .`. Never commit `.env`, `node_modules`, or `dist`.

First time (after the owner announces that the branch exists; if `git switch` says the branch does not exist, ask the owner and do not create it):

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git fetch origin
git switch final-2-medico-acceso
```

Before starting each day:

```bash
git switch final-2-medico-acceso
git fetch origin
git merge origin/main
```

Save your work (small commits, message in Spanish, only your files):

```bash
git status
git add app/web/medico.html app/web/medico-consultas.html app/web/medico-consulta.html app/web/medico-expediente.html app/web/medico-recetas.html app/web/medico-receta.html app/web/medico-perfil.html app/web/medico-solicitudes.html app/web/medico-solicitud.html
git add app/web/login.html app/web/crear-cuenta.html app/web/solo-red.html app/web/publico.html
git add app/web/src/medico app/web/src/acceso
git commit -m "Agregar la pantalla de consulta con guardado automático"
git push -u origin final-2-medico-acceso
```

If a `git add` says a file does not exist yet, remove that file from the command and run it again.

If the merge reports conflicts, keep both changes, run `npm run typecheck` and `npm run build`, and ask the owner if something breaks. Never force anything.

Pull Request:

1. On GitHub open a PR from `final-2-medico-acceso` into `main`.
2. In the description write: which screens (UI ids) are finished and the stage you request for each, the pages to add to `vite.config.ts`, the menu links to add to `layout.ts`, the API needs, how you tested, the output of `npm run typecheck` and `npm run build`, and screenshots (desktop and 320 px).
3. Ask another teammate to review it.
4. Merge only when `npm run typecheck` and `npm run build` pass and the review is approved.

## 8) If you use AI

Rules:

- Give the chatbot the prompt below and the files it must read. If it cannot read files, paste the content of each one.
- Reject any code that touches files outside the list of section 4 or adds libraries.
- Test everything yourself in the browser. The AI does not decide business rules: they come from the canvas, this file, and the documents.
- Work on one screen at a time. Do not ask for the whole block in one message.

Ready-to-paste prompt (replace the text between angle brackets):

```text
You are my assistant for building a screen of a school project (Hospital Callejas): <SCREEN, for example UI-D02 Consulta, canvas "Médico", page "Agenda y consulta · 3 · Consulta">.
First read these files completely, in this order:
0. teammates/tasks/front-quality.md (mandatory: follow all of its rules and its prompt, no exceptions)
1. teammates/tasks/final/block-2-doctor-access.md (or its Spanish version, espanol/teammates/tasks/final/block-2-doctor-access.md)
2. app/shared/contract.ts
3. app/web/src/api.ts
4. app/web/src/shared/session.ts
5. app/web/src/ui/layout.ts, app/web/src/ui/dom.ts, app/web/src/ui/format.ts and app/web/src/style.css
6. app/web/medico.html and the files of app/web/src/medico/
7. The canvas page I paste or describe: <paste the page text or a screenshot>

Stack: HTML + Tailwind CSS v4 + TypeScript. Forbidden: React, Vue, Angular, Bootstrap, jQuery, and any new npm dependency.

You may only modify or create these files:
- The HTML shells of my block in app/web/ (medico.html, medico-*.html, login.html, crear-cuenta.html, solo-red.html, publico.html; bare shell only: head, <div id="app"></div> and one <script type="module" src="/src/medico/<page>/main.ts"> or "/src/acceso/<page>/main.ts"; never markup, inline script, style= or on* attributes in the HTML).
- app/web/src/medico/** and app/web/src/acceso/**.

Modifying any other file is forbidden: app/server, app/shared/contract.ts, app/web/src/api.ts, app/web/src/ui, app/web/src/style.css, app/web/src/shared/session.ts, app/vite.config.ts, package.json, docs, and the pages of other teams. If you think a change outside that list is needed (a new route, a new field, a page in vite.config.ts, a menu link), tell me and do not do it.

Rules:
- Build the whole UI in TypeScript with el() (never innerHTML), strict types (no any, no @ts-ignore), and follow the 14 rules of front-quality.md. Check your code against them before answering.
- Use only the client app/web/src/api.ts. Do not call fetch directly. Do not invent endpoints, fields, error codes, or texts: use only what the contract, the canvas page, and the task file say.
- Text the person sees is in Spanish; code, names, and comments are in English.
- Show times, dates and money only with the helpers of ui/format.ts.
- Follow the "Clínica blanca" design (no cards, shadows, gradients, or emoji).
- For the consultation screen, implement the autosave exactly as section 5.3 of the task file says: revision check, every save state with its exact text, closure blocked (aria-disabled, with its reason) while a save is pending or failed, explicit atomic closure, and the exit warning.
- Never store a password, a token, or clinical data in localStorage or sessionStorage.
- First line of every new .ts file: // Owner: team front-2 (doctor and access). Other teams change this file only through a reviewed PR.

After each change, run in the app folder:
  npm run typecheck
  npm run build
and show me the complete output of both commands. If they fail, fix it and run them again. Do not say something works if you did not run it.
Finish by listing exactly which files you modified and which changes the owner must make (vite.config.ts, layout.ts, contract).
```

Claude Code tools (only if you use Claude Code on a paid plan; they may not be available on your plan):

- Advisor ([documentation](https://code.claude.com/docs/en/advisor)): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when it is stuck, and before saying it is done. It is experimental and counts toward your plan limits.
- `/code-review` reviews your current changes before the PR.
- Pull Requests with Claude Ship ([announcement](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` pushes, opens the Pull Request, reviews it, and works on feedback. It was announced for Team and Enterprise plans; your plan may not have it. If not, open the PR by hand as in section 7.
- Codebase scan with Claude Security ([documentation](https://code.claude.com/docs/en/claude-security)): run `/claude-security scan my branch` before opening the PR. It needs a paid plan, uses many tokens, and never applies patches automatically.
- With a free chatbot: paste the ready prompt and the files, one screen at a time.

## 9) Common mistakes

- Testing on `localhost:3000` during development. The live-reload pages are on `http://localhost:5173/...`; port 3000 serves pages only after `npm run build` and `npm start`.
- Creating a new page and forgetting that it is not in `vite.config.ts`: it works in `npm run dev` but disappears in `npm run build`. Ask the owner.
- Naming a new doctor page without the `medico-` prefix: `receta.html` is block 1's patient prescription, and two blocks must never create the same file.
- Editing `layout.ts`, `api.ts`, or `contract.ts` "just to make it work". Ask the owner instead.
- Showing the time with `new Date(...).getHours()`. Use `formatTime` from `ui/format.ts`.
- Overwriting the doctor's text when a save conflict arrives. Never replace what the doctor typed without the doctor pressing `Cargar la versión más reciente`.
- Enabling `Cerrar consulta y emitir receta` while a save is pending or has failed.
- Showing the consultation in progress as a "borrador" or "receta" before closure. It is `Receta en curso` and nobody else sees it.
- Showing clinical data when the answer is `OUTSIDE_HOSPITAL_NETWORK`. Replace the content with the network-only state.
- Telling the person whether an e-mail or identifier exists. Use the same message as for a wrong password.
- Writing a doctor action that cancels an appointment or registers an arrival. The doctor only sends a request and never registers arrivals (D-43, D-36).
- Editing a prescription or the record after closure. They are read-only.
- Copying the canvas HTML. The canvases are references; the final code follows [front-quality.md](../front-quality.md).
- Forgetting to ask the owner for the stage badge change (`Final`) in the PR.
