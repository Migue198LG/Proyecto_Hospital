# Handoff 2026-12-07: access and patient front rebuilt under front-quality

For whoever continues the work (Isaac's agent or any teammate). Read `front-quality.md` first; everything below follows it.

## What this commit contains

The access pages and most of the patient portal were rebuilt one folder per page (`main.ts`, `state.ts`, `view.ts`, `components/`): no `innerHTML`, `el()` only, files under 150 lines with an owner comment, Tailwind tokens, dates and money through `ui/format.ts`, bare HTML shells. Behavior, data, and texts are those of the earlier pages; all of them run on the real API and database.

| Page (shell in `app/web/final/`) | Module in `app/web/src/` | Tested against the database |
| --- | --- | --- |
| `index.html` | `acceso-inicio/` | yes |
| `iniciar-sesion.html` | `acceso-login/` | yes |
| `crear-cuenta.html` | `acceso-registro/` | yes |
| `cambiar-contrasena.html` | `acceso-contrasena/` | yes |
| `solo-red.html` | `acceso-red/` | yes |
| `pagar-linea-captura.html` | `acceso-linea/` (honest "not available yet": no public route for D-139) | yes |
| `paciente/inicio.html` | `paciente-inicio/` | yes |
| `paciente/citas.html` | `paciente-citas/` | yes |
| `paciente/cancelar.html` | `paciente-cancelar/` | view only, no real cancellation run |
| `paciente/reembolsos.html` | `paciente-reembolsos/` | yes |
| `paciente/consulta-incompleta.html` | `paciente-caso/` (refund choice shows "not available": no route for D-79) | yes |
| `paciente/agendar.html` | `paciente-agendar/` | yes |
| `paciente/agendar-revision.html` | `paciente-revision/` | yes (booked CIT-2026-000093) |
| `paciente/agendar-comprobante.html` | `paciente-comprobante/` | yes (declined, then paid) |
| `paciente/comprar-servicios.html` | `paciente-servicios-compra/` | yes |
| `paciente/servicios-horario.html` | `paciente-servicios-horario/` | yes |
| `paciente/servicios-revision.html` | `paciente-servicios-revision/` | yes (declined, then paid SRV-2026-000024) |
| `paciente/servicios-comprobante.html` | `paciente-servicios-comprobante/` | yes |
| `paciente/servicios.html` | `paciente-servicios/` | yes (list, detail, result) |

Shared pieces: `acceso-comun/` (sign-in, registration, public frame, password field), `paciente-comun/` (frame, records, texts, radio cards, flow steps, purchase summary, drafts in `sessionStorage`), and in `ui/`: `days.ts` (hospital-day arithmetic, UTC-6), `select.ts`, plus `field()` options and caret-keeping `keepFocus` in `controls.ts` and `hospitalMinutes`, `formatDay`, `formatDateTime`, `formatReference` in `format.ts`.

## What is left

1. **Three patient pages still on the old code** (`src/final/paciente/menores.ts`, `menor.ts`, `mis-datos.ts`, with `datos.ts`, `portal.ts`, `fechas.ts`, `textos.ts` and the CSS files): rebuild them as `paciente-menores/`, `paciente-menor/`, `paciente-datos/` the same way.
   - Mis menores (UI-P12): `api.minors`, `api.linkMinor`, `api.unlinkMinor`; errors `MINOR_ADULT`, `MINOR_OTHER_GUARDIAN`, `MINOR_ALREADY_LINKED`, `MINOR_BIRTH_MISMATCH` (map each code exactly, see the lesson below). Unlinking is the guardian's only (D-133). After a link or unlink, call `mountPatientFrame('menores')` again so the header's «Mis menores» link appears or disappears. Use an inline confirmation instead of the old modal (as `paciente-caso/` does).
   - Menor and Mis datos: `api.health(patientId?)`, `reportMeasurement`, `addAllergy`, `withdrawAllergy`, `updateProfile`, `changeEmail`, `changePassword(false, …)`. Gender codes: `female`, `male`, `other`, `undisclosed` (labels as in `acceso-registro/components/personal.ts`).
2. **Cleanup** once those three exist: delete `src/final/paciente/` and `src/final/clinica.css`, except what the doctor pages import: `final/medico/*` still imports `../paciente/portal` (`esc`, `ICON`), `../paciente/fechas` (`DOW`, `MON`, `clock`) and `../ui` (`busy`, `mxn`). Move those into the doctor module first, or keep them.
3. **Checks**: the Definition of Done greps of `front-quality.md` section 5, `npx tsc -p tsconfig.json --noEmit` from `app/`, `npm run build`, and a pass at 320 px with the keyboard.
4. **Docs**: the front note in `app/README.md` (and its mirror), then `python scripts/trace_check.py`.

## Not in this commit (Isaac's side)

Diego's working tree still holds uncommitted doctor-portal, server, database and contract changes made before the ownership split (`app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts` doctor methods, `app/web/src/final/medico/**`, `espanol/DB/035_ticket_personal.sql`, `hospital_completo.sql`, `glosario.md`, the README and spec 018 notes). They are NOT committed here; Isaac has them as `parche-referencia-para-isaac.patch` with `notas-para-isaac.md` (sent by Diego). Migrations 035 and 036 are already applied to Diego's demonstration database.

## Findings for the server owner

- `GET /api/patients/:id/refunds` takes 3–7 s per person, so Citas, Reembolsos and Consulta incompleta load slowly.
- A patient registered by reception (temporary password) signs in with `mustChangePassword: false`: D-150 is not enforced for patients.
- No routes yet for D-139 (public capture-line payment), D-68 (account activation) and D-79 (refund choice of an incomplete consultation).
- Under load the API sometimes answers 503 `DB_UNAVAILABLE` (`db pool error`); a retry works.
- `atiende_menores` is 0 for the four pediatricians in the demonstration data.

## Lesson: map error codes exactly

The old booking page matched codes with `/SLOT|TAKEN|UNAVAILABLE/`, so a 503 `DB_UNAVAILABLE` was shown as "that hour is taken". The new pages compare exact `ErrorCode` values; do the same on the remaining pages.

## Test data created in the demonstration database

- Patient 22 «Prueba Registro Calidad» (`prueba.calidad@correo.demo`) and patient 23 «Prueba Temporal Calidad» (`prueba.temporal@correo.demo`, password changed to `nueva-clave-2026`).
- Lucía Hernández (patient 12): appointment CIT-2026-000093 (Cardiología, 2026-12-10 2:00 p. m., paid) and service purchase SRV-2026-000024 (two services, paid online). CIT-2026-000093 is a good case to test a real cancellation with a 100% refund before 2026-12-08 2:00 p. m.

Demonstration password of the demo accounts: see `app/README.md` ("Demo accounts").
