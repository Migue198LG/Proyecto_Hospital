# Handoff 2026-12-08: PR 51 rework, one front, and the style plan

For Diego, from the project owner. Read it all once before you touch the branch. It explains what happened to PR 51, what to change in it, and how the look of the front will be finished without breaking [front-quality.md](front-quality.md).

## 1. Where things stand

- Your 12 fixes for Isaac's findings (commit `87bb274`) are in `main`. They were merged as PR 53, with 4 extra fixes from the owner's review: the doctor pages keep the off-network failure on screen (D-30, RN-45), the receipt PDF button is hidden for free appointments, the PDF notice keeps focus and belongs to one appointment, and the receptionist list refreshes after a creation.
- Your branch `front-hallazgos-isaac` (PR 51) has two newer commits that cannot be merged as they are:
  - `f541833`: migration `039_datos_rubrica_minimos.sql`, the regenerated `hospital_completo.sql`, and a Windows-only `.claude/launch.json`.
  - `d0eeeb7`: migration `040_expediente_perfil_medico.sql`, the route file `app/server/routes/doctorFile.ts`, errors 51280 and 51281, the SQL tests, and the doctor front for the patient record ("Ficha") and "Mi perfil".
- `main` already has its own `039_red_sesiones.sql` and `040_contrasena_temporal.sql`, so both of your migration numbers are taken. Error 51280 is already `OUTSIDE_HOSPITAL_NETWORK`: with your branch merged, every off-network staff request would answer 409 "El expediente se abre…" instead of 403.
- The good parts are kept: the record and profile respect D-121, D-142, and D-87, they are on site only and read-only, and the grants are `EXECUTE` only. The owner's server block 4 implements your two routes with your exact paths and types, so your front keeps working.

## 2. Rules that prevent these collisions

1. **The owner builds all of the database, server, API, and security** ([final/README.md](final/README.md), section 2). A team PR never adds a migration, procedure, SQL test, route, or error code. If a screen needs data or a route, ask the owner; the owner publishes the contract first, with mock data.
2. **Numbers are reserved.** Migrations 041 to 043 belong to server blocks 4 to 6. Error numbers go by block in `espanol/DB/glosario.md`: 51280–51289 (039), 51290–51299 (040), 51300–51319 (block 4), 51340–51349 (block 5), 51360–51369 (block 6), 51370–51379 (block 7, clients without an account and demo data). Never take a number that is not assigned to you.
3. **Update before you work.** Run `git fetch origin` and `git merge origin/main` into your branch before each work session. Do not rebase and do not force-push: the repository never rewrites history.
4. **The quality rules stay.** `python3 scripts/front_quality_check.py` must report 0 errors, and `npm run typecheck`, `npm test`, and `npm run build` in `app/` must pass. A PR that fails any of them is not merged.
5. **One version of each part.** The front lives only in the modules of `app/web/src/` and the shells of `app/web/`. Never bring back anything from the `front-final` branch (its CSS files, mock data, dark mode, or root pages): use it only to look at. Edit the existing module of a page; never add a second module for the same page.
6. **The canvas and the quality rules prevail over `front-final`.** Where `front-final` looks different from its canvas, or breaks a rule, the canvas and the rule win (section 4).
7. **Shared files.** `.claude/` is shared by everyone through Git and the owner works on macOS: do not commit a Windows-only `launch.json`. Keep personal settings in `.claude/settings.local.json`, which Git ignores.
8. **Your comment and commit mark.** `xd` is the owner's mark. Add your own row to the table of the "comment-xd" section of `SKILLS.md` (your Git `user.name` and your mark), or leave the mark empty. Do not use `xd`.

## 3. PR 51: what to change, step by step

Work in your branch `front-hallazgos-isaac`.

1. Run `git fetch origin` and `git merge origin/main`. Resolve the conflicts on the side of `main`:
   - `docs/rubric-3p-map.md` and `espanol/docs/rubric-3p-map.md`: `main` is right. Block 2 already closed the doctor's off-site gap (D-134).
   - `espanol/DB/glosario.md`: keep `main`'s range table and its row 51280 `OUTSIDE_HOSPITAL_NETWORK`. Remove your rows 51280 and 51281.
   - `espanol/DB/hospital_completo.sql`: take `main`'s file.
2. Remove these files from the branch. The owner already has a copy of each.
   - `espanol/DB/039_datos_rubrica_minimos.sql`
   - `espanol/DB/040_expediente_perfil_medico.sql`
   - `espanol/DB/pruebas/preparar_demo_expediente.sql`
   - `espanol/DB/pruebas/prueba_expediente_medico.sql`
   - `app/server/routes/doctorFile.ts`, its registration in the server, and `app/server/test/doctorFile.test.ts`
   - The `RECORD_NOT_OPEN` and `RECORD_APPOINTMENT_NOT_FOUND` entries in `app/server/errors.ts`
   - `.claude/launch.json`
3. Keep the front:
   - The doctor pages in `app/web/src/final/medico/` (`ficha/`, `perfil/`, `consulta/load.ts`)
   - The types `DoctorPatientFile` and `DoctorProfile` in `app/shared/contract.ts`
   - The client functions that call `GET /api/staff/doctor/patient-file/:folio` and `GET /api/staff/doctor/profile`

   Block 4 adds those same types and routes. Their extra fields are optional, and the errors keep the names `RECORD_NOT_OPEN` and `RECORD_APPOINTMENT_NOT_FOUND` with numbers in 51300–51319. When block 4 is in `main`, merge `origin/main` again and take `main`'s side in `contract.ts`.
4. The data for the rubric item "al menos diez registros por tabla" is the owner's. It goes in the demo-data block, created through the real procedures: no "external" verifications on sales that had no prescription, and no backdated audit-log rows, because audit logs are insert-only (RN-17). Thank you for finding the three tables below ten rows; that list is used as it is.
5. Fix the front findings of the review:

   | File | Change |
   | --- | --- |
   | `final/medico/consulta/load.ts` | `patientFileOrNull(...).catch(() => null)` turns every failure into "El expediente se abre 24 horas antes…". Use `null` only for `RECORD_NOT_OPEN` and `RECORD_APPOINTMENT_NOT_FOUND`. For any other error, show its Spanish message (rule 13). |
   | `final/medico/perfil/main.ts` | `.catch(() => null)` throws away the API's message. Show the `ErrorCode` message, not a generic "Recargue la página". |
   | `final/medico/perfil/components/schedule.ts` | Remove the non-null assertion `blocks[0]!` (rule 5; the checker reports it). Show the times with `ui/format.ts` in 12-hour form ("7:00 a. m."), not "07:00". Take the validity dates per block, not only from the first block. Remove the `evening` key: the shifts are `morning`, `afternoon`, and `night`. |
   | `final/medico/perfil/components/summary.ts` | Do not show "Atiende a menores" for Pediatría (UI-D05, D-69). |
   | `final/medico/ficha/health.ts` | The current value is the newest value of each attribute (D-61), not the newest row: a row may hold only the weight or only the height. |
   | `final/medico/ficha/history.ts` | The service result has no "Descargar PDF" yet because there is no route. Leave a visible note that it is pending, so the gap does not stay hidden. |
   | Measurement labels | Use "Registrado por el médico en consulta" (D-61), not "Medido por el médico en consulta". |

6. Fix the six small points left from the PR 53 review:
   - **Citas:** the link to book a replacement ignores `canBook`.
   - **Revisión de agendar:** a No-show replacement is called "seguimiento del caso".
   - **Personal (reception):** the "unknown" notice stays on screen after switching the kind of person.
   - **Registro:** the probe treats any failure as "not found".
   - **Llegadas:** the "unknown" banner text is stale after a reschedule.
   - **Reprogramar:** the slot error is not linked to its radio group with `aria-describedby`.
7. Before you push, run `front_quality_check.py`, then `typecheck`, `test`, and `build` in `app/`, then `python3 scripts/trace_check.py` if you touched Markdown. Push normally, without force.
8. **Order:** PR 51 is merged after block 4 is in `main`. Until then, keep it as a draft. The owner tells you when block 4 lands.

## 4. The style: making it look like the canvases without breaking the rules

Why it looks different today: your `front-final` had the right look, with CSS files. PR 41 removed those CSS files because rule 7 allows only Tailwind and the tokens of `style.css`, and the pages were rebuilt without the look. The look comes back as Tailwind classes and tokens, never as CSS files or pasted canvas HTML (rules 7 and 11).

The work comes in two steps, in this order:

1. **The owner's shared layer (one PR by the owner).** `style.css` and `ui/**` are owner files.
   - The tokens of the "Clínica blanca" palette and the type scale go in `style.css`.
   - The class recipes go in `ui/look-frame.ts`, `ui/look-form.ts`, and `ui/look-list.ts`, and the notices in `ui/notice.ts`.
   - `ui/controls.ts` is split so that no file passes 150 lines.
   - `heading()` gets a required `look: 'staff' | 'portal'`.
   - The patient, doctor, and staff frames are aligned.
   - Do not edit these files yourself.
2. **Your part: page by page (after the shared layer and PR 51 are merged).** The owner publishes the per-screen list in `teammates/tasks/` with the file, the element, what the canvas shows, and the exact classes to use. Do the high-priority items first. Medium and low items are optional if time runs out. Each item changes only classes and the grouping of existing elements: no texts, data, ids, ARIA roles, or behavior.

Where `front-final` or a canvas board breaks a rule, use the variant that complies:

- No cards or boxed sections. Use a column on white, with a top line where a separation is needed.
- Amber only as urgency text, never as a box background.
- No green: it is not in the palette.
- Mint only for actions, selection, and the current place. States such as "Pagada" are not mint.
- No shadows and no all-caps headings.
- No numbered circles. A plain number is enough; a small status dot is allowed.
- Targets of at least 44 px (`min-h-11`).
- Times in 12-hour form through `ui/format.ts`.
- Breakpoints copied from `front-final`: Tailwind `max-[N]` means "less than N", so `max-width: 900px` becomes `max-[901px]`.

The points that change a text or a behavior are the owner's decision and are not part of this pass: icons, the compact menu, "Leer menos", the visible label of the specialty field, and the order of the review aside on mobile.

## 5. One front: what the owner removes

After this pass the owner removes from `main` every old or duplicate version of a part, in a reviewed PR, so that each page and each shared piece exists once. If you find two modules for the same page, tell the owner; do not delete files from `main` on your own.
