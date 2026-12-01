# Block 4: administration front and final documentation

> **Mandatory before writing code: read [front-quality.md](../front-quality.md).** The HTML is only a shell and the whole UI is built in typed TypeScript modules. A PR that breaks that guide is not merged.

## 1. Summary

- What you do: (a) the 11 screens of the "Administración" canvas in their Final version; (b) reconcile the documents with what was built (section 3 of [plans/2026-11-30-artifact-alignment.md](../../../plans/2026-11-30-artifact-alignment.md), 82 items, in the Spanish files); (c) update the use-case and sequence diagrams to the whole system.
- Your branch: `final-4-admin-docs` (the owner creates it from `main`; it does not exist on `origin` until the owner creates it).
- Context: Hospital Callejas web system, Databases course. The second submission (2026-12-01) shipped the full Spanish database (`espanol/DB`, 49 tables), the server and API for booking plus read-only staff views, and a demo front where only "Agendar consulta" is Final. Every other screen is Provisional: a stage badge next to the hospital name says so (`FINAL_PAGES` in [layout.ts](../../../app/web/src/ui/layout.ts), an owner file).
- The FINAL submission (date to be announced) is the complete system of `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`.
- What you depend on:
  - The owner builds all of the database, server, API and security, module by module, per [plans/2026-12-01-post-entrega-plan.md](../../../plans/2026-12-01-post-entrega-plan.md): M0 shared foundation, M1 identity, M2 people, records and schedules, M3 payment and appointment lifecycle, M4 check-in and no-shows, M5 consultation, prescription and follow-up, M6 services, M7 cashier, M8 administration, M9 security.
  - For each module the owner first publishes the API contract (types in `app/shared/contract.ts` and routes) WITH mock data (`USE_MOCKS=true`), so the front never waits. The real procedures come after.
  - Your main API module is M8 (administration: catalogs, review queue, logs and records). The reception accounts of "Usuarios y empleados" belong to M1. Your screens also read data from M2 to M7.
  - The diagrams and the document reconciliation are done on top of what the other three blocks build; you can start with what exists and finish when their PRs land.
- Who depends on you: nobody in code. Your documentation and diagrams are what is handed in on paper on the final day. The owner (with the owner's agent) writes the English sources and runs `trace_check` when merging; you work only on the Spanish files.
- At the end, everyone runs full-system tests and a rehearsal; each person presents their part.

## 2. What you deliver

Each screen ends with its stage badge on **Final**: ask for it in your PR description using the "Requests to the owner" format of section 4 of the [README](README.md) (the badge is switched in `layout.ts`, which belongs to the owner).

### 2.1 Screens ("Administración" canvas)

For all screens:

- [ ] HTML shell with no inline styles or scripts, UI in TypeScript with `el()`, no `innerHTML`, no `any`, no `fetch` outside `api.ts` (per [front-quality.md](../front-quality.md)).
- [ ] The canvas menu: Inicio, Sección de revisión, Expedientes del hospital, Usuarios, Catálogos, Farmacia, Servicios, Incidencias de servicios, Bitácoras. The menu comes from `layout.ts` (owner): you do not build it; you ask for its links in your PR.
- [ ] Header with the administrator's name and identifier (ADM-00001 in the canvas) and "Cerrar sesión": it also comes from `layout.ts`; you ask for it in your PR. "Cerrar sesión" uses the function the owner adds to `api.ts` (M1).
- [ ] Loading, empty and error states with "Intentar de nuevo".
- [ ] "Disponible solo desde la red del hospital" state: one component in `app/web/src/admin/components/` used by all your pages. When the server answers `OUTSIDE_HOSPITAL_NETWORK`, it shows that title, the two canvas paragraphs and "Intentar de nuevo" (ADM-16). Nothing already saved is lost.
- [ ] Usable at 320 px wide and with the keyboard.

Per screen (canvas page title, UI id and file; every new page starts with `admin-` so it never clashes with another block, page-name rule of the [README](README.md)):

- [ ] **"Inicio y revisión · 1 · Inicio"** (UI-A01, Inicio del administrador), `admin.html` (exists): "Pendientes de revisión" with the items and the "Ir a la sección de revisión" button; empty state "No hay solicitudes por revisar"; "Resumen administrativo (propuesta)" with eight read-only figure cards that link to their screen (ADM-33); the note that the review section has only two request types. The count matches the listed items (ADM-30).
- [ ] **"Inicio y revisión · 2 · Sección de revisión"** (UI-A08), `admin-revision.html`: type filter (Todos, Anulaciones de venta, Incidencias y revisiones de servicios), count, list of sale-void requests with "Revisar", list of incidents and reviews with "Ver en Incidencias de servicios", decision dialog with "Motivo (obligatorio)" and "Registrar revisión", empty state. The decision is saved with your name and the time.
- [ ] **"Inicio y revisión · 3 · Anulación de venta"** (UI-A08, Solicitud de anulación de venta), `admin-anulacion.html?folio=` (the contract defines the parameter): sale data (folio, date, customer, items, total), request data (requester, reason, evidence, status), "Aprobar anulación" and "Rechazar solicitud" buttons with a mandatory reason, and the recorded decision. The sale is never modified.
- [ ] **"Inicio y revisión · 4 · Expedientes del hospital"** (UI-A09), `admin-expedientes.html`: search by name, folio or e-mail; record-type filter (Pacientes, Clientes sin cuenta, Citas, Recetas, Servicios y resultados, Pagos, Ventas); read-only, no buttons that change data. It shows closed consultations, prescriptions and results (UI-A09); a consultation in progress appears only as "Consulta en curso — visible solo para el médico asignado", with no content, and the autosaved content of an incomplete consultation is not shown either (D-30, D-42). Health data shows its source ("Reportado por el paciente" or "Registrado en consulta", ADM-34); "No se encontró ningún registro" state.
- [ ] **"Inicio y revisión · 5 · Bitácoras"** (UI-A06), `admin-bitacoras.html`: three logs (Estatus de citas, Historial de citas médico–paciente, Actividad y cuentas) with period, filters by status, movement type and actor, search, count, newest first, "No hay registros con estos filtros" state with "Quitar filtros". Read-only; never shows clinical content (ADM-27).
- [ ] **"Usuarios y catálogos · 1 · Usuarios y empleados"** (UI-A02), `admin-usuarios.html`: search by name or identifier, role and status filters, table of staff accounts with institutional identifier and history ("Ver historial"). Only here are reception accounts created ("Crear cuenta de recepción"), deactivated and reactivated (D-47); doctor and cashier accounts are read-only; your own account says "Usted" and has no actions (D-71). "No se pudo desactivar la cuenta" error with "Actualizar la lista". Technicians do not appear (ADM-32). API: M1.
- [ ] **"Usuarios y catálogos · 2 · Catálogos"** (UI-A03), `admin-catalogos.html`: shifts (fixed reference), specialties and prices, rooms, work schedules. D-62 allows creating, editing and (de)activating specialties, but the canvas only shows "Cambiar costo (propuesta)" (ADM-09): build the actions the owner publishes in the contract. "Quitar bloque", rejected when a future appointment falls in the block, is a proposed canvas rule (ADM-11): build it only if the owner publishes it, with the canvas message.
- [ ] **"Usuarios y catálogos · 3 · Farmacia"** (UI-A04), `admin-farmacia.html`: search, prescription and stock filters, table (medication, sale unit, article 226 fraction, antibiotic, price, stock), stock "Movimientos" (sales, entries, adjustments with a reason; never edited or deleted), "Sin resultados" state.
- [ ] **"Usuarios y catálogos · 4 · Servicios"** (UI-A05), `admin-servicios.html`: search, scope filter (Todos, Generales, one per specialty) and "En línea / Solo en el hospital" filter, catalog of 31 services with price, "Agregar servicio" and "Editar", the note on "Servicio personalizado" at $100.00 MXN.
- [ ] **"Usuarios y catálogos · 5 · Editar servicio"** (UI-A07), `admin-editar-servicio.html?id=`: form with mandatory name and price (two decimals), description, scope, linked specialties (at least one), booking and payment flags, "Guardar" and "Volver al catálogo". When it comes from a review, it shows it (for example REV-2026-000005). Errors show next to the field and what was typed is kept.
- [ ] **"Usuarios y catálogos · 6 · Incidencias de servicios"** (UI-A07), `admin-incidencias.html`: "Servicios realizados sin pagar" with filters (review and period), status and action; "Descripciones repetidas de Servicio personalizado" with "Crear servicio con esta descripción" and "Revisar"; decisions are taken in the Sección de revisión.

### 2.2 Documentation and diagrams

- [ ] Each of the 82 items of section 3 of the alignment plan is marked (list in step 5): "Hecho" (done), with the change written in the Spanish file it belongs to, or "Para el dueño" (for the owner), with the reason in your PR.
- [ ] The use-case diagram (`casos-de-uso-es.xml`) covers the whole system: the Visitante and the 5 roles, plus the Pasarela de pagos and the Sistema (scheduled tasks), with one page per primary actor and a text table of actors and use cases in that folder's README.
- [ ] The sequence diagrams cover the main flows of the whole system (list in step 6), each with its error flows; a flow that was not built is listed in your PR instead of drawn.
- [ ] Every XML opens at <https://app.diagrams.net> without errors.

## 3. Resource map

"Administración" canvas (anyone with the link can open it): <https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL>

Other canvases, only to understand how they relate to your part: Acceso al sistema <https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs>, Paciente <https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW>, Médico <https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK>, Recepción <https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1>, Caja <https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu>.

Pages of the "Administración" canvas (exact titles):

```text
Inicio y revisión · 1 · Inicio                          UI-A01   admin.html
Inicio y revisión · 2 · Sección de revisión             UI-A08   admin-revision.html
Inicio y revisión · 3 · Anulación de venta              UI-A08   admin-anulacion.html
Inicio y revisión · 4 · Expedientes del hospital        UI-A09   admin-expedientes.html
Inicio y revisión · 5 · Bitácoras                       UI-A06   admin-bitacoras.html
Usuarios y catálogos · 1 · Usuarios y empleados         UI-A02   admin-usuarios.html
Usuarios y catálogos · 2 · Catálogos                    UI-A03   admin-catalogos.html
Usuarios y catálogos · 3 · Farmacia                     UI-A04   admin-farmacia.html
Usuarios y catálogos · 4 · Servicios                    UI-A05   admin-servicios.html
Usuarios y catálogos · 5 · Editar servicio              UI-A07   admin-editar-servicio.html
Usuarios y catálogos · 6 · Incidencias de servicios     UI-A07   admin-incidencias.html
```

File tree (paths from the repository root):

```text
YOU READ (not edited)
  teammates/tasks/front-quality.md                    mandatory quality guide
  teammates/tasks/final/README.md                     shared rules, page names and requests to the owner
  teammates/tasks/setup-demo.md, app/README.md        install and start
  app/shared/contract.ts                              API types (owner)
  app/web/src/api.ts                                  typed client (owner)
  app/web/src/ui/dom.ts, format.ts, layout.ts         helpers, header and menu (owner)
  app/web/src/style.css                               Tailwind theme (owner)
  espanol/docs/04-view-design.md                      UI-A01 to UI-A09
  espanol/docs/briefs/admin-review-records.md         review and records brief
  espanol/docs/briefs/admin-users-catalogs.md         users and catalogs brief
  espanol/specs/016-sale-void-request-and-review-queue.md   SPEC-016
  espanol/specs/017-administrator-catalogs.md               SPEC-017
  espanol/specs/018-administrator-audit-logs-and-records.md SPEC-018
  espanol/specs/011-reception-records-staff-and-schedules.md SPEC-011 (reception accounts)
  espanol/plans/2026-12-01-post-entrega-plan.md       module order M0 to M9

YOU EDIT
  app/web/admin.html                                  Administration shell (Inicio)
  app/web/src/admin/**                                main.ts, state.ts, view.ts, errors.ts, components/
  espanol/docs/00-context.md, 02-requirements.md, 03-business-rules.md,
  espanol/docs/04-view-design.md                      only what each item asks (step 5)
  espanol/docs/07-data-model.md                       prose notes only; never the dictionary tables
                                                      or the generated er-relationships block
  espanol/specs/*.md and espanol/docs/briefs/*.md     only what each item asks
  espanol/plans/2026-11-30-artifact-alignment.md      only to mark an item
  espanol/diagramas/casos-de-uso-es/casos-de-uso-es.xml and README.md
  espanol/diagramas/secuencia-es/*.xml

YOU CREATE
  app/web/src/admin/<screen>/          one subfolder per page (for example usuarios/, catalogos/)
  app/web/admin-revision.html, admin-anulacion.html, admin-expedientes.html, admin-bitacoras.html,
    admin-usuarios.html, admin-catalogos.html, admin-farmacia.html, admin-servicios.html,
    admin-editar-servicio.html, admin-incidencias.html       each one a shell
  espanol/diagramas/secuencia-es/secuencia-<flow>-es.xml   new diagrams
```

Identifiers you will cite: UI-A01 to UI-A09, SPEC-011 and SPEC-016 to SPEC-018, modules M1 and M8 of the plan, and the ACC/PAC/MED/REC/CAJ/ADM items of section 3 of the alignment plan.

API module for your screens: **M8 administration** (catalogs, review queue, logs and records, void decisions; SPEC-016, SPEC-017, SPEC-018); reception accounts belong to **M1**. `GET /api/staff/admin-review` already exists (`api.adminReview()`, type `AdminReviewItem` in `contract.ts`). The owner publishes the other routes and types with mock data before making them real: do not invent them, wait for them in `contract.ts` or ask.

## 4. Files you may touch and files you may NOT

You may touch:

- `app/web/admin.html`, the new `app/web/admin-*.html` pages and all of `app/web/src/admin/**`.
- The Spanish files in `espanol/docs/`, `espanol/specs/`, `espanol/docs/briefs/`, the alignment plan (only to mark items) and `espanol/diagramas/` listed above.

Do NOT touch:

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `app/web/src/ui/**`, `app/web/src/style.css`, `app/web/src/shared/session.ts`, `app/vite.config.ts`, `app/package.json`, `app/package-lock.json` and `espanol/DB/**` (owner files).
- The English sources (`docs/`, `specs/`, `plans/`, `teammates/`): the owner writes them with the owner's agent. Nor the Claude Design canvases, which only the owner corrects.
- Other blocks' pages and folders: `index.html`, `agendar.html`, `comprobante.html`, `mis-citas.html`, the new patient pages and their folders (block 1); `medico.html`, the new doctor pages, the access pages and their folders (block 2); `recepcion*.html`, `caja*.html`, `app/web/src/recepcion/**` and `caja/**` (block 3).
- `.env`, `node_modules/`, `dist/` (never committed).
- Never generate diagram images: diagrams are draw.io XML only.

If you need a new menu page, a new API field or a new route: ask in your PR description using the README's "Requests to the owner" format. Ask for each new page in the first PR that brings it: the owner adds it to `vite.config.ts` and its link to `layout.ts`; without that it is not in `npm run build` or `npm start`. Do not add npm dependencies.

## 5. Step by step

The order follows the owner's API modules. Work with mock data until the owner announces that a module is live. M8 is in one of the last phases of the owner's plan: start with what does not wait (the network notice, "Usuarios y empleados" with M1, the items of section 3.5 and the use-case README tables) and ask the owner early for the M8 contract with mock data.

1. Set up with [setup-demo.md](../setup-demo.md) and `app/README.md`. When done, run `npm run dev` and open <http://localhost:5173/admin.html>. Keep `USE_MOCKS=true`.
2. Read [front-quality.md](../front-quality.md), open the "Administración" canvas and review every page. See how `app/web/src/admin/` looks today: it only shows the review table (`components/review-table.ts`) and a "Vista provisional" block (`components/provisional.ts`) that you remove at the end.
3. Screens in module order. Each new page: a shell `app/web/admin-<screen>.html` (copy `admin.html` and change the `title` and the `src`, for example `/src/admin/usuarios/main.ts`) and its subfolder `app/web/src/admin/<screen>/` with `main.ts`, `state.ts`, `view.ts`, `errors.ts` and `components/`; mock data first.
   1. M1 identity: the "Disponible solo desde la red del hospital" notice component that all your pages use, and "Usuarios y empleados" (UI-A02: create, deactivate and reactivate reception accounts, D-47). The header and "Cerrar sesión" come from `layout.ts`: ask for them. Until login is live, the actor is the demo actor (D-87). When the owner publishes sessions, add the canvas "Su sesión venció" state, which keeps what was already saved (PAC-37, ADM-16).
   2. M8 catalogs: "Catálogos" (UI-A03), "Farmacia" (UI-A04), "Servicios" (UI-A05) and "Editar servicio" (UI-A07).
   3. M8 review queue: "Inicio" (UI-A01), "Sección de revisión" and "Anulación de venta" (UI-A08), and "Incidencias de servicios" (UI-A07). Void requests start at the cashier (M7, block 3).
   4. M8 logs and records: "Expedientes del hospital" (UI-A09) and "Bitácoras" (UI-A06). Their rows come from M2 to M7 and fill with real data as the owner makes those modules live. A consultation in progress is never shown.
   5. M9 security: test with the owner the "not authorized" and "outside the hospital network" responses on every screen.
4. Each screen is built like this: the owner's contract, then your `state.ts` (states: loading, ready, empty, error), `view.ts` with `el()`, `main.ts` that calls `api.<function>()`, and last the exact canvas texts. If a function is missing in `api.ts`, ask the owner.
5. Document reconciliation, item by item (82 items). For each one:
   1. Open the Spanish plan [espanol/plans/2026-11-30-artifact-alignment.md](../../../espanol/plans/2026-11-30-artifact-alignment.md) and find the ID in section 3 (browser search, or `grep -n "ADM-11" espanol/plans/2026-11-30-artifact-alignment.md`). PAC-37 and ADM-16 share one row.
   2. Read the whole row: what the canvas says, what the documents say today, the database impact and the "Docs to update" column ("Documentos por actualizar" in Spanish).
   3. Check what was really built (open the screen on your machine or the PR of the block that built it).
   4. Edit the Spanish file named in that column (`espanol/docs/...`, `espanol/specs/...`, `espanol/docs/briefs/...`) so that it says what was built: UI-*, RF-* and RN-* rows, SPEC-* criteria and notes that describe what was built. Do not change what a confirmed decision decides or turn proposals into decisions.
   5. These parts belong to the owner: you do not apply them, you note them in your PR with the reason. Creating a new D-* or renumbering (MED-26: its "the next free one is D-87" no longer holds, D-87 to D-90 exist); resolving an open question P-* (ACC-21 with P-09, CAJ-25 with P-26, any "if decided"); changing what a D-* decides; correcting a canvas; the dictionary tables, the generated `er-relationships` block and any column change in `07-data-model.md`.
   6. Do not renumber or invent identifiers (D-*, RF-*, RN-*, UI-*, SPEC-*): only cite existing ones. The items of section 3.5 change no documents: mark them done if the canvas was already corrected or the chosen reading is in section 4 of the plan; otherwise they go to the owner.
   7. Mark the item in the plan, at the end of the "Documentos por actualizar" cell (this task file is not edited: copy the list below into your PR description and tick it there): `Hecho <date> (<your username>)`, or `Para el dueño <date> (<your username>): <reason>` when a part of step 5.5 remains. That way nobody repeats work.
   8. The owner and the owner's agent write the English sources afterwards and run `python3 scripts/trace_check.py`. You do not run it.

**3.1 Decisions and open questions (`docs/00-context.md`) - 21 items**

- [ ] ACC-06
- [ ] ACC-08
- [ ] ACC-09
- [ ] ACC-21
- [ ] PAC-19
- [ ] PAC-23
- [ ] PAC-25
- [ ] PAC-37
- [ ] ADM-16
- [ ] MED-05
- [ ] MED-20
- [ ] MED-21
- [ ] MED-26
- [ ] REC-11
- [ ] REC-20
- [ ] REC-22
- [ ] REC-34
- [ ] REC-35
- [ ] CAJ-25
- [ ] ADM-17
- [ ] ADM-34

**3.2 Requirements and business rules (`docs/02-requirements.md`, `docs/03-business-rules.md`) - 12 items**

- [ ] PAC-27
- [ ] PAC-40
- [ ] MED-09
- [ ] MED-19
- [ ] REC-24
- [ ] REC-32
- [ ] REC-36
- [ ] REC-45
- [ ] CAJ-04
- [ ] CAJ-09
- [ ] CAJ-18
- [ ] ADM-11

**3.3 Views (`docs/04-view-design.md`) - 32 items**

- [ ] ACC-12
- [ ] ACC-19
- [ ] PAC-02
- [ ] PAC-17
- [ ] PAC-18
- [ ] PAC-29
- [ ] PAC-30
- [ ] PAC-31
- [ ] PAC-36
- [ ] PAC-38
- [ ] MED-22
- [ ] MED-23
- [ ] REC-12
- [ ] REC-16
- [ ] REC-33
- [ ] REC-40
- [ ] REC-41
- [ ] REC-42
- [ ] REC-43
- [ ] CAJ-08
- [ ] CAJ-10
- [ ] CAJ-15
- [ ] CAJ-17
- [ ] CAJ-21
- [ ] CAJ-22
- [ ] CAJ-26
- [ ] ADM-06
- [ ] ADM-08
- [ ] ADM-09
- [ ] ADM-27
- [ ] ADM-32
- [ ] ADM-33

**3.4 Specifications and briefs (`specs/`, `docs/briefs/`) - 2 items**

- [ ] ACC-07
- [ ] ACC-10

**3.5 Canvas copy only (no document change) - 15 items**

- [ ] ACC-14
- [ ] ACC-22
- [ ] PAC-12
- [ ] PAC-32
- [ ] PAC-33
- [ ] PAC-34
- [ ] PAC-35
- [ ] PAC-39
- [ ] MED-08
- [ ] MED-25
- [ ] ADM-07
- [ ] ADM-29
- [ ] ADM-30
- [ ] ADM-31
- [ ] ADM-35

6. Use-case and sequence diagrams, for the whole system:
   1. Open `espanol/diagramas/casos-de-uso-es/README.md` and `casos-de-uso-es.xml`. Today they have 7 pages: the overview and one per home screen. First update the README text tables (actors and use cases per role) with the screens and functions of all the canvases; the XML is derived from those tables. Remove the `diagramas/png/` row from the README (it does not exist and diagrams are never exported to images) and add each new sequence to its contents table.
   2. In `casos-de-uso-es.xml` add one page per primary actor with all its use cases: the Visitante and the 5 roles (Paciente, Médico, Recepcionista, Cajero and Administrador), plus the Pasarela de pagos and the Sistema (scheduled tasks) as secondary actors. Use `«include»`, `«extend»` and generalization as in the current pages.
   3. `espanol/diagramas/secuencia-es/` has two sequences (book an appointment and reception check-in). Add these, each in its own `secuencia-<flow>-es.xml` file, with their error flows: sign-in and expired session, cancel an appointment and refund, consultation with autosave and prescription closure, doctor cancellation request, medication sale at the cashier, sale void and its review by the administrator, purchase of a service and its result, creation of a reception account by the administrator. A flow that was not really built is not drawn: list it in your PR with the reason.
   4. Each file is uncompressed draw.io XML, with no images. Do not export to PNG or PDF.
   5. Open each XML at <https://app.diagrams.net> (File, Open from, Device) and check that it shows no error and that no text overlaps.
7. When a screen meets its list and was tested, ask in your PR that the owner switch it to Final (`FINAL_PAGES`). In your last screens PR, remove the "Vista provisional" block yourself: delete `app/web/src/admin/components/provisional.ts` and its use in `app/web/src/admin/view.ts` (both are in your folder).

## 6. How to test

For the front:

```bash
cd app
npm install
npm run typecheck
npm run build
npm run dev          # development, http://localhost:5173/admin.html
```

A new page opens under `npm run dev` (for example <http://localhost:5173/admin-usuarios.html>) even before it is in `vite.config.ts`. Demo (everything together): `npm run build` and then `npm start`, at <http://localhost:3000/admin.html>; only the pages the owner already added appear there.

Checks per screen:

1. With `USE_MOCKS=true` the normal state shows.
2. Error: open the browser tools (F12), Network tab, right-click the `/api/...` request and "Block request URL"; reload, remove the block and press "Intentar de nuevo".
3. Search for something that does not exist to see the empty state.
4. Hospital network: in `app/.env` set `HOSPITAL_NETWORK_CIDRS=10.0.0.0/8` and restart `npm run dev`; staff routes answer `OUTSIDE_HOSPITAL_NETWORK` and the notice must show. When done, set it back to `127.0.0.1/32,::1/128`.
5. Shrink the window to 320 px and navigate with the keyboard only (Tab, Enter, Escape).
6. On decision screens (void, review), an empty reason must block submission with a message next to the field.
7. When the owner announces a module as live, switch to `USE_MOCKS=false` and repeat.

Before the PR, the whole "Definition of done" of section 5 of [front-quality.md](../front-quality.md). Its shell check accepts only `/src/<folder>/main.ts`; for your pages use this one, which accepts `/src/admin/<screen>/main.ts` (from `app/`, neither command may print anything):

```bash
grep -HnviE '^[[:space:]]*(<!doctype html>|<html lang="es">|</html>|</?head>|</?body>|<meta charset="utf-8" ?/?>|<meta name="viewport" content="[^"]*" ?/?>|<title>[^<]*</title>|<div id="app"></div>|<script type="module" src="/src/admin(/[a-z-]+)?/main\.ts"></script>)?[[:space:]]*$' web/admin*.html
grep -L '<div id="app"></div>' web/admin*.html
```

For documentation: open every file you edited and check that the relative links open; the owner runs `trace_check` afterwards. For diagrams: open them in diagrams.net.

## 7. Git for your branch

The owner creates the `final-4-admin-docs` branch from `main`.

```bash
git fetch origin
git checkout final-4-admin-docs
git pull origin final-4-admin-docs
```

Work in small commits, with the message in Spanish (add each new page by name):

```bash
git status
git add app/web/admin.html app/web/admin-usuarios.html app/web/src/admin
git commit -m "Agregar la pantalla de usuarios del administrador"
git add espanol/docs espanol/specs espanol/plans/2026-11-30-artifact-alignment.md
git commit -m "Conciliar los puntos 3.1 de la alineación con lo construido"
git add espanol/diagramas
git commit -m "Actualizar los casos de uso y las secuencias al sistema completo"
git push origin final-4-admin-docs
```

To bring in new work from `main` (no rebase, no force), from the repository root:

```bash
git fetch origin
git merge origin/main
cd app && npm run typecheck && npm run build
```

Open a PR to `main` on GitHub. Another teammate reviews it. Before opening it, `npm run typecheck` and `npm run build` must pass. Never commit `.env`, `node_modules` or `dist`. Do not use `git push --force` or `git rebase`.

In the PR description, using the README's "Requests to the owner" format: new pages for the menu and for `vite.config.ts`, the administration header and menu, fields or routes you need, the badges that must move to Final, the "Para el dueño" items with their reason and the sequences that were not drawn.

## 8. If you use AI

If you use a free chatbot, paste the prompt below and the files it reads (`front-quality.md`, the canvas page as text, `contract.ts`, `api.ts` and the file you will change). Paste one file or screen at a time.

```text
You are my assistant for building one screen of the Hospital Callejas front (Node + TypeScript + Express; front with HTML, Tailwind CSS v4 and TypeScript, with Vite).
Before writing anything, read the file teammates/tasks/front-quality.md that I paste and the text of the "Administración" canvas page that I will paste. If either is missing, ask me for it and do not invent.
Rules:
- The HTML is only a shell; the whole UI goes in TypeScript modules with the el() helper.
- No innerHTML, no any, no fetch outside app/web/src/api.ts, no inline styles or scripts.
- Use the Tailwind theme tokens; labels and fieldset in forms; it must work at 320 px and with the keyboard.
- Interface text in Spanish, exactly as in the canvas. Code, identifiers and comments in English.
- Touch only these files: app/web/admin.html, the new app/web/admin-*.html pages and app/web/src/admin/**. Do not touch the server, contract.ts, api.ts, ui/**, style.css, vite.config.ts or package.json. The header and the menu come from ui/layout.ts: do not build them.
- Do not add npm dependencies.
- If you need an API field or route that does not exist in contract.ts, tell me instead of inventing it.
When done, show me the full output of "npm run typecheck" and "npm run build" (from the app folder). If they fail, fix them before delivering.
```

For documentation and diagrams, paste this other prompt:

```text
Edit only the Spanish files I paste (espanol/docs, espanol/specs, espanol/plans, espanol/diagramas).
Do not renumber or invent identifiers, do not create new D-* entries, do not resolve open questions P-*, do not turn proposals into decisions and do not change what a confirmed decision decides; if something asks for it, tell me. In 07-data-model.md do not touch the dictionary tables or the er-relationships block.
The diagrams are uncompressed draw.io XML, with no images, derived from the text tables of the README. Return the complete XML.
```

Claude Code tools, if your plan has them:

- Advisor: <https://code.claude.com/docs/en/advisor>, turned on with `/advisor opus`.
- `/code-review` before you open your PR.
- Claude Ship: <https://claude.com/resources/articles/introducing-claude-ship>, command `/ship`; Team or Enterprise plans only.
- Claude Security: <https://code.claude.com/docs/en/claude-security>, command `/claude-security scan my branch`; needs a paid plan and uses many tokens.

With a free chatbot none of this is available: use the prompt above and paste the files.

## 9. Common mistakes

- Inventing API routes or fields. Wait for the owner's contract or ask for it.
- Using `innerHTML`, `any` or `fetch` in a screen. The PR is rejected.
- Writing interface text in English, or code in Spanish.
- Showing a consultation in progress (or the autosaved content of an incomplete consultation) in Expedientes or Bitácoras, or clinical content in Bitácoras. Expedientes does show closed consultations, prescriptions and results.
- Adding edit buttons to Expedientes or Bitácoras: they are read-only.
- Letting the administrator create doctor, cashier or administrator accounts. The administrator only creates, deactivates and reactivates reception accounts.
- Marking a reconciliation item as done without editing the file it belongs to, or applying yourself a part that belongs to the owner (step 5.5).
- Changing an English file. The owner writes those.
- Drawing a diagram as an image. Only draw.io XML.
- Showing a flow in a diagram that was not built.
- Touching `layout.ts`, `vite.config.ts` or `contract.ts`, or building your own header or menu. Ask for the change in the PR.
- Resolving a Git conflict with `--force` or `rebase`. Ask for help and use `git merge origin/main`.
- Committing `.env`, `node_modules` or `dist`.
