# SPEC-021 — Final security verification

Status: draft. Owner: project owner (identity and security, per `plans/2026-12-01-post-entrega-plan.md`, section 4). Date: 2026-12-01. Nothing here is built or verified; this specification defines the closing gate (module M9) that runs after SPEC-009, SPEC-019 and SPEC-020 and after the product modules of phases 1-9 of the plan.

## Need and scope

`docs/09-roadmap.md` ("Deferred to the final submission") turns the security work into pending tasks. This specification makes them a checkable list: a sign-off gate that the final submission may not pass until every criterion below is met or recorded as a deviation the owner accepted. It builds nothing new in the product; it verifies what the other specifications built.

In scope:

- A full Claude Security scan of the repository and the triage of its findings.
- A dependency audit of `app/` (`npm audit`) and a secret scan of the tracked files and history.
- Re-running the hospital-network and authorization tests across every staff and patient route.
- Least-privilege checks of the application logins (D-51), including the `checkPrivileges` query.
- Negative tests that prove the criteria of SPEC-009, SPEC-019 and SPEC-020 (caller-supplied patient id, off-network staff, stolen or revoked session, deactivated account).
- The sign-off criteria and the record of the result.

Out of scope: building the controls themselves (SPEC-009, SPEC-019, SPEC-020), a penetration test by third parties, a real payment provider (P-01; D-38), and any choice the owner has not made (see "Open questions"). Passing this gate proves the checks ran and found nothing open; it does not prove the system is secure.

## References

- Requirements: RNF-03, RNF-04, RNF-06, RNF-08, RNF-09, RNF-11.
- Rules: RN-17, RN-21, RN-40, RN-44.
- Decisions: D-03, D-09, D-27, D-35, D-38, D-41, D-47, D-51, D-64, D-65, D-85, D-86. Open: P-01, P-10 (sessions, throttling, hash algorithm, production network design), P-08 and P-12 do not block this gate.
- Related specifications: SPEC-004, SPEC-009 (sessions and login), SPEC-019 (transport and HTTP hardening), SPEC-020 (data protection and secrets).
- Screens: UI-C01, UI-C03, UI-P05, UI-D05, UI-A02 (the sign-in, network-loss and session-expiry states).
- Plans: `plans/2026-12-01-post-entrega-plan.md` (M9, phase 10); `plans/2026-11-30-artifact-alignment.md` (ACC-12, MED-20, PAC-37, ADM-16).
- Data: `espanol/DB/006_permisos.sql`, `espanol/DB/pruebas/`, `bitacora_evento_cuenta`.

## Actors, permissions, and data

- **Project owner:** runs the gate, decides each triage outcome, and signs off. Operational tasks that expose secrets (rotating the development `sa` password, the certificate for the final host) are the owner's; Claude never reads or prints the secrets file kept outside the repository.
- **Collaborators and their agents:** fix findings in the files they own (one owner per file, `AGENTS.md`); they never close a finding without the owner's triage.
- **Reviewers:** an independent review of the diff of each fix; a review approves nothing on the team's behalf.
- **Data:** the scan runs on the repository; its report and run directory stay outside the repository unless the owner asks otherwise, and contain no secret values. Test accounts and passwords come from the seed files (`007_datos_prueba.sql`) or are generated for the test run and are never written into this specification. Negative tests that need a staff role from outside the hospital network run against a local or test host only.
- **Hospital-network restriction:** the tests exercise it on every `/api/staff` route of the four staff roles, the doctor's included, with no exception by role (D-41, D-122); they also check that a staff identifier from outside is rejected at sign-in before the lockout key, the attempt limit, the credential, and the password check, with one answer for every account (D-134), and that a staff session used from outside is neither refreshed nor revoked, answers 403 `OUTSIDE_HOSPITAL_NETWORK` on a route that needs a session, and is ignored by a route that needs none.

## Behavior

Preconditions: SPEC-009, SPEC-019 and SPEC-020 are implemented and their own criteria pass; the application runs against a SQL Server 2019 or later host as `app_hospital` (D-85).

1. **Freeze and inventory.** Fix the commit under test. List every route in `app/server/routes` with its required guards (network, session, role) as a table kept with the result; a route without a row fails the gate.
2. **Claude Security scan.** Run the full scan of the repository (`/claude-security`, "Scan codebase") after confirming availability, plan and cost with the owner; the scan applies no patch itself, each patch goes in its own reviewed pull request. If it is unavailable, run `/security-review` and `/code-review` and record that the scan was not run.
3. **Triage.** Every finding gets one outcome with a reason: fixed (commit and test), accepted risk (owner's name and date), false positive (evidence), or deferred to a proposal (P-* or PRN-*). Findings that contradict a confirmed decision are reported to the owner, not applied.
4. **Dependency and secret audit.** Run `npm audit` for production dependencies; a high or critical advisory without an accepted exception fails the gate. Run a secret scan over the tracked files and the history; any real secret fails the gate and must be rotated, not only removed.
5. **Authorization re-run.** Execute the negative tests of "Acceptance criteria" against the running server, then re-run the existing tests of `espanol/DB/pruebas/` as the application identity.
6. **Least-privilege check.** Against the final database, list the effective permissions of every application login and database role.
7. **Sign-off.** Fill "Verification and result" with the commit, the date, the evidence of each criterion and the list of accepted deviations; the owner decides whether the gate is passed.

Boundaries: the gate is repeated in full when any security-bearing file changes after step 1 (routes, middleware, `006_permisos.sql`, session procedures, dependencies); a documentation-only change does not repeat it.

## Acceptance criteria

- CA-01: Given the commit under test, when the route inventory is compared with the registered Express routes, then every route is listed with its guards and none is missing.
- CA-02: Given the scan finished, when its findings are triaged, then every finding has an outcome, and no finding rated high or critical remains open without an accepted-risk record by the owner.
- CA-03: Given `npm audit` for production dependencies, when it runs, then no high or critical advisory remains without an owner-accepted exception recorded with its reason.
- CA-04: Given the tracked files and the history, when the secret scan runs, then it finds no password, key or token, and the development `sa` password has been rotated by the owner (the owner confirms it; the value is never recorded).
- CA-05: Given a patient signed in, when they request another patient's appointments or book with another patient's id (not a linked minor), then the server rejects it and returns no data of the other patient (RNF-04).
- CA-06: Given a request to any receptionist, cashier or administrator route from outside the hospital network, when it carries a valid session, then it is rejected before any role or data check (D-41); the same holds for the doctor's clinical consultation functions.
- CA-07: Given a signed-in role, when it calls a route of another role from inside the network (for example a cashier on an administrator route, a receptionist on prescriptions or results), then the server rejects it and exposes no data (RNF-04).
- CA-08: Given a revoked, signed-out, expired or never-issued session token, or the account deactivated after sign-in, when it is presented, then every authenticated route rejects it (D-65; D-35; D-47).
- CA-09: Given a wrong password, an unknown identifier and a deactivated account, when each signs in, then the visible message is the same generic one for the first two and the account state or role mismatch is revealed only after a valid credential (RNF-11); a malformed identifier is rejected before any lookup.
- CA-10: Given the least-privilege listing, when it is reviewed, then each application login is a member of neither `sysadmin` nor `db_owner`, holds only `EXECUTE` on listed procedures and `SELECT` on listed views, has no `INSERT`, `UPDATE` or `DELETE` on any table, and cannot update or delete log rows (D-51; RNF-08).
- CA-11: Given the application starts as a powerful login on purpose, when `checkPrivileges` runs, then it warns; and given it starts as `app_hospital`, then it does not.
- CA-12: Given a stored procedure called with a caller-supplied role or actor that disagrees with the account stored in the database, when it runs, then it rejects the call and writes no change.
- CA-13: Given an error forced in a route (invalid body, a database error), when the response is read, then it carries no stack trace, SQL text, object name or connection detail.
- CA-14: Given two concurrent sign-in failures or two concurrent session revocations for the same account, when they run together, then the counts and the final state are consistent and no request is accepted with a revoked token.
- CA-15: Given any criterion of SPEC-009, SPEC-019 or SPEC-020 that is not met, when the gate is evaluated, then the gate is not passed and the criterion is listed, even if every criterion above passes.

## Technical plan and tasks

Stack: Node.js, TypeScript, Express and `mssql` (D-85); database objects in `espanol/DB/` (migrations 001-007 exist; later numbered migrations belong to the other specifications). This specification adds no table, procedure or endpoint of its own; it adds tests and a result record. Planned, not built:

- `espanol/DB/pruebas/prueba_permisos_minimos.sql`: queries `sys.database_permissions` and role membership for each application login and fails on any permission outside `EXECUTE` and `SELECT`, on membership of `sysadmin` or `db_owner`, and on any write permission over the log tables.
- `espanol/DB/pruebas/prueba_autorizacion_actor.sql`: calls the critical procedures with an actor of the wrong role and with a non-matching patient and expects a `THROW` with a code from the shared registry.
- `app/server` negative-test script (a Node test runner already available in the project, no new framework chosen here) that starts the server in database mode and runs CA-05 to CA-09, CA-13; it simulates the network position through the server's own configuration of trusted ranges, never by weakening the check.
- A route-inventory table and the triage table, kept with the result record (see "Verification and result").
- Task order: (1) route inventory; (2) permission tests; (3) negative tests; (4) dependency and secret audit; (5) scan and triage; (6) fixes in their owners' files; (7) full re-run; (8) sign-off.

Existing objects relied on: `requireHospitalNetwork` and the staff-role placeholder in `app/server/network.ts`, `checkPrivileges` in `app/server/index.ts`, `espanol/DB/006_permisos.sql` (`app_hospital`, `EXECUTE`/`SELECT`, `DENY UPDATE/DELETE` on logs), `bitacora_evento_cuenta` (`login_succeeded`, `login_failed`). Planned by other specifications and verified here: the session table and procedures (SPEC-009), headers, limits and TLS (SPEC-019), encryption at rest and secrets (SPEC-020).

## Verification and result

Pending. Record here: the commit under test, the date, the scan run (or the fallback used), the triage table, the audit outputs summarized without secret values, the result of every criterion above with its evidence, accepted deviations with the owner's confirmation, and what was only documented. Do not mark the specification as verified while any criterion is unmet.

### Claude Security scan of main (2026-12-07)

Commit under test: `bc7189f` (main after PRs 29 to 33). Scope: `app/`, `espanol/DB` and `docker/` (223 tracked files), effort medium, 60 of 60 researchers returned, one verification run, 8,309 seconds. The stamp is "unverified" only because finding F15 points at a file outside the scanned tree (a root `.env` in the history), so the renderer kept it out of the JSONL and SARIF files. There are no critical or high findings (CA-02). Past security fixes were not followed up, because `git log` timed out in this checkout. The report stays outside the repository; its Coverage section lists the places the scan did not follow up. The fixes went into their own branches, each verified from scratch: `seg-nombres-indice` (database) and `seg-credenciales` (server).

| Finding | Severity | Location | Outcome |
| --- | --- | --- | --- |
| F14 | LOW | `espanol/DB/018_consultas.sql:652` | Fixed on `seg-nombres-indice`: migration 032 widens the frozen doctor and patient names of the prescription to nvarchar(200) and redefines the closing procedure with that limit, so a patient with three 60-character name parts (182 characters) can have the consultation closed. |
| F7, with F20 | MEDIUM | `app/server/routes/auth.ts:70`; `espanol/DB/013_identidad_sesiones.sql:349` | Partly fixed on `seg-nombres-indice`: two indexes on `bitacora_evento_cuenta` serve the sign-in lock query, so it no longer reads the whole log. Pending hardening: a per-address limit on `POST /api/auth/login` before hashing. It was not applied, because staff behind one hospital NAT address would share it. |
| F12 | LOW | `app/server/routes/me.ts:32` | Fixed on `seg-credenciales`: wrong current passwords count per account and lock the check (PROVISIONAL, SPEC-009). |
| F5 | MEDIUM | `app/server/routes/me.ts:51` | Fixed on `seg-credenciales`: e-mail changes that reach the uniqueness check count per account; the distinct answer stays (D-60). |
| F10 | LOW | `app/server/identityMock.ts:130` | Fixed on `seg-credenciales`: the mock store of failed sign-ins has a key cap. |
| F13 | LOW | `app/web/src/shared/auth.ts:39` | Server half fixed on `seg-credenciales` (HTML served with `Cache-Control: no-store`). The page half, a `pageshow` handler in `app/web`, is open for the team. |
| F1, with F28 | MEDIUM; LOW | `app/server/routes/registration.ts:239`; `app/server/routes/people.ts:111` | Fixed on `seg-contrasenas-personal` (D-150, owner instruction of 2026-12-07): accounts created by staff are marked, and the server refuses everything but the own-password change until the holder changes it (migration 033, SPEC-009/CA-21 to SPEC-009/CA-23, screen UI-C05). How the first password reaches its holder stays open with Q-11 and P-02. |
| F3 | MEDIUM | `app/server/routes/registration.ts:142` | Fixed on `seg-contrasenas-personal` (D-150): `PATCH /api/staff/me/password` is open to reception, cashier and administrator, from the hospital network only (SPEC-009/CA-24). |
| F2, with F18 | MEDIUM | `app/server/routes/auth.ts:63` | Owner decision: CA-18 of SPEC-009, under D-103, specifies the lock per access value from any address. Locking per value and address, or not counting off-network attempts for network-only roles, would change that rule. |
| F4 | MEDIUM | `app/server/routes/registration.ts:355` | Owner decision: D-60, D-68 and CA-02 and CA-03 of SPEC-010 keep the distinct answers; not enumerating CURP or e-mail stays a proposal. |
| F6 | MEDIUM | `app/server/routes/registration.ts:335` | Owner decision: D-60 accepts a format-only CURP check. The reception correction that D-64 promises is not built, so a CURP claimed by someone else has no way out in the application; this gap is reported to the owner. |
| F8 | MEDIUM | `espanol/DB/005_procedimientos.sql:248` | Owner decision: a cap on held or future appointments per patient is a business rule, and none exists. |
| F9, with F21 | MEDIUM | `app/server/auth.ts:60`, `:72` | Pending hardening: a Host allowlist built from `APP_ORIGIN`. It was not applied, because it would break LAN and demo access whenever `APP_ORIGIN` does not list every name in use. |
| F11 | LOW | `app/server/routes/registration.ts:293` | Pending hardening: an aggregate limit per IPv6 /48 or /56 and a global ceiling on self-registrations. |
| F15 | LOW | commit `d48bb07` (history) | History is not rewritten. The two passwords in that commit do not match the current development container's values (compared without printing them), the main checkout has no root `.env`, and the repository is private. CA-04 still needs the owner to confirm the rotation on every machine that used that file. |

### Open questions (owner)

- Claude Security availability: it needs a paid plan, is token-heavy and its shell CLI does not run on macOS; the owner confirms before the gate relies on it (the fallback above is recorded, not silent).
- Which severity threshold and which accepted-risk owner apply to the final submission; the plan states none.
- P-10: session lifetimes, behavior on network loss, throttling or lockout and the hash algorithm are open; CA-08, CA-09 and CA-14 check the behavior the owner decides, not the proposals in the project plan.
- The SQL Server edition and certificate of the presenter's host, which decide whether the certificate-validation and encryption-at-rest checks can be run against the final host (SPEC-019, SPEC-020).
- Whether the gate also requires an independent review (for example `codex-gate`) before sign-off; it never approves on the team's behalf.
