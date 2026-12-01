# SPEC-009 — Sessions and login

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-12-01. Defines the identity layer of the server for the post-delivery work (`plans/2026-12-01-post-entrega-plan.md`): single-field sign-in, database sessions held through stored procedures, role authorization after the hospital-network check, sign-out, failed-login handling, and the own-credential changes of patients and staff. It builds on SPEC-004 (credential rules and identifier issuance, which stay valid) and fills the session part that SPEC-004 leaves out (P-10).

## Need and scope

Today the server has no identity: `requireStaffRole` in `app/server/network.ts` is a placeholder, the demo patient selector (`vw_pacientes_demo`, `GET /api/demo/patients`) stands in for sign-in, and some routes take the patient from the URL, so anyone can read another patient's appointments (RNF-04). This specification makes the server derive subject, role, and patient or doctor key from a verified session, never from a URL, query, or body.

In scope:

1. Sign-in screen and endpoint with one field (UI-C01; ACC-10): a patient e-mail or, when the value starts with DOC, ADM, REC, or CAJ and has no `@`, a staff institutional identifier (D-27). Format check before any lookup, one generic failure message, and the account-state, role, and network outcomes only after the credential was verified (RNF-11; ACC-12).
2. Sessions stored in the database and handled only through stored procedures (D-51); the authentication middleware chain (network, then session, then role) that replaces the placeholder.
3. Sign-out ("Cerrar sesión", D-65), the UI-C03 states (outside the network, the session left the network, expired session), and session revocation when an account is deactivated (SPEC-004 behavior 7).
4. Failed-login handling and throttling (RNF-11), built on the account event log.
5. Own-credential changes: the patient's login e-mail and password (D-64; UI-P02) and the staff member's own contact data and password (MED-10; UI-D05).

Out of scope: patient self-registration and the former-minor activation (SPEC-010, SPEC-008); staff account creation, deactivation, and reactivation (SPEC-004, which owns the account procedures and calls the revocation procedure defined here; SPEC-011 calls it for the staff record); password recovery (no e-mail exists, D-76; SPEC-004); transport and cookie hardening, encryption at rest, and secrets (SPEC-019 and SPEC-020); the second factor and any lockout beyond what is accepted in the open questions below.

## References

- Requirements: RF-01, RF-03; RNF-03, RNF-04, RNF-06, RNF-08, RNF-11.
- Rules: RN-17, RN-21, RN-40, RN-41, RN-43, RN-44; the sections of `docs/03-business-rules.md` on staff identifiers. No PRN-* proposal is accepted for this feature.
- Decisions: D-27, D-35, D-41, D-47, D-51, D-64, D-65, D-71, D-76, D-85, D-86; open questions: P-10 (session expiry, network loss during a session, throttling, order of the off-site check), P-02 (administrator accounts).
- Alignment plan (`plans/2026-11-30-artifact-alignment.md`): ACC-10, ACC-12, MED-10, MED-20, ADM-14, PAC-37, ADM-16, REC-35.
- Screens: UI-C01, UI-C03, UI-P02, UI-D05, and the role headers with "Cerrar sesión" (canvases Acceso/C01, C03 and Médico/D05, version of D-86).
- Specs: SPEC-004 (rules reused as they are), SPEC-008 and SPEC-010 (registration, outside this spec), SPEC-001 (booking takes the patient from the session after this spec).
- Data: `cuenta_usuario`, `bitacora_evento_cuenta`, `rol` in `espanol/DB/001_tablas.sql`; the session table is planned (see "Technical plan").

## Actors, permissions, and data

- **Anyone, before signing in:** sees only UI-C01 (and the public home); inputs are the single access field and the password. The response never reveals whether an account exists.
- **Patient and guardian (Internet, authenticated):** a guardian signs in with a patient-role account (RF-01). The session identifies the own patient record and, while the guardian link is active, the linked minors (D-67 as applied by SPEC-001 and SPEC-008); nothing else.
- **Doctor, receptionist, cashier, administrator:** sign in with the institutional identifier. These roles, and the doctor's clinical consultation functions, work only from the hospital network, on site (D-03, D-09, D-41, RN-21); the doctor's non-clinical functions are read as network-restricted by the canvas (MED-20) while P-10 stays open.
- **Own changes:** the patient changes login e-mail and password with the current password (D-64); a staff member changes own contact e-mail and phone and own password (MED-10). Nobody changes another person's credentials here, and nobody changes a role (D-71).
- **Data never exposed:** the password hash (read only through a procedure by the server, never sent to the browser), the session token (only its hash is stored), specialty, permissions, or any clinical detail in error responses (RNF-11). Audit rows reference the account by its internal key, never by the institutional identifier (RN-44; D-27).

## Behavior

**Sign-in (order of checks).** 1) Normalize and validate the format of the access field; an invalid format is rejected before any lookup (RNF-11). 2) Fetch the credential through a procedure; if no account matches or the hash does not verify, answer one generic message and record the failed attempt. 3) Only after the credential verifies: reject an inactive account, a role not authorized for the area, and a staff or clinical request from outside the hospital network, each with its own message that carries no specialty, permission, or medical detail (RNF-11; ACC-12; UI-C03). 4) Create the session and record `login_succeeded`. Whether a staff identifier arriving from outside is rejected before the lookup, so an outsider cannot test staff passwords, is open (P-10); the order above follows RNF-11 as written.

**Request pipeline.** Every protected route runs the network check first (staff and doctor-clinical areas, D-41; `requireHospitalNetwork` stays as an independent check), then session validation, then role authorization, before any data is read (RNF-04). The patient, doctor, or staff key comes from the validated session. A session that is revoked, expired, or belongs to a deactivated account is rejected as "session expired".

**Sessions.** Session state lives in the database and changes only through procedures (D-51). The browser holds an opaque token; the database holds only a hash of it. Each validated request may refresh the last-activity instant. Idle expiry, absolute lifetime, one or several sessions per account, the cookie attributes, and the behavior when the network is lost mid-session are open under P-10 (options listed in "Open questions"); the canvases show the session kept when the network is lost and the function blocked with "Intentar de nuevo" (PAC-37; ADM-16).

**Sign-out.** "Cerrar sesión" revokes the current session only; everything already saved stays, including the server-side autosave of a consultation (D-65; D-30). Unconfirmed work, such as a booking left halfway, is discarded.

**Deactivation.** Any procedure that deactivates an account (SPEC-004, SPEC-011) revokes all of its sessions in the same transaction (SPEC-004 behavior 7; REC-35).

**Failed attempts and throttling.** Each failed attempt writes `login_failed` to `bitacora_evento_cuenta` with the typed access value and client address, and the internal account key when one matches (RNF-11). Throttling counts recent failures from that log (no new table). The attempt count, window, and whether it is per account, per address, or both are not decided (P-10); until the owner accepts a rule, the criteria below test only that attempts are recorded and counted, and the throttle is a configurable parameter that is disabled by default. This spec owns sign-in throttling; SPEC-019 only applies its outcome as HTTP 429 with the single error code `RATE_LIMITED`.

**Own credential changes.** Password change: current password, new password, confirmation; stored only as a hash (RNF-06); event `password_changed` without values; the account's other sessions are revoked (an option the owner may decline). Patient e-mail change: current password required, new e-mail normalized and unique ("Ya existe una cuenta con este correo"), event `login_email_changed` without values, and the new e-mail becomes the login identifier (D-64). Staff contact change: only the contact e-mail and phone of the employee record, event `contact_changed` (MED-10); the institutional identifier never changes (RN-43). A concurrent change that finds the stored hash different from the one it verified is rejected, so a race cannot overwrite a newer password.

## Acceptance criteria

- CA-01: Given a value that is not a valid e-mail or institutional identifier, when it is submitted, then it is rejected with a format message and no account lookup runs.
- CA-02: Given an unknown e-mail and a known e-mail with a wrong password, when each is submitted, then both receive the same generic message and the same status, and a `login_failed` event is recorded (with the internal account key only for the known one).
- CA-03: Given a verified patient credential, when the patient signs in from any address, then a session is created, `login_succeeded` is recorded, and the response carries role and display name but no hash.
- CA-04: Given `DOC-CAR-00027`-style, `REC-`, `CAJ-`, and `ADM-` identifiers with valid passwords from the hospital network, when each signs in, then each receives its role; and given a value that starts with DOC/ADM/REC/CAJ and contains `@`, then it is treated as an e-mail.
- CA-05: Given a valid staff credential from outside the hospital network, including remote access or a remote-access VPN, when the person signs in, then access is denied with "Disponible solo desde la red del hospital" and no session exists.
- CA-06: Given a deactivated account with a correct password, when the person signs in, then the inactive-account message is shown and no session is created; given a wrong password on the same account, then the generic message is shown and nothing reveals the state (RNF-11).
- CA-07: Given a request to a protected route without a session, with a revoked or expired session, or with a deactivated account, when it arrives, then it is rejected with the session-expired outcome and no data is read.
- CA-08: Given patient A's session, when it asks for the appointments or data of patient B (not linked to A), then it is rejected; the key sent in the URL or body never overrides the session.
- CA-09: Given a guardian with an active link, when they open the linked minor's data, then it is allowed; once the link has ended, the same request is rejected.
- CA-10: Given a receptionist, cashier, or administrator session, when it requests a route of another role, then it is rejected (403) after the network check and before any data is read; a patient session can never reach a staff route.
- CA-11: Canvas reading PAC-37/ADM-16, pending P-10: given a staff session whose device leaves the hospital network, when it calls a protected function, then the function is blocked with UI-C03 and the session is kept (PAC-37; ADM-16), and it works again when the network returns.
- CA-12: Given a signed-in user, when they sign out, then that session is revoked, the same token is rejected afterward, saved work (including a consultation autosave) is unchanged, and other accounts' sessions are unaffected.
- CA-13: Given an account with active sessions, when reception or the administrator deactivates it, then all its sessions are revoked in the same transaction and its next request is rejected.
- CA-14: Given a patient, when they change password with a wrong current password, then it is rejected and `password_changed` is not written; with the right current password, the event is written without values and a sign-in with the old password fails afterward.
- CA-15: Given a patient changing login e-mail to one already used by another account, when it is submitted, then "Ya existe una cuenta con este correo" is returned and nothing changes; with a free e-mail, then it is normalized, `login_email_changed` is written without values, and the new e-mail signs in.
- CA-16: Given a doctor, when they change own contact e-mail and phone, then only those fields change and `contact_changed` is written; given an attempt to change the identifier, name, specialty, or role, then it is rejected (RN-43; D-71).
- CA-17: Given two password changes for the same account submitted at the same time from the same verified hash, when both commit, then exactly one succeeds and the other is rejected as stale.
- CA-18: Given repeated failed attempts, when the failed-attempt count is read for an access value and address, then it equals the number of `login_failed` rows in the window; given a throttle rule accepted by the owner, then attempts over the limit are answered with the throttled outcome (`RATE_LIMITED`) without verifying the password.
- CA-19: Given the application identity, when it reads or writes anything about credentials or sessions, then it does so only by procedures: it holds no `SELECT` on the account or session tables and no `UPDATE`/`DELETE` on `bitacora_evento_cuenta` (D-51; RN-17).
- CA-20: Given the demonstration without the real database (mock mode), when the demo patient selector is used, then it is available only in mock mode; against the real database no route accepts a caller-supplied subject.

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql` on SQL Server (D-85). Existing objects: `espanol/DB/001`–`007` (`cuenta_usuario`, `bitacora_evento_cuenta`, sequences, demo accounts seeded with a placeholder hash that real demo hashes must replace), `app/server/network.ts` (`requireHospitalNetwork`, placeholder `requireStaffRole`), `config.ts`, `errors.ts`, `mocks.ts`. Everything below is planned, not built; this task does not touch `app/` or `espanol/DB/`.

- **Schema (planned, needs the owner's sign-off):** a session table `sesion_usuario` (account key, token hash unique, creation, last activity, absolute expiry, revocation instant and reason, client address). The data model lists it as deferred, so adding it is the owner's call and may need the next free D-*; a cheaper option is a session-version column on the account (revocation but no idle expiry or per-session sign-out). Add `contact_changed` to the event-type check of `bitacora_evento_cuenta`; require a reason when an administrator creates a receptionist (ADM-14, owned by SPEC-004); verify a lowercase check on the access e-mail.
- **Procedures (Spanish names, planned):** `usp_obtener_credencial` (the only read of a hash; no rows for an unknown access), `usp_registrar_intento_acceso` (inserts `login_succeeded`/`login_failed`, returns the recent failure count), `usp_iniciar_sesion`, `usp_validar_sesion` (returns account, role, patient/employee/doctor keys; rejects revoked, expired, or inactive; refreshes activity), `usp_cerrar_sesion`, `usp_revocar_sesiones_cuenta` (called by deactivation procedures), `usp_cambiar_contrasena` (compare-and-set on the previous hash), `usp_cambiar_correo_acceso`, `usp_actualizar_contacto_propio_personal`, and optionally `usp_purgar_sesiones`. One identity module owns these names; the security specs only consume them.
- **Functions and views:** `fn_normalizar_correo`, `fn_formato_identificador_valido`, optionally `fn_intentos_fallidos_recientes` (reference instant passed as a parameter); a session-context read (own patient and active linked minors) so patient routes can check the subject. Permissions in `006_permisos.sql`: `EXECUTE` on the new procedures, no grant on account or session tables; splitting database roles per area stays the owner's choice.
- **Server:** `POST /api/auth/login`, `POST /api/auth/logout`, `GET /api/auth/session`, `PATCH /api/me/email`, `PATCH /api/me/password`, `PATCH /api/staff/me/contact`, `PATCH /api/staff/me/password`; middleware `attachSession`, `requireAuth`, `requireRole(...)` replacing the placeholder, run after `requireHospitalNetwork`; remove `GET /api/demo/patients` and the patient from URL or body in existing routes (they read the session subject); route prefixes follow the single scheme chosen in M0 of the plan; SPEC-010 adds the public registration and activation routes under the same `/api/auth/*` prefix; the shared error registry (`errors.ts`, `app/shared/contract.ts`, `mocks.ts`, `glosario.md`) gets the new codes with numbers assigned from one registry (not decided here); CSRF defense if cookie sessions are chosen. Where hashing and verification run (application or database) and the algorithm are owner choices (plan Q-3; P-10).
- **Tasks:** (1) owner answers the open questions; (2) schema and procedures with tests in `espanol/DB/pruebas`; (3) middleware and routes; (4) real demo hashes outside committed SQL or documented fictional seeds; (5) update the web pages to send credentials and handle 401/403; (6) verify CA-01 to CA-20.

## Verification and result

Not executed. Planned: SQL tests for each procedure (valid, inactive, revoked, expired, race on password change), route tests for CA-05 to CA-13, and a manual run of UI-C01/C03 against the real database. Nothing is implemented or verified; the sign-in, sessions, and throttle behaviors above are documented only.

### Open questions (owner)

- P-10: idle timeout, absolute lifetime, one or several sessions per account, behavior on network loss (canvases keep the session), whether off-site staff sign-in is rejected before the lookup. Options to present, not chosen: credential first then network (RNF-11 text), cookie attributes (HttpOnly, SameSite, Secure), idle and absolute limits as in the architecture proposal (PRN-* proposals, not decisions).
- Throttling rule: attempts, window, per account or per address, and how the log is kept from growing unbounded for unknown accounts.
- Password hash algorithm and parameters (RNF-06; D-85 leaves it open), password rules (minimum length), and the first password of a new staff account (shared with SPEC-011).
- Stateful session table versus a session-version column; whether to record a D-* for the session mechanism.
- Whether a password change revokes the other sessions; whether the demo selector survives in mock mode only; MED-20 (all doctor functions behind the network versus clinical only, D-41); P-02 (administrator account deactivation stays rejected).
