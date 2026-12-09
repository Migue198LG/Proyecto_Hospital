# Style checklist: Reception

Base commit: `3606282` (branch `estilo/capa-compartida`, which is `main` plus the owner's shared style layer; the branch tip `432a7f5` only adjusts shared classes, and this list was checked against it: actions use `w-fit`, so no row needs an alignment fix). The Claude Design canvas is the look to reach, but [front-quality.md](../front-quality.md) prevails wherever the canvas breaks a rule, as the guide [handoff-2026-12-08-pr51-and-style.md](../handoff-2026-12-08-pr51-and-style.md) explains (section 4): where the canvas shows a card, a bordered box, an amber or mint panel, a filled button, a shadow or an icon, this list gives the variant that complies. Do not edit `app/web/src/style.css` or anything in `app/web/src/ui/`: only import what is there. Each item changes only classes and the grouping of existing elements: no texts, data, ids, ARIA roles or behavior. Do the High items first; Medium and Low are optional if time runs out.

All paths are relative to `app/web/src/`. Constants come from `ui/look-form.ts` (`LINK_ROW`, `LINK_ACTION`, `ACTION_QUIET`, `ACTION_PRIMARY_SM`, `FIELD_ERROR`, `HINT`), `ui/look-list.ts` (`SECTION`, `SECTION_HELP`, `ACTS`, `INLINE_PANEL`, `INLINE_TITLE`, `ROWS`, `ROW`, `ROW_NAME`, `ROW_META`, `ROW_END`, `FILTERS`, `FILTER_FIELD`, `DL_SUMMARY`, `DT_SUMMARY`, `DD_SUMMARY`, `CRUMB_LINK`, `statusChip`, `Tone`) and `ui/notice.ts` (`NOTICE`); import them as `../ui/look-list.js`, or `../../ui/look-list.js` from `components/`. Section titles have no shared constant yet: write `text-2xl font-semibold` in the file. The frame (header, side menu, sign-out, skip link) and the page title (`heading(..., 'staff')`) are already done by `ui/staff-frame.ts` and `ui/controls.ts`.

How the page is spaced: the shared `<main>` (`PAGE_MAIN`) already puts 24 px between the blocks of a page, so a block that is a direct child of `<main>` never needs its own `mt-` or `mb-`. Remove the ones named below. After each page, check it at 1280 px and at 320 px (no sideways scroll, every target at least 44 px high, the end column of a row drops under the name below 521 px) and run `python3 scripts/front_quality_check.py`.

Recommended order: Llegadas de hoy first (it creates the shared helper file and is the route of the demonstration), then Cancelaciones, Registro del día, Compra de servicios, Consultas en curso, Citas sin costo, Personal, Registrar personal, Registrar paciente, Horarios de médicos and Ticket del paciente.

## Llegadas de hoy (app/web/recepcion-llegadas.html, canvas Main.dc.html and R06-Llegada-Tecnico.dc.html)

Files: `recepcion-llegadas/view.ts`, `components/rows.ts`, `components/checkin-form.ts`, `components/move-form.ts`, and the new `ui/list-row.ts`.

1. **High.** Rows of every screen below. The canvas rows (`.rows`) show the name at the left (18 px, weight 500), the grey detail lines under it (16 px), and at the right the state and the text actions; below 521 px the right side drops under the name. The owner already added the shared helper `ui/list-row.ts` with `listRow(name, lines, end, extra?)` and `linkButton(text, onClick)`. Do not create a local copy. Import them from `../ui/list-row.js` (or the right relative path), and give every `<ul>` of rows the class `ROWS` from `ui/look-list.ts`. Wherever this list says `ui/list-row.ts`, use `ui/list-row.ts`.
2. **High.** `components/rows.ts:8-14`, `row()`. Today the row is a `li` with `border-b border-line-soft py-3` and a `flex flex-wrap justify-between` box; the name is `font-medium` and the lines `text-sm`. Replace the body with `listRow(name, lines, [statusChip(badge, tone), ...(action ? [action] : [])], extra)` and add a `tone: Tone` parameter (import `statusChip` and `type Tone` from `ui/look-list.ts`). The state is a chip with its own shape (a plain `span` of text today at `:10`). Tones: in `consultationRow` (`:19`) `a.arrivedAt ? 'done' : !a.paid ? 'warn' : 'normal'`; in `serviceRow` (`:35`) `collectionExpired(s) ? 'bad' : s.arrivedAt ? 'done' : 'normal'`. Keep every text as it is.
3. **High.** `components/rows.ts:21` and `:34`, the actions "Registrar llegada" and "Reprogramar" of each row. Today they are `button(…, false)`, a 48 px quiet button. The canvas shows a mint underlined link (`.lnk`). Use `linkButton(text, handler)` from item 1 for the three of them; keep the texts and the handlers.
4. **High.** `view.ts:26-32`, `section()`, the blocks "Consultas" and "Servicios". The canvas shows each block with a 2 px line above, 28 px above and 32 px below, a 22 px title and the help close under it. Today the `section` is `mb-8`, the `h2` `text-xl font-semibold` and the help `mb-2 text-sm text-ink-soft`. Change the `section` to `SECTION` (no `mb-8`), the `h2` to `text-2xl font-semibold`, the help to `SECTION_HELP` and the `<ul>` at `:30` to `ROWS`. The empty line (`message('empty', …)`) stays.
5. **High.** `components/checkin-form.ts:55` and `components/move-form.ts:26`, the form that opens under a row. Today it is `mt-3 flex flex-col gap-4 border-l-4 border-mint bg-mint-bg p-4`: a mint panel with a side bar, and mint is only for actions. Change both to `INLINE_PANEL` (a line above, no fill, no bar). The titles at `checkin-form.ts:37` and `move-form.ts:19` (`font-semibold`) become `INLINE_TITLE`. The canvas shows the check-in as its own page with the summary at the right; keep the form where it is (see "Ask the owner").
6. **Medium.** `components/checkin-form.ts:54` and `components/move-form.ts:25`, the row with the main action and "Cancelar". The canvas puts 28 px between text actions. Today it is `flex flex-wrap gap-3`. Change both to `ACTS`.
7. **Medium.** `components/checkin-form.ts:18-32`, `guardianBox()`, the guardian checkbox. Today it is a hand-made checkbox (`size-5`, `min-h-11`) and an error line of `text-sm text-error`. The canvas shows it as an option row with a 22 px box. Replace the body with the shared `checkbox()` from `ui/controls.ts`: `checkbox({ id: 'guardian', label: <the same text>, checked: p.form.guardianPresent, error: p.form.errors.guardian, onChange: (c) => { p.form.guardianPresent = c; p.onChange(); } })`. It keeps the id `guardian`, the id `guardian-error` and the `aria-describedby`/`aria-invalid` wiring.
8. **Low.** Small text classes in the two forms. `components/checkin-form.ts:48`, "No hay técnicos activos…" is a bare `text-error`: use `FIELD_ERROR` (`ui/look-form.ts`). `components/checkin-form.ts:51` and `components/move-form.ts:20`: `text-sm text-ink-soft` / `text-sm` become `HINT`.

Check at 1280 px and 320 px: the row end (chip and link) sits at the right at 1280 and under the name at 320; open the check-in form of a service, which lists the technicians as rows, and the "Reprogramar" form, whose hour list scrolls inside `max-h-80`.

## Cancelaciones (app/web/recepcion-cancelaciones.html, canvas R05-Cancelaciones.dc.html)

Files: `recepcion-cancelaciones/view.ts`, `components/request-row.ts`, `components/recent.ts`.

1. **High.** `components/request-row.ts:36`, the state of a request ("Pendiente", "Aprobada", "Rechazada"). Today a plain `span` of `text-sm`. The canvas shows a chip with a shape. Replace the `span` with `statusChip(STATE[x.state], TONE[x.state])` and add `const TONE: Record<ReceptionCancellationRequestItem['state'], Tone> = { pending: 'warn', approved: 'done', rejected: 'bad' }` next to `STATE` (`:16`). Same texts.
2. **High.** `components/request-row.ts:37-42`, the row and its actions. Today a `li` with `border-b border-line-soft py-3`, `flex justify-between` boxes, and "Aprobar" and "Rechazar" as `button(…, false)`. The canvas shows name and three detail lines at the left, the chip and two mint text links at the right. Build the row with `listRow(x.patient, lines, end, d ? decisionForm(d, a) : undefined)` from `ui/list-row.ts`, where `end` is the chip plus, when `x.canDecide && !d`, `linkButton('Aprobar', …)` and `linkButton('Rechazar', …)`. The "Confirmar…" button inside the decision form stays `button(…)` (primary).
3. **High.** `components/request-row.ts:21` and `:25`, the decision form. Today `mt-3 flex flex-col gap-3 border-l-4 border-mint bg-mint-bg p-4`. Change it to `INLINE_PANEL` and the action row at `:25` (`flex flex-wrap gap-3`) to `ACTS`.
4. **High.** `components/recent.ts:31-38`, the block "Cancelaciones recientes". Today the `section` is `mt-10` and the `h2` `text-xl font-semibold`. Change the `section` to `SECTION` (no `mt-10`) and the `h2` to `text-2xl font-semibold`.
5. **Medium.** `view.ts:20` and `:30`, the list of requests. The canvas shows it as a block with a 2 px line above. Give the `<ul>` at `:20` the class `ROWS`, and at `:30` wrap the result of `list(a)` in `el('section', { class: SECTION }, [list(a)])`. Do not add a title (see "Ask the owner").
6. **Medium.** `components/recent.ts:14-27`, the two groups and their rows. The canvas shows a 1 px line under each row, name 18 px and grey details. Rows (`:15-19`): `listRow(\`${x.patient}, cita ${x.folio}\`, [the two detail strings], [])`. Group (`:23`) `mt-4` becomes `flex flex-col gap-2`, its `h3` (`:24`) `text-lg font-semibold`, and the `<ul>` (`:25`) `ROWS`.

Check at 1280 px and 320 px: the pending request with its decision form open; the "Aprobar" and "Rechazar" links stay 44 px high and wrap under the chip at 320.

## Registro del día (app/web/recepcion-registro.html, canvas R06-Registro-Llegada.dc.html)

Files: `recepcion-registro/view.ts`, `components/registry-row.ts`.

1. **High.** `components/registry-row.ts:28-31`, the row. Today a `li` with `flex justify-between` boxes, the name `font-medium`, details `text-sm`, and the state at the right as plain `p` lines (`:22`). The canvas shows name and details at the left, a state chip and the window text at the right, and the link under them. Build it with `listRow(x.patient, lines, side, undefined)` from `ui/list-row.ts`, where `side` is: `statusChip(status, x.arrivedAt ? 'done' : 'normal')` (`status` is the string already built at `:21`), then the window text as `el('p', { class: ROW_META, text: WINDOW[x.windowState] })` (it is `text-ink-soft` today), then the link of `:25`.
2. **High.** `components/registry-row.ts:25`, the link "Registrar llegada". Today `inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4`. Use `LINK_ROW` from `ui/look-form.ts`. Keep `href` and `aria-label`.
3. **High.** `view.ts:18-22`, the result of the day. Today a `div` with an `h2` of `text-xl font-semibold`, the count in `mb-2 text-sm text-ink-soft`, and a plain `ul`. The canvas shows the list inside a block with a 2 px line above and a 22 px title. Change the `div` at `:18` to `el('section', { class: SECTION }, …)`, the `h2` to `text-2xl font-semibold`, the count at `:20` to `text-base text-ink-soft` (no `mb-2`) and the `ul` at `:21` to `ROWS`.
4. **Medium.** `view.ts:26-29`, the row with the day field and "Ver el día". The canvas shows the filters in one line, aligned at the bottom, wrapping on narrow screens. Today `mb-6 flex flex-wrap items-end gap-3` and a `w-56` wrapper. Change the row to `FILTERS` (no `mb-6`) and the wrapper to `FILTER_FIELD`. "Ver el día" stays `button(…, false)`.

Check at 1280 px and 320 px: a day with a minor (extra line), a free appointment (the "Sin costo" line) and an open window (the link).

## Compra de servicios (app/web/recepcion-servicios.html, canvas R07-Servicio-Mismo-Dia.dc.html)

Files: `recepcion-servicios/view.ts`, `components/buyer.ts`, `components/line-picker.ts`, `components/recent.ts`.

1. **High.** `components/buyer.ts:15`, `components/line-picker.ts:27` and `components/recent.ts:16`, the three blocks. The canvas shows each block with a 2 px line above, 28 px above and 32 px below, and 14 px between its parts. Today they are `flex max-w-md flex-col gap-3`, `flex flex-col gap-4` and `mt-10`. Change all three `section` classes to `SECTION` (drop `max-w-md`, `gap-*` and `mt-10`). The titles (`buyer.ts:15`, `line-picker.ts:28`, `recent.ts:16`) `text-xl font-semibold` become `text-2xl font-semibold`; keep the "1." and "2." inside the text.
2. **High.** `view.ts:41`, the wrapper of the form. Today `flex flex-col gap-8`. The blocks now carry their own spacing: change it to `flex flex-col`. In `view.ts:30` the total `text-lg font-semibold` becomes `text-2xl font-semibold` (the canvas total is 22 px, weight 600).
3. **High.** `components/line-picker.ts:18-22`, the services already added. Today a `li` with `flex justify-between border-b border-line-soft py-2` and "Quitar" as `button(…, false)`. Build each with `listRow(\`${l.service.name}, ${formatMoney(l.service.price)}\`, [the detail line], [linkButton('Quitar', () => a.onRemove(i))])` from `ui/list-row.ts`, and give the `<ul>` at `:18` the class `ROWS`.
4. **High.** `components/recent.ts:10-14`, the registered purchases. Today a `li` with `border-b border-line-soft py-2` and three `p` lines. Use `listRow(\`${p.folio}: ${p.customer}\`, [the two detail strings], [])` and `ROWS` on the `<ul>`.
5. **Medium.** `components/line-picker.ts:17`, the line list message. When there is an error it is a bare `text-error` paragraph: use `FIELD_ERROR` for that case (the empty case keeps `text-ink-soft`). `:29`, the help `text-sm text-ink-soft` becomes `SECTION_HELP` (it sits right under the title).

Check at 1280 px and 320 px: the radio list of services (`max-h-80`) and the hour list scroll inside their box without hiding the focus ring.

## Consultas en curso (app/web/recepcion-seguimiento.html, canvas R08-Inasistencias.dc.html)

Files: `recepcion-seguimiento/view.ts`, `components/declare-form.ts`.

1. **High.** `view.ts:15-21`, `item()`. The same hand-made row as in Llegadas. Replace the body with `listRow(name, lines, end, extra)` from `ui/list-row.ts` (`end` is the existing `Node[]`; `extra` the declare form).
2. **High.** `view.ts:26`, "Declarar incompleta" in each row. Today `button(…, false)`. The canvas shows a mint underlined link. Use `linkButton('Declarar incompleta', () => a.onStart(x.folio))`.
3. **High.** `view.ts:37-40`, `sec()`, the two blocks. Today `mb-8`, `h2 text-xl font-semibold`, help `mb-2 text-sm text-ink-soft`. Change the `section` to `SECTION`, the `h2` to `text-2xl font-semibold`, the help to `SECTION_HELP` and the `<ul>` to `ROWS`.
4. **High.** `components/declare-form.ts:25`, the form that opens under the row. Today `mt-3 flex flex-col gap-4 border-l-4 border-mint bg-mint-bg p-4`. Change it to `INLINE_PANEL`, and the action row at `:24` to `ACTS`.
5. **Medium.** `components/declare-form.ts:21` and `:23`. The help `text-sm text-ink-soft` becomes `HINT`. The server error (`:23`) is a `p` with `text-error` and `role="alert"`: keep the `role` and change the class to `NOTICE.error` (from `ui/notice.ts`) so it is the red alert, not bare red text.

Check at 1280 px and 320 px: the row with the form open, and the empty line of each block.

## Citas sin costo (app/web/recepcion-sin-costo.html, canvas R08-Cita-Sin-Costo.dc.html)

Files: `recepcion-sin-costo/view.ts`, `components/booking-form.ts`.

1. **High.** `view.ts:22-27`, `row()`. Same hand-made row. Replace the body with `listRow(\`${x.folio}: ${REASON_TEXT[x.reason]}\`, lines, x.canBook && !b ? [linkButton('Agendar', () => a.onStart(x.folio))] : [], b ? bookingForm(b, a) : undefined)`. "Agendar" is a mint text link in the canvas; today it is `button(…, false)`.
2. **High.** `view.ts:43`, the "Buscar" button. A hand-made filled mint button (`min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white`). The canvas draws a bordered button; the rule is no filled or boxed buttons, so use the quiet text action: class `ACTION_QUIET` (from `ui/look-form.ts`). Keep `type="submit"` and the text.
3. **High.** `components/booking-form.ts:34`, the booking form. Today `mt-3 flex flex-col gap-4 rounded-md border border-line p-4`, a box. Change it to `INLINE_PANEL` and the action row at `:33` to `ACTS`.
4. **Medium.** `view.ts:41-42`, the search form. Today `flex flex-wrap items-end gap-3` and a `w-56` wrapper. Change the form to `FILTERS` (keep `novalidate`) and the wrapper to `FILTER_FIELD`.
5. **Medium.** `view.ts:49` and `:36`, the results. Today a `section` with `mt-6` and a plain `ul`. Change the `section` to `SECTION` (no `mt-6`) and the `<ul>` at `:36` to `ROWS`.

Check at 1280 px and 320 px: a row with the booking form open (doctor radios, day field, hour list).

## Personal (app/web/recepcion-personal.html, canvas R04-Personal.dc.html)

Files: `recepcion-personal/view.ts`, `components/staff-row.ts`.

1. **High.** `components/staff-row.ts:39-45`, the row and its state. Today a plain `span` "Activo"/"Inactivo", "Desactivar"/"Reactivar" as `button(…, false)`, and the hand-made row. The canvas shows a chip and a mint text link. Build the row with `listRow(x.fullName, lines, [statusChip(x.active ? 'Activo' : 'Inactivo', x.active ? 'normal' : 'soft'), ...(canToggle(x) && !c ? [linkButton(x.active ? 'Desactivar' : 'Reactivar', a.onStart)] : [])], c ? changeForm(c, a) : undefined)`.
2. **High.** `components/staff-row.ts:27` and `:31`, the form that asks for the reason. Today `mt-3 flex flex-col gap-3 border-l-4 border-mint bg-mint-bg p-4` and `flex flex-wrap gap-3`. Change them to `INLINE_PANEL` and `ACTS`.
3. **Medium.** `view.ts:22`, the list. Give the `<ul>` the class `ROWS` and wrap the list result at `:36` in `el('section', { class: SECTION }, [list(a)])`.
4. **Medium.** `view.ts:31`, the link "Registrar personal". Today a `p` with `mb-4` and a link `font-medium text-mint underline underline-offset-4` (no 44 px height). Remove `mb-4` from the `p` and give the link `LINK_ACTION` (from `ui/look-form.ts`).
5. **Low.** `view.ts:32`, the choice of staff kind. Remove `mb-4` from the wrapper (keep `max-w-md`). The canvas shows two columns here; that needs a change in `ui/choices.ts` (see "Ask the owner").

Check at 1280 px and 320 px: a doctor row (several detail lines), an inactive row, and the blockers list inside an open form.

## Registrar personal (app/web/recepcion-alta.html, canvas R04-Registro-Personal.dc.html)

Files: `recepcion-alta/view.ts`, `components/person-fields.ts`, `components/role-fields.ts`.

1. **High.** `view.ts:24`, the box with the temporary password. Today `my-4 border-l-4 border-amber p-4`: amber is only text, never a box or a bar. Change the class to `NOTICE.info` (from `ui/notice.ts`; no `my-4`, the page gap spaces it). Inside, `:27` `text-sm text-ink-soft` becomes `text-sm`, so the text keeps the blue of the notice; `font-mono text-xl` at `:26` stays.
2. **High.** `view.ts:22`, the line "Se registró a …". Today `text-mint`, but mint is only for actions. Change the class to `text-base font-medium text-ink`; keep `role="status"` and `tabindex="-1"`.
3. **Medium.** `view.ts:46`, the link "Volver a Personal". Today a `p` with `mb-2` and a link `text-mint underline underline-offset-4`. Remove `mb-2` and give the link `CRUMB_LINK` (from `ui/look-list.ts`: 44 px high, mint, underlined).
4. **Medium.** `components/person-fields.ts:19`, the grid of fields. The canvas shows columns of at least 240 px with 24 px between columns and 18 px between rows, so 320 px gets one column with no breakpoint. Change `grid gap-4 sm:grid-cols-2` to `grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5`. At `view.ts:42` change `max-w-3xl` to `max-w-220` (880 px).
5. **Medium.** `components/role-fields.ts:13-18`, `minorsBox()`. A hand-made checkbox (`size-5`). Replace the body with the shared `checkbox({ id: 'minors', label: <the same text>, checked: state.attendsMinors, onChange: (c) => { state.attendsMinors = c; onChange(); } })` from `ui/controls.ts`. `:26`, the help `text-sm text-ink-soft` becomes `HINT`.

Check at 1280 px and 320 px: the doctor kind (the longest form) and the result with the temporary password.

## Registrar paciente (app/web/recepcion-paciente.html, canvas R03-Registro-Paciente.dc.html)

Files: `recepcion-paciente/view.ts`, `components/patient-form.ts`.

1. **High.** `view.ts:21`, the box with the temporary password. Same as item 1 of Registrar personal: class `NOTICE.info` instead of `my-4 border-l-4 border-amber p-4`; `:24` `text-sm text-ink-soft` becomes `text-sm`; `font-mono text-xl` at `:23` stays.
2. **High.** `view.ts:19`, the line "Se registró a …". Today `text-mint`. Change the class to `text-base font-medium text-ink`; keep `role="status"` and `tabindex="-1"`.
3. **Medium.** `components/patient-form.ts:24`, the grid of fields. Change `grid gap-4 sm:grid-cols-2` to `grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5`. At `view.ts:38` change `max-w-3xl` to `max-w-220`.

Check at 1280 px and 320 px: the form and the result with the temporary password.

## Horarios de médicos (app/web/recepcion-horarios.html, canvas R04-Ficha-Personal.dc.html)

Files: `recepcion-horarios/view.ts`, `components/doctor-choice.ts`, `components/current-blocks.ts`, `components/block-editor.ts`.

1. **High.** `view.ts:37` and `:24`, the editor of the new schedule. The canvas shows it in a box with a border and an accent bar on top; the rule is no boxes, so it is a panel with a line above. Change the `section` class `flex max-w-3xl flex-col gap-4` to `${INLINE_PANEL} max-w-205`, and its `h2` (`:24`) `text-xl font-semibold` to `INLINE_TITLE`. The action row at `:36` (`flex flex-wrap gap-3`) becomes `ACTS`.
2. **High.** `view.ts:44` and `:47`, the block "Horario actual". Change the wrapper `div` at `:47` (`flex flex-col gap-4`) to `SECTION`, and the `h2` at `:44` to `text-2xl font-semibold`. The editor of item 1 now sits inside this block as its panel.
3. **High.** `components/block-editor.ts:10-12`, each block of the editor. Today `flex flex-col gap-4 rounded-md border border-line p-4`, a box, and a grid with `sm:grid-cols-3`. Change the `li` to `@container flex flex-col gap-4 border-t border-line-mid pt-4`, its `h3` (`:11`) to `text-lg font-semibold`, and the grid (`:12`) to `grid grid-cols-1 gap-4 @min-[641px]:grid-cols-3` (the columns follow the width of the block, not the window).
4. **High.** `view.ts:25`, the help line. It writes the shifts as "07:00 a 14:00" and "14:00 a 21:00": the rule is 12-hour times through `ui/format.ts`. Export `clock` from `components/current-blocks.ts:11` and build the two ranges with it (`clock('07:00')`, `clock('14:00')`, `clock('21:00')`, which give "7:00 a. m.", "2:00 p. m.", "9:00 p. m."), keeping the rest of the sentence. This is the only item that touches a literal text, and only its time format.
5. **Medium.** `components/doctor-choice.ts:21`, the specialty and doctor choice. The canvas shows a block with the 2 px line and the two groups side by side from 561 px. Change the `section` to `${SECTION} @container` and put its children inside one `div` with class `grid max-w-205 grid-cols-1 gap-x-8 gap-y-6 @min-[561px]:grid-cols-2`. At `view.ts:54` the wrapper `flex flex-col gap-8` becomes `flex flex-col`.
6. **Medium.** `view.ts:29` and `:36`. The server error at `:29` (a `p` with `text-error` and `role="alert"`) keeps its `role` and takes the class `NOTICE.error`. The list of folios at `:35` stays.
7. **Low.** `components/current-blocks.ts:20-22`, the blocks in force. Change the `<ul>` `max-w-3xl` to `max-w-205` and the `li` to `DL_SUMMARY` (`ui/look-list.ts`); the first `span` keeps `font-medium`, the second keeps `text-sm text-ink-soft`.

Check at 1280 px and 320 px: three blocks in the editor (the three columns stack at 320) and the doctor choice with a long list of doctors.

## Ticket del paciente (app/web/recepcion-ticket.html, no canvas for reception; see "Ask the owner")

Files: `ticket/view.ts` (the page of `recepcion-ticket/main.ts`, which has nothing to change). This file is shared with administration's ticket page: the items are the same as in [admin.md](admin.md), so do them once; if one of the two checklists was already done, these are already done. The document pattern is the `.doc` of the cashier's canvas `K04-Tickets.dc.html` (a header with a 2 px ink line, rows with a 1 px line, the total below), without its box.

1. **High.** `ticket/view.ts:31`, the "Emitir ticket" button. A hand-made filled mint button (`min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white`). Use `ACTION_PRIMARY_SM`; keep `type="submit"` and the text.
2. **High.** `ticket/view.ts:19-21`, the ticket as a document. Today the `<section>` is `mt-6 flex max-w-3xl flex-col gap-3 rounded-md border border-line p-4`. Change it to `flex max-w-205 flex-col gap-3.5` (no outer border, no radius, no padding, no `mt-6`); keep `id="ticket"`, `tabindex="-1"` and `aria-label="Ticket"`. Wrap the `h2` (`:20`) and the meta line (`:21`) in one `div` with class `border-b-2 border-ink pb-3`. The `h2` keeps `text-xl font-semibold`; the meta line keeps `text-sm text-ink-soft`.
3. **Medium.** `ticket/view.ts:29-30`, the search row. Change the form to `${FILTERS} print:hidden` and the `w-56` wrapper to `FILTER_FIELD`. Keep `novalidate`.
4. **Medium.** `ticket/view.ts:15-18`, each line of the ticket. Change the `<li>` to `DL_SUMMARY`, the first `span` (description) to `DT_SUMMARY` and the second (amount) to `DD_SUMMARY`.
5. **Low.** `ticket/view.ts:23-24` and printing. The total `text-lg font-semibold` becomes `text-xl font-semibold`. After items 2 to 4, open the print preview: only the ticket must appear (the frame hides the header, the menu and the skip link; the search form and "Imprimir" keep `print:hidden`). Do not add any element that shows when printing outside `#ticket`.

## Ask the owner

These are in the canvas but not in the screens today, or they break a decision or a rule. They are not part of this pass; do not build them.

1. **Section titles and numbered questions.** The canvas gives every block a 22 px title and a help line (for example "Solicitudes de cancelación de médicos", "Datos del empleado", "Datos de la persona") and writes forms as numbered questions ("¿Qué identificación oficial presentó?", "¿Para quién es el servicio?") with the number in mint. The screens have fewer titles and no questions; those titles would be new text, and a mint number breaks the mint rule (a plain ink number is allowed).
2. **Search and filters.** The canvas has a search box with a "Buscar" button, the filters "Periodo", "Tipo" and "Estado", a result count and "Quitar búsqueda y filtros" in "Registro de llegada", "Cancelaciones" (search an appointment to cancel on the patient's behalf), "Personal" and "Compra de servicios" (search a patient by name, e-mail or phone). The screens search by a day or by a number. New fields, texts and routes.
3. **Personal as tables.** The canvas shows the staff in two tables ("Cuentas del personal" and "Técnicos") with the headers "Nombre", "Identificador institucional", "Tipo", "Estado". The screen uses rows without headers; the headers would be new text. The table constants (`TABLE_WRAP`, `TABLE`, `TH`, `TD`) exist in `ui/look-list.ts` if the owner wants them.
4. **Registro de llegada layout and detail.** The canvas puts the start time in a left column, adds "Ver detalle" on every row and a detail page (`R06-Detalle.dc.html`), and offers "Registrar llegada y asignar técnico" and "Ir a Inasistencias y reposiciones" links. The screen shows the time inside a detail line and has no detail page.
5. **Check-in as a page.** The canvas shows the check-in as its own page ("Registrar llegada y técnico") with a summary at the right and a result screen "Llegada registrada". The screen opens an inline form under the row. The confirmation dialogs of the canvas ("Aprobar", "Rechazar", "Desactivar") are inline panels in the screen on purpose (rule: inline confirmations use `INLINE_PANEL`; only a real `<dialog>` uses the dialog look).
6. **Two-column and tile choices.** The canvas shows option groups in two columns from 561 px ("Tipo de personal", doctors and specialties, laboratories) and the hours as a grid of tiles. `radios()` in `ui/choices.ts` has no `cols` option and the slot picker has no tile variant (`RADIO_TILE` exists). Changing them is a change to the shared layer.
7. **Dates and genders.** The canvas asks the date as day, month and year, and the gender as a drop-down. The screens use a date input and radio rows. That changes behavior.
8. **Registration results.** The canvas shows a saved registration as a data list (`DL_ROW`) with a status chip beside the name, "Contraseña temporal" as one row and "Ver expediente" / "Registrar otro" actions, and a read-only "Identificador institucional: Se genera al guardar" box. The screens print one sentence plus the password notice. New texts and layout.
9. **Empty states.** The canvas gives each empty list a title and an explanation with a link ("No hay llegadas por registrar", "No hay solicitudes de médicos pendientes"). The screens show one grey line. `EMPTY`, `EMPTY_TITLE` and `EMPTY_LINE` exist, but the texts are new.
10. **Canvas screens with no page.** There is no page for "Inicio" (`Main.dc.html`: "Llegadas por registrar", "Citas con «No acudió» de hoy", "Consultas incompletas con seguimiento"), "Pacientes", "Expediente administrativo", "Agendar cita", "Ficha del personal" or "Detalle de cita o servicio". D-130 withdrew a separate agenda view; confirm that "Llegadas de hoy" is the page that wears the look of "Inicio" and "Registro de llegada".
11. **Ticket without canvas.** There is no canvas for the ticket in reception or administration. The items follow the cashier's document and the rules. Is that the intended look?
12. **Shared layer gaps.** There is no constant for the 22 px section title (`text-2xl font-semibold` is written in the file), `field()` has no 48 px variant for filters (it keeps the 52 px `INPUT`), and `button()` in `ui/controls.ts` cannot draw the mint text link of a row, so the owner added `linkButton` and `listRow` in `ui/list-row.ts` (done).
13. **Status tones.** The registry rows come with `statusCode` as a string and `STATUS_TONE` is keyed by number, so this list only uses the flags the data already has (arrived is `done`, paid and waiting is `normal`). Does the owner want "No acudió" and the canceled states as `bad` and "Atendida" as `done` in "Registro del día"?
14. **Long help texts.** The canvas help lines run to three lines. The rule for long help is "Leer más" with its "Leer menos"; that is a behavior and is excluded from this pass.
15. **Icons, compact menu and dates.** The canvas puts icons in notices and empty states, turns the side menu into a "Menú" button under 1024 px, shows a full page for "Disponible solo desde la red del hospital" and writes a date line under some titles. Icons and the compact menu are excluded; the page for the network and the date lines belong to the shared frame or would be new text.
