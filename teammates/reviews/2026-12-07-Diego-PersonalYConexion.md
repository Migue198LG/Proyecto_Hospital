# Review: staff fronts and API wiring by Diego

| Field | Value |
| --- | --- |
| Submission | Diego's branch `avance-tercera-entrega`, commit `5677210`: reception, cashier, and administration fronts, plus the access and patient pages wired to the API (named, not linked) |
| Files reviewed | `recepcion-*`, `caja-*`, `admin-*`, `ticket/`, `ui/` under `app/web/src/`, the access and patient pages under `app/web/src/final/`, and the matching HTML |
| Author | Diego |
| Received | 2026-12-07 |
| Reviewed by | Claude Code, on behalf of the repository owner |
| Review date | 2026-12-07 |
| Sharing | shared in the branch `avance-tercera-entrega` |
| Verdict | needs changes |

## Summary

Diego's branch now signs in against the real API and sends each role to its home, the staff screens cover most of the reception, cashier, and administration briefs, and the patient portal reads real data. The mechanical checker (`scripts/front_quality_check.py`) gives 0 errors on the reception, cashier, administration, ticket, and `ui/` files, but the access and patient pages are not yet rebuilt by the 14 rules and still report 257 errors. The main problems are functional: the patient ticket cannot work with the database permissions (D-147, D-51), several receipt, sale, and refund screens compute or show data the server should own, D-150 is only partly enforced, and live data still contradicts D-119, D-123, and D-83. Most blocking points belong to the backend, which the server session already has. Diego's team should fix the front findings below and rebuild access and patient by the rules.

## Scope and references used

- Compared with `teammates/tasks/front-quality.md` (the 14 rules), `docs/04-view-design.md` (UI-R01–UI-R09, UI-A02–UI-A09, UI-P*), D-30, D-42, D-51, D-76, D-79, D-80, D-83, D-102, D-119, D-123, D-130, D-132, D-139, D-140, D-142, D-145, D-147, D-150, and the Clínica blanca design rules.
- Method: three lenses (cashier and administration, reception, access and patient portal), each finding verified against the code and, where possible, against the API. Reads only; no sale, account, or booking was created except the fictitious records the reception lens left in `Hospital_front` (technician 65, doctor 66 inactive, patient 31 with purchase SRV-2026-000023).
- The live server on port 3000 belongs to main, not to Diego's branch, so the ticket route could not be exercised.
- Not reviewed: the doctor portal (rebuilt in branch `frente-medico`), server code, and SQL beyond what the evidence cites.
- Owner of each finding: front means Diego's team; backend means the server and database session, already assigned; decision-gap means the project owner.

## What passes

### Cashier and administration

- Sign-in is real (`final/acceso/servidor.ts:31`), routes cashier and administrator to their page (`:16-17`), and sends a temporary password to the change screen (`:35-38`).
- `api.logout` accepts 204 (`api.ts:128`); radios keep focus on redraw (`ui/controls.ts:88-98`).
- The cashier's prescription lookup returns and shows only the folio and the medication names (RN-31, D-119(3)).
- Role separation holds live: the cashier gets 403 on the administrator routes and the reverse.
- D-42: incomplete consultations carry no content. No void or incident screens exist; the administrator handles receptionist accounts only, with a reason on deactivation and reactivation. The sale is idempotent.

### Reception

- Real sign-in to `/recepcion-llegadas.html`, mandatory password change at sign-in, `api.logout` on 204, and focus kept on radios and checkboxes.
- Pages now exist for cancellations (UI-R05), service purchases (UI-R07), free appointments and in-progress consultations (UI-R08), schedules (D-121), and the ticket (D-147).
- The server now rejects a service check-in outside the ±15 minutes (51170) and requires a minor's guardian (51015).

### Access and patient portal

- Each role lands on its home page; login errors map to Spanish messages (LOGIN_FAILED, ACCOUNT_INACTIVE, OUTSIDE_HOSPITAL_NETWORK, RATE_LIMITED).
- The forced password change calls the real PATCH and rejects a new password equal to the current one.
- D-142: the portal shows only the prescription folio of an attended appointment, never its content.

## Already fixed since 7b6222c

Sign-in is no longer simulated; the mandatory change at sign-in works (D-150, in part); `api.logout` handles 204; radios and checkboxes keep focus; the reception routes without a page now have one; the server rejects a service check-in outside the window. The other earlier findings were not re-checked in every lens.

## Findings by lens

### Cashier and administration

Major:

1. **Receipt detail never shows a service's SRV folio, laboratory, or slot** (front). `caja-recibos/components/receipt-detail.ts:14-22` matches `requestId` against the catalog `itemId`; live VTA-2026-000014 has `itemId` 2 and `requestId` 20. Fix: match on `lineNumber`, which both responses carry.
2. **Antibiotic verification still asks for "vigencia y saldo" and "se sella / se retiene"** (backend). D-119(3) withdrew both; `caja-venta/components/verification.ts:22-27` renders them because migration 012 still requires them. Fix: migration makes them optional and ignored, then the front removes the two controls and their errors.
3. **A prescription sale can go to a name-only buyer** (backend). `caja-venta/state.ts:97-112` and `buyer.ts:41` allow "Solo nombre" with a prescription medicine; the API does not return the prescription's patient (D-119(3)). Fix: return the patient (id and name) from the folio lookup and enforce it in the procedure.
4. **Live data contradicts D-119, D-123, and D-83** (backend). 11 of 15 receipts show "Anulación ..." under "Una venta cobrada es definitiva" (`caja-recibos/view.ts:22,30`); VTA-2026-000015 holds a "Servicio personalizado"; fraction III medicines are sold; a service is "Realizado, por cobrar". Fix: migrate the removals and clean the seed.
5. **"Cobrar" does nothing visible when a registered buyer is required and none is chosen.** `state.ts:99` sets `errors.buyer`, but `buyer.ts:18-44` never renders it. Fix: render it beside the search field in every state and announce it.
6. **No own-password change for cashier and administrator; the frame ignores `mustChangePassword` on direct navigation** (D-150). `ui/staff-frame.ts:20-34`; `final/acceso/servidor.ts:73-74` needs the `acceso.temporal` mark. Fix: redirect to the change page when the flag is set, add a "Cambiar contraseña" link, and let the page run for a signed-in staff session.
7. **Records and Ticket ask for the internal patient number** (backend). `admin-expedientes/view.ts:15`, `ticket/view.ts:30`; the only route is `GET /admin/records/patients/:id` (`contract.ts:1540`). UI-A09 asks for search, guardian links, and walk-in records. Fix: add the search and extend the record; merge the ticket route with its SQL.
8. **Decided administrator functions have no route or screen** (backend). `admin-comun/frame.ts:2` admits it; `/admin/specialties` answers 404. D-119(4) gives the administrator stock and the account-event log. Fix: expose the procedures; add UI-A04 and UI-A07 pages and an event log. UI-A03 and UI-A05 stay P-02 proposals.

Minor:

- **The cashier front computes money** (decision-gap, corrected from major). `caja-venta/state.ts:73-76`, `components/medications.ts:25`; the contract requires `expectedTotal` and has no quote route. Owner decides: a server quote route, or a recorded exception for the preview.
- **Raw English codes** (front): `admin-expedientes/components/sections.ts:66,70` print `to_perform`, `paid`; `admin-bitacoras/components/rows.ts:32` prints the role without a username. Fix: Spanish maps through `say()`.
- **"Imprimir" prints the header, menu, and every receipt** (front): `ui/staff-frame.ts:25-43`, `caja-recibos/view.ts:36`, `ticket/view.ts:24`. Fix: `print:hidden` on the frame and on the other rows.
- **Lost answers ignore D-145** (front): `admin-recepcionistas/main.ts:73-76` keeps the form for a resubmit. Fix: reload the accounts and say the result is unknown; the owner decides on an idempotency token.
- **Incomplete states** (front): `caja-venta/main.ts:76-78` swallows the service-lines error with no retry; `main.ts:25` keeps stale errors; `ticket/run.ts:24` announces a raw number. Fix: show the API message, add "Reintentar", clear errors on mode change, use `formatMoney`.
- **Walk-in search by name or e-mail, but D-119(1) says name or telephone** (backend): `cashier.ts:137,140`; label at `buyer.ts:32`.
- **Clínica blanca deviations** (front): 42 lines with " · ", boxes that act as cards, and a capitalized weekday mid-sentence (`buyer.ts:15`, `receipt-detail.ts:17,28,31`, `med-row.ts:13`, `sections.ts:37-39`).
- **Creating a receptionist asks for no reason** (decision-gap): UI-A02 requires one for each change; `new-form.ts:8-17` and the request type have none. Owner decides: add a reason or amend UI-A02.

### Reception

Blocker:

1. **The patient ticket (D-147) cannot work with the database** (backend). `app/server/routes/tickets.ts:37-46` reads `dbo.paciente` and `dbo.fn_ticket_paciente` and runs `usp_ticket_paciente`; `app_hospital` has no permission on any of them (checked in `Hospital_front`), and the direct read breaks D-51. Fix: one migration with a procedure for receptionist and administrator actors, and `GRANT EXECUTE`.

Major:

2. **A minor's service check-in always fails** (backend). `StaffServiceTodayItem` has no `isMinor`, `guardianId`, or `guardianName`; `recepcion-llegadas/view.ts:36-37` and `main.ts:75` never send the guardian. Fix: add the fields and validate the guardian as for consultations.
3. **Patients and walk-ins are reached by internal number only** (backend). `recepcion-sin-costo/view.ts:42`, `ticket/view.ts:30`, `recepcion-servicios/components/buyer.ts:12-13`; the nonexistent number 9999 answers "no tiene citas sin costo". Fix: search routes, choose from results, and confirm name and birth date before booking.
4. **Reception cannot change its own password** (front, D-150). `ui/staff-frame.ts:20-34`, `recepcion-comun/frame.ts:8-19`; the route exists (`accounts.ts:43`). Same fix as cashier item 6.
5. **"Registro del día" never shows services and lacks the D-130 scope** (backend). Live: 3 services today, registry `[]`; `fn_registro_llegadas` has only the consultation branch. Fix: add the service branch, then UI-R06 filters and "Ver detalle".
6. **D-140 and technician deactivation are still impossible** (backend). `vw_consultas_en_curso_recepcion` lists only `in_progress`; checked-in appointments with no prescription show "Pagada sin desenlace" with no action (`recepcion-seguimiento/view.ts:30-32`); the technician route answers 404. Fix: allow the declaration for a paid, checked-in appointment and add technician deactivation (D-126).

Minor:

- **Late responses overwrite newer state** (front): `recepcion-horarios/main.ts:45,57` can copy doctor A's blocks into doctor B's editor; same in `recepcion-servicios/main.ts:43`, `recepcion-sin-costo/main.ts:68`, and Llegadas. Fix: assign only if the request still matches.
- **Horarios: failures look empty, generic rejections** (front): `main.ts:42-51`, `doctor-choice.ts:16-19`, `state.ts:57-66` ignore the stated two-hour minimum and shift boundaries.
- **Format breaks** (front): 24-hour times in `current-blocks.ts:18`, `view.ts:25`, `state.ts:62`; short dates for effective dates; raw money in `servicios/main.ts:18`; floats summed in the browser. Fix: `formatClock`, `formatDate`, `formatMoney`, cents.
- **Clínica blanca deviations** (front): middle dots in `staff-frame.ts:27`, `rows.ts:17,26`, `registry-row.ts:16-17`, `line-picker.ts:19-26`; mint on non-actions; boxed panels; long help without "Leer más".
- **"Registrar llegada" appears outside the window** (backend): `rows.ts:29`; `StaffServiceTodayItem` has no `windowOpen`.
- **Backend and seed contradict D-119, D-123, D-132** (backend): "Realizado, por cobrar" (`019_servicios.sql:1298`), "Servicio personalizado", and the absences routes. Fix: remove them in a migration.
- **The printed ticket includes the staff header and menu** (front): `ticket/view.ts:24,29`, `ui/staff-frame.ts:66`.
- Still pending from the earlier review and without a finding of their own: UI-R03, UI-R04, UI-R07 (walk-in registration), UI-R09 (detail), D-145 in the records, server errors shown as the reason field's error, out-of-network redirect to `solo-red.html`, empty date in Registro, no loading state for technicians.

### Access and patient portal

Major:

1. **Cancellation computes the refund in the browser** (front). `datos.ts:349-353`, `cancelar.ts:26-30,60`, `textos.ts:50-54`, while `api.cancellationPreview` exists. Fix: load the preview and render `estimatedRefund`, `currentPercent`, and the bands; delete `refundPct`.
2. **Hours and days use the laptop's local zone** (front). `datos.ts:71,143,176,273,313`, `fechas.ts:17-34`, `cancelar.ts:30`, `reembolsos.ts:17,46`. Booking sends a local hour with a fixed `-06:00`. Fix: derive them in America/Mexico_City through `ui/format.ts`; book with the slot's own `startAt`.
3. **The free replacement after No-show cannot be booked** (front, D-80, D-102). `datos.ts:162` keeps only `incomplete_consultation`; live `/free-appointments` returns `no_show` with `canBook`. Fix: turn every benefit with `canBook` into a bookable item, with its deadline.
4. **Unpaid services show as paid** (front). `datos.ts:124,177`, `servicios.ts:29`, `servicios-comprobante.ts:27,38`; live SRV-2026-000020 has `paid:false`. Fix: keep the server's state and show "Pendiente de cobro en caja".
5. **"Descargar comprobante (PDF)" calls `window.print()`** (front, D-76, D-142). `citas.ts:158`, `agendar-comprobante.ts:133`, `servicios-comprobante.ts:42`; the server serves `receipt.pdf`. Fix: link to it, only when `receiptAvailable`.
6. **No route to choose the incomplete-consultation refund** (backend, D-79). `datos.ts:369-373` always returns `{ok:false}`. Fix: procedure and POST route; until then disable the option and say so.
7. **The public "Pagar con línea de captura" page (D-139) is still simulated** (backend). `acceso/pagar-linea-captura.ts:4` imports `./mock`; there is no public lookup or payment route (D-04, D-138).
8. **The doctor lands on a simulated portal with another doctor's identity** (front). `final/medico/marco.ts:5,15-16,43-45` reads `sessionStorage` and `mock`; sign-out leaves the server session alive. The doctor portal is rebuilt in branch `frente-medico`; do not edit it.
9. **D-150 is only partly enforced** (front). `ui/staff-frame.ts:53-62` and `datos.ts:186-197` check only the role; `api.ts:131` ignores `PASSWORD_CHANGE_REQUIRED`; a marked account sees a blank page. Fix as cashier item 6.
10. **A consultation cancelled for non-payment shows an invalid date** (front, corrected from minor). `citas.ts:78` renders `stamp(a.cancelledAt!, true)`, never filled (`datos.ts:142-147`). Fix: use an API field or omit the row.
11. **No loading or error state; about 30 requests per page** (front, corrected from minor). `datos.ts:224` top-level `await load()`; any failure leaves a blank page. Fix: loading and error states with retry; load per page and fetch results on demand.
12. **Writes in Mis datos and the minor's page fail silently** (front, corrected from minor). `mis-datos.ts:130-160,199`, `menor.ts:139-150`; `datos.ts:425-432` blames the password for every failure. Fix: catch and show the API message per `ErrorCode`.
13. **The CSS adds a dark theme** (front, corrected from minor). `final/clinica.css:34,129`, `paciente/paginas.css:9`. The design is light only. Fix: remove the blocks now.
14. **Quality rules not met** (front): 257 checker errors (67 `!`, 43 date formats outside `ui/format.ts`, 40 `innerHTML`, 29 files without the owner line); each page breaks rules 1, 2, and 7; `servidor.ts` exceeds 150 lines. Fix: rebuild by the rules.

15. **The login e-mail lives only in `sessionStorage`; the CURP is never shown** (backend, corrected from minor). `servidor.ts:33,82`, `datos.ts:204-212`. Fix: expose both in a `/api/me` read; stop storing personal data in `sessionStorage`.

Minor:

- **Room and incomplete-case author are invented** (front): `datos.ts:139,164`, `citas.ts:75`, `consulta-incompleta.ts:48`. Fix: keep the appointment's `room`; omit what the API does not return.
- **No 8-character check at registration; README says the change is simulated** (front): `crear-cuenta.ts:108`; `app/README.md:48` and its mirror.

## Consistency with project decisions

The branch follows D-42, D-142, and RN-31 for clinical content and cashier permissions, and its role separation is enforced on the server. It contradicts D-147 and D-51 (ticket), D-119 and D-123 (data and antibiotic controls), D-130 (registry), D-150 (own password), and D-76 (PDF). The front-quality rules are not met on access and patient.

## Questions and gaps found in the project documents

- Quote route or exception for the cashier preview total (cashier findings).
- Whether registering a receptionist needs a reason (UI-A02) and whether registrations get an idempotency token (D-145).
- UI-A03 and UI-A05 stay P-02 proposals; the review did not turn them into requirements.

## Suggested next steps

- For Diego's team: fix the front findings above, rebuild access and patient by the 14 rules, remove the dark theme, and leave `web/src/final/medico` and `api-medico*.ts` alone.
- For the server session: the backend findings (ticket permissions, minor service check-in, search routes, D-130 registry, D-140, antibiotic flags, seed cleanup, refund choice, public payment routes, `/api/me`).
- For the project owner: the two decision-gap items.
