# Diego's guide, 2026-12-08: clean PR 51, then give every screen the look of its canvas

For Diego and for the Claude that Diego uses. This replaces the earlier version of this file. Follow it in order, one step at a time. Do not skip a step and do not invent one. If a step does not work as written, stop and tell the owner what you saw.

## 0. What you do, in short

1. **Task A:** clean your branch `front-hallazgos-isaac` (PR 51). First fix the front findings (now). Then, when the owner tells you block 4 is in `main`, remove everything about the database and the server, keep your front, and connect it to the owner's routes.
2. **Task B, when the owner tells you the shared style layer is in `main`:** give every screen the look of its Claude Design canvas: Acceso, Paciente, Médico, Recepción, Caja, and Administración. You work screen by screen with a checklist the owner publishes in `teammates/tasks/style/`.

The owner does the database, the server, the API, `app/web/src/style.css`, and `app/web/src/ui/**`. You do the rest of the front.

## 1. Rules you never break

1. **Never touch the database or the server.** No file in `espanol/DB/`, `app/server/`, or `app/shared/`. If a screen needs data or a route that does not exist, stop and ask the owner.
2. **Never touch the shared style files.** Those are `app/web/src/style.css` and everything in `app/web/src/ui/`. If you need a new token or a new shared class, ask the owner.
3. **The quality rules stay.** Read [front-quality.md](front-quality.md) once, fully. Tailwind classes and the tokens of `style.css` only. No CSS files, no `<style>`, no `style=""`, no hex colors in TypeScript, no `dark:`. Never paste HTML or CSS from a canvas. `el()` only, never `innerHTML`. Files under 150 lines, no `!` non-null assertions.
4. **Do not change texts, data, ids, ARIA roles, or behavior while you restyle.** A restyle changes classes and the grouping of elements that already exist, nothing else. The only exception is the six fixes of B4. If the canvas shows a text or a behavior that the screen does not have, write it down and ask the owner; do not add it.
5. **Where the canvas breaks a rule, the rule wins.** That means:
   - no cards or boxed sections; use a column on white with a top line;
   - amber only as urgency text, never as a box;
   - no green;
   - mint only for actions, selection, and the current place;
   - no shadows and no all-caps headings;
   - no numbered circles; a small status dot is allowed;
   - targets of at least 44 px (`min-h-11`);
   - times in 12-hour form through `ui/format.ts`.
6. **Not approved yet, so do not build:** icons, the compact menu, "Leer menos", hiding the specialty label, reordering the review panel on mobile, decorative shapes.
7. **Git:**
   - Run `git fetch origin` before each work session. Bring `main` into your branch with `git merge origin/main`, never with rebase.
   - Never `git push --force`.
   - Stage files by name (`git add <path>`), never `git add -A` or `git add .`. That keeps `.claude/launch.json` and other local files out of commits.
8. **Your mark.** Do not end comments or commits with `xd`; that is the owner's mark. If you want your own mark, add your row to the table in the "comment-xd" section of `SKILLS.md` in a separate small PR.
9. **One version of each part.** Edit the existing module of a page. Never create a second module or a second HTML file for the same page. Never bring back anything from the `front-final` branch; only look at it.

## 2. Before you start (once)

Use **Git Bash** on Windows for every command below, so the commands work exactly as written.

```bash
cd <your copy of Proyecto_Hospital>
git fetch origin
git status
```

`git status` must say `nothing to commit`. If it shows changes, commit them in your branch or move them aside before you continue.

Then open Claude Code in the repository and paste the prompt of section 6.

## 3. Task A: clean PR 51

Task A has two steps. A1 starts now. A2 starts when the owner tells you block 4 (PR 54) is in `main`, because your front needs the shared contract of block 4 to compile.

### A1. Fix the front findings of the review (now, in your branch as it is)

```bash
git switch front-hallazgos-isaac
git pull --ff-only origin front-hallazgos-isaac
```

Do not merge `main` yet. Fix these points in `app/web/src/`:

| File in `app/web/src/` | What to change |
| --- | --- |
| `final/medico/consulta/load.ts` | `.catch(() => null)` turns every failure into "El expediente se abre 24 horas antes…". Use `null` only for the errors `RECORD_NOT_OPEN` and `RECORD_APPOINTMENT_NOT_FOUND`. For any other error, show its Spanish message (rule 13). |
| `final/medico/perfil/main.ts` | `.catch(() => null)` throws the API's message away. Show the `ErrorCode` message, not a generic "Recargue la página". |
| `final/medico/perfil/components/schedule.ts` | Remove the non-null assertion `blocks[0]!` (rule 5). Show the times with `ui/format.ts` in 12-hour form ("7:00 a. m."), not "07:00". Take the validity dates per block, not only from the first block. Remove the `evening` key: the shifts are `morning`, `afternoon`, and `night`. |
| `final/medico/perfil/components/summary.ts` | Do not show "Atiende a menores" for Pediatría (UI-D05, D-69). |
| `final/medico/ficha/health.ts` | The current value is the newest value of each attribute (D-61), not the newest row: a row may hold only the weight or only the height. |
| Measurement labels | Use "Registrado por el médico en consulta" (D-61), never "Medido por el médico en consulta". |

Run the checks of section 5, commit with a Spanish message, and push normally (`git push origin front-hallazgos-isaac`).

### A2. Bring `main`, drop the server and database, and connect your front (when the owner says block 4 is in `main`)

```bash
git fetch origin
git switch front-hallazgos-isaac
git merge origin/main
```

The merge will report conflicts. That is expected. Run these two commands **even if there are conflicts**. They make the database, server, shared contract, docs, and `.claude` folders exactly equal to `main`, and delete the files your branch added there:

```bash
git checkout origin/main -- espanol/DB app/server app/shared docs espanol/docs .claude
git diff --name-only --diff-filter=A origin/main -- espanol/DB app/server app/shared docs espanol/docs .claude | xargs -r git rm -f
```

Check that nothing in those folders differs from `main`. This command must print nothing:

```bash
git diff --stat origin/main -- espanol/DB app/server app/shared docs espanol/docs .claude
```

This removes:
- your migrations `039_datos_rubrica_minimos.sql`, `040_expediente_perfil_medico.sql`, and `041_reembolso_caso_pago_publico_alergias.sql`;
- the SQL test and demo scripts;
- the routes `doctorFile.ts`, `doctorAllergies.ts`, `incompleteCase.ts`, and your `publicPayment.ts`, with their tests;
- your errors 51280 and 51281;
- your `hospital_completo.sql`, `glosario.md`, and `rubric-3p-map.md` changes;
- `.claude/launch.json`.

The owner keeps a copy of all of it. Your idea of the three tables below ten rows is used by the owner's demo-data block.

Now list the conflicts that remain. They are all in `app/web/`:

```bash
git diff --name-only --diff-filter=U
```

For each file it lists, open it and resolve the conflict:
- Lines that come from `main` (the side after `=======`) include the owner's fixes from PR 53. Keep them.
- Keep your new lines too when they do something different.
- If you cannot tell which side is right, take `main`'s version of that file with `git checkout origin/main -- <file>` and write down what you lost.

Then commit the merge:

```bash
git add <each file you resolved>
git commit -m "Fusionar main y dejar la base, el servidor y el contrato iguales a main"
```

Now connect the front to block 4:

```bash
npm --prefix app run typecheck
```

Every error it prints is a place where your front still uses your old contract. Fix each one with this table. The comments in `app/shared/contract.ts` in `main` are the reference; read them.

| Your screen | Your old call | The route in `main` |
| --- | --- | --- |
| Pagar con línea de captura (`acceso-linea/`) | `GET /api/public/capture-line?folio=&reference=` and `POST /api/public/capture-line/payment` | `POST /api/public/appointment-payment/lookup` (`PublicPaymentLookupRequest` → `PublicPaymentStatus`) and `POST /api/public/appointment-payment/pay` (`PublicPaymentPayRequest` → `PublicPaymentResult`) |
| Consulta incompleta, refund (`paciente-caso/`) | `POST /api/appointments/:folio/incomplete-case/refund` with `{ patientId }` | `POST /api/appointments/:folio/incomplete-refund` with no body → `IncompleteRefundResult` |
| Allergies in the consultation (`final/medico/consulta/`) | `POST /api/staff/doctor/consultations/:folio/allergies` | No separate route. The allergies travel inside the autosave: `allergies?: string[]` in `SaveConsultationRequest` (at most 20, 1 to 200 characters each, no repeats ignoring case: `ALLERGY_LINE_DUPLICATED`). The consultation returns them as `allergies: AllergyLine[]`. They follow the autosave and revision rules (D-30, RN-45). |
| Ficha, history (`final/medico/ficha/history.ts`) | You received the whole history and cut it to 3 yourself | Without `?date=` the server already returns only the last 3. "Ver otros" must call the route again with `?date=YYYY-MM-DD`. Rows with `statusCode` 8 are incomplete consultations: show them as such, not as ordinary previous consultations. |
| Ficha, service result | Not available before | `GET /api/staff/doctor/patients/:patientId/service-results/:requestId` now exists. If the canvas shows "Ver resultado", use it. |

Then fix these front points that the review of your commit 23d89d5 found:

| File in `app/web/src/` | What to change |
| --- | --- |
| `final/medico/consulta/components/allergy-field.ts` | Delete it. The field must not call the API (rules 2 and 4). The allergies become lines of the consultation in progress, like the medication lines: the form keeps them and the autosave sends them as `allergies`. |
| `paciente-caso/` | After an error, enable the button again (it stays dead on "Enviando…") and show the Spanish message of the error (rule 13). In `view.ts`, remove `.catch(() => undefined)`. |
| `acceso-linea/` | Remove the submit code that nothing uses anymore (rule 10). The page only limits by the folio and the payment reference (D-139); do not limit it to patients without an account unless the owner decides so. |
| `final/medico/perfil/components/schedule.ts` | Make sure the four points of A1 are done; the review found only one. |

Delete the client functions you no longer use (`publicLine`, `payPublicLine`, `chooseCaseRefund`, `recordAllergy`), then run the checks of section 5, commit, and push:

```bash
git push origin front-hallazgos-isaac
```

Tell the owner: "PR 51 listo para revisión", with the last commit's SHA (`git log -1 --format=%H`).

## 4. Task B: the look of every screen (when the owner tells you the shared layer is in `main`)

### B1. What the owner gives you

- The shared style layer in `main`:
  - the tokens in `style.css`;
  - the class recipes in `ui/look-frame.ts`, `ui/look-form.ts`, and `ui/look-list.ts`;
  - the notices in `ui/notice.ts`;
  - `button()`, `field()`, `heading()`, and the frames already restyled.
- One checklist per area in `teammates/tasks/style/` (it arrives in `main` with the shared layer): `acceso.md`, `paciente-citas.md`, `paciente-servicios-datos.md`, `medico.md`, `recepcion.md`, `caja.md`, `admin.md`. Each item says the page, the file, the element, what the canvas shows, and the exact change, with the constant to use. The items are ordered high priority first.
- The canvases, which are the source of truth for the look:

  | Canvas | Link |
  | --- | --- |
  | Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs |
  | Paciente | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW |
  | Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK |
  | Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 |
  | Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu |
  | Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL |

### B2. Order, one branch and one PR per area

Recepción, Caja, and Administración come first, because PR 51 does not touch them. Acceso, Paciente, and Médico come after PR 51 is merged, because PR 51 changes files there.

| Order | Area | Branch | Checklist |
| --- | --- | --- | --- |
| 1 | Recepción | `estilo-recepcion` | `teammates/tasks/style/recepcion.md` |
| 2 | Caja | `estilo-caja` | `teammates/tasks/style/caja.md` |
| 3 | Administración | `estilo-admin` | `teammates/tasks/style/admin.md` |
| 4 | Acceso | `estilo-acceso` | `teammates/tasks/style/acceso.md` |
| 5 | Paciente: inicio, agendar, citas, cancelar, reembolsos, caso | `estilo-paciente-citas` | `teammates/tasks/style/paciente-citas.md` |
| 6 | Paciente: servicios, mis datos, menores | `estilo-paciente-servicios` | `teammates/tasks/style/paciente-servicios-datos.md` |
| 7 | Médico | `estilo-medico` | `teammates/tasks/style/medico.md` |

To start an area:

```bash
git fetch origin
git switch -c estilo-recepcion origin/main
```

Open a draft PR as soon as the first screen is done, so the owner can look early:

```bash
git push -u origin estilo-recepcion
```

Then open the PR on GitHub as a draft, with base `main`.

### B3. How to do one screen

1. Start the app with simulated data (`USE_MOCKS=true` in `app/.env`, as in `app/.env.example`; [setup-demo.md](setup-demo.md) explains the file):

   ```bash
   npm --prefix app run dev
   ```

   Open the page in the browser. The address and port are printed in the terminal.
2. Open the canvas page of that screen next to it. The checklist names it.
3. Apply the checklist items of that screen, high priority first. Use the constants of `ui/look-*.ts` instead of writing the same long class string again.
4. Compare again with the canvas at 1280 px and at 320 px wide. Then use only the keyboard: Tab through the screen and check that the focus is always visible.
5. Run the checks of section 5.
6. Commit only that screen's files:

   ```bash
   git add <files>
   git commit -m "Dar a <pantalla> el aspecto del lienzo"
   git push
   ```

7. Go to the next screen. When the whole area is done, mark the PR "Ready for review" and tell the owner.

If an item of the checklist does not match the code anymore (the file or the element changed), do what the item intends and say so in the PR description.

### B4. Six small fixes that travel with the style

The review of PR 53 left six small fixes in screens of Recepción and Paciente. Do them in the style branch of that area, as the first commit of the branch, so they never collide with PR 51. They are the only behavior changes allowed in Task B:

| Branch | Screen | What to change |
| --- | --- | --- |
| `estilo-recepcion` | Personal | Clear the "unknown" notice when the kind of person changes. |
| `estilo-recepcion` | Registro | The previous lookup must treat only "not found" as not found; any other failure shows its message. |
| `estilo-recepcion` | Llegadas | Refresh the "unknown" banner text after a reschedule. |
| `estilo-recepcion` | Reprogramar | Link the slot error to its radio group with `aria-describedby`. |
| `estilo-paciente-citas` | Citas | The link to book a replacement must respect `canBook`. |
| `estilo-paciente-citas` | Revisión de agendar | A No-show replacement is not "seguimiento del caso"; use the replacement wording the screen already uses elsewhere. |

## 5. Checks before every push

```bash
python scripts/front_quality_check.py
npm --prefix app run typecheck
npm --prefix app test
npm --prefix app run build
```

If `python` does not exist on Windows, use `py`. The first command must report 0 errors, and the other three must end without errors. If you changed a Markdown file, also run `python scripts/trace_check.py`; it must report 0 errors.

## 6. Prompt to paste in your Claude

> Trabajo en el repositorio Proyecto_Hospital. Lee completo `teammates/tasks/handoff-2026-12-08-pr51-and-style.md` (o su versión en español en `espanol/teammates/tasks/handoff-2026-12-08-pr51-and-style.md`) y `teammates/tasks/front-quality.md`, y sigue la guía paso a paso, en orden, sin saltarte ni inventar pasos. Reglas que no rompes nunca:
> - No tocas `espanol/DB/`, `app/server/`, `app/shared/`, `app/web/src/style.css` ni `app/web/src/ui/`.
> - No cambias textos, datos, ids, roles ARIA ni comportamiento al dar estilo.
> - Nada de archivos CSS, `style=""`, colores hexadecimales en TypeScript, `dark:`, `innerHTML`, aserciones `!` ni archivos de más de 150 líneas.
> - Si el lienzo rompe una regla de calidad, gana la regla.
> - No usas la marca `xd`.
> - Nunca haces push forzado ni rebase, y agregas archivos por nombre.
>
> Antes de cada push corres las cuatro verificaciones de la sección 5. Si un paso no funciona como está escrito, o necesitas un dato, una ruta o una clase compartida que no existe, te detienes y me dices qué le tengo que preguntar al dueño. Empieza por la Tarea A, paso A1. El paso A2 y la Tarea B esperan a que el dueño me avise.
