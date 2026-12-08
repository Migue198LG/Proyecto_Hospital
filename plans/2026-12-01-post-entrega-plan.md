# Plan for the rest of the system after the second assessment (2026-12-01)

Status: proposed, 2026-12-01, for the owner's review. Documentation only: nothing here is built, and nothing here is a decision. It plans the server, the stored procedures, and the API for the parts of the system the second assessment left out, plus the security work that `docs/09-roadmap.md` defers to the final submission ("Deferred to the final submission"). The source of what to build is the six role canvases (D-86) and `plans/2026-11-30-artifact-alignment.md`, then the owner documents. Every choice the documents leave open stays open here and is listed in section 6; recording a new decision (D-87 onward) needs the owner's authorization. Built so far (second assessment): the 49-table schema with the canvas adjustments, the catalogs, the booking procedures and listings, the four rubric views and functions, `app_hospital` with `EXECUTE`/`SELECT` only (D-51), test data, the hospital-network check on staff routes (D-41), and the booking flow of the patient (`plans/2026-11-30-db-server-plan.md`).

## 1. Scope

Seven product modules plus a shared foundation and the security hardening:

| Module | What it delivers | Canvas screens |
| --- | --- | --- |
| M0 Shared foundation | A function that builds every folio (`CIT`, `RCT`, `SRV`, `VTA`, `ANU`, `INC`, `REV`) with its CHECK; one error-code registry for SQL `THROW` numbers from 51011 on, shared by `errors.ts`, `contract.ts`, `mocks.ts` and `espanol/DB/glosario.md`; one lock hierarchy (agenda, then appointment, then service request, then medication) and one reference-instant convention; one scheduler that runs the periodic sweeps; one route-prefix scheme for staff APIs; the database-role model chosen under Q-6 in `006_permisos.sql`; one owner each for the shared files (`006`, `007`, `contract.ts`, `mocks.ts`, `mapa-nombres.csv`, `ajustes-lienzo.csv`, `hospital_completo.sql`); the alignment-plan section 2 schema items no module owns | none |
| M1 Identity | Sign-in with one field (patient e-mail or staff identifier, D-27; ACC-10), sessions held in the database through procedures (D-51; `user_session`, section 6 of `docs/07-data-model.md`), role authorization after the network check (D-03/D-09/D-41), sign-out (D-65), own e-mail and password change (D-64; MED-10), staff account creation, deactivation and reactivation with the actors of D-35/D-47/D-71, failed-login handling (RNF-11); replaces the demo patient selector (`vw_pacientes_demo`) | Acceso C01, C03; role headers; Paciente P02 (credentials); Médico D05 (credentials); Administración A02 |
| M2 People, records and schedules | Patient registration with or without an account and corrections (D-60, D-64; REC-03, REC-20/21, REC-34), "Active su cuenta" for a former minor (D-68; SPEC-008), patient profile and self-reported health data (D-46, D-61; PAC-19/20), minors and guardians including unlink and relink (D-67; PAC-22..25), staff and technician records (D-33, D-84), schedule blocks by whole shift (PAC-08/REC-02; D-73) and absences (ADM-10), walk-in customers (D-45, D-58, D-72), reception booking on a patient's behalf (REC-03, REC-44) | Acceso C02; Paciente P02, P12; Recepción R03, R04, R07 (records); Médico D05 (own schedule, read-only) |
| M3 Payment and appointment lifecycle | Simulated payment button and verification within the 8-hour deadline (D-38, D-50; PAC-14), scheduled expiration (RN-06; `usp_vencer_citas` already exists), patient cancellation with the policy bands (RN-07; D-75), doctor cancellation request decided by reception (RN-08; D-36; MED-18/19), refund requests and their processing states (D-79; PAC-15), the appointment receipt PDF (D-52) | Paciente P04, P05, P06, P08; Médico D06; Recepción R05 |
| M4 Check-in and no-shows | Consultation and service check-in with identity verification and the guardian of a minor (D-43, D-55, D-70, D-83), technician assignment (D-84), automatic consultation no-show (canvas reading PAC-01/MED-01/REC-13, against D-43; to record), service no-show (D-83) | Recepción R06, R08; Médico D02 (arrival state) |
| M5 Consultation, prescription and follow-up | Start after check-in, server autosave with revision check, explicit atomic closure, final prescription PDF, incomplete consultation and the 24-hour sweep (D-30, D-55, D-57, D-76, D-77, D-81), follow-up and replacement booking modes (D-42, D-43, D-80, D-82), the patient's choice between refund and follow-up (D-79) | Médico D01–D04; Paciente P05 (prescription), P13, P03 follow-up mode; Recepción R08 |
| M6 Services | Online service booking paid in the same step (D-26, D-83), realization states and simulated results (D-48; MED-16), the service history | Paciente P10, P11; Médico results tab |
| M7 Cashier | Medication sales with prescription verification (RN-31, RN-60; D-49), receipt, stock movements, sale incidents and void requests (D-38; RN-62), collection of the service purchases reception registers, "Pendiente de cobro" until collected (D-94; D-109) | Caja K01, K03, K04, K06, K07 |
| M8 Administration | Catalogs: specialties (D-62), services, medications, rooms, schedules review; the review queue (D-47: voids, incidents, repeated custom services; ADM-18); audit-log and records reading (D-35, D-42); void decisions | Administración A01–A09 |
| M9 Security hardening | HTTPS and certificate validation, headers and size limits, rate limiting on login and booking, encryption at rest, secrets policy and the development `sa` rotation, a full Claude Security scan and dependency audit (`docs/09-roadmap.md`) | none |

Out of scope: a real payment provider (P-01), e-mail of any kind (D-76), the production network design (D-09), and any canvas item the alignment plan marks for the owner's sign-off until it is signed (section 6).

## 2. Order and dependencies

| Phase | Modules | Why this order |
| --- | --- | --- |
| 1 | M0 | Every later module reuses the folio function, error registry, lock protocol, scheduler, roles and file ownership. |
| 2 | M1 | Every write needs a trusted actor. Without it, payment, cancellation and the clinical screens would take a caller-supplied patient or account id. This pulls login forward from the final-submission backlog; if the owner keeps it there, the alternative is a configured demo actor with every procedure re-checking the role through the actor account (section 6, Q-1). |
| 3 | M2 | Creates the patients, guardians, technicians, walk-in customers and schedule blocks the other modules read. |
| 4 | M3 | Completes the built booking flow; its refund helper is reused by M5. |
| 5 | M4 | The doctor's "Iniciar consulta" requires a recorded check-in. |
| 6 | M5 | Needs check-in and the refund helper. |
| 7 | M6 | Reuses the payment simulator and check-in; no owner gate for the online part. |
| 8 | M7, then M8 | Administration reads everything and decides voids. |
| 9 | In-hospital service purchase and collection (R07, K03 services) | No longer parked since 2026-12-04: the gates (C-01, C-02, C-27; REC-23/CAJ-03, CAJ-05) are answered by D-94 and D-105–D-111. Built after M8 and before M9 and to be finished by 2026-12-05 (owner instruction, 2026-12-04), because the final submission is 2026-12-08. Open points the decisions leave open, never to be written as rules: pay-after for walk-in customers, whether reception may register at night a purchase with a daytime start, whether the sale forces the buyer's unpaid services as lines that cannot be removed, the end state of a pay-after purchase that ends No acudió beyond owing nothing, the realization state of a registered purchase before collection (flag on and off), whether an uncollected prepaid purchase past start + 15 minutes is ever set to No acudió, P-24, and P-07. |
| 10 | M9 | The roadmap defers it to the final submission; it hardens what phases 1–9 built. |

## 3. Specifications

Existing specifications to revise (status stays `draft`):

| Spec | Revision |
| --- | --- |
| SPEC-001 | CIT folio and 20-digit línea de captura (PAC-03/04), date-granular three-month window (PAC-41), next free date and per-day counts (PAC-09), reception booking and the conflicting folio (REC-03, REC-44), follow-up and replacement modes, patient taken from the session, technical plan under D-85 |
| SPEC-002 | No addenda (MED-02, pending the owner's record), MED-03/04/06, MED-21–23, the clinical-window sweep, the prescription PDF content (MED-09), technical plan; its file slug is stale since D-77 |
| SPEC-003 | Three-step online flow (PAC-29), one SRV folio per purchase (C-32), technical plan |
| SPEC-004 | One sign-in field (ACC-10), mandatory reason when the administrator creates an account (ADM-14), staff own credentials move to SPEC-009, technical plan; sessions move to the new sessions spec |
| SPEC-005 | System no-show for consultations (PAC-01/MED-01/REC-13), the service window under D-83, REC-14/15/16/36/38/41/42 |
| SPEC-006 | INC folio, case states (REC-29, C-35), PAC-15/16, REC-30 |
| SPEC-007 | Rewrite for D-94 and D-105–D-111 (phase 9); the owner's gates are answered |
| SPEC-008 | Current; add the ACC-06/07/08 readings |

New specifications (scaffolded with `scripts/new_spec.sh` on 2026-12-01; drafts):

| Spec | Slug | Module |
| --- | --- | --- |
| SPEC-009 | sessions-and-login | M1 |
| SPEC-010 | patient-registration-profile-and-minors | M2 |
| SPEC-011 | reception-records-staff-and-schedules | M2 |
| SPEC-012 | online-payment-and-expiration | M3 |
| SPEC-013 | patient-cancellation-and-refund-tracking | M3 |
| SPEC-014 | doctor-cancellation-request | M3 |
| SPEC-015 | medication-sale-and-prescription-verification | M7 |
| SPEC-016 | sale-void-request-and-review-queue | M7, M8 |
| SPEC-017 | administrator-catalogs | M8 |
| SPEC-018 | administrator-audit-logs-and-records | M8 |
| SPEC-019 | transport-and-http-hardening | M9 |
| SPEC-020 | data-protection-and-secrets | M9 |
| SPEC-021 | final-security-verification | M9 |

## 4. Owners

The project owner keeps the server core, the SQL scripts, `contract.ts`, and the shared files of M0 (one owner per file, `AGENTS.md`). Teammates own the screens of their canvas and the route files they already hold (`teammates/tasks/README.md`); a new route file per module goes to the teammate who builds that module's screens, through a reviewed pull request. Proposed split, for the team to agree: identity and security (owner), people and records (reception front team), payment lifecycle and services (patient front team), check-in and consultation (doctor and reception teams), cashier and administration (the API team). Each module is built from its spec, reviewed by a deep review (and `codex-gate` where the collaborator uses it), and merged only after its tests pass against SQL Server.

## 5. How each module is built

- Specification first (`new-spec`), then the SQL in `espanol/DB/` as new numbered migrations after `007`, then the routes and the contract, then the screens.
- Every critical operation is one stored procedure with `SET XACT_ABORT ON`, the shared lock hierarchy, the audit insert in the same transaction, and a `THROW` number from the shared registry (D-51; `sql-conventions`). The application identity keeps `EXECUTE`/`SELECT` only.
- Every staff route sits behind the hospital-network check and then the role check; patient routes behind authentication only (D-41).
- Tests per module: one passing and one failing case per rule in `espanol/DB/pruebas/`, a concurrency case where two writers meet, and an end-to-end run as the application identity.

## 6. Open questions for the owner

Answered by the owner on 2026-12-01 and recorded in `docs/00-context.md`: Q-1 (D-87, demo actors until login), Q-3 (D-88, Argon2id), Q-4 (D-90, server-side PDF library), Q-5 (D-89, Node.js timer plus application on reads). The other questions stay open.

| ID | Question | Basis |
| --- | --- | --- |
| Q-1 | Pull identity (M1) forward to phase 2, or keep it in the final-submission backlog and build the other modules behind a configured demo actor? | `docs/09-roadmap.md`; critique of 2026-12-01 |
| Q-2 | Session details: expiry after inactivity, cookie settings, behavior when a device leaves the hospital network, throttling of failed sign-ins. **Throttling and maximum session length set provisionally by D-103 (2026-12-03);** the rest stays open. **Idle expiry D-135; off-site sign-in D-134 (2026-12-06).** | P-10; D-65; RNF-11 |
| Q-3 | Password hash algorithm and where it is verified (application or database) | P-10; RNF-06 |
| Q-4 | The PDF library for the receipt, the prescription and the service result (one choice for all three) | D-52; D-85 names none |
| Q-5 | The scheduler for the sweeps (expiration, automatic no-show, 24-hour clinical window, service realization): an application timer, SQL Server Agent (not in Express), or lazy application on reads | D-24; D-57; D-83 |
| Q-6 | Split `rol_portal_paciente` into one database role per profile | D-51 |
| Q-7 | Record D-87 onward for the canvas readings the build already follows: the automatic consultation no-show (PAC-01, against D-43) and no prescription addenda (MED-02). **Answered by D-91 and D-93 (2026-12-02):** the automatic no-show is adopted; addenda stay | D-86 |
| Q-8 | A paid consultation with a recorded arrival that the doctor never starts: which status it ends in and who sets it | D-43; D-57; REC-30 |
| Q-9 | The in-hospital service purchase readings that reverse D-83 in part (pay-after, night sales, purchases pending collection): C-01, C-02, C-27, REC-23/CAJ-03, CAJ-05. **Answered by D-94 (2026-12-02):** all adopted; **refined by D-105–D-111 (2026-12-04)** | alignment plan section 4 |
| Q-10 | The CURP CHECK accepts `[HMX]` in position 11 while the canvas reading ACC-05 says `[HM]` | ACC-05 |
| Q-11 | The first password of a new staff account and how it reaches the person, since the system sends no e-mail. **Answered by D-136 (2026-12-06):** the server generates it and it is shown once | D-76; SPEC-004 |
| Q-12 | Still open from the documents: P-02, P-03, P-05, P-07, P-08, P-12, P-28, P-30, P-31 (remainder), P-33, P-35 | `docs/00-context.md` |

## 7. Verification of this plan

Built from a research pass of 2026-12-01 over the six canvases, the alignment plan, the owner documents, specs 001–008, and what the second assessment built, one reader per module, followed by a completeness critique that found unowned screens (now in M2 and M5), duplicated ownership between modules (now one owner each, section 1), wrong citations, and the lifecycle hole of Q-8. The new specifications are drafts generated from that research and need the team's review.
