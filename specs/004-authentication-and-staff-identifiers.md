# SPEC-004 — Authentication and staff institutional identifiers

Status: **draft**. Owner: project owner with Claude/Codex. Date: 2026-10-18. Documents the login behavior and the staff account provisioning decided in D-27, with reception's management of cashier accounts decided in D-28 (2026-10-18); nothing here is implemented or security-tested.

## Need and scope

Every person who uses the system must sign in with the identifier that corresponds to their role: patients with their registered e-mail, and doctors, administrators, receptionists, and cashiers with a system-generated institutional identifier. Staff identifiers are issued when the account is created, are unique and immutable, survive deactivation, and never replace the internal account key. The observable results are a successful sign-in that leads to the role's navigation, a rejected sign-in with a generic message, a staff account whose identifier was generated automatically, and an insert-only audit trail of account events.

In scope: the login screen (UI-C01), format validation and normalization, credential verification, account state, VPN and role checks, staff account provisioning with identifier issuance (UI-R04, UI-A02), deactivation and reactivation, doctor specialty changes, and the audit events. Out of scope: password recovery, session management and logout (P-10), multi-role accounts (P-02), and the choice of hashing or VPN technology.

## References

- Source: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, p. 1 (login module) and p. 3 (doctors registered by reception).
- Requirements: RF-01, RF-02, RF-03; RNF-03, RNF-04, RNF-06, RNF-08, RNF-11.
- Rules: RN-11, RN-12, RN-13, RN-15, RN-17, RN-20, RN-21, RN-40, RN-41, RN-42, RN-43, RN-44; the formats and specialty codes in the section "Staff login identifiers" of `docs/03-business-rules.md`.
- Decisions: D-01, D-03, D-09, D-27, D-28; open questions: P-02 (multiple roles), P-09 (remaining identity fields), P-10 (sessions, throttling, VPN policy).
- Screens: UI-C01, UI-C02, UI-C03, UI-D05, UI-R04, UI-A02.
- Data: `role`, `user_account`, `employee`, `doctor`, `specialty`, `account_event_log`, and section 7 of `docs/07-data-model.md` (sequences).

## Actors, permissions, and data

- **Patient (public):** signs in with the registered e-mail and password; never holds an institutional identifier.
- **Doctor, administrator, receptionist, cashier (private network per RN-21; doctor non-clinical scope P-10):** sign in with the institutional identifier and password; the identifier is visible read-only in their profile.
- **Receptionist registering staff:** creates doctor, receptionist, and cashier accounts (RN-11/RN-15; D-28); the system issues the identifier and shows it; nobody types or edits it. Views cashier accounts and deactivates them with a reason (D-28). Never creates, deactivates, or reactivates an administrator account, never reactivates any account, and never changes a role.
- **Administrator:** registers staff, including cashiers and administrators; deactivates and reactivates accounts, including cashier accounts (D-28); changes roles or a doctor's current specialty; every such action is audited.
- **System:** allocates sequence numbers, builds the identifier, validates format, role prefix, and specialty code, writes the audit events, and answers failed attempts with generic messages.
- **Data not exposed:** whether an account exists (beyond what the user typed), specialty, permissions, and any medical data in login responses; passwords anywhere (hash only, RNF-06).

## Behavior

1. **Login screen.** Two accesses: "Acceso de pacientes" with "Correo electrónico", and "Acceso de personal" with "Identificador institucional" and a format hint. Both take a password.
2. **Format validation before lookup.** Patient input must be a syntactically valid e-mail, normalized (trimmed, lowercase). Staff input is trimmed and normalized to uppercase and must match one of the four patterns; otherwise the screen shows "formato inválido" without consulting the database.
3. **Credential verification.** The server looks up the account by `login_email` or `institutional_login_id`, verifies the password hash, and, only if it matches, evaluates the account state, the role's network requirement, and the role authorization for the requested area. A valid identifier with a wrong password gets the same generic message as an unknown identifier.
4. **Outcomes.** Success leads to the role's navigation and writes a `login_succeeded` event. Failure writes a `login_failed` event with the internal key when an account matched, or with the normalized typed value when none did, and shows one of: generic failure, inactive account, unauthorized role, or VPN access required; the last three only after the credential was verified.
5. **Staff account creation.** The registrar enters employee data, the role, and, for doctors, the primary specialty. In one transaction the system inserts the account, takes the next value of the role's sequence, builds the identifier (`DOC-<code>-<00000>`, `ADM-<00000>`, `REC-<00000>`, `CAJ-<00000>`), stores it with its issuance instant, stores the issuance specialty on the doctor row, and writes `account_created` and `identifier_issued` events. A specialty without a code or inactive, or a prefix that does not match the role, aborts the whole transaction.
6. **Immutability.** No screen offers to edit the identifier; a direct update is rejected by the database and recorded as `identifier_change_rejected`.
7. **Deactivation and reactivation.** Deactivation sets the account inactive, keeps the identifier reserved, revokes sessions, and writes `deactivated` with a reason; reactivation sets it active again with the same identifier and writes `reactivated`. Numbers are never released and accounts are never deleted, so a cashier referenced by sales, incidents, or audit records keeps every reference. The server checks the actor before any change: an administrator may deactivate or reactivate any account; a receptionist may deactivate only an account whose role is cashier and may reactivate none (D-28); every other attempt is rejected and nothing changes.
8. **Registration authority.** The server checks the registrar's role against the role being created: a receptionist may create doctor, receptionist, and cashier accounts; an administrator may create any staff account; a request from reception for an administrator account is rejected before any sequence value is taken.
9. **Role and specialty changes.** A role change is audited and does not reissue the identifier (the prefix then documents the role at issuance; the authoritative role is `role_id`). A doctor's specialty change updates `doctor.specialty_id`, leaves `identifier_specialty_id` and the identifier untouched, and writes `specialty_changed` with old and new values; historical records and audit events are never rewritten.
10. **Concurrency.** Two registrations at the same instant get different numbers because the sequence is atomic; the filtered unique index is the last guard.

## Acceptance criteria

- CA-01: Given a patient with a registered e-mail, when they submit that e-mail and the correct password, then they sign in and reach the patient navigation.
- CA-02: Given a doctor whose identifier is `DOC-CAR-00027`, when they submit it with the correct password through the hospital-network VPN, then they sign in and reach the doctor navigation.
- CA-03: Given an administrator with `ADM-00003`, when they submit it with the correct password through the VPN, then they sign in.
- CA-04: Given a receptionist with `REC-00018`, when they submit it with the correct password through the VPN, then they sign in.
- CA-05: Given a cashier with `CAJ-00007`, when they submit it with the correct password through the VPN, then they sign in.
- CA-06: Given staff input typed in lowercase such as `doc-car-00027`, when it is submitted, then it is normalized to uppercase before comparison and treated as the canonical identifier.
- CA-07: Given an input with an invalid prefix such as `XYZ-00001`, when it is submitted, then it is rejected as an invalid format before any account lookup.
- CA-08: Given a staff registration for a doctor whose specialty has no institutional code or whose code is not in the catalog, when the account is created, then the transaction is rejected and no account or identifier exists.
- CA-09: Given an input whose sequence has fewer or more than five digits, when it is submitted, then it is rejected as an invalid format.
- CA-10: Given an existing account with a given identifier, when any process attempts to store the same identifier on another account, then the database rejects it and no second account holds it.
- CA-11: Given a deactivated staff account, when a new staff account is created, then it receives a new number and the deactivated identifier is never assigned to the new person.
- CA-12: Given a deactivated account, when an administrator reactivates it, then the account signs in again with the same identifier and a `reactivated` event exists.
- CA-13: Given a doctor whose identifier is `DOC-CAR-00027`, when their current specialty changes to pediatrics, then the identifier and `identifier_specialty_id` are unchanged, `specialty_id` is pediatrics, a `specialty_changed` event exists, and earlier audit rows are untouched.
- CA-14: Given a valid identifier, when it is submitted with a wrong or empty password, then access is denied with the generic message and no navigation is reached.
- CA-15: Given a valid identifier and password from outside the hospital network, when a cashier, receptionist, administrator, or the doctor's clinical functions are requested, then access is denied as VPN required, and a signed-in user requesting an area outside their role is rejected by the server.
- CA-16: Given any audit row written by this workflow, then it references the account by `user_account_id` and never stores the identifier as a key.
- CA-17: Given a patient account, then `institutional_login_id` is null and no process assigns one to it.
- CA-18: Given two staff registrations started concurrently, when both commit, then they hold two different identifiers and no duplicate exists.
- CA-19: Given a signed-in receptionist on the hospital network, when they register a cashier, then the account is created with a `CAJ-` identifier issued by the system and shown read-only, and `account_created` and `identifier_issued` events reference the receptionist's internal account key as actor.
- CA-20: Given an active cashier with recorded sales, when a receptionist deactivates the account with a reason, then the account is inactive, the cashier can no longer sign in, the identifier stays reserved, the sales still reference the account, and a `deactivated` event with the receptionist as actor and the reason exists.
- CA-21: Given a receptionist, when they attempt to create an administrator account, deactivate an administrator, reactivate any account, or change any account's role (including promoting a cashier, receptionist, doctor, or patient to administrator), then the server rejects the request and no account, identifier, or role changes.
- CA-22: Given a receptionist, when they attempt to deactivate a doctor or receptionist account, then the server rejects it; only cashier accounts are within reception's deactivation permission.
- CA-23: Given a receptionist managing cashier accounts, when they open the staff screen, then they see employee data, institutional identifier, and state only, and no sales, receipts, consultation payments, refunds, prescriptions, medical records, or diagnoses.
- CA-24: Given a deactivated cashier, when an administrator reactivates the account, then it signs in again with the same identifier and a `reactivated` event with the administrator as actor exists.
- CA-25: Given any account that is referenced by a sale or an audit record, when any role requests its physical deletion, then no deletion path exists and the account can only be deactivated.

## Technical plan and tasks

Pending until the stack is a recorded decision. Known elements: the account-creation procedure, which checks the registrar's role against the role being created (D-28), with the per-role sequences of section 7 of the data model; the `CHECK`, filtered unique index, and update-rejecting trigger on `user_account.institutional_login_id`; a login procedure that normalizes input, verifies the hash, and writes the event; deactivation, reactivation, role-change, and specialty-change procedures that write their events in the same transaction.

## Verification and result

Not verified: no implementation or security test exists. Open before implementation: P-02 (multiple roles), P-09 (remaining identity fields), P-10 (sessions, throttling, VPN policy), and the hashing algorithm of RNF-06.
