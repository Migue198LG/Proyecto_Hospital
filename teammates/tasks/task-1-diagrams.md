# Task 1: use-case and sequence diagrams

The Spanish mirror is `espanol/teammates/tasks/task-1-diagrams.md`. Teammates follow the Spanish one; this is the English source. Canvas screen titles, button texts and the contents of the deliverables stay in Spanish.

Every path in this file is written from the repository root folder (`Proyecto_Hospital/`), and every command runs from that folder.

## 1. Summary

- What you do: the project's use-case diagrams and sequence diagrams, with their brief and their text tables.
- Weight in the rubric: 20% of the second assessment (use cases 10% + sequence 10%). Second assessment date: 2026-12-01.
- Branch: `tarea-1-diagramas` (already on GitHub, created from `main` at commit `a864adc`).
- You do not touch the `app/` folder. Your work does not depend on the database or the front end being ready.
- You depend on: nobody to start. For the "Agendar cita" sequence diagram you read the API contract, which is already written.
- Who depends on you: the final presentation (each person presents their own part) and the project owner's agent, which adds the English sources (`docs/...`) and runs `scripts/trace_check.py` when your branch is merged.
- Due: before the final rehearsal; the team agrees on its date and time in the team chat (section 2 of `espanol/teammates/tasks/README.md`).
- Repository: https://github.com/Migue198LG/Proyecto_Hospital (default branch `main`).

Minimum project context: Hospital Callejas web system for the Databases course. Five roles: Paciente, Médico, Recepcionista, Cajero and Administrador. Decisions already made: D-85 (stack: back end Node.js + TypeScript + Express with the `mssql` package; front end plain HTML + Tailwind CSS v4 + TypeScript; SQL Server) and D-86 (the six Claude Design canvases are THE SOURCE of what is built; if a document and a canvas disagree, the canvas wins).

## 2. What you deliver

Tick each box only when you can verify it.

- [ ] `espanol/docs/briefs/use-case-diagrams.md`: brief for the use-case diagram, written from `espanol/docs/briefs/template.md` with every section filled (how to fill "Instrucciones para Claude Design" and "Resultado": step 7 of section 5).
- [ ] `espanol/docs/briefs/sequence-diagrams.md`: brief for the sequence diagrams, same format.
- [ ] `espanol/docs/diagrams/use-cases.md`: actor table and use-case table (id, actor, use case, canvas screen where it appears). All five actors are present and every use case is tied to a canvas screen.
- [ ] `espanol/docs/diagrams/sequence-diagrams.md`: participant table and message table for each sequence (number, from, to, message, return), plus the branch table of the "Agendar cita" `alt` fragment.
- [ ] `espanol/diagramas/casos-de-uso-es/use-cases-general-es.xml`: one general diagram with the 5 actors (mandatory). If there is time, one per role named `use-cases-<role>-es.xml`, for example `use-cases-paciente-es.xml`.
- [ ] `espanol/diagramas/secuencia-es/sequence-agendar-cita-es.xml`: the "Agendar cita" sequence (mandatory), with an `alt` fragment that has one branch for success and one branch for each of the 10 error codes in the contract.
- [ ] One more sequence of your choice: `espanol/diagramas/secuencia-es/sequence-llegada-recepcion-es.xml` (Recepción canvas) or `espanol/diagramas/secuencia-es/sequence-venta-caja-es.xml` (Caja canvas).
- [ ] Every `.xml` opens in https://app.diagrams.net without errors and is uncompressed XML (readable in a text editor; see "How to use draw.io").
- [ ] Everything shown in a diagram also appears in the tables, with the same name. If they differ, the tables prevail.
- [ ] There are no images (`.png`, `.svg`, `.pdf`) in your commits.
- [ ] Only the files in section 4 changed and the Pull Request is open (section 7).

## 3. Resource map

```text
Proyecto_Hospital/
├── app/
│   ├── shared/contract.ts                             LEES (API routes, bodies and error codes)
│   └── server/errors.ts                               LEES (SQL number and HTTP status of each error code)
└── espanol/
    ├── teammates/tasks/README.md                      LEES (section 4: Git and Pull Requests step by step)
    ├── plans/2026-11-30-artifact-alignment.md         LEES (differences between documents and canvases)
    ├── docs/
    │   ├── briefs/
    │   │   ├── template.md                            LEES (brief template)
    │   │   ├── context-dfd.md                         LEES (example of a filled brief)
    │   │   ├── use-case-diagrams.md                   CREAS
    │   │   └── sequence-diagrams.md                   CREAS
    │   └── diagrams/
    │       ├── context-dfd.md                         LEES (example of a diagram's text tables)
    │       ├── use-cases.md                           CREAS
    │       └── sequence-diagrams.md                   CREAS
    └── diagramas/
        ├── dfd-context-es.xml                         LEES (example of uncompressed draw.io XML)
        ├── casos-de-uso-es/                           CREAS the folder (it does not exist yet)
        │   ├── use-cases-general-es.xml               CREAS
        │   └── use-cases-<role>-es.xml                CREAS (optional, one per role)
        └── secuencia-es/                              CREAS the folder (it does not exist yet)
            ├── sequence-agendar-cita-es.xml           CREAS
            └── sequence-llegada-recepcion-es.xml      CREAS (or sequence-venta-caja-es.xml)
```

Claude Design canvases (anyone with the link can open them):

- Acceso al sistema: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs
- Paciente: https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
- Médico: https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK
- Recepción: https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1
- Caja: https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu
- Administración: https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL

Screens of each canvas. Each screen shows a title at the top such as "UI-P03 · Persona, médico y horario"; this table copies those titles exactly. The canvas page list sometimes uses a shorter name, given below in parentheses where it differs (for example "Agendar · 1 · Persona, médico y horario"). In your tables, cite the screen title.

| Canvas (role) | Screen titles |
| --- | --- |
| Acceso al sistema | Inicio público del hospital (vista propuesta, sin identificador UI); UI-C01 · Iniciar sesión; UI-C02 · Crear cuenta de paciente; UI-C03 · Disponible solo desde la red del hospital (page "Solo red del hospital") |
| Paciente | UI-P01 · Inicio del paciente; UI-P02 · Mis datos; UI-P12 · Mis menores; UI-P12 · Información del menor; UI-P03 · Persona, médico y horario; UI-P03 · Revisión; UI-P04 · Comprobante y pago en línea (simulado); UI-P05 · Citas y detalle; UI-P05 · Receta emitida; UI-P06 · Confirmar cancelación; UI-P08 · Seguimiento de reembolsos; UI-P13 · Consulta incompleta; UI-P10 · Persona y servicios; UI-P10 · Fecha y horario; UI-P10 · Revisión y pago; UI-P10 · Comprobante de compra; UI-P11 · Servicios; Sistema de diseño «Clínica blanca» v0.1 |
| Médico | UI-D01 · Agenda; UI-D02 · Consultas; UI-D02 · Consulta; UI-D03 · Expediente; UI-D04 · Recetas; UI-D04 · Receta; UI-D05 · Mi perfil; UI-D06 · Solicitudes de cancelación; UI-D06 · Solicitud de cancelación |
| Recepción | UI-R01 · Inicio de recepción; UI-R03 · Pacientes; UI-R03 · Registrar paciente; UI-R03 · Expediente administrativo; UI-R03 · Agendar cita; UI-R04 · Personal; UI-R04 · Registrar personal; UI-R04 · Ficha del personal; UI-R05 · Cancelaciones; UI-R06 · Registro de llegada; UI-R06 · Registrar llegada y asignar técnico (page "Registrar llegada y técnico"); UI-R06 · Detalle de cita o servicio; UI-R07 · Compra de servicios; UI-R08 · Inasistencias y citas de reposición; UI-R08 · Crear cita sin costo (page "Cita sin costo") |
| Caja | UI-K01 · Inicio de caja; UI-K03 · Venta; UI-K04 · Tickets; UI-K06 · Existencias; UI-K07 · Solicitudes de anulación de venta |
| Administración | UI-A01 · Inicio del administrador; UI-A02 · Usuarios y empleados; UI-A03 · Catálogos; UI-A04 · Farmacia; UI-A05 · Servicios; UI-A06 · Bitácoras; UI-A07 · Catálogo de servicios: editar servicio (page "Editar servicio"); UI-A07 · Incidencias y servicio personalizado repetido (page "Incidencias de servicios"); UI-A08 · Sección de revisión; UI-A08 · Solicitud de anulación de venta (page "Anulación de venta"); UI-A09 · Expedientes del hospital |

Reference documents (identifiers, in `espanol/docs/00-context.md`): D-85 and D-86 (stack and canvases), D-69 (age and specialty rule), D-51 (the application only executes procedures and reads views and functions), D-54 to D-56 (separate agendas, consultation recorded in the prescription, no in-hospital payment order).

## 4. Files you may touch and files you may NOT

You may create or edit ONLY:

- `espanol/docs/briefs/use-case-diagrams.md`
- `espanol/docs/briefs/sequence-diagrams.md`
- `espanol/docs/diagrams/use-cases.md`
- `espanol/docs/diagrams/sequence-diagrams.md`
- `espanol/diagramas/casos-de-uso-es/*.xml`
- `espanol/diagramas/secuencia-es/*.xml`

You do NOT touch:

- Anything in `app/` (neither server nor front end).
- English files (`docs/...`): the owner's agent adds them when your branch is merged.
- Other files in `espanol/diagramas/` (the DFDs and the ER belong to another deliverable).
- `espanol/docs/00-context.md`, `espanol/docs/02-requirements.md`, `espanol/docs/03-business-rules.md`, their English versions and the other owner documents. If you find an error there, tell the owner.
- The PDFs in `contexto/`.
- `.env`, `node_modules`, `dist`.

Golden rule: business rules come from the canvas and from this guide. Do not invent use cases, actors or rules. When in doubt, ask the owner.

## 5. Step by step

1. Prepare your branch (section 7). Open the `Proyecto_Hospital` folder in your editor.
2. Read `espanol/docs/briefs/template.md`, `espanol/docs/briefs/context-dfd.md` and `espanol/docs/diagrams/context-dfd.md` (examples of a brief and of tables).
3. Ask the instructor which notation they use. Default: UML 2: actors as stick figures, use cases as ovals inside a rectangle with the system name, `include` and `extend` as dashed arrows, and in sequence diagrams the `alt` fragment as a frame. Write the answer in the "Estilo y notación" section of each brief.
4. Open the six canvases and go through the screens in the section 3 table. Note, per role, the actions the user can perform on each screen.
5. Write `espanol/docs/diagrams/use-cases.md` with the actor table and the use-case table (model below). A use case is an action with a verb: "Agendar cita", not "Citas".
6. Write `espanol/docs/diagrams/sequence-diagrams.md` with the participants, the messages and the `alt` branches (the "Agendar cita" model below), and the table of your second sequence.
7. Write the two briefs from the template, one section per heading:
   - "Instrucciones para Claude Design": write what someone who only reads your tables would have to draw (table file, notation, Spanish text). You do not use Claude Design in this task; this section is ready in case the owner commissions it.
   - "Resultado": write "pendiente" while no `.xml` exists. Once one exists, write the date, the tool you really used (draw.io at https://app.diagrams.net), the path of each `.xml` and who reviewed it. Never write that you used Claude Design.
8. Create the `.xml` files in https://app.diagrams.net (section "How to use draw.io"). Draw ONLY what is in the tables, with the same names.
9. Check that every diagram element is in a table and the other way around. Fix until they match.
10. Make small commits, push the branch and open the Pull Request (section 7).

### Model: actors (start with this table and complete it)

| Actor | Who | Notes |
| --- | --- | --- |
| Paciente | Person receiving care; may have minors in their charge | Uses the application from any network |
| Médico | Sees consultations and issues prescriptions | Their consultation functions work only inside the hospital network |
| Recepcionista | Registers arrivals, patients and staff; approves or rejects the cancellations doctors request | Hospital network only; does not collect payments, does not refund and does not see prescriptions |
| Cajero | Collects payments for medications and additional services | Hospital network only; does not collect consultation payments (they are paid online) |
| Administrador | Reviews the whole hospital and manages catalogs | Hospital network only; creates the receptionist accounts |

### Model: example use cases per role (take 3 to 5 per role and add the ones you see)

| Id | Actor | Use case | Canvas screen |
| --- | --- | --- | --- |
| CU-01 | Paciente | Agendar cita | UI-P03 · Persona, médico y horario; UI-P03 · Revisión; UI-P04 · Comprobante y pago en línea (simulado) |
| CU-02 | Paciente | Consultar mis citas | UI-P05 · Citas y detalle |
| CU-03 | Paciente | Cancelar una cita | UI-P06 · Confirmar cancelación |
| CU-04 | Paciente | Dar seguimiento a un reembolso | UI-P08 · Seguimiento de reembolsos |
| CU-05 | Paciente | Registrar y administrar a un menor | UI-P12 · Mis menores; UI-P12 · Información del menor |
| CU-06 | Médico | Consultar mi agenda | UI-D01 · Agenda |
| CU-07 | Médico | Atender una consulta y emitir la receta | UI-D02 · Consulta; UI-D04 · Receta |
| CU-08 | Médico | Solicitar la cancelación de una cita | UI-D06 · Solicitudes de cancelación; UI-D06 · Solicitud de cancelación |
| CU-09 | Recepcionista | Registrar la llegada del paciente | UI-R06 · Registro de llegada; UI-R06 · Registrar llegada y asignar técnico |
| CU-10 | Recepcionista | Registrar a un paciente | UI-R03 · Registrar paciente |
| CU-11 | Recepcionista | Aprobar o rechazar la cancelación que pide un médico | UI-R05 · Cancelaciones |
| CU-12 | Cajero | Vender medicamentos o servicios | UI-K03 · Venta |
| CU-13 | Cajero | Consultar tickets y existencias | UI-K04 · Tickets; UI-K06 · Existencias |
| CU-14 | Cajero | Solicitar la anulación de una venta | UI-K07 · Solicitudes de anulación de venta |
| CU-15 | Administrador | Revisar solicitudes de anulación de venta | UI-A08 · Sección de revisión; UI-A08 · Solicitud de anulación de venta |
| CU-16 | Administrador | Administrar usuarios y catálogos | UI-A02 · Usuarios y empleados; UI-A03 · Catálogos |
| CU-17 | Administrador | Consultar bitácoras | UI-A06 · Bitácoras |

These are starting examples. Confirm each one against the canvas before keeping it. Shared use cases (log in, create a patient account) come from the Acceso al sistema canvas (UI-C01 and UI-C02). Draw `include` or `extend` only when the canvas supports it.

### Model: participants and messages of "Agendar cita"

Participants: Paciente; Navegador (`index.html`, `agendar.html`, `comprobante.html`); API Express (`/api/...` routes); SQL Server (procedure `usp_agendar_cita`).

Keep `app/shared/contract.ts` and `app/server/errors.ts` open while filling the table. The deliverable tables are written in Spanish; the messages below are in English here only for this English source.

| No. | From | To | Message | Return |
| --- | --- | --- | --- | --- |
| 1 | Paciente | Navegador | Opens the home page (`index.html`) | |
| 2 | Navegador | API Express | `GET /api/demo/patients` | Test patients `[{id, name, birthDate}]` |
| 3 | Paciente | Navegador | Picks a test patient (there is no login) and goes to `agendar.html` | |
| 4 | Navegador | API Express | `GET /api/specialties?patientId=<id>` | Specialties already filtered by the patient's age `[{id, code, name, price}]` |
| 5 | Paciente | Navegador | Picks the specialty | |
| 6 | Navegador | API Express | `GET /api/doctors?specialtyId=<id>` | Doctors `[{id, name, shift, days}]` |
| 7 | Paciente | Navegador | Picks the doctor and the day | |
| 8 | Navegador | API Express | `GET /api/doctors/<id>/slots?date=YYYY-MM-DD` | Free 2-hour blocks `[{startAt, endAt}]` |
| 9 | Paciente | Navegador | Picks the slot and presses "Continuar a revisión" | |
| 10 | Navegador | Paciente | Shows step 2 (screen "UI-P03 · Revisión") | |
| 11 | Paciente | Navegador | Presses "Confirmar cita" | |
| 12 | Navegador | API Express | `POST /api/appointments` with `{patientId, doctorId, specialtyId, startAt}` | |
| 13 | API Express | API Express | Checks that the body is complete and that `startAt` has the right format | |
| 14 | API Express | SQL Server | `EXEC usp_agendar_cita` with the same data | |
| 15 | SQL Server | SQL Server | Validates the booking rules and, if all pass, inserts the appointment | |
| 16 | SQL Server | API Express | Returns the created appointment | Folio, status, payment reference, payment deadline, price |
| 17 | API Express | Navegador | `201` with `{folio, status, paymentReference, paymentDeadline, price}` | |
| 18 | Navegador | Paciente | Saves the booking and opens `comprobante.html` | |

The API also reads the data of messages 2, 4, 6 and 8 from SQL Server. The table does not draw those reads so the diagram stays readable. If you decide to draw them, write them in words ("Consulta las especialidades") and do not invent view or function names. While the team works with fake data (`USE_MOCKS=true`), the API does not call SQL Server; the diagram shows the real flow, with the database.

`alt` fragment: one `alt` frame that starts at message 13 and ends at message 18. The first branch, `[datos válidos y reglas cumplidas]`, holds messages 14 to 18. Then add one branch per row of this table. The procedure raises `THROW 51001` to `51009` and the API turns it into `{code, message}`; the "Detected by" column says where each error starts.

| Branch | Code | HTTP | SQL number | Detected by | When |
| --- | --- | --- | --- | --- | --- |
| 1 | `SLOT_TAKEN` | 409 | 51001 | SQL Server | The slot is already taken |
| 2 | `OUTSIDE_DOCTOR_SCHEDULE` | 422 | 51002 | SQL Server | Outside the doctor's schedule |
| 3 | `TOO_SOON_48H` | 422 | 51003 | SQL Server | Less than 48 hours ahead |
| 4 | `TOO_FAR_3_MONTHS` | 422 | 51004 | SQL Server | More than 3 months ahead |
| 5 | `PENDING_WITH_SAME_DOCTOR` | 409 | 51005 | SQL Server | A pending appointment with that doctor already exists |
| 6 | `AGE_SPECIALTY_MISMATCH` | 422 | 51006 | SQL Server | The specialty does not match the patient's age (D-69) |
| 7 | `PATIENT_INACTIVE` | 403 | 51007 | SQL Server | The patient is not active |
| 8 | `DOCTOR_OR_SPECIALTY_INACTIVE` | 422 | 51008 | SQL Server | Inactive doctor or specialty |
| 9 | `VALIDATION_ERROR` | 400 | 51009 | API Express (message 13) or SQL Server | Missing or invalid data |
| 10 | `INTERNAL_ERROR` | 500 | (none) | API Express | Unexpected failure |

Inside each error branch draw two messages: API Express → Navegador with the HTTP status and `{code, message}` (the `message` is in Spanish and safe to show as is), and Navegador → Paciente "Muestra el mensaje en el paso 2 sin cambiar de página; no se crea ninguna cita". When the error starts in SQL Server, first draw message 14 and a return SQL Server → API Express with the `THROW` number. Booking rules the procedure validates: at least 48 hours ahead, at most 3 months, one pending appointment per patient per doctor, slot free and inside the doctor's schedule, patient, doctor and specialty active, and the age rule (D-69).

Second sequence (pick one and write its message table in the same format):

- Llegada a recepción: start from the "UI-R06 · Registro de llegada" and "UI-R06 · Registrar llegada y asignar técnico" screens of the Recepción canvas. Participants: Recepcionista, Navegador, API Express, SQL Server.
- Venta en caja: start from the "UI-K03 · Venta" and "UI-K04 · Tickets" screens of the Caja canvas. Participants: Cajero, Navegador, API Express, SQL Server.

Neither has routes or procedures in the contract yet. Do not invent names: write each message in words ("Registra la llegada") and mark it "(pendiente de definir)".

### How to use draw.io

1. Go to https://app.diagrams.net. If it asks where to save, choose "Device" (your computer); you need no account. Choose "Create New Diagram" and then "Blank Diagram".
2. Turn on the UML library: at the bottom left press "+ More Shapes", tick "UML" and press "Apply". For use cases use the "Actor" and "Use Case" shapes. For sequences use a "Lifeline" for each participant and arrows for the messages; for `alt` use the UML "Frame" shape, write `alt` in its corner, separate the branches with dashed lines and put each branch's condition in square brackets, for example `[SLOT_TAKEN]`.
3. To save uncompressed: menu "File" > "Export as" > "XML...", untick "Compressed", press "Export", choose "Device" and type the exact file name (example: `sequence-agendar-cita-es.xml`). If your version has no "XML..." under "Export as": menu "File" > "Properties", untick "Compressed", press "Apply" and save with "File" > "Save as" and a name that ends in `.xml`.
4. The browser puts the file in your Downloads folder. Move it to `espanol/diagramas/casos-de-uso-es/` (use cases) or `espanol/diagramas/secuencia-es/` (sequences). If the folder does not exist, create it with that exact name.
5. Names: lowercase, hyphens, `-es` ending and `.xml` extension. Use exactly the names in section 2.
6. Check that it is not compressed: open it in a text editor. You must see `<mxfile`, `<mxGraphModel>` and many `<mxCell ...>` lines with your diagram's texts. If inside `<diagram ...>` there is only one long block of letters and numbers, it is compressed: repeat step 3. Compare it with `espanol/diagramas/dfd-context-es.xml`, an accepted file.
7. To keep editing later: "File" > "Open from" > "Device", pick your `.xml`, make the changes and export it again as in step 3 with the same name, replacing the old one.
8. Do NOT export images into the repository. If you want a preview, make it only on your computer and do not upload it.

## 6. How to test

There is no server to test in this task. Check these from the repository root folder:

1. Every `.xml` opens without error in https://app.diagrams.net ("File" > "Open from" > "Device").
2. Every `.xml` passes the check in step 6 of "How to use draw.io" (`<mxGraphModel>` and `<mxCell` lines are visible).
3. Go through the section 2 list box by box.
4. Compare every actor, use case, participant and message in the diagram with its table. They must have the same name.
5. Check that the 10 error codes in your table exist in the contract. The command must show the 10 `ErrorCode` lines.

macOS, Linux or Git Bash on Windows:

```bash
grep -n -E "SLOT_TAKEN|PENDING_WITH_SAME_DOCTOR|OUTSIDE_DOCTOR_SCHEDULE|TOO_SOON_48H|TOO_FAR_3_MONTHS|AGE_SPECIALTY_MISMATCH|DOCTOR_OR_SPECIALTY_INACTIVE|PATIENT_INACTIVE|VALIDATION_ERROR|INTERNAL_ERROR" app/shared/contract.ts
```

Windows PowerShell:

```powershell
Select-String -Path app/shared/contract.ts -Pattern "SLOT_TAKEN|PENDING_WITH_SAME_DOCTOR|OUTSIDE_DOCTOR_SCHEDULE|TOO_SOON_48H|TOO_FAR_3_MONTHS|AGE_SPECIALTY_MISMATCH|DOCTOR_OR_SPECIALTY_INACTIVE|PATIENT_INACTIVE|VALIDATION_ERROR|INTERNAL_ERROR"
```

6. Compare the SQL numbers and HTTP statuses in your table with `app/server/errors.ts` (each line of `ERROR_TABLE` has `sqlNumber` and `status`).
7. Confirm you changed only your files and there are no images: run `git status`. No `.png`, `.svg` or `.pdf` may appear, and nothing outside section 4.

`npm run typecheck` and `npm run build` do not apply to your branch because you do not touch `app/`.

## 7. Git for your branch

General rules and the step-by-step explanation: section 4 of `espanol/teammates/tasks/README.md`. In short: never commit to `main`, work only on your branch, do not use `rebase` or `--force`, and if something breaks ask the owner.

First time:

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git switch tarea-1-diagramas
```

Every time you start working (inside the `Proyecto_Hospital` folder):

```bash
git switch tarea-1-diagramas
git pull
```

To bring changes from `main` into your branch:

```bash
git fetch origin
git merge origin/main
```

If Git opens an editor asking for a merge message, keep the proposed message, save and close (in Vim: type `:wq` and press Enter).

Save your work (small commits, message in Spanish). With `git add`, add only the section 4 files that already exist; if you name one you have not created yet, Git gives an error and adds nothing from that line. Example for the first commit:

```bash
git add espanol/docs/diagrams/use-cases.md
git add espanol/docs/briefs/use-case-diagrams.md
git add espanol/diagramas/casos-de-uso-es/use-cases-general-es.xml
git status
git commit -m "Agregar diagrama general de casos de uso y sus tablas"
git push
```

For the other files use the same form, one `git add` per file: `espanol/docs/diagrams/sequence-diagrams.md`, `espanol/docs/briefs/sequence-diagrams.md` and each `.xml` in `espanol/diagramas/secuencia-es/`.

Before committing look at `git status`: if something appears that is not in section 4, do not add it. Never use `git add -A` or `git add .`, and never upload `.env`, `node_modules` or `dist`.

Pull Request: on https://github.com/Migue198LG/Proyecto_Hospital press "Compare & pull request" on your branch's banner (or "Pull requests" > "New pull request" and choose `tarea-1-diagramas`), with base `main`. Use the description template in section 4 of `espanol/teammates/tasks/README.md`: what you deliver, how you checked it (the section 2 list) and which screens of which canvas you used. Ask at least one other person to review it; it is merged only when that review approves it. If your PR touches a file that belongs to another team, ask that team first. If there is a conflict, keep both changes and check again. If something breaks, do not force anything: ask the owner.

## 8. If you use AI

If you use a chatbot: paste it the prompt below, give it the files it must read, and never accept changes to files outside your list, or new libraries. Test everything yourself in draw.io. Do not let the AI invent business rules: rules come from the canvas and from this guide. A free AI almost always draws XML badly; it is normal to ask it only for the tables and build the diagram yourself in draw.io.

Prompt to paste (in Spanish, as teammates use it):

```text
Trabajo en el proyecto Proyecto_Hospital (sistema web de un hospital, curso de Bases de Datos). Mi tarea es la Tarea 1: diagramas de casos de uso y de secuencia.

Lee primero, en este orden:
1. espanol/teammates/tasks/task-1-diagrams.md
2. app/shared/contract.ts y app/server/errors.ts
3. espanol/docs/briefs/template.md
4. espanol/docs/briefs/context-dfd.md y espanol/docs/diagrams/context-dfd.md (como ejemplo de formato)
5. espanol/diagramas/dfd-context-es.xml (como ejemplo de draw.io XML sin comprimir)

Solo puedes crear o modificar estos archivos:
- espanol/docs/briefs/use-case-diagrams.md
- espanol/docs/briefs/sequence-diagrams.md
- espanol/docs/diagrams/use-cases.md
- espanol/docs/diagrams/sequence-diagrams.md
- espanol/diagramas/casos-de-uso-es/*.xml
- espanol/diagramas/secuencia-es/*.xml

Prohibido: tocar app/, los archivos en inglés (docs/...), otros documentos, o agregar librerías o dependencias. No exportes imágenes (png, svg, pdf). No inventes actores, casos de uso, reglas, rutas, procedimientos ni códigos de error: todo sale de la guía y de app/shared/contract.ts. Todo el texto de los diagramas va en español; los nombres de rutas, códigos y procedimientos van tal como están. Las tablas mandan sobre el XML. Nunca escribas en un brief que se usó Claude Design.

Cuando termines, lista exactamente qué archivos creaste o cambiaste y qué preguntas quedan abiertas. Si cambiaste algo dentro de app/, deshazlo: esta tarea no toca app/.
```

Claude Code tools (only if you use Claude Code with a paid plan; they may not be on your plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` makes Claude consult a stronger model before choosing an approach, when it is stuck and before saying it is done. It is experimental and counts toward your plan limits.
- Pull requests with Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` pushes the branch, opens the PR, reviews it and works on feedback. It was announced for Team and Enterprise on GitHub and may not be on your plan; if it is not, open the PR by hand as in section 7. `/code-review` reviews your current diff before the PR.
- Codebase scan with Claude Security (https://code.claude.com/docs/en/claude-security): install with `/plugin install claude-security@claude-plugins-official`, then run `/claude-security scan my branch` before opening the PR. It needs a paid plan, uses many tokens and never applies patches automatically. This task has no executable code, so it is normally not needed.

## 9. Common mistakes

- Drawing first and writing the tables afterwards: the correspondence is lost. Tables come first and prevail.
- Saving the `.xml` compressed: it looks like an unreadable block. Untick "Compressed" when exporting.
- Leaving the `.xml` in Downloads instead of moving it to its repository folder.
- Uploading images (`.png`, `.svg`, `.pdf`) or exports to the repository: not allowed.
- Naming a use case with a noun ("Citas") instead of an action ("Consultar mis citas"), or mixing actors: the Cajero does not collect consultation payments and the Recepcionista does not see prescriptions.
- Forgetting an `alt` branch of the "Agendar cita" sequence or inventing a code that is not in the contract. There are 10, listed in section 5.
- Drawing the Paciente talking directly to the database in the sequence: the path is always Navegador, API Express, SQL Server (the application only executes procedures and reads views and functions, D-51).
- Writing in the brief that Claude Design was used: this task uses draw.io, and "Resultado" says "pendiente" until an `.xml` exists.
- Copying the same use case into two roles when it does not appear in both canvases, or calling everything `Inicio`. Cite the exact screen title in the table.
- Editing files outside section 4 or running `git add -A`.
