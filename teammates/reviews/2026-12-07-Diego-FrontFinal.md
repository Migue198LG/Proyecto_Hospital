# Review: final front by Diego

| Field | Value |
| --- | --- |
| Submission | Diego's final front, branch commit `f29a374`, merged into main in PR 39 (commit `914dbe9`) as `app/web/final/` and `app/web/src/final/` (named, not linked) |
| Files reviewed | 32 HTML pages in `app/web/final/`, the TypeScript pages and helpers in `app/web/src/final/`, five custom CSS files, and the `app/package.json` change in commit `e9999da` |
| Author | Diego |
| Received | 2026-12-06 (merged through PR 39) |
| Reviewed by | Claude Code, on behalf of the repository owner |
| Review date | 2026-12-07 |
| Sharing | shared in commit `914dbe9` |
| Verdict | needs changes |

## Summary

The final front covers the patient, doctor, and access screens of the briefs, and the visible behavior is largely right: the booking, cancellation, refund, minors, and consultation flows work against local mocks, the light palette and 12-hour times follow the approved design, and contrast meets WCAG 2.1 AA. It does not follow the 14 front quality rules in `teammates/tasks/front-quality.md`: it fails rules 1, 2, 3, 5, 7, 8, 10, 11, 12, and 14 and is partial on rules 4, 6, 9, and 13. Rule 11 is judged by direct comparison with the approved canvas. The mechanical checker `scripts/front_quality_check.py` finds 285 errors on this tree (rule 1: 32, rule 3: 68, rule 5: 121, rule 7: 39, rule 8: 11, rule 10: 13, rule 12: 1). Several screens also differ from `docs/04-view-design.md` and the briefs (doctor agenda, profile, incomplete states, money calculated in the browser). Next: the front is rebuilt to comply, as described in "What is being done" below.

## Scope and references used

- Compared with: `teammates/tasks/front-quality.md` (the 14 rules, sections 2, 3, and 5), `app/web/final/README.md`, the briefs `block-1-patient.md` and `block-2-doctor-access.md` (both state that a PR breaking the guide is not merged), `docs/04-view-design.md` (UI-P01–UI-P10, UI-D01–UI-D08, UI-C01–UI-C03), D-114, D-121, D-122, D-136, D-142, D-143, and the approved Clínica blanca design rules.
- Method: three independent lenses (the 14 rules, the briefs, design and accessibility), each finding verified against the code; the mechanical checker was run on Diego's tree; `npx tsc -p tsconfig.json --noEmit` exits 0 (strict). The full `npm run typecheck` fails only in `tsconfig.server.json` because `pdfkit` is missing from `node_modules`, which is not Diego's code.
- Not reviewed: `npm run build` (it writes `dist/`), the 320 px and keyboard tests, the per-state screenshots, the "AI use" section of the PR description, and unused code.
- Mocks are expected at this stage, so their use alone is not a failure (see rule 6).

## Findings

### Quality rules

| # | Rule | Status | Evidence |
| --- | --- | --- | --- |
| 1 | Each `.html` is only a shell | fail | 0 of 32 pages have `<div id="app"></div>`; `final/index.html` has 168 lines, `crear-cuenta.html` 171; `solo-red.html:11-35` holds a whole card; `medico/agenda.html:7-14` links three stylesheets and holds `<header>` and `<main>` |
| 2 | All UI in TypeScript modules (`main.ts`, `state.ts`, `view.ts`, `components/`) | fail | One flat file per page (`src/final/medico/agenda.ts`); no `main.ts`, `state.ts`, `view.ts`, or `components/`; nothing imports `src/ui/dom.ts`, `format.ts`, or `layout.ts`; `paciente/portal.ts:36` builds the bar with `innerHTML` |
| 3 | Safe DOM, no `innerHTML` | fail | 68 matches in 29 files, for example `medico/recetas.ts:10-14`, `paciente/citas.ts:111,161,170`, `medico/consulta.ts:52`; `esc()` (`paciente/portal.ts:20-22`) lowers XSS risk but the rule forbids the API; `medico/marco.ts:148` puts `a.consult.rx` in an `href` without `esc()` |
| 4 | Events with `addEventListener`, one state, render again | partial | 86 `addEventListener` calls; one `link.onclick` at `acceso/crear-cuenta.ts:109`; state spread over module `let`s (`paciente/menores.ts:11-16`, `medico/agenda.ts:9`); pages redraw by rewriting `innerHTML` |
| 5 | Strict TypeScript: no `!`, no escape casts, types from `contract.ts` | fail | About 129 non-null `!` (`acceso/crear-cuenta.ts:37-52`, `paciente/mock.ts:42-44`, `paciente/portal.ts:21`, `medico/agenda.ts:6`); casts such as `medico/agenda.ts:39`, `medico/consulta.ts:152`; no file imports `app/shared/contract.ts`; no `any` (one comment at `paciente/mock.ts:341`) |
| 6 | Data only through `api.ts` | partial | No `fetch(` in `src/final`, but nothing imports `api.ts` and 34 imports come from `./mock`; mock signatures differ from the routes `api.ts` already exports, so wiring means rewriting each page |
| 7 | Tailwind utilities and theme tokens; no custom CSS | fail | Five custom CSS files, 864 lines: `clinica.css` 193, `paciente/paginas.css` 249, `paciente/portal.css` 232, `medico/medico.css` 102, `acceso/inicio.css` 88; 62 hex values in the CSS (token sets at `clinica.css:22-30`); about 20 `style=` in templates (`medico/agenda.ts:28`, `medico/perfil.ts:18`); no hex in TypeScript |
| 8 | Formatting only through `ui/format.ts`, in hospital time | fail | Own formatters with local `Date` getters (`paciente/fechas.ts:23-34`, `medico/marco.ts:91-98`, `paciente/cancelar.ts:30`, `paciente/reembolsos.ts:17,46`); `toLocaleDateString('es-MX')` without `timeZone` (`paciente/mis-datos.ts:13`, `menor.ts:17`); no `America/Mexico_City` anywhere; 12-hour output is correct |
| 9 | Accessibility | partial | Passes: `:focus-visible` (`clinica.css:52`), 73 labels, 13 fieldsets, 32 `aria-describedby`, 19 `aria-invalid`. Fails: live regions inside `innerHTML` templates rebuilt on each draw (`paciente/agendar.ts:144`, `menores.ts:33,47`, `mis-datos.ts:62-89`); no single live region |
| 10 | Size (~150 lines), owner comment, no console or dead code | fail | Nine `.ts` files over 150 lines (`paciente/mock.ts` 411, `medico/mock.ts` 327, `agendar.ts` 216, `consulta.ts` 205, `mis-datos.ts` 203, `crear-cuenta.ts` 196, `citas.ts` 171, `menor.ts` 169, `marco.ts` 161); three CSS and two HTML files also over; "Owner:" first line in 0 files; no `console.*` |
| 11 | Never paste canvas HTML or CSS | fail | The Acceso al sistema canvas (`C03-Solo-Red`) `<style>` matches `clinica.css` token for token and rule for rule (for example `.skip` at `clinica.css:59-60`, `.bar .wrap` at `:64`); the commit message of `e9999da` says "taken from the approved canvases" |
| 12 | No new npm dependencies | fail | Commit `e9999da` adds `@fontsource/rubik` to `app/package.json` (an owner file), plus lockfile and `vite.config.ts` changes; imported at `clinica.css:3-5`; the reason (offline fonts, `clinica.css:2`) is sensible but needed the owner's request |
| 13 | Every state handled (loading, empty, error by `ErrorCode`, success) | partial | Patient pages have loading, empty, and error states (`paciente/citas.ts:111,161,170`, `menores.ts:146-148`); doctor list pages draw synchronously from the mock with none (`medico/agenda.ts:12`, `recetas.ts:10`, `bitacora.ts:12`); `ErrorCode` appears 0 times; the "session expired" state of block 1 is missing |
| 14 | Section 5 ticked before a PR | fail | Section 5 checks fail on `innerHTML` (68), HTML shell (687 lines, 32 of 32 pages), and the new dependency; the PR text cannot be checked from files; the merge was on the owner's side, so this is not only Diego's lapse |
| s2 | Section 2, folder layout | fail | Pages are `web/final/<role>/<page>.html` with one `.ts` each; no per-page folders; parallel `src/final/ui.ts` and per-role helpers (`paciente/portal.ts`, `medico/marco.ts`); `vite.config.ts:18-21` lists the `final/...` entries |
| s3 | Section 3, exact HTML shell | fail | 0 of 32 pages match: stylesheet links, skip link, `<header>`/`<main>`, and script path `/src/final/<role>/<page>.ts` (`medico/agenda.html:7-15`) |
| s5 | Section 5, definition of done | fail | Typecheck passes; greps for `any`, `fetch`, hex in TypeScript, and `console` pass; `innerHTML`, HTML shell, and new dependency fail; build, 320 px, keyboard, and per-state tests not verifiable here |

## Functional findings against the briefs and `docs/04-view-design.md`

Fail and partial items only. The remaining patient screens, the receipt, the minors, refunds, and the access screens follow the briefs.

| # | Location | Finding | Status | Evidence |
| --- | --- | --- | --- | --- |
| F1 | UI-D01 Agenda | Tabs are "Hoy" and "Próximos 7 días" (rolling `now + 7`), not Monday-to-Sunday "Esta semana" and "Semana siguiente"; "Hoy" excludes only "Por cerrar", so attended appointment CIT-2026-004731 (status 6) appears although UI-D01 hides attended ones; the action goes to the consultation page instead of "Ir a consultas" | fail | `medico/agenda.ts:14,17,26`; `medico/mock.ts:88`; `medico/marco.ts:146`; D-122 |
| F2 | UI-D05 Mi perfil | Read-only data and one contact form; password form has no confirmation field; no working-schedule table; no loading or error states | fail | `medico/perfil.ts:9-25`; D-121, D-136 |
| F3 | UI-P06/UI-P10 and block 1 | The browser calculates money: refund amount from the percentage, the band, and the services total; the front must never compute money | fail | `paciente/cancelar.ts:26,60`; `paciente/textos.ts:53`; `paciente/comprar-servicios.ts:17` |
| F4 | Block 2 section 2.2, public home | Four service prices are written by hand in the HTML; the brief forbids prices in the code | fail | `final/index.html:94-97` |
| F5 | UI-P05 Citas | The "Su sesión venció" state listed in block 1 is missing | partial | `paciente/citas.ts:131-134` |
| F6 | UI-P01 Inicio | Only "paid" is cut to three; "Pendientes de pago" is not limited to three each | partial | `paciente/inicio.ts:24` |
| F7 | UI-D02 Consultas | Text filter only; no "Estado" or "Desde" filters | partial | `medico/consultas.ts` |
| F8 | UI-D02 Consulta | Autosave with revision check and conflict handling work; "Guardar ahora", "Salir con cambios", and `aria-disabled` are absent and texts differ from the canvas | partial | `medico/consulta.ts:40,44,113,123` |
| F9 | UI-D06 Solicitudes | No state filter ("Estado", "Todas") | partial | `medico/solicitudes.ts` |
| F10 | UI-C01 Iniciar sesión | "Ver qué hacer" exists only for the network case, not for every failure | partial | `acceso/iniciar-sesion.html:27` |
| F11 | UI-D02/UI-D03, UI-D04 | Patient panel, history, file, prescriptions, and prescription not re-verified line by line; no contradiction found; own-only visibility follows D-142 and D-143 | partial | `medico/` pages |
| F12 | Clinical data in the browser | The doctor mock stores the whole simulated state, consultations and drafts included, and a demonstration password in `sessionStorage`; block 2 forbids this without exception (fictional data, so partial) | partial | `medico/mock.ts:166-177` |
| F13 | Bitácora identifiers | `bitacora.ts:1` and `marco.ts:1` cite UI-D07, which is withdrawn and never reused; `docs/04-view-design.md` assigns no UI-* to the D-114 log screen, so a new identifier is needed there | partial | `docs/04-view-design.md:70` |

Screens the briefs do not ask for but that follow later decisions are not counted against the work: the log (D-114, D-117), payment by línea de captura (D-139), password change (D-136, D-149, D-150), simulated rejected payment (D-138), and the prescription outside the patient portal (D-142).

## Design and accessibility findings

| # | Area | Finding | Status | Evidence |
| --- | --- | --- | --- | --- |
| A1 | Approved light design | White base, mint accent, purple document references, and 12-hour times follow Clínica blanca; an extra `--ok-*` palette is added | pass | `clinica.css:22-28`; `paciente/paginas.css:8-9` |
| A2 | Contrast | Light theme ratios 3.45:1 to 7.41:1 and dark theme 8.84:1 and above meet AA; printing the prescription in dark mode is untested (`medico/medico.css:101` forces only the body color) | pass | recomputed ratios |
| A3 | Theme | Dark mode switches automatically with `prefers-color-scheme` and there is no way back to light; the briefs ask for a light/dark/system switch; a presenter laptop in dark mode shows the demonstration dark | partial | `clinica.css:34-46`; `paciente/paginas.css:9` |
| A4 | Field errors | Doctor profile and log errors are not tied with `aria-describedby` or `aria-invalid`; "Ver" and "Imprimir" links lack context; access and patient screens do this well | partial | `medico/perfil.ts:19-28`; `bitacora.ts:13,28`; `recetas.ts:17`; `solicitudes.ts:17` |
| A5 | Keyboard | Only `medico/marco.ts:122` and `paciente/menores.ts:122` trap Tab; the dialogs in `mis-datos.ts:168-170`, `menor.ts:157-158`, and `consulta-incompleta.ts:91` handle only Escape and do not return focus; agenda tabs have no `tabpanel`, `aria-controls`, or arrow keys; "Quitar" redraws without moving focus | partial | `medico/agenda.ts:24-27`; `medico/consulta.ts:152` |
| A6 | Dynamic messages | Load error in a `div` without role or focus; `aria-label` on a role-less span; search results not announced | partial | `paciente/inicio.ts:26,90`; `medico/recetas.ts:20`; `bitacora.ts:29-32` |
| A7 | Visual prohibitions | Middle-dot meta strings, uppercase labels, and `.eyebrow` appear although the brief forbids them (the canvas prevails per D-86 if it shows them) | partial | `medico/marco.ts:158`; `medico/medico.css:86`; `paciente/inicio.ts:33,36,46` |
| A8 | Long help text | Doctor screens carry long notices without the approved "Leer más / Leer menos" | partial | `medico/agenda.ts:29-34`; `medico/solicitudes.ts:13` |
| A9 | Spanish quality | Missing singular (`medico/bitacora.ts:17`), "falta" for a list (`medico/consulta.ts:165`), fixed "de hoy" for a 24-hour window (`medico/marco.ts:158`), fixed gender "tutora" (`paciente/inicio.ts:81`), promise of free rescheduling after a doctor cancellation (`medico/solicitudes.ts:13`) | partial | as listed |

## Consistency with project decisions

The behavior respects D-142 and D-143 (the prescription outside the patient portal and own-only reads) and the later decisions listed above. It departs from D-122 (the doctor's agenda and views) and D-121 (the doctor's profile) as detailed in F1 and F2. P-* and PRN-* items are not cited as decisions here.

## Questions and gaps found in the project documents

- `docs/04-view-design.md` has no UI-* identifier for the doctor's log screen (D-114); the owner decides whether to add one.
- Whether to keep `@fontsource/rubik` is the owner's decision; the dependency is already in main through PR 39.
- The README of the final front asks teammates to work against the server mocks (`USE_MOCKS=true`), while the quality rules say data only through `api.ts`; both are consistent once pages use `api.ts`, but the README does not say so.

## What is being done

- The owner's session is rebuilding the final front to comply with the 14 rules on branch `conectar-front-final`: HTML shells with TypeScript modules, `el()` for the DOM, `api.ts` for data, `ui/format.ts` for formatting, Tailwind theme tokens, and the light theme.
- The mechanical checker `scripts/front_quality_check.py` will gate future PRs, so a front that breaks the rules is caught before merge.
- Findings F1–F13 and A1–A9 are handled in the same rebuild; the owner documents are not changed by this review.

## Suggested next steps

- For the author: read `teammates/tasks/front-quality.md` and run `python3 scripts/front_quality_check.py` before any PR; keep to the page folder layout; ask the owner before adding a dependency or touching `app/package.json` or `vite.config.ts`; compute no money in the browser.
- For the project: decide on a UI-* identifier for the log screen; keep the checker in the PR procedure; the PR description of the final front must carry the ticked section 5.
