# SPEC-020 — Data protection and secrets

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-12-01. Part of milestone M9 (security hardening, final submission) of `plans/2026-12-01-post-entrega-plan.md`. Nothing here is implemented, and every mechanism named below is an option for the owner, not a decision.

## Need and scope

Sensitive data (the CURP, the clinical content of consultations, credentials, and connection secrets) must be protected where it is stored and where its secrets live, so that a stolen database file, backup, or repository does not expose it. This specification defines what must be protected, the options to protect it, the rules for secrets, and the checks that prove it.

In scope: encryption at rest options for the CURP and the clinical columns; the stance on payment data; the secrets policy for `.env` files and database passwords; rotation of the development `sa` password exposed on 2026-11-30; the split of the single database role `rol_portal_paciente` into per-profile roles (open question Q-6 of the plan); database login password policy; backup protection. Out of scope: sessions, login, and password hashing (SPEC-009); TLS, headers, and rate limits (SPEC-019); the closing scan and negative tests (SPEC-021); a production key-management service or network design (open, P-10); real payment integration (P-01).

## References

- Requirements: RNF-06 (protected transport, no plaintext passwords, responses consistent with permissions), RNF-04, RNF-08 (insert-only audit logs), RNF-09 (backup and restoration), RF-01.
- Rules: RN-12 (doctors cannot edit their CURP), RN-14 (reception cannot view prescriptions or medical records), RN-17 (audit logs insert and read only), RN-54 (adult registration records the CURP).
- Decisions: D-38 (simulated payments, no live provider), D-51 (SQL-first, `EXECUTE`/`SELECT` identities), D-85 (stack and database host), D-86 (canvases prevail), D-76 (no e-mail sent). Open questions: P-01 (production payment provider), P-10 (production network design and provider, key custody), Q-6 and Q-10 of `plans/2026-12-01-post-entrega-plan.md` (role split; the CURP CHECK accepts `[HMX]` where ACC-05 says `[HM]`). Proposals, not decisions: the encryption and hardening items of `docs/09-roadmap.md` (section "Deferred to the final submission") and `docs/13-architecture-proposal.md`.
- Related specifications: SPEC-009 (hash storage and the credential procedures), SPEC-019, SPEC-021, SPEC-002 (the consultation content).
- Screens: none; this work has no new screen.
- Data: `paciente.curp`, `empleado.curp`, `receta` (`hallazgos`, `diagnostico`), `partida_receta`, `resultado_servicio`, `cuenta_usuario.hash_contrasena`, and the logins of `espanol/DB/006_permisos.sql`.

## Actors, permissions, and data

- **Project owner:** chooses the encryption option, owns every real secret, performs the password rotations, and decides the role split. Claude and Codex never read, print, or store a real password, key, or token (see "Secrets policy" below).
- **Application identity (`app_hospital`):** holds `EXECUTE` and `SELECT` on listed objects only, and never reads a hash or a decrypted column outside the procedure that needs it (D-51).
- **Database administrator and backup operator:** hold keys and certificates; kept apart from the application identity.
- **Staff and patients:** never see any of this; what each role sees is unchanged (RN-14: reception does not read prescriptions or results).
- **Sensitive data inventory:** CURP (`paciente`, `empleado`); clinical content (`receta.hallazgos`, `receta.diagnostico`, `partida_receta.instrucciones`, `resultado_servicio`); credentials (`cuenta_usuario.hash_contrasena`, hash only per RNF-06); self-reported health data. Payment data: no card number, security code, or account number is ever stored (D-38).
- **Not exposed:** secrets, connection strings, hashes, and key material in any response, log, error, audit row, or commit.

## Behavior

1. **Encryption at rest (options for the owner).** Option A, Transparent Data Encryption (TDE): the whole database, its log, and its backups are encrypted by a database key protected by a certificate; it needs SQL Server Standard 2019 or later or Enterprise and is not in Express, so it depends on the edition of the presenter's server (D-85). Option B, Always Encrypted on selected columns: protects the CURP and clinical columns even from the database administrator, but ciphertext cannot be checked by the CURP CHECK regex (ACC-05), by `fn_titulo_personal` (which reads the sex letter in SQL), or by the filtered unique index unless deterministic encryption is used, and it needs client-side key access; it conflicts with the SQL-first checks of D-51 and with the canvas rules. Option C, no encryption at rest in the academic version, with the risk recorded. Claude does not pick one.
2. **Key management.** Whichever option is chosen, the certificate or key is backed up outside the database and outside the repository, and a restore on another server is demonstrated (RNF-09). Losing the key makes the data unrecoverable; this is stated before enabling anything.
3. **Backups.** Backups of a database with sensitive data are stored outside the repository, are encrypted (TDE backups, or `BACKUP ... WITH ENCRYPTION`), and are restored only with test data in the demonstration (RNF-09).
4. **Payment data.** While payments are simulated (D-38), the system stores only the fictional payment reference and the simulated state. Tokenization or delegation is a task only if a real provider replaces the simulation (P-01), and is then specified with that provider.
5. **Secrets policy.** Real values live only in files outside the repository (`app/.env` is ignored by `app/.gitignore`; the Docker `sa` password lives in a private file in the owner's home directory). Tracked files hold placeholders only (`app/.env.example` with an empty `DB_PASSWORD`; `006_permisos.sql` generates a random password and contains no real one). A secret that appears in a chat, a terminal output, a log, or a commit is treated as exposed and rotated.
6. **Rotation of the development `sa` password.** The password of the local container's `sa` login was exposed by a tool output on 2026-11-30 (local container only). The owner changes it with `ALTER LOGIN sa WITH PASSWORD = ...` (or recreates the container), updates the private file, and confirms that the old value no longer connects. The same applies to `app_hospital` whenever its password is shown. Claude does not read the private file and does not perform the rotation.
7. **Logins and policy.** `006_permisos.sql` creates `app_hospital` with `CHECK_POLICY = OFF` for the demo. Options for the owner for the final build: `ON` (or an explicit exception recorded), a runtime identity separate from a migration identity that is never used by the running server; in any case the application connects with the least privilege that works.
8. **Role split (Q-6, open).** Today every view and procedure is granted to one role, `rol_portal_paciente`, including the staff views. Options for the owner: keep one role in the academic version, or create one database role per profile (patient, doctor, reception, cashier, administrator) with `EXECUTE`/`SELECT` only on what that profile needs. Role names and the grouping are the owner's choice. A split never replaces the server-side role check (RNF-04) or the hospital-network check (D-41).
9. **Hash column.** The application identity must not read `hash_contrasena` through a table or view; only the credential procedure returns it (SPEC-009). Option for the owner: a `DENY SELECT` on that column.
10. **Errors and logs.** Failures about keys, certificates, or credentials return a generic error to the client; details go only to the server log without secret values (RNF-06).

## Acceptance criteria

- CA-01: Given the repository at the final-submission commit, when a secret scan runs over tracked files and history, then it finds no real password, key, token, or connection string; `app/.env` and the private password files are untracked (RNF-06).
- CA-02: Given the old development `sa` password, when it is used to connect after the rotation, then the login is rejected; the new password connects and exists only in a file outside the repository.
- CA-03: Given `app/.env.example` and `006_permisos.sql`, when they are read, then `DB_PASSWORD` is empty and no real login password appears.
- CA-04: Given the option chosen by the owner for encryption at rest, when the database files or a backup are read outside SQL Server, then CURP and clinical text are not readable (TDE: files and backups; Always Encrypted: the columns); with no option chosen, the risk is recorded in the verification section.
- CA-05: Given a backup taken with the chosen protection, when it is restored on another server using the saved certificate or key, then the data reads correctly; without the key, the restore fails (RNF-09).
- CA-06: Given Always Encrypted were chosen, when a CURP is inserted or searched, then the CURP format check and the uniqueness of the patient and employee CURP still hold or an explicit replacement is documented; if they cannot, the option is rejected for that column.
- CA-07: Given the application identity, when it runs `SELECT` on `cuenta_usuario`, `receta`, or any table, then the database returns a permission error (error 229); when it reads `hash_contrasena` through any view, then it is denied; and `IS_MEMBER('db_owner')` and `IS_SRVROLEMEMBER('sysadmin')` both return 0.
- CA-08: Given a receptionist session, when it requests a prescription, diagnosis, or service result by any route, then it is rejected after the network check and no clinical text is returned (RN-14).
- CA-09: Given the role split chosen by the owner, when each profile's identity calls a procedure of another profile, then it is denied by the database; and the update or delete of any audit log is denied for all roles (RN-17).
- CA-10: Given a failure caused by a wrong key, certificate, or login password, when the server answers, then the response contains no connection string, password, key name, or stack trace.
- CA-11: Given the payment simulation, when a payment is recorded, then no card number, security code, or account number is stored in any column or log (D-38).
- CA-12: Given `CHECK_POLICY` is on for a database login, when a new password is too weak, then the change is rejected by SQL Server; if the owner keeps it off for the demo, the exception is written in the verification section.

## Technical plan and tasks

Stack: Node.js, TypeScript, Express, and `mssql` on SQL Server (D-85). Existing objects: `espanol/DB/001`–`007` (tables with `curp`, `receta`, `resultado_servicio`; `006_permisos.sql` with the login `app_hospital`, the role `rol_portal_paciente`, and the `DENY UPDATE, DELETE` on logs), `app/server/config.ts` and `db.ts` (connection with `encrypt: true`; `DB_TRUST_SERVER_CERTIFICATE`), `app/.env.example`, `app/.gitignore`, and the `checkPrivileges` warning at startup. Everything below is planned and needs the owner's answers first; `app/` and `espanol/DB/` are not touched by this specification.

- **Migrations (Spanish names, planned):** a new numbered script after `007` for the chosen encryption option (for TDE: database master key, certificate, `CREATE DATABASE ENCRYPTION KEY`, `ALTER DATABASE ... SET ENCRYPTION ON`; for Always Encrypted: column master key, column encryption key, column changes); a revision of `006_permisos.sql` for the role split, `CHECK_POLICY`, the migration identity, and `DENY SELECT` on the hash column. Each guarded so it can be rerun and free of real secrets.
- **Procedures and views:** no new business procedures. If the CURP is encrypted deterministically, the procedures that search by CURP (those of SPEC-010 and SPEC-011) are checked; `fn_titulo_personal` is reviewed.
- **Server:** keep secrets in environment variables only; a startup check that refuses an empty `DB_PASSWORD` when `USE_MOCKS=false`; production setting `DB_TRUST_SERVER_CERTIFICATE=false` documented (shared with SPEC-019); error responses without secret detail.
- **Documents and procedures:** a short secrets and rotation guide, a backup and key-restore guide (RNF-09), and updates to `docs/07-data-model.md` if a column changes; each with its Spanish mirror, `trace_check.py`, and the dictionary scripts when the dictionary changes.
- **Tasks:** (1) owner chooses the encryption option and the role split; (2) owner rotates the `sa` and `app_hospital` passwords; (3) migrations and permissions; (4) secret scan, privilege checks, and restore demonstration; (5) record results in this specification and hand the evidence to SPEC-021.

## Verification and result

Not executed. Planned: the privilege queries of `006_permisos.sql`, a secret scan of the tree and history, a backup and restore with the saved key on a second server, a read of the files outside SQL Server, and permission-denied tests per role. Nothing is implemented or verified; encryption at rest, the role split, and the rotation are documented only.

### Open questions (owner)

- Encryption at rest: none, TDE, or Always Encrypted for the CURP and clinical columns; which SQL Server edition and version the presenter's host runs (TDE is not in Express); who holds the certificate and where its backup lives (P-10).
- Role split (Q-6): one role or one per profile, and the names.
- `CHECK_POLICY` on the application and migration logins, and a separate migration identity.
- Q-10: the CURP CHECK accepts `[HMX]` in position 11 while the canvas reading ACC-05 says `[HM]`; relevant if the CURP is encrypted or revalidated.
- Whether backups are required in the demonstration (RNF-09: frequency, RPO, and RTO are still undefined).
- Claude Security availability for the closing scan is confirmed in SPEC-021, not here.
