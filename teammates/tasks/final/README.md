# Final submission: shared team guide

Read this file once, fully. After that, open only your own block file (section 2). For step-by-step Git from zero, use the [beginner guide](../README.md).

Project: Hospital Callejas web system, Databases course. The final submission is the complete system described in `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`. The date will be announced later.

## 1. What changes from the second submission

The second submission (2026-12-01) already exists and works:

- The full Spanish database (`espanol/DB`, 49 tables).
- The server and API for booking a consultation and for the read-only staff views.
- A demo front where only **Agendar consulta** is at the **Final** stage. Every other screen is **Provisional**.

Each page shows a stage badge next to the hospital name (`Provisional` or `Final`). The badge is controlled by `FINAL_PAGES` in `app/web/src/ui/layout.ts`, a file owned by the project owner.

For the final submission:

1. Every Provisional screen is redone to become Final, matching the Claude Design canvas of its role (D-86). The canvas is the source of truth for what each screen shows. If it seems to contradict a confirmed decision (D-*), do not choose: tell the owner. Purple text with a dashed underline in a canvas marks a pending project note (P-…) and is not built.
2. The project owner builds ALL of the database, server, API and security, module by module, following [plans/2026-12-01-post-entrega-plan.md](../../../plans/2026-12-01-post-entrega-plan.md).
3. The team (4 people) builds the final front end and the final documentation in 4 blocks.
4. When a screen is finished, its badge is switched to Final with a request to the owner (section 4).

### The six canvases (anyone with the link can open them)

| Canvas | Link |
| --- | --- |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs |
| Paciente | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW |
| Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu |
| Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL |

Each canvas page has a name in the canvas page list (for example `Citas · 1 · Citas`) and a board title (for example `UI-P05 · Citas y detalle`). Your block file quotes them exactly. Open each page and compare it with your screen before calling anything done.

## 2. The four blocks and the owner's part

| Block | Branch | Scope | Canvases | File |
| --- | --- | --- | --- | --- |
| 1. Patient front end | `final-1-paciente` | All pages of the Paciente canvas | Paciente | [block-1-patient.md](block-1-patient.md) |
| 2. Doctor front end and access | `final-2-medico-acceso` | Agenda, consultation with autosave, prescription, medical record, cancellation requests, my profile; sign in, create account, hospital-network only, public home | Médico and Acceso al sistema | [block-2-doctor-access.md](block-2-doctor-access.md) |
| 3. Reception and cashier front end | `final-3-recepcion-caja` | All pages of Recepción and of Caja | Recepción and Caja | [block-3-reception-cashier.md](block-3-reception-cashier.md) |
| 4. Administration front end and final documentation | `final-4-admin-docs` | All pages of Administración; reconcile the documents with what was built; update the use-case and sequence diagrams | Administración | [block-4-admin-docs.md](block-4-admin-docs.md) |
| Project owner | own branches | All of the database, server, API and security, module by module | not applicable | not applicable |

The owner creates the four branches from `main`. Do not create them yourself.

Current handoff (2026-12-08): [handoff-2026-12-08-pr51-and-style.md](../handoff-2026-12-08-pr51-and-style.md) explains how PR 51 is reworked, which numbers and files are reserved for the owner, and the order in which the front gets the look of the canvases.

### 2.1 Block 1 in detail: the patient according to the canvas and to what booking already is

Agendar consulta is already Final from the second submission (`agendar.html`, steps 1 and 2). Use it as the reference for quality and style. The rest of the booking flow is the receipt: `comprobante.html` is still Provisional.

The Paciente canvas has 17 screens in four sections (Inicio, Agendar, Citas, Servicios) plus the `Sistema de diseño` reference page. Each canvas page has two names: its name in the canvas page list (for example `Citas · 1 · Citas`) and the title of its board (for example `UI-P05 · Citas y detalle`). This table gives both and is the full map. A file marked "new" is a suggested name for a page that does not exist yet; an existing file is edited.

| Page in the canvas list | Board title | HTML file | State today | API module |
| --- | --- | --- | --- | --- |
| `Inicio · 1 · Inicio` | `UI-P01 · Inicio del paciente` | `index.html` | Provisional | M1, M2, M3, M5 |
| `Inicio · 2 · Mis datos` | `UI-P02 · Mis datos` | `mis-datos.html` (new) | to create | M2 (e-mail and password: M1) |
| `Inicio · 3 · Mis menores` | `UI-P12 · Mis menores` | `menores.html` (new) | to create | M2 |
| `Inicio · 4 · Información del menor` | `UI-P12 · Información del menor` | `menor.html` (new) | to create | M2 |
| `Agendar · 1 · Persona, médico y horario` | `UI-P03 · Persona, médico y horario` | `agendar.html` | Final (already done) | only check against the canvas; session (M1) and follow-up mode (M5) |
| `Agendar · 2 · Revisión` | `UI-P03 · Revisión` | `agendar.html` | Final (already done) | only check against the canvas |
| `Agendar · 3 · Comprobante y pago` | `UI-P04 · Comprobante y pago en línea (simulado)` | `comprobante.html` | Provisional | M3 |
| `Citas · 1 · Citas` | `UI-P05 · Citas y detalle` | `mis-citas.html` | Provisional | M3 |
| `Citas · 2 · Receta` | `UI-P05 · Receta emitida` | `receta.html` (new) | to create | M5 |
| `Citas · 3 · Confirmar cancelación` | `UI-P06 · Confirmar cancelación` | `cancelar.html` (new) | to create | M3 |
| `Citas · 4 · Seguimiento de reembolsos` | `UI-P08 · Seguimiento de reembolsos` | `reembolsos.html` (new) | to create | M3 |
| `Citas · 5 · Consulta incompleta` | `UI-P13 · Consulta incompleta` | `consulta-incompleta.html` (new) | to create | M5 |
| `Servicios · 1 · Persona y servicios` | `UI-P10 · Persona y servicios` | `servicios.html` (new; one page with three steps and the receipt) | to create | M6 |
| `Servicios · 2 · Fecha y horario` | `UI-P10 · Fecha y horario` | `servicios.html` | to create | M6 |
| `Servicios · 3 · Revisión y pago` | `UI-P10 · Revisión y pago` | `servicios.html` | to create | M6 |
| `Servicios · 4 · Comprobante` | `UI-P10 · Comprobante de compra` | `servicios.html` | to create | M6 |
| `Servicios · 5 · Servicios` | `UI-P11 · Servicios` | `mis-servicios.html` (new) | to create | M6 |
| `Sistema de diseño` | `Sistema de diseño «Clínica blanca» v0.1` | not a page | visual reference | not applicable |

Patient rules the canvas makes clear and that you must respect:

- The patient navigation bar is: Inicio, Agendar consulta, Citas, Servicios, Mis menores (only when the patient has linked minors), Mis datos, and on the right "Cerrar sesión (Lucía Hernández)" with the person's name. Today `layout.ts` shows only Inicio, Agendar consulta and Mis citas: ask the owner for the change (section 4).
- Agendar consulta has two steps and then the receipt: "Paso 1 de 2" (Persona, médico y horario), "Paso 2 de 2" (Revisión), then the receipt with folio, línea de captura (20 digits, shown in groups of four, with a copy button) and a payment deadline 8 hours after booking.
- The receipt has five states you must be able to show: por pagar (with the deadline time), pago no completado (no charge, the appointment stays booked pending payment), pagada, vencida (cancelled for non-payment, with "Agendar una nueva cita") and free follow-up appointment (no línea de captura, born paid).
- A minor who has turned 18 shows the notice "Ya cumplió 18 años: debe crear su propia cuenta" with "Leer más / Leer menos", and booking for that person is no longer possible.
- A free follow-up appointment has no línea de captura and no refund when cancelled.
- From the appointment start time, online cancellation is no longer possible ("No se puede cancelar: la cita empezó…").
- A prescription is visible only to its patient or to the minor's guardian; otherwise "Receta no disponible" appears.
- In Servicios several services are bought at once, in three steps (person and services, date and time, review and payment) plus the receipt, with one single `SRV-` folio. Services are paid in the same step they are booked, and they are never cancelled or refunded (D-78, D-83).
- Every payment and every refund is simulated (D-38). The screen says "Pago de demostración académica: no se realiza ningún cargo real."
- Sample data: all fictional.

## 3. How the team receives each API module

The owner builds the database and the API in modules, in this order:

| Module | What it does |
| --- | --- |
| M0 | Shared foundation (folios, errors, locks, roles) |
| M1 | Identity: login and sessions (D-87: demo actors until login exists; D-88: Argon2id) |
| M2 | People, records and schedules |
| M3 | Payment and appointment lifecycle (cancellations and refunds, D-75) |
| M4 | Check-in and no-shows |
| M5 | Consultation, prescription and follow-up |
| M6 | Services |
| M7 | Cashier |
| M8 | Administration |
| M9 | Security |

Specifications: SPEC-009 to SPEC-021 in [specs/](../../../specs/).

For each module the owner delivers twice:

1. **First the contract with mock data.** The owner publishes the types in `app/shared/contract.ts` and the routes, answering sample data with `USE_MOCKS=true`. Your front end moves forward without waiting.
2. **Then the real module**, with stored procedures in SQL Server.

How you work:

1. Always work with `USE_MOCKS=true` in your `app/.env` until the owner announces that the module is live.
2. When the owner announces it, run `git fetch origin` and `git merge origin/main`, then test your screen again.
3. To use the real database, set `USE_MOCKS=false` in `app/.env` and follow [app/README.md](../../../app/README.md). To go back to mock data, set `USE_MOCKS=true` again. Never commit `app/.env`.
4. If a field or route is missing, do not edit the server: ask for it (section 4).

Set up your computer: [setup-demo.md](../setup-demo.md). Run every `npm` command inside the `app/` folder. Development: `npm run dev` (port 5173). Demo: `npm run build` and `npm start` (port 3000).

## 4. Who owns what and how to request changes

| Files | Owner |
| --- | --- |
| `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts` | project owner |
| `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts` | project owner |
| `app/vite.config.ts`, `app/package.json`, `espanol/DB/**` | project owner |
| English sources in `docs/` | project owner |
| `app/web/index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html` and new patient pages; folders `app/web/src/inicio/**`, `agendar/**`, `comprobante/**`, `mis-citas/**` and one new folder per new patient page (for example `app/web/src/mis-datos/**`) | block 1 |
| `app/web/medico.html` and new doctor pages, with `app/web/src/medico/**`; access pages (`login.html`, `crear-cuenta.html`, `solo-red.html`, `publico.html`) with `app/web/src/acceso/**` or one folder per access page | block 2 |
| `app/web/recepcion.html`, `caja.html` and new reception and cashier pages, with `app/web/src/recepcion/**` and `caja/**` | block 3 |
| `app/web/admin.html` and new administration pages, with `app/web/src/admin/**`; the Spanish documents and diagram files it updates | block 4 |

Page names. Every page lives in the same folder (`app/web/`) and is one build entry, so each file name belongs to one block only. Block 1 keeps the patient names of section 2.1 (including `receta.html` and `servicios.html`). A block that needs one of those names puts its role first: block 2 uses `medico-receta.html` for `UI-D04 · Receta`, block 3 uses `recepcion-servicios.html` for `UI-R07` (Compra de servicios) and block 4 uses `admin-servicios.html` for its services catalog. This rule wins over any other name in a block file. Before you create a page, search `app/web/` and the four block files for its name.

How to ask for a change in an owner file. Write the request in the description of your Pull Request, as a list in this format:

```text
Requests to the owner
- vite.config.ts: add the page mis-datos.html (build entry).
- layout.ts, navigation: add the link "Mis datos" -> /mis-datos.html.
- layout.ts, FINAL_PAGES: mark /mis-datos.html as Final.
- API: the Mis datos screen needs the field "telefono" (example "55 1234 5678"), which the API does not return.
```

Rules:

1. New pages: every new page is added to `app/vite.config.ts` and its link to the menu in `layout.ts`. The owner does it; you ask.
2. Stage badge: when a screen meets all its criteria and was tested, you ask for it to be added to `FINAL_PAGES`. Do not mark it yourself.
3. New API field or route: ask with an issue or in the team chat. Name the screen, the field and an example value. Never edit server files.
4. If you need to change a file that is not yours, stop and ask. Do not touch it "just a little".

## 5. Git and Pull Requests, in short

The full beginner guide is [../README.md](../README.md). Summary:

1. Work only on your branch (`final-N-...`). Never on `main`.
2. Make small commits, with a message in Spanish that says which screen you touched.
3. Before opening the Pull Request: `git fetch origin` and `git merge origin/main`. Do not use `rebase` or `push --force`.
4. From the `app/` folder, run `npm run typecheck` and `npm run build`. Both must pass. Paste the output in the PR description.
5. Open a Pull Request to `main`. Another teammate reviews it before it is merged.
6. Never commit `.env`, `node_modules` or `dist`.
7. Mandatory front-end quality rules: [front-quality.md](../front-quality.md) (bare HTML shells, UI in TypeScript modules, `el()` helper, no `innerHTML`, `any` or `fetch` outside `api.ts`, Tailwind theme tokens, labels and `fieldset`, works at 320 px, keyboard usable).
8. Stack (D-85): Node.js, TypeScript, Express, `mssql`; HTML, Tailwind v4, TypeScript and Vite. Do not add new dependencies.
9. Screen text is in Spanish. Code, identifiers and comments are in English.

## 6. AI use and Claude Code tools

If you use a free chatbot: paste the ready prompt from your block file, together with the files it asks for. Check what it generates before saving it; AI makes mistakes.

If you have Claude Code, these tools help (they are optional):

- **Advisor** (https://code.claude.com/docs/en/advisor): type `/advisor opus` to get a second opinion from a stronger model while you work.
- **/code-review**: run it before opening the Pull Request. It reviews your diff and reports bugs.
- **Claude Ship** (https://claude.com/resources/articles/introducing-claude-ship): `/ship` commits, opens the PR and watches the results. Team or Enterprise plans only.
- **Claude Security** (https://code.claude.com/docs/en/claude-security): `/claude-security scan my branch` looks for security flaws in your branch. It needs a paid plan and uses many tokens.

Rules for any AI:

1. It must read `front-quality.md` and the pages of your canvas before writing code.
   It never pastes the canvas HTML or CSS: the canvas is only a visual reference (rule 11 of `front-quality.md`).
2. It must not touch files outside your block or add dependencies.
3. It must give you the output of `npm run typecheck` and `npm run build`.
4. You understand and can explain every file you commit. Everyone presents their own part.

## 7. Checklist before the final presentation

Each person:

- [ ] All my screens match the pages of my canvas (titles and content).
- [ ] I tested each screen with mock data (`USE_MOCKS=true`) and with the real database (`USE_MOCKS=false`) once the module was live.
- [ ] I covered the empty, loading, error and no-permission states of each screen.
- [ ] It works at 320 px width and with the keyboard.
- [ ] `npm run typecheck` and `npm run build` pass.
- [ ] My Pull Request was reviewed by another teammate and merged into `main`.
- [ ] The owner marked my screens as Final.
- [ ] No real data or passwords remain in the code.

The whole team:

- [ ] Full-system tests, role to role (the patient books and pays, reception registers the arrival, the doctor attends, the cashier collects, administration reviews).
- [ ] A full rehearsal on the laptop that will be used to present.
- [ ] Each person presents their part and can answer how it works.
- [ ] Block 4: the documents and diagrams reflect the whole system.
