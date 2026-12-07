# Data model and data dictionary

Status: draft v0.19, 2026-12-07 (integration of the branch `avance-tercera-entrega`, whose decisions prevail: its entries of 2026-11-30, marked "branch", join main's v0.14–v0.18; the database built by `espanol/DB/` does not yet follow D-120, D-123, and D-132, so it still has `prescription_addendum`, the custom-service columns, and `doctor_unavailability` until its code is aligned); v0.18, 2026-12-07 (D-150: `user_account.must_change_password` marks an account whose password someone else set, and the holder must change it before using the system; table count unchanged); v0.17, 2026-12-07 (fix for finding F14 of the security scan of main: `prescription.doctor_name_snapshot` and `prescription.patient_name_snapshot` widen from nvarchar(180) to nvarchar(200), because a patient name of three 60-character parts with two spaces is 182 characters and a doctor name with its title up to 189 (the "Dr(a)." title), so the consultation of such a patient could never be closed; table count unchanged); v0.16, 2026-12-06 (update for ADM-28, PROVISIONAL: `catalog_change_log` is added to the Audit group, an insert-only log of changes to the service catalog; 52 tables); v0.15, 2026-12-02 (update for SPEC-009: `user_session` is added to the Access group and leaves the deferred tables, `user_account.password_hash` records Argon2id (D-88), `user_account.login_email` gains the lowercase CHECK, and `account_event_log` gains the `contact_changed` event; 51 tables); v0.14, 2026-12-01 (update for SPEC-015: the cashier's prescription verification moves from `sale_line` to the new `sale_prescription_verification`, one row per sale, so `sale_line` loses its eight verification columns, `sale` gains `collection_token` for idempotent collection and a receipt-folio format CHECK, and sales, lines, verifications, and stock movements are insert-only; 50 tables); branch v0.17, 2026-11-30 (update for D-132 and D-133: doctor absences are not modeled, so `doctor_unavailability` is removed with its relationships to `doctor` and to `user_account`, a doctor's availability is the working schedule minus booked appointments, and `vw_doctor_schedule` reads only blocks and appointments; only the guardian unlinks a minor, so `patient_guardian.unlinked_by_account_id` is the guardian's own account; 47 tables); branch v0.16, 2026-11-30 (update for D-131: the system sets a consultation without a check-in to No-show once start + 15 minutes passes, so the 2 → 7 entries of `appointment_status_log` and `consultation_history_log` carry actor_kind `system`, the proposed job `usp_mark_consultation_no_shows` records them like the service no-show of D-83, and `vw_reception_follow_up_queue` no longer lists consultations awaiting a no-show; no table or column changes, still 48 tables); branch v0.15, 2026-11-30 (update for D-123–D-130: there is no `Servicio personalizado`, so `service` loses `is_custom` with its unique index `uq_service_custom` and the check on `is_online_bookable`, and `service_request` loses `custom_description` and `custom_reason`; the deactivation procedures check the guards for patients, doctors, and technicians; `schedule_block` has no breaks and `doctor_unavailability` records a doctor's absence, both maintained by reception; a recorded `check_in` requires an official identification and is final; a walk-in customer receives the result printed on paper and the record is never linked to a patient account and is kept indefinitely; reception reads the appointment status log in the detail of each appointment; still 48 tables); branch v0.14, 2026-11-30 (update for D-120–D-122: an issued prescription is final, so `prescription_addendum` is removed; a service result is generated once from one generic template, never corrected, and kept indefinitely, so `service_result` loses `version_number`, `template_code`, `graph_data`, `generated_by_kind`, and `generated_by_account_id` and keeps one row per performed service; `account_event_log` gains `contact_data_changed` and `doctor_data_corrected`; `schedule_block` and `doctor_unavailability` are maintained by reception; `cancellation_request` records that the request and its decision come before the start; 48 tables); v0.13, 2026-11-29 (update for D-84: each technician belongs to exactly one laboratory, which reception records on the staff record and which is the technician's qualification, so `technician_qualification` is withdrawn, `technician` gains `specialty_id` (null for the Laboratorio de Servicios generales), and `account_event_log` gains the `technician_laboratory_changed` event; 49 tables); v0.12, 2026-11-29 (update for D-83: buying a service works like buying a medication, so a service booking is created already paid, online with its verified simulated payment or in the hospital when the cashier collects the purchase reception registered, with no línea de captura, deadline, or expiration; `service_payment_incident` and `payment_reference_item` are removed; `payment_reference` covers only appointments, `online_payment` also pays a service booking, and `refund_request` loses `service_booking_id`; `service_booking` loses `state` and `payment_deadline_at`, and its channels become online and cashier; `service_request` keeps only its realization states (to perform, arrival registered, performed, no-show) and records the laboratory where it is performed, losing its origin, person, payment, requester, room, and actual-time columns; `service` loses `requires_scheduling` and `payment_before_fulfillment`, and `hospital_shift` loses `cash_desk_sells_services`; 50 tables); v0.11, 2026-11-29 (update for D-79–D-81: the incomplete-consultation refund needs no administrator validation, so `consultation_follow_up_case` loses `refund_decision`, `decided_by_account_id`, `decided_at`, and `decision_reason`, and its `case_state` keeps only awaiting_choice and closed; the patient books one free follow-up or replacement per original appointment within 48 hours, so `appointment_replacement` gains unique indexes on the original appointment and on the case, and the deadline is derived from `opened_at` or the No-show record; and `appointment_status` gains status 8 Incomplete care; still 52 tables); v0.10, 2026-11-29 (update for D-78: services are not cancelable, so `cancellation_policy` keeps only consultation versions and loses `applies_to`, `service_booking` loses `cancellation_policy_id`, the `canceled` state, `canceled_at`, `canceled_by_account_id`, and `cancel_reason`, and `refund_request` loses the `service_booking_cancellation` origin; still 52 tables); v0.9, 2026-11-28 (update for D-77: the optional service order is removed, so `service_order` gives way to `prescription_service_item`, the service lines the doctor writes on the prescription, and `service_request` loses the order link and its origin; still 52 tables); v0.8, 2026-11-28 (update for D-76: the system sends no e-mail, so `prescription_email_delivery` and `prescription_email_attempt` are removed; 52 tables); v0.7, 2026-11-07 (update for D-54–D-57: separate appointment and service agendas, the consultation recorded in the prescription, no in-hospital payment order, and incomplete consultations; 54 tables; v0.6 of 2026-10-22 covered D-42–D-49 and v0.5 of 2026-10-21 covered D-32–D-41). Canonical source for the data dictionary (the Excel workbook is generated from the "Data dictionary" section by `../scripts/data_dictionary_xlsx.py`), for the logical entity-relationship model, and for the normalization notes. Entities come from S1 (`06-source-requirements.md`); shapes marked "(proposed)" come from `../plans/2026-10-16-project-plan.md` through PRN-07–PRN-14 and are not approved; clauses marked "(D-24)" follow the review corrections recorded in `00-context.md`; clauses marked "(D-27)" and "(D-28)" follow the login-identifier and cashier-account decisions of 2026-10-18; tables and clauses marked "(D-25)" follow the consultation workflow decided on 2026-10-17 (service order and pending payment order); those marked "(D-26)" follow the additional-services decisions of the same date (optional prescribed medications, payment before or after fulfillment, online service selection, service-only booking, fulfillment history, catalog); D-30 and D-31 define consultation autosave, final prescription creation, and post-commit e-mail delivery, which D-76 removed; clauses marked "(D-32)" to "(D-41)" follow the project owner's decisions of 2026-10-21 (shifts and grid, check-in and technicians, minors and guardians, account permissions, incomplete consultations, service cancellation, sales and voids, the custom-service price, automatic e-mail attempts, and hospital-network access); clauses marked "(D-42)" to "(D-49)" follow the project owner's decisions of 2026-10-22 (incomplete-consultation follow-up and refund validation, the consultation check-in window with no-show and free replacement appointments, night and same-day services, minors, guardians, adult accounts, and walk-in service records, self-reported health data, receptionist reactivation and the administrator's review scope, service result generation, and the academic prescription classification). The medication classification follows D-49, which adopts the classification researched in `12-prescription-medicines-mexico.md` for the academic model, and columns still marked "(proposed; docs/12; P-08; IQ-12)" follow that note pending validation. Tables and clauses marked "(D-54)" to "(D-57)" follow the instructor review of 2026-11-07, which removed the pending payment order of D-25, the services added to a consultation booking or performed in the consultation, and the separate consultation table; clauses marked "(D-77)" follow the project owner's instruction of 2026-11-28, which removed the optional service order of D-54; clauses marked "(D-79)" to "(D-81)" follow the project owner's instructions of 2026-11-29 (the incomplete-consultation refund without administrator validation, the free follow-up and replacement booked by the patient within 48 hours, and appointment status 8 Incomplete care); clauses marked "(D-83)" follow the project owner's instruction of the same date that a service is bought like a medication (paid before it is performed, booked from the next 30-minute slot to three months ahead in any shift, performed in the laboratory of its specialty or the Laboratorio de Servicios generales, and set to performed or no-show by the system); clauses marked "(D-84)" follow the project owner's instruction of the same date that reception places each technician in the laboratory of the specialty the technician belongs to, or in the Laboratorio de Servicios generales; clauses marked "(D-120)" to "(D-130)" follow the project owner's instructions of 2026-11-30 (the final prescription, the doctor's profile and views, no custom service, reception's registration of adults, the deactivation guards, schedules without breaks, check-in identity and finality, the results of walk-in customers, and reception's history and detail views). Nothing described here is implemented; the SQL schema will be derived from this document in a later milestone.

## 1. Status and conventions

- Names: English `snake_case`; singular table names; surrogate key `<table>_id`; `created_at` for the insertion instant; actor columns `actor_account_id` (nullable) with `actor_kind`, whose values include `system` for jobs and integrations (proposed).
- Types: instants are `datetime2(3)` in UTC with `SYSUTCDATETIME()` as the clock; calendar dates are `date`; recurring local times are `time(0)`; money is `decimal(12,2)` in MXN; free text is `nvarchar`; codes are `varchar` (proposed).
- Fixed catalogs: the eight appointment statuses are the seven of the source with its numbering and status 8 Incomplete care (RN-09; D-81); the five roles follow D-01, and technicians are staff records, not a role (D-33); the three hospital shifts follow D-32 (`hospital_shift`).
- Scheduling (D-32): a 30-minute `:00`/`:30` grid with start-inclusive, end-exclusive intervals; a consultation occupies four slots (two hours) entirely within the morning or afternoon shift; a service occupies two slots (one hour) in any shift and may cross midnight only inside the night window. Filtered unique indexes on start instants catch only identical starts, so the booking procedures also reject overlapping intervals for the same doctor, room, patient, and technician under the resource lock (proposed); a slot-occupancy table is deferred (section 6).
- Login identifiers (D-27): patients sign in with `user_account.login_email`; staff sign in with `user_account.institutional_login_id`, built by the system from the role prefix in `role.login_prefix`, the doctor's specialty code at issuance in `specialty.institutional_code`, and one SQL Server sequence per role (section 7). Internal keys never change and are the only values used in relationships and audit records. Technicians have no account and receive no identifier (D-33).
- Money: refund entitlements round to two decimals with ties away from zero; each medication has one explicit sellable unit shared by stock and sales (D-24). Catalog prices (consultation, service, medication) are strictly positive, so every payment reference has an amount to pay and no free catalog item exists in this version (proposed); the only document with a zero price is a free replacement or follow-up consultation appointment, which freezes 0.00 and is never charged (D-42/D-43); totals, entitlements, and refunds may be zero.
- Time of payment: the provider's verified payment time and the system's receipt and verification times are separate columns; the deadline check is inclusive (D-24).
- Freezing: an appointment stores the specialty, room, price, policy, start, and end that applied when it was booked (PRN-05); an issued prescription stores the doctor and patient data as printed (D-55).
- Person data (D-45/D-46): `gender` is one column with the same value list on `patient`, `guardian`, and `walk_in_customer`; the list is open (P-09), and S1 names no sex or gender field. Self-reported height, weight, and allergies are added as new rows that never overwrite an earlier value or a clinician entry.
- Dictionary format: one `### table_name` heading per table, one paragraph stating its purpose, then a table with exactly the columns Column, Type, Null, Default, Key, Constraints, and Description. `Null` is `yes` or `no`; `Key` is `PK`, `FK → table.column`, or empty. The exporter rejects any deviation. Every unique index is written `UQ uq_<name>` on the row of its first column, followed, when it is composite or filtered, by `filtered`, its ordered column tuple, and its where-clause; `scripts/er_relationships.py` rejects an unnamed unique index or one whose tuple omits the row's column (proposed naming convention).

## 2. Entity inventory

Basis legend: S1 = entity required by the source; S1\* = source entity whose shape follows a proposal; P = table that exists only because of a proposal. The count is 51 tables (four of them, `user_session`, `sale_prescription_verification`, `service_payment_incident`, and `catalog_change_log`, come from the provisional 2nd-delivery build and are reviewed when the final model is rebuilt); it is a starting point, not a commitment.

| Group | Table | Purpose | Basis |
| --- | --- | --- | --- |
| Access | `role` | Five fixed roles with the login prefix of the staff roles | D-01; D-27; row-count exemption (IQ-06) |
| Access | `user_account` | Login identity with one role: registered e-mail for patients and guardians with an account, system-generated institutional identifier for staff, password hash, active state with deactivation and reactivation instants | S1 login module; D-27; D-34/D-35/D-47; one role per account D-71 |
| Access | `user_session` | One row per server session: the SHA-256 hash of the opaque session token (the token itself never reaches the database), its owner account, last activity, optional absolute expiry, and the revocation instant and reason; held and changed only through stored procedures | SPEC-009; D-51; D-65; pending the owner's approval of a session table over a session-version column on the account (P-10 open points) |
| People | `employee` | Employee number, hire date, structured name, CURP, contact, registering account, active flag; account absent only for technicians | S1; D-33/D-35 |
| People | `doctor` | One-to-one extension of employee: professional license, current specialty, and the specialty frozen when the institutional identifier was issued; reception corrects the sensitive data, and the doctor edits only the employee's contact e-mail and telephone (D-121) | S1; RN-12/RN-13; D-27; D-121 |
| People | `technician` | One-to-one extension of employee for technicians: a managed staff record without an account or identifier, with the one laboratory the technician belongs to (a specialty's, or the Laboratorio de Servicios generales when null), which is the technician's qualification | D-33; D-35; D-84 |
| People | `patient` | Structured name, birth date, optional gender, CURP and contact data, optional account and the instant a former minor's adult account was linked to the record | S1\*; D-34; D-45; D-67; D-68 (P-09/P-31) |
| People | `self_reported_health_entry` | Insert-only height and weight values that the patient reports at registration or updates later, kept apart from clinician measurements; earlier values preserved | D-34; D-46; D-61 |
| People | `guardian` | Guardian of minors: structured name, birth date, gender, contact, optional own account; also the record of a guardian present at a minor's in-person service | D-34; D-45; D-67 (P-09/P-31) |
| People | `patient_guardian` | Link between a minor and a guardian with the relationship to the child, link and unlink actors and instants, end reason, including the automatic end when the former minor's adult account is linked; one active link per minor; only the guardian unlinks (D-133) | D-34; D-45; D-67; D-133 (P-31) |
| People | `walk_in_customer` | In-person service customer without an account: structured name, gender, birth date, one contact method (telephone or e-mail), or none of its own for a minor, who uses the accompanying guardian's, registering receptionist, and, for a minor, the accompanying guardian, always present, and the relationship; never linked to a patient account and kept indefinitely | D-45; D-70; D-72; D-129 (P-09) |
| Catalog | `specialty` | Name, three-letter institutional code, current consultation price, active flag | S1; RN-18/RN-19; D-27 |
| Catalog | `consultation_room` | Room code, name, and floor | S1 |
| Catalog | `service` | Additional services with description, price, scope (general or specialty, which gives the laboratory where it is performed), online availability, and prescription requirement; there is no custom simple service (D-123) | S1; RN-18; D-25; D-26; D-83; D-123; RN-38 |
| Catalog | `specialty_service` | Link between a specialty and the specialty-scoped services of its catalog, loaded with the adopted catalog; each specialty service belongs to one specialty, whose laboratory performs it (D-83); since D-77 it does not limit the services a doctor writes on a prescription | D-25; D-26 (resolved P-20); D-77; D-83 |
| Catalog | `medication` | Name, presentation, explicit sellable unit, unit price, cached stock balance, dispensing class, prescription requirement derived from the class, antibiotic indicator; no expiration dates | S1\*; sellable unit D-24; D-38; classes D-49 (real-world validation P-08; IQ-12); stock balance proposed (P-08) |
| Catalog | `hospital_shift` | Three fixed shifts in local time with the consultation and service flags; the cash desk collects services in every shift (D-83) | D-32; D-83; exemption (IQ-06) |
| Scheduling | `schedule_block` | Weekly working block: doctor, weekday, local start and end, one room never assigned to two doctors at overlapping times, effective dates; no breaks, so the blocks are filled with consecutive two-hour consultations (D-127); maintained by reception (D-121); doctor absences are not modeled, so a doctor's availability is the blocks minus booked appointments (D-132) | S1\* working schedule; D-73; D-121; D-127; D-132; PRN-07 |
| Scheduling | `appointment_status` | Eight fixed statuses: the seven of S1 and 8 Incomplete care | S1; RN-09; D-81 (IQ-15); exemption (IQ-06) |
| Scheduling | `cancellation_policy` | Versioned refund thresholds and percentages for consultations, frozen on appointments; services are not cancelable (D-78) | PRN-05; D-78; exemption (IQ-06) |
| Scheduling | `appointment` | Reference folio, patient, doctor, frozen specialty/room/shift/price/policy, two-hour UTC interval, status, payment deadline, cancellation data; price 0.00 for a free replacement or follow-up appointment | S1\*; RN-01–RN-09; D-32; D-42/D-43; PRN-07/PRN-13 |
| Scheduling | `cancellation_request` | Doctor's cancellation request with a mandatory reason and reception's decision, both before the start; states pending, approved, and rejected (D-122) | S1\*; RN-08; D-36; D-122 |
| Scheduling | `consultation_follow_up_case` | Incomplete consultation declared by the doctor, reception, or the system: who declared it, administrative reason shown to the patient, care provided and the incomplete prescription, and the patient's choice, which closes the case; no administrator decision (D-79) and no clinical content | D-36; D-42; D-57; D-79; D-80; D-81 |
| Scheduling | `appointment_replacement` | One-to-one extension of a free consultation appointment: the original appointment it replaces, one per original, the reason (no-show or incomplete consultation), and the incomplete-consultation case it continues | D-42; D-43; D-80 |
| Scheduling | `service_booking` | Service booking, online by the patient or a guardian, or registered by reception and collected by the cashier: folio, patient or walk-in customer, channel, booking account; created already paid, with no deadline or expiration, and never canceled or refunded (D-78; D-83) | D-26; D-44; D-78; D-83; RF-21 |
| Payments | `payment_reference` | Línea de captura of one consultation appointment: reference, consultation fee, issue and expiry instants, state; services have none (D-83) | S1\* payment; D-04; D-54; D-83; PRN-09 (P-01) |
| Payments | `payment_provider_event` | Raw provider notifications with deduplication key, provider payment time, system receipt and verification times, match result, and who or what resolved it, when, and with which financial outcome; in the academic version, the events of the simulated payment button | P; D-24; D-38; D-50; PRN-04/PRN-09 (P-01/P-05) |
| Payments | `online_payment` | Verified online payment of one appointment's reference, which marks the appointment paid, or of one service booking, created in the same transaction: amount, provider transaction id, provider and verification times | S1\*; D-26; D-83; PRN-04 |
| Payments | `refund_request` | Entitlement amount, operation key, processing state, evidence, for an appointment (a cancellation or an unapplied payment) or an incomplete-consultation case whose patient chose the refund; services have no refunds (D-78; D-83) | P; RN-07/RN-08; D-36/D-42/D-79; D-78; D-83; simulated D-38 (P-07) |
| Payments | `guardian_access_grant` | Time-limited access for a minor's guardian to one appointment's payment reference and payment/refund status, with expiry and reissue after contact verification | D-24; retained pending P-31 since D-34 replaced PRN-12 |
| Clinical | `medical_record` | One per patient: blood type and allergy-status marker | S1\* |
| Clinical | `patient_allergy` | Multivalued allergies as linked versions with source (clinician or self-reported), author, instant, inactive state, reason, and the version they update, a clinician entry only in a later consultation (D-120); a patient update adds a self-reported version and never edits a clinician entry | S1\*; D-24; D-34; D-46; D-120; PRN-14; labeling and display D-61 |
| Clinical | `patient_condition` | Multivalued previous conditions, same versioned pattern, updated only in a later consultation | S1\*; D-24; D-120; PRN-14 |
| Clinical | `prescription` | Record of the consultation and its prescription: started by the doctor after check-in, autosaved while in progress with save time and concurrency token, measurements printed on it, findings, diagnosis, treatment, observations, outcome; issued at explicit closure with folio, issue instant, and frozen doctor and patient data; incomplete when the consultation cannot be completed; final once issued, with no addenda or corrections (D-120) | S1\*; D-30; D-55; D-57; D-120; RF-11/RF-12/RF-16 (IQ-04) |
| Clinical | `prescription_item` | Multivalued medications written by the doctor as text with instructions, autosaved while in progress; no catalog link | S1\*; D-56 |
| Clinical | `prescription_service_item` | Multivalued services written by the doctor as text with their indication, autosaved while in progress; no link to the service catalog or to any service booking | D-77 |
| Services | `service_request` | One service of a service booking: frozen name and price, one-hour scheduled interval and shift, laboratory where it is performed, realization state (to perform, arrival registered, performed, no-show), technician assigned at check-in with assignment actor and time, and outcome instant; never linked to a consultation, appointment, or prescription | D-26; D-32; D-33; D-54; D-77; D-83; D-123; RN-33/RN-39; PRN-18 |
| Services | `check_in` | In-person check-in with reception for one appointment or one service request: receptionist, instant, identity document verified, guardian present, required for a minor; for a consultation or a service, from 15 minutes before to 15 minutes after the start; never recorded without an official identification, and final once recorded, with no correction or annulment, in every shift | D-33; D-43; D-55; D-70; D-83; D-128; RN-51 |
| Services | `service_result` | One simulated result per performed service from the one generic template: example values and PDF report reference, with no graphs; generated when the service hour ends with the arrival registered; never corrected and kept indefinitely; a walk-in customer receives it printed on paper (D-129) | D-33; D-48; D-83; D-122; D-129; RN-53 |
| Services | `service_request_log` | Insert-only history of request, payment, fulfillment, and correction events with actor, reason, and time | D-26; RN-17/RN-39 |
| Services | `service_payment_incident` | "Servicio realizado sin pagar" incident recorded by the system (D-105), with its amount, state (pending, paid later, reviewed), and the sale or review that closes it | D-94; D-105–D-107 |
| Sales | `sale` | Cashier, registered patient, walk-in service customer, or named buyer of medications only, draft or finalized state, instant, receipt folio, collection token | S1; RN-16/RN-22; draft state D-24; D-45; no payment order D-56; SPEC-015 |
| Sales | `sale_line` | Exactly one medication or one service, quantity, frozen unit price, and the service request it pays when it is a service | S1; D-26; RN-33; D-38; SPEC-015 |
| Sales | `sale_prescription_verification` | The cashier's prescription verification of a sale (one row per sale): source, the hospital prescription when hospital, who verified and when, and for an antibiotic both checks and the document destination | D-38; D-49; RN-60; SPEC-015; evidence shape proposed (docs/12; P-08; IQ-12) |
| Sales | `stock_movement` | Immutable entries, decrements, and adjustments in the sellable unit, reconciling the cached balance | P; D-24; PRN-03 (P-08) |
| Sales | `sale_incident` | **Withdrawn by D-119 (2026-12-01); to be removed from the schema.** Recorded error on a finalized sale with reason, cashier, and administrator review outcome; no money or stock change | D-24; reversal workflow P-07 |
| Sales | `sale_void_request` | **Withdrawn by D-119 (2026-12-01); to be removed from the schema.** Cashier's request to void a finalized sale with reason and evidence, and the administrator's approval or rejection | D-38; RN-62; effect open (P-07) |
| Audit | `appointment_status_log` | Source fields plus old and new status, actor, reason | S1; RN-17 |
| Audit | `consultation_history_log` | Source fields including optional IP and the opaque prescription reference; outcome incomplete for an incomplete consultation | S1; RN-17; RN-14; D-57 |
| Audit | `account_event_log` | Insert-only account and record events: creation, identifier issuance, deactivation, reactivation (of patient, doctor, cashier, and technician records by reception, D-35, and of receptionist accounts by the administrator, D-47), role and specialty changes, rejected identifier edits, login attempts, events of technician and patient records without an account, technician laboratory changes by reception (D-84), reception's corrections of a doctor's data and the doctor's contact-data changes (D-121), and automatic adult account linking, keyed by internal keys | D-27; D-34; D-35; D-45; D-47; D-84; D-121; RN-17/RN-44 |
| Audit | `catalog_change_log` | Insert-only log of changes to the service catalog: one row per field of a service that was created or changed, with the previous and new value, the administrator who made the change, and the instant. Written by triggers on `service` and `specialty_service`; read through a paged, filtered procedure | P; ADM-28; RN-17 |

Removed by D-76 (2026-11-28): `prescription_email_delivery` and `prescription_email_attempt`, because the system sends no e-mail; the final prescription is viewed and downloaded as a PDF generated from the data frozen in `prescription` (D-52).

Removed by D-77 (2026-11-28): `service_order`, together with `service_request.service_order_id`, `service_request.clinical_indication`, and the `consultation_order` origin, because the doctor no longer generates a service order; the services indicated in a consultation are text lines of the prescription (`prescription_service_item`), and no service booking or request is linked to a consultation, appointment, or prescription.

Removed by D-78 (2026-11-29): the services version and the `applies_to` column of `cancellation_policy`; the `cancellation_policy_id`, `canceled_at`, `canceled_by_account_id`, and `cancel_reason` columns and the `canceled` state of `service_booking`; and the `service_booking_cancellation` origin of `refund_request`, because services are not cancelable. `refund_request.service_booking_id` stays for an unapplied payment on a service booking and for a cancellation by the hospital, which is open (P-22).

Removed by D-79 (2026-11-29): `consultation_follow_up_case.refund_decision`, `decided_by_account_id`, `decided_at`, and `decision_reason`, with their checks, the relationship of the deciding administrator to `user_account`, and the case states `follow_up_pending`, `refund_review`, and `refund_approved`, because the incomplete-consultation refund is created when the patient chooses it, with no administrator validation, approval, or rejection.

Removed by D-83 (2026-11-29): `service_payment_incident`, because a service is always paid before it is performed, so a performed but unpaid service no longer exists; `payment_reference_item`, because services have no línea de captura and an appointment's reference charges only its consultation fee, kept in `payment_reference.amount`; `payment_reference.service_booking_id` and `refund_request.service_booking_id`, because a service booking has no reference and no refund; `service_booking.state` and `service_booking.payment_deadline_at`, because a booking is created already paid; the `origin`, `patient_id`, `walk_in_customer_id`, `payment_timing`, `payment_state`, `payment_channel`, `paid_at`, `requested_by_kind`, `requested_by_account_id`, `requested_at`, `scheduled_room_id`, `started_at`, `completed_at`, `location`, and `outcome_reason` columns of `service_request`, whose person, channel, and payment are reached through its booking, whose place is its laboratory (`laboratory_name_snapshot`), and whose final instant is `outcome_at`, together with the `canceled` and `failed` fulfillment states; `service.requires_scheduling` and `service.payment_before_fulfillment`, because every service has a date and time and is paid first; and `hospital_shift.cash_desk_sells_services`, because the cash desk collects services in every shift. Restored by D-94 in `019_servicios.sql` (2026-12-06): `service_payment_incident` with revised columns, `service.payment_before_fulfillment`, and `hospital_shift.cash_desk_sells_services`.

Removed by D-84 (2026-11-29): `technician_qualification`, with its relationships to `technician`, `service`, `specialty`, and the granting and revoking accounts in `user_account`, because each technician belongs to exactly one laboratory, recorded in `technician.specialty_id` (null for the Laboratorio de Servicios generales), and that membership is the qualification checked at check-in, so there is no separate list of qualifications per service or per specialty.

Removed by D-120 and D-122 (2026-11-30): `prescription_addendum`, with its relationships to `prescription` and `doctor`, because an issued prescription is final, with no addenda, corrections, or linked versions; and the `version_number`, `template_code`, `graph_data`, `generated_by_kind`, and `generated_by_account_id` columns of `service_result`, with the relationship of the correcting account to `user_account`, because a result comes from the one generic template, without graphs, and is never corrected, so each performed service has exactly one result row.

Removed by D-123 (2026-11-30): `service.is_custom`, with its unique index `uq_service_custom` and the check that kept the custom service off online booking, and `service_request.custom_description` and `service_request.custom_reason`, because there is no `Servicio personalizado`: every service booked or sold is a catalog entry.

Removed by D-132 (2026-11-30): `doctor_unavailability`, with its relationships to `doctor` and to the recording account in `user_account`, because doctor absences are not modeled: a doctor's availability is the working schedule (`schedule_block`) minus the appointments already booked, a doctor who will not attend requests the cancellation of each appointment, which reception approves (RN-08; D-36), and reception changes the schedule for the future (D-121).

## 3. Logical entity-relationship model

<!-- er-relationships:start -->
Generated by `../scripts/er_relationships.py` from the dictionary below; edit the dictionary, not these tables. This is the semantic content of the crow's-foot ER diagram, which is commissioned through Claude Design from the Spanish brief and is not drawn by the repository. Crow's-foot ends: `||` exactly one, `|o`/`o|` zero or one, `o{` zero or more. The parent end is optional (`|o`) when the foreign key accepts nulls; the child end is zero or one when the foreign-key column is the primary key or carries a single-column unique constraint that applies to every row; a column that is unique only together with other columns, or only for some rows (filtered), gives zero or more, and so does any other foreign key (decision G-1, 2026-10-19). Each relationship is listed once, in the panel whose home tables include the child; home tables show their attributes (columns with PK and FK markers, and a UK marker only on a column with an unconditional single-column unique constraint), context tables are repeated without attributes. Every other unique index of the dictionary, whether composite, filtered to some rows, or filtered to non-null values, is shown at table level with its name, ordered columns, and where-clause, and gives none of its columns a UK marker. Composite and multivalued attributes appear as columns and child tables; see the mapping in section 4.

### Panel 1: scheduling and online payments

Home tables (shown with attributes): `schedule_block`, `appointment_status`, `cancellation_policy`, `appointment`, `cancellation_request`, `service_booking`, `payment_reference`, `payment_provider_event`, `online_payment`, `refund_request`, `guardian_access_grant`, `consultation_follow_up_case`, `appointment_replacement`.

Context tables (shown without attributes): `doctor`, `consultation_room`, `user_account`, `patient`, `specialty`, `hospital_shift`, `prescription`, `guardian`, `walk_in_customer`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `doctor` | `schedule_block` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `consultation_room` | `schedule_block` | `consultation_room_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `user_account` | `schedule_block` | `created_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 4 | `patient` | `appointment` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 5 | `doctor` | `appointment` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 6 | `specialty` | `appointment` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 7 | `consultation_room` | `appointment` | `consultation_room_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 8 | `hospital_shift` | `appointment` | `hospital_shift_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 9 | `cancellation_policy` | `appointment` | `cancellation_policy_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 10 | `appointment_status` | `appointment` | `appointment_status_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 11 | `user_account` | `appointment` | `booked_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `user_account` | `appointment` | `canceled_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 13 | `appointment` | `cancellation_request` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 14 | `doctor` | `cancellation_request` | `requested_by_doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 15 | `user_account` | `cancellation_request` | `decided_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 16 | `appointment` | `consultation_follow_up_case` | `appointment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 17 | `prescription` | `consultation_follow_up_case` | `prescription_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 18 | `user_account` | `consultation_follow_up_case` | `opened_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 19 | `user_account` | `consultation_follow_up_case` | `patient_choice_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 20 | `appointment` | `appointment_replacement` | `appointment_replacement_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 21 | `appointment` | `appointment_replacement` | `replaces_appointment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 22 | `consultation_follow_up_case` | `appointment_replacement` | `consultation_follow_up_case_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 23 | `appointment` | `payment_reference` | `appointment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 24 | `payment_reference` | `payment_provider_event` | `payment_reference_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 25 | `user_account` | `payment_provider_event` | `resolved_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 26 | `payment_reference` | `online_payment` | `payment_reference_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 27 | `service_booking` | `online_payment` | `service_booking_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 28 | `payment_provider_event` | `online_payment` | `payment_provider_event_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 29 | `appointment` | `refund_request` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 30 | `consultation_follow_up_case` | `refund_request` | `consultation_follow_up_case_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 31 | `online_payment` | `refund_request` | `online_payment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 32 | `user_account` | `refund_request` | `created_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 33 | `appointment` | `guardian_access_grant` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 34 | `patient` | `guardian_access_grant` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 35 | `guardian` | `guardian_access_grant` | `guardian_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 36 | `user_account` | `guardian_access_grant` | `issued_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 37 | `patient` | `service_booking` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 38 | `walk_in_customer` | `service_booking` | `walk_in_customer_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 39 | `user_account` | `service_booking` | `booked_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |

### Panel 2: people and clinical records

Home tables (shown with attributes): `role`, `user_account`, `employee`, `doctor`, `patient`, `self_reported_health_entry`, `medical_record`, `patient_allergy`, `patient_condition`, `prescription`, `prescription_item`, `prescription_service_item`, `technician`, `guardian`, `patient_guardian`.

Context tables (shown without attributes): `specialty`, `appointment`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `role` | `user_account` | `role_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `user_account` | `employee` | `user_account_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 3 | `user_account` | `employee` | `registered_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 4 | `employee` | `doctor` | `doctor_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 5 | `specialty` | `doctor` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 6 | `specialty` | `doctor` | `identifier_specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 7 | `employee` | `technician` | `technician_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 8 | `specialty` | `technician` | `specialty_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 9 | `user_account` | `patient` | `user_account_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 10 | `user_account` | `patient` | `registered_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 11 | `patient` | `self_reported_health_entry` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `user_account` | `self_reported_health_entry` | `reported_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 13 | `user_account` | `guardian` | `user_account_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 14 | `user_account` | `guardian` | `registered_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 15 | `patient` | `patient_guardian` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 16 | `guardian` | `patient_guardian` | `guardian_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 17 | `user_account` | `patient_guardian` | `linked_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 18 | `user_account` | `patient_guardian` | `unlinked_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 19 | `patient` | `medical_record` | `patient_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 20 | `medical_record` | `patient_allergy` | `medical_record_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 21 | `doctor` | `patient_allergy` | `recorded_by_doctor_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 22 | `user_account` | `patient_allergy` | `reported_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 23 | `patient_allergy` | `patient_allergy` | `supersedes_patient_allergy_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 24 | `medical_record` | `patient_condition` | `medical_record_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 25 | `doctor` | `patient_condition` | `recorded_by_doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 26 | `patient_condition` | `patient_condition` | `supersedes_patient_condition_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 27 | `appointment` | `prescription` | `appointment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 28 | `doctor` | `prescription` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 29 | `medical_record` | `prescription` | `medical_record_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 30 | `prescription` | `prescription_item` | `prescription_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 31 | `prescription` | `prescription_service_item` | `prescription_id` | exactly one (`\|\|`) | zero or more (`o{`) |

### Panel 3: catalogs and audit logs

Home tables (shown with attributes): `hospital_shift`, `specialty`, `consultation_room`, `service`, `specialty_service`, `medication`, `appointment_status_log`, `consultation_history_log`, `account_event_log`, `catalog_change_log`, `user_session`.

Context tables (shown without attributes): `user_account`, `appointment`, `appointment_status`, `cancellation_policy`, `patient`, `doctor`, `employee`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `user_account` | `user_session` | `user_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `specialty` | `specialty_service` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `service` | `specialty_service` | `service_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 4 | `appointment` | `appointment_status_log` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 5 | `appointment_status` | `appointment_status_log` | `old_status_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 6 | `appointment_status` | `appointment_status_log` | `new_status_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 7 | `specialty` | `appointment_status_log` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 8 | `cancellation_policy` | `appointment_status_log` | `cancellation_policy_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 9 | `user_account` | `appointment_status_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 10 | `user_account` | `consultation_history_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 11 | `appointment` | `consultation_history_log` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `patient` | `consultation_history_log` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 13 | `doctor` | `consultation_history_log` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 14 | `specialty` | `consultation_history_log` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 15 | `consultation_room` | `consultation_history_log` | `consultation_room_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 16 | `user_account` | `account_event_log` | `user_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 17 | `employee` | `account_event_log` | `employee_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 18 | `patient` | `account_event_log` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 19 | `user_account` | `account_event_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 20 | `user_account` | `catalog_change_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |

### Panel 4: service requests and fulfillment

Home tables (shown with attributes): `service_request`, `service_request_log`, `check_in`, `service_result`, `walk_in_customer`, `service_payment_incident`.

Context tables (shown without attributes): `guardian`, `user_account`, `service`, `service_booking`, `hospital_shift`, `technician`, `appointment`, `sale`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `guardian` | `walk_in_customer` | `guardian_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 2 | `user_account` | `walk_in_customer` | `registered_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `service` | `service_request` | `service_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 4 | `service_booking` | `service_request` | `service_booking_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 5 | `hospital_shift` | `service_request` | `scheduled_shift_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 6 | `technician` | `service_request` | `performed_by_technician_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 7 | `user_account` | `service_request` | `technician_assigned_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 8 | `appointment` | `check_in` | `appointment_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 9 | `service_request` | `check_in` | `service_request_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 10 | `user_account` | `check_in` | `checked_in_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 11 | `guardian` | `check_in` | `guardian_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 12 | `service_request` | `service_result` | `service_request_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 13 | `service_request` | `service_request_log` | `service_request_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 14 | `user_account` | `service_request_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 15 | `service_request` | `service_payment_incident` | `service_request_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 16 | `user_account` | `service_payment_incident` | `recorded_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 17 | `sale` | `service_payment_incident` | `paid_by_sale_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 18 | `user_account` | `service_payment_incident` | `reviewed_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |

### Panel 5: sales and stock

Home tables (shown with attributes): `sale`, `sale_line`, `sale_prescription_verification`, `stock_movement`, `sale_incident`, `sale_void_request`.

Context tables (shown without attributes): `user_account`, `patient`, `walk_in_customer`, `medication`, `service`, `service_request`, `prescription`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `user_account` | `sale` | `cashier_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `patient` | `sale` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 3 | `walk_in_customer` | `sale` | `walk_in_customer_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 4 | `sale` | `sale_line` | `sale_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 5 | `medication` | `sale_line` | `medication_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 6 | `service` | `sale_line` | `service_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 7 | `service_request` | `sale_line` | `service_request_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 8 | `sale` | `sale_prescription_verification` | `sale_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 9 | `prescription` | `sale_prescription_verification` | `prescription_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 10 | `user_account` | `sale_prescription_verification` | `verified_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 11 | `medication` | `stock_movement` | `medication_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `sale_line` | `stock_movement` | `sale_line_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 13 | `user_account` | `stock_movement` | `created_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 14 | `sale` | `sale_incident` | `sale_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 15 | `user_account` | `sale_incident` | `reported_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 16 | `user_account` | `sale_incident` | `reviewed_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 17 | `sale` | `sale_void_request` | `sale_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 18 | `user_account` | `sale_void_request` | `requested_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 19 | `user_account` | `sale_void_request` | `decided_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |

Coverage: 127 foreign keys in the dictionary, 127 relationships listed across the five panels (39 in er-logical-scheduling-payments, 31 in er-logical-people-clinical, 20 in er-logical-catalogs-audit, 18 in er-logical-service-fulfillment, 19 in er-logical-orders-sales).
<!-- er-relationships:end -->

## 4. Composite and multivalued attributes

The logical model shows composite attributes as separate columns and multivalued attributes as child tables, as crow's foot notation requires. This table keeps the conceptual attributes visible for the rubric.

| Conceptual attribute | Entity | Representation in the logical model | Reason |
| --- | --- | --- | --- |
| Full name (composite: given names, paternal surname, maternal surname) | Patient, employee, guardian, walk-in customer | Columns `first_name`, `last_name_paternal`, `last_name_maternal` | Atomic values (1NF); Mexican naming |
| Guardians (multivalued; each with name, birth date, and relationship to the child) | Patient (minor) | Entity `guardian` with its composite name, and link table `patient_guardian`, whose `relationship` belongs to the link; a walk-in minor names one accompanying guardian on `walk_in_customer`, with the relationship there | D-34; D-45; a filtered unique key allows one active link per minor, and ended links stay as history rows (D-67) |
| Allergies (multivalued) | Medical record | Child table `patient_allergy`, with `source` separating clinician entries from the self-reported ones that the patient enters at registration or updates later | PRN-14; linked versions, never deleted (D-24); D-34; D-46; labeling D-61 |
| Previous conditions (multivalued) | Medical record | Child table `patient_condition` | PRN-14; linked versions (D-24) |
| Medications and treatments (multivalued) | Prescription | Child table `prescription_item` | S1 prescription fields |
| Indicated services (multivalued) | Prescription | Child table `prescription_service_item`, text lines with their indication | D-77; no catalog link, printed on the prescription |
| Patient age (derived) | Patient, prescription | Not stored in `patient`; calculated from `birth_date` at the relevant date; frozen as `patient_age_years` on the prescription at issuance | Historical documents must not change when time passes |
| Weight and height (per care episode) | Prescription | Columns `weight_kg`, `height_cm` on `prescription`, printed on it; the record shows the latest values | Proposed relocation (IQ-04); printed per D-55 |
| Weight and height (self-reported; multivalued: successive values) | Patient | Child table `self_reported_health_entry`, one insert-only row per entry, kept apart from measured values; the current self-reported value is the latest row | D-34; D-46; the most recent value is shown as current (D-61) |
| Contact method (exactly one: telephone or e-mail) | Walk-in customer, guardian recorded at a minor's in-person service | Columns `phone` and `contact_email`, exactly one present | D-45 |
| Technician laboratory (single-valued since D-84) | Technician | Column `technician.specialty_id`, the one laboratory the technician belongs to, null for the Laboratorio de Servicios generales; the former child table `technician_qualification` is withdrawn | D-33; D-84 |
| Service result (single-valued since D-122) | Service request | Child table `service_result`, one row per performed service, generated once and never corrected | D-33; D-122 |
| Requested services (multivalued) | Service booking | `service_request` rows of the booking, online or collected by the cashier | D-26; D-54; D-77; D-83; one record per booked service |

## 5. Normalization notes

Every table has a single-column surrogate key except the composite uniqueness of line tables, so partial dependencies (2NF) can only arise on those; the notes below concentrate on atomicity (1NF), transitive dependencies (3NF), and the difference between a frozen historical fact and uncontrolled duplication.

| Entity | Key | Notable functional dependencies | 1NF | 2NF | 3NF | Snapshot versus duplication |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | patient → name parts, birth date, optional gender, CURP, contact, account and its link instant | Composite name split into atomic columns; allergies, conditions, and self-reported measurements moved to child tables; guardians moved to their own entity | Single-column key | Age and minority are never stored; the guardian's data depend on the guardian and the relationship on the link | Self-reported height and weight are insert-only rows of `self_reported_health_entry`, kept apart from each consultation's measurements (D-46; IQ-04) |
| `self_reported_health_entry` | `self_reported_health_entry_id` | entry → patient, height, weight, context, reporting account, instant | One entry is one row; height and weight are separate atomic columns | Single-column key | The current self-reported value of each measure is derived from the latest row and never stored on `patient` | Insert-only: an update adds a row and never overwrites an earlier value or a clinician measurement (D-46) |
| `guardian`, `patient_guardian` | `guardian_id`; link id; filtered unique active `patient_id`, so a minor has one active guardian (D-67) | guardian → name parts, birth date, gender, contact, account; link → relationship, state, actors, instants, end reason | A minor's guardian links are rows, not a repeating group | Single-column keys | The relationship depends on the pair, so it lives on the link, not on the guardian or the patient | A guardian who also has a patient record is recorded independently; matching the two is P-31; ended links, including those ended by the automatic adult account linking (D-45), stay as history rows |
| `walk_in_customer` | `walk_in_customer_id` | customer → name parts, gender, birth date, contact, registering account, accompanying guardian and relationship | Composite name split into atomic columns; the contact method is two atomic columns, exactly one present, or none for a minor's record, which uses the accompanying guardian's contact method (D-72) | Single-column key | The relationship depends on the walk-in record, which names at most one accompanying guardian, so it lives on the record; the guardian's own data live in `guardian` | `service_booking` and `sale` reference the record by key instead of copying the name (D-45); a returning customer reuses the record (D-58); the record is never linked to a patient record or account and is kept indefinitely (D-129) |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; child ids; (`medical_record_id`, `line_number`) on each child | record → blood type, allergy status; version → description, author, time, state, superseded version | Repeating groups became rows | Single-column keys | A description determines nothing else | Linked versions are deliberate clinical history (D-24), not duplication |
| `employee`, `doctor`, `technician` | `employee_id`; `doctor_id` = `technician_id` = `employee_id` | employee → person data; doctor → license, specialty; technician → laboratory (`specialty_id`), qualification note | Atomic; a technician belongs to one laboratory, so its laboratory is one column, not a list (D-84) | Single-column keys | The specialty name lives in `specialty`; `doctor` and `technician` hold only the id, and the laboratory name is derived from it (D-83; D-84) | The one-to-one extensions avoid null license or laboratory columns for other employees; a technician's employee row has no account (D-33) |
| `role`, `user_account`, `account_event_log` | `role_id`; `user_account_id`; log id; unique `login_prefix`, `login_email`, and `institutional_login_id` | role → code, prefix; account → role, login identifier, hash, state, instants; event → type, values, actor, time | One login identifier column per channel, each atomic; events are rows | Single-column keys | The identifier's prefix is determined by the role and its specialty code by the doctor's specialty at issuance: both are copied into the identifier at creation as issuance facts validated once, never recomputed (D-27) | `institutional_login_id` is a frozen, immutable snapshot by rule (RN-43); `doctor.identifier_specialty_id` keeps the issuance specialty apart from the current `specialty_id`; the event log is insert-only history (RN-17) |
| `specialty`, `consultation_room`, `service`, `medication`, `hospital_shift` | own ids; unique shift code | id → name, current price, unit, active flag; medication → dispensing class, prescription requirement, antibiotic indicator; shift → local times and flags | Atomic | Single-column keys | Prices depend on the catalog id only; `requires_prescription` is determined by `dispensing_class` (D-49) and `crosses_midnight` by the shift times; both are kept with a CHECK that ties them (proposed) | Current values; `appointment` and `sale_line` freeze the price in force (PRN-05), a time-stamped fact rather than a transitive dependency |
| `schedule_block` | `schedule_block_id` | block → doctor, weekday, local times, room, effective dates | No breaks: a block is filled with consecutive two-hour consultations (D-127), and doctor absences are not modeled (D-132) | Single-column keys | Room referenced by id | Effective dates version the schedule without overwriting history; a room is never assigned to two doctors at overlapping times (D-73) |
| `appointment` | `appointment_id` | appointment → patient, doctor, interval, shift, status, deadline, frozen specialty, room, price, policy, cancellation group | Atomic; cancellation data is one optional group | Single-column key | `specialty_id`, `price`, and `cancellation_policy_id` are copies of the facts in force at booking and depend on the appointment, not on the doctor's current specialty; `hospital_shift_id` is determined by the start and the shift catalog and kept as a validated frozen fact (proposed) | Required by PRN-05 and by the audit log fields; `end_at` is derived from `start_at` (two hours, D-32) and kept with a CHECK for indexing; a free replacement freezes the price 0.00 (D-42/D-43) |
| `appointment_replacement` | `appointment_replacement_id` = `appointment_id` of the free appointment; unique `replaces_appointment_id`; unique case when present | replacement → original appointment, reason, case | Atomic | Single-column key | The case is determined by the original appointment, whose case is unique; it is kept as a validated reference because D-42 links the follow-up appointment to its case (cross-table rule) | One-to-one extension, like `doctor`, so that ordinary appointments carry no replacement columns; at most one free appointment per original (D-80) |
| `consultation_follow_up_case` | `consultation_follow_up_case_id`; unique `appointment_id` | case → administrative reason, care provided, choice, state | The choice is an optional column group | Single-column key | The state is determined by the choice and kept with a CHECK that ties them (proposed); the refund amount and its execution live in `refund_request`; follow-up appointments reference the case from `appointment_replacement` | One case per appointment; no clinical content (D-42); the choice is written once; declared by the doctor, reception, or the system (D-57); no administrator decision (D-79) |
| `payment_reference`, `online_payment`, `payment_provider_event`, `service_booking` | own ids; unique appointment on the reference; unique reference or booking on the payment; unique `dedup_key`; unique `provider_transaction_id` | reference → appointment, amount, validity, state; event → raw payload, three instants, match result, resolution; payment → reference or booking, amount, times; booking → patient or walk-in customer, channel, booking account | The raw payload is one text attribute; a reference has no item lines, because it charges only the consultation fee (D-83) | Single-column keys | The reference amount is the appointment's frozen price, stored as the printed value; match result and resolution depend on the event; a service booking stores no deadline or payment state, because it is created already paid (D-83) | `provider_paid_at`, `received_at`, and `verified_at` are distinct facts (D-24); `online_payment` copies amount and times from the verified event as the snapshot that marked the appointment paid or evidenced the payment of the booking created with it (D-26; D-83) |
| `refund_request` | `refund_request_id`; unique `operation_key`; unique follow-up case when present | request → amount, origin, state, evidence, case | Atomic | Single-column key | Amount depends on the request, not on the current policy | Entitlement is a computed snapshot with the D-24 rounding rule; 100% for an incomplete-consultation case whose patient chose the refund (D-36; D-79) |
| `prescription` | `prescription_id`; unique `appointment_id`; unique `folio` when issued | prescription → state, instants, measurements, texts, issuance snapshots | Atomic; final once issued, with no addenda or corrections (D-120) | Single-column keys | `doctor_id` and `medical_record_id` are determined by the appointment and patient; kept as controlled redundancy guarded by a CHECK or trigger that they match; the former `consultation` table duplicated this one in a mandatory one-to-one relationship and was merged into it (D-55) | Doctor and patient snapshots are issuance facts; weight and height per consultation (IQ-04) |
| `prescription_item` | (`prescription_id`, `line_number`) | item → medication text and instructions | Medication lines are rows | Line attributes depend on their whole key | The lines have no catalog reference (D-56) | Lines are working data while the prescription is in progress and are frozen at issue |
| `prescription_service_item` | (`prescription_id`, `line_number`) | item → service text and indication | Service lines are rows | Line attributes depend on their whole key | The lines have no catalog reference and no link to a service booking or request (D-77) | Lines are working data while the prescription is in progress and are frozen at issue |
| `sale`, `sale_line`, `sale_prescription_verification`, `stock_movement`, `sale_incident`, `sale_void_request` | `sale_id`; (`sale_id`, `line_number`); `sale_id` for the verification (one per sale); movement, incident, and void-request ids; filtered unique pending request per sale; filtered unique `collection_token` | sale → cashier, buyer, state, total, collection token; line → item, quantity, unit price; verification → source, prescription, verifier, instant, antibiotic checks and document destination; void request → requester, reason, evidence, state, decider | Exclusive-or columns (patient, walk-in customer, or buyer name; medication or service; hospital prescription present exactly when the source is hospital) enforced by CHECK | Line attributes depend on the whole line key; the verification depends on the sale alone, so it is a separate table instead of repeating the same evidence on every line | `total_amount` is derived from the lines; it is stored only at finalization as the frozen receipt value | `unit_price` is frozen; `medication.stock_quantity` is a controlled derived balance reconciled against movements; sales, lines, verifications, and movements are insert-only (D-38) and a void decision is written once |
| `service_request`, `service_request_log` | `service_request_id`; log id | request → service, booking, frozen name and price, interval and shift, laboratory, realization state, technician and assignment, outcome instant; log entry → aspect, values, actor, time | One row per booked service; the realization state is one atomic column (RN-39); history is rows, not a list | Single-column keys | The person, channel, and payment depend on the booking, so they live in `service_booking`, not in the request (D-83); the performer is determined by the technician assignment at check-in, not by the service (D-54); `scheduled_end_at` is derived from the start (one hour, D-32) and kept with a CHECK | `service_name_snapshot`, `unit_price`, and `laboratory_name_snapshot` are booking-time facts (RN-33; D-83); the log is insert-only history (RN-17) |
| `check_in`, `service_result` | ids; unique appointment or request on the check-in; unique request on the result | check-in → target, receptionist, instant, guardian present; result → example values, document, generation | Exclusive-or target columns enforced by CHECK | Single-column keys | A check-in determines nothing about the appointment or request it records; the D-43 window, which D-83 applies to services too, and the D-48 generation point are rules checked against the frozen start or end, not stored values | Insert-only check-ins, final once recorded, with no correction or annulment (D-128); a result is generated once, never corrected, and kept indefinitely (D-122) |
| `appointment_status_log`, `consultation_history_log` | log ids | entry → snapshot fields | Atomic | Single-column keys | Deliberately denormalized to the field lists the source requires | Insert-only snapshots; recomputing them from current rows would change history |

### Planned views and functions (proposed names for the second assessment)

Names come from the project plan and are not implemented; definitions belong to M3. Views: `vw_doctor_schedule` (a doctor's agenda from schedule blocks and two-hour appointments; there is no unavailability, D-132), `vw_patient_appointments` (a patient's appointments with status and payment state, and those of linked minors for a guardian until the minor's adult account is linked, D-34/D-45), `vw_appointment_payment_status` (payment and refund state for the online workflow, never granted to the cashier), `vw_reception_follow_up_queue` (paid appointments with a check-in past their end with no recorded outcome, D-24; since D-131 it lists no consultation without a check-in, because the system sets it to No-show at start + 15 minutes), and `vw_reception_history` (reception's complete history of consultations and services, past, today, and future, with their state and check-in, for "Registro de llegada", with no clinical content, D-130), and `vw_administrator_review_queue` (sale void requests and finalized-sale incidents, which is the whole review scope of D-47 since D-79 removed incomplete-consultation refunds from it, D-83 removed service-payment incidents, and D-123 removed the custom-service descriptions). Functions: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)` (consultation bands, RN-07; services are not cancelable, D-78), `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)` (four-slot starts that fit within the morning or afternoon shift, D-32), and `fn_sale_total(sale_id)`; every function receives its reference instant explicitly instead of reading the clock. Scheduled procedures: `usp_mark_consultation_no_shows(reference_at)` (proposed name), run periodically by the system like the automatic Realizado and No acudió of services (D-83), sets each paid consultation appointment (status 2) with `start_at + 15 minutes < reference_at`, no `check_in` row, and no prescription to status 7 under the appointment lock, inserting in the same transaction the `appointment_status_log` entry (actor_kind system, refunded_amount 0) and the `consultation_history_log` entry (outcome no_show, actor_kind system); reception has no procedure to record a consultation no-show (D-131).

## 6. Deferred tables

Not modeled in this milestone because they depend on the stack or on later decisions: `user_session` (server sessions), `schema_migration` (applied-version ledger), `operation_request` (durable operation identifiers for retries), and `slot_reservation` (one row per occupied 30-minute slot, so that filtered unique indexes would reject overlapping multi-slot consultations and services by doctor, room, patient, and technician; until then the booking procedures reject overlapping intervals under the resource lock, proposed, D-32). The research note `12-prescription-medicines-mexico.md` suggests a separate `prescription_check` table (one row per prescription presented in a sale, with a retention number from a sequence); this version keeps the verification evidence on `sale_line` instead and defers that table until P-08 decides the evidence form. The account event log that an earlier version listed as optional was added on 2026-10-18 as `account_event_log` (D-27). Not modeled at all in this version: a separate reconciliation table (covered by the match result in `payment_provider_event`), medication batches (P-08; expiration dates are excluded by D-38), the money and stock effect of an approved sale void (P-07), rooms and equipment for services, which D-83 makes unnecessary because each service is performed in its laboratory with no capacity limits, technician working schedules, which D-127 leaves out because every service slot is available (D-83), result templates, which D-122 makes unnecessary because every result uses one generic template, and a stored notification for a former minor without an account, which is derived and shown when a service or a consultation is booked (D-34; D-45).

## 7. Institutional identifier generation (D-27)

Staff login identifiers are built by the account-creation procedure (`usp_create_staff_account`, proposed name) inside the same transaction that inserts the `user_account`, `employee`, and, for doctors, `doctor` rows, and the `account_event_log` entries for creation and issuance. The physical design uses one SQL Server sequence per role, which gives concurrency-safe, never-reused numbers without a counter table:

| Sequence | Used for | Definition (proposed) |
| --- | --- | --- |
| `seq_login_doctor` | Every doctor, whatever the specialty | `AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE` |
| `seq_login_administrator` | Administrators | same |
| `seq_login_receptionist` | Receptionists | same |
| `seq_login_cashier` | Cashiers | same |

Construction: `prefix + '-' + [specialty code + '-'] + RIGHT('00000' + CAST(NEXT VALUE FOR <sequence> AS varchar(5)), 5)`, where the prefix comes from `role.login_prefix` and the specialty code from `specialty.institutional_code` of the doctor's primary specialty at issuance, also stored in `doctor.identifier_specialty_id`. `NEXT VALUE FOR` is never rolled back, so an aborted creation leaves a gap and never a reused number; gaps are allowed, as with folios. Reaching `MAXVALUE` is an operational decision, not an automatic restart. The procedure also checks the registrar's role against the role being created before any sequence value is taken (D-35): a receptionist may create doctor, receptionist, and cashier accounts and never an administrator account; the administrator may create receptionist accounts only; no role creates an administrator account: the first administrator account is created by the database's initial data script, administrator accounts are created only that way and never from a screen, and the script takes their `ADM-` identifiers from `seq_login_administrator` with the same construction (D-71). Technicians are registered by reception through `usp_register_technician` (proposed name), which inserts the `employee` and `technician` rows without an account, takes no sequence value, and issues no institutional identifier (D-33). Deactivation (`usp_deactivate_account`, proposed name, and its counterpart for records without an account) accepts a receptionist for patient, doctor, cashier, and technician records or accounts and the administrator for receptionist accounts only; reactivation accepts a receptionist for patient, doctor, cashier, and technician records or accounts and the administrator for receptionist accounts only (D-47), never the patient for their own account (D-71). Before deactivating, the procedure checks the guards and rejects the operation with a message, changing nothing: a patient with an appointment in status 1 or 2, a service request in to_perform or arrival_registered, or an active `patient_guardian` link as the guardian of a minor (D-125); a doctor with an appointment in status 1 or 2, a consultation to close (a prescription in progress), or a pending `cancellation_request` (D-126); and a technician assigned to a service request in arrival_registered whose `scheduled_end_at` has not passed (D-126). A doctor's future appointments are cleared only through the doctor's cancellation requests that reception approves, which the patient sees as "Cancelada por el doctor" with the 100% refund, and the deactivation itself is never shown to patients (D-126); the deactivation and reactivation of administrator accounts remain open (P-02); no role or screen changes a role, and each account keeps its single role (D-71). Every one of these events is written to `account_event_log` (D-35; D-47). Validation layers: the `CHECK` on `institutional_login_id` enforces the four shapes with `LIKE` patterns; the filtered unique index enforces uniqueness among staff; the procedure verifies that the prefix matches the account's role and that the specialty code exists and is active; the trigger `trg_user_account_login_identifier` (proposed) rejects any `UPDATE` of the column and writes an `identifier_change_rejected` event. Login compares the uppercase-normalized input with the stored canonical value. None of this is implemented; it is the physical design the dictionary assumes.

## Data dictionary

### role

Fixed catalog of the five roles (D-01). Rows are seeded once; the application never creates roles at runtime. Technicians are staff records, not a role (D-33).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| role_id | tinyint | no | | PK | | Surrogate key |
| code | varchar(20) | no | | | UQ uq_role_code; CK code in (patient, doctor, receptionist, cashier, administrator) | Stable role code used by authorization checks (RN-20) |
| name_es | nvarchar(40) | no | | | | Display name shown in the Spanish interface |
| login_prefix | char(3) | yes | | | UQ uq_role_login_prefix filtered where not null; CK login_prefix in (DOC, ADM, REC, CAJ) | Prefix of the institutional login identifier for staff roles; null for patient, who signs in with e-mail (D-27; RN-41) |

### user_account

Login identity for every person who signs in. Each account has exactly one role, and no screen changes it (D-71); the first administrator account is created by the database's initial data script, and administrator accounts are created only that way, never from a screen (D-71); patients registered by reception, minors, and guardians without an account have no account (D-34), and technicians and walk-in service customers never have one (D-33; D-45). Patients, and guardians with an account, sign in with `login_email` under the patient role; doctors, administrators, receptionists, and cashiers sign in with `institutional_login_id`, generated by the system as section 7 describes (D-27). The identifier is issued in the same transaction that creates the account, so the account keeps no separate issuance instant: `created_at` records the creation, and the `identifier_issued` event in `account_event_log` records the issuance with its `logged_at`. `user_account_id` is the internal key used by every relationship, audit record, and authentication event; the formatted identifier is a login name only (RN-44). Accounts are never deleted: deactivation and reactivation are recorded here and in `account_event_log` with the actors D-35 and D-47 allow (section 7), and the identifier survives both (RN-43).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Surrogate key |
| role_id | tinyint | no | | FK → role.role_id | | The account's single role (D-71); no screen or role changes it (D-71) |
| login_email | nvarchar(254) | yes | | | UQ uq_user_account_login_email filtered where not null; CK exactly one of login_email, institutional_login_id is present; CK login_email is stored trimmed and lowercase (binary comparison plus a length check, so a trailing space is rejected) | Patient login identifier (D-27; RN-40): the registered e-mail, stored trimmed and lowercase and compared in that form; null for staff accounts, whose e-mail is contact data in employee; distinct from patient.contact_email |
| institutional_login_id | varchar(20) | yes | | | UQ uq_user_account_institutional_login_id filtered where not null; CK institutional_login_id LIKE 'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'ADM-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'CAJ-[0-9][0-9][0-9][0-9][0-9]'; prefix = role.login_prefix and doctor code present in specialty.institutional_code, enforced by usp_create_staff_account; UPDATE rejected and logged by trg_user_account_login_identifier | Staff login name generated by the system at account creation from the role sequence (RN-42), for example DOC-CAR-00027, ADM-00003, REC-00018, CAJ-00007; uppercase canonical form, 13 characters today, length 20 leaves room for catalog evolution; unique across staff, immutable, never reused, kept after deactivation (RN-43); null for patients; a username, never a password, token, or key (D-27) |
| password_hash | varchar(255) | no | | | | Argon2id password hash, encoded with its own salt and parameters, calculated and verified by the application (D-88); never plaintext (RNF-06) |
| is_active | bit | no | 1 | | | Active, or deactivated; deactivated accounts cannot sign in; accounts are never deleted and keep their identifier (RN-43) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| deactivated_at | datetime2(3) | yes | | | CK deactivated_at is null or deactivated_at >= created_at | Last deactivation instant in UTC; the event log keeps every earlier one |
| reactivated_at | datetime2(3) | yes | | | CK reactivated_at is null or deactivated_at is not null (both hold the last event of each kind, so an account can be deactivated and reactivated several times; the event log keeps every cycle) | Last reactivation instant in UTC; the same account and identifier come back (RN-43) |
| must_change_password | bit | no | 0 | | | 1 when someone other than the holder set the password: staff accounts created by reception or the administrator and patient accounts created by reception (D-150); only the holder's own password change sets it back to 0; while it is 1 the server refuses everything but reading the session, signing out and that change |

### user_session

Server-side session of a signed-in account (SPEC-009; D-51). The browser holds only an opaque random token; this table keeps the SHA-256 hash of it, so a database read never yields a usable token. A session is created at sign-in, refreshed on each validated request, and revoked (never deleted) at sign-out (D-65), when the account is deactivated (SPEC-004), when its password is changed, or when it expires. Idle and absolute lifetimes and whether an account may hold several sessions at once are open (Q-2; P-10), so the expiry columns are nullable and a null disables that limit. Whether this table is preferred over a session-version column on the account is awaiting the owner's approval (SPEC-009).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| user_session_id | bigint | no | identity | PK | | Surrogate key |
| user_account_id | int | no | | FK → user_account.user_account_id | | Account that owns the session; internal key only (RN-44) |
| token_hash | binary(32) | no | | | UQ uq_user_session_token_hash | SHA-256 of the opaque 32-byte token; the token itself never reaches the database |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Sign-in instant in UTC |
| last_activity_at | datetime2(3) | no | | | CK last_activity_at >= created_at | Last validated request in UTC; used for idle expiry when Q-2 sets a limit |
| expires_at | datetime2(3) | yes | | | CK expires_at is null or expires_at > created_at | Absolute lifetime limit in UTC; null means no absolute limit until Q-2 |
| revoked_at | datetime2(3) | yes | | | CK revoked_at and revocation_reason are both null or both present, and revoked_at >= created_at | Instant the session stopped being valid; never cleared once set |
| revocation_reason | varchar(24) | yes | | | CK revocation_reason in (logout, account_deactivated, password_changed, idle_expired, absolute_expired) | Why the session was revoked |
| client_ip | varchar(45) | yes | | | | Address resolved at sign-in |

### employee

Hospital staff member (doctor, receptionist, cashier, administrator, or technician) with the employee data the source lists. Every employee has exactly one account except technicians, who are managed staff records without an application account (D-33); `technician` extends the row as `doctor` does. For a doctor, reception corrects the employee number, name, and CURP, and the doctor edits only the contact e-mail and telephone (D-121).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK | | Surrogate key |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_employee_user_account filtered where user_account_id is not null; cross-table rule: null exactly when a technician row exists, enforced by usp_register_technician and usp_create_staff_account | Login account of the employee; null only for technicians, who have no account (D-33) |
| employee_number | varchar(20) | no | | | UQ uq_employee_number | Employee number printed on staff records; doctors cannot change it, and reception corrects it (RN-12; D-121) |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| curp | char(18) | no | | | UQ uq_employee_curp; CK format pattern | CURP; format validation only |
| hire_date | date | no | | | CK hire_date <= cast(SYSUTCDATETIME() as date) | Hire date |
| contact_email | nvarchar(254) | yes | | | | Contact email; never a login identifier, staff sign in with the institutional identifier (D-27); a doctor edits it in "Mi perfil", logged as `contact_data_changed` without values (D-121) |
| phone | varchar(20) | yes | | | | Contact phone; a doctor edits it in "Mi perfil" (D-121) |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | CK registered_by_account_id is null or registered_by_account_id <> user_account_id | Account that registered the employee (RN-11; RN-15): a receptionist for doctors, receptionists, technicians, and cashiers, or the administrator for receptionists only (D-35), which the registration procedures enforce; never the employee's own account; null only for the initial administrator provisioned by the deployment (proposed; administrator accounts P-02) |
| is_active | bit | no | 1 | | | Inactive employees keep their history; records are never deleted; for a technician this flag is the record's state, which reception deactivates and reactivates (D-35) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Registration instant in UTC |

### doctor

One-to-one extension of employee for doctors: professional license, the single active specialty (RN-13), and the "Atiende a menores" attribute that lets a doctor outside Pediatría attend minors (D-69). Sensitive fields are read-only for the doctor, and reception corrects them, each correction logged as `doctor_data_corrected` or `specialty_changed` (RN-12; D-24; D-121).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_id | int | no | | PK, FK → employee.employee_id | | Same value as the employee key; one doctor row per doctor employee |
| professional_license | varchar(20) | no | | | UQ uq_doctor_license | Professional license number (cédula) printed on prescriptions |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Current specialty; exactly one at a time (RN-13); changes must not invalidate future appointments (PRN-05); a change keeps the institutional identifier and is audited (RN-43/RN-44) |
| identifier_specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty whose institutional code was placed in the doctor's login identifier at issuance; written once and never updated, so the identifier is never parsed to recover it (D-27; RN-43) |
| attends_minors | bit | no | 0 | | | 1 when the doctor also trained in pediatrics within their specialty and may attend minors besides adults (D-69); set by reception, only from 0 to 1 and never back, the attempt to reset it is rejected and logged; ignored for Pediatría, whose doctors attend only minors; the booking procedure uses it with the patient's age on the appointment date |
| is_active | bit | no | 1 | | | Inactive doctors receive no new bookings |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### technician

One-to-one extension of employee for technicians (D-33): a managed staff record that performs additional services, never an application account and never a sixth role (D-01). The employee row has no account and the technician receives no institutional login identifier (section 7). Reception registers, deactivates, and reactivates the record (D-35); assigning a technician to a service records the technician as its performer (`service_request`). Since D-84 the technician belongs to exactly one laboratory, recorded by reception at registration: that of the specialty the technician belongs to for performing services, or the Laboratorio de Servicios generales; that membership is the qualification, with no separate list per service or specialty, and reception changes it on the staff record with an `account_event_log` entry.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| technician_id | int | no | | PK, FK → employee.employee_id | Cross-table rule: employee.user_account_id is null | Same value as the employee key; one technician row per technician employee |
| specialty_id | smallint | yes | | FK → specialty.specialty_id | Set by usp_register_technician and changed only by reception through the laboratory-change procedure, which writes account_event_log (technician_laboratory_changed) in the same transaction | Laboratory the technician belongs to for performing services (D-84): the laboratory of this specialty, or the Laboratorio de Servicios generales when null; exactly one laboratory per technician, and this membership is the qualification checked at check-in (D-83) |
| qualification_note | nvarchar(300) | yes | | | | Free-text note on training or certification shown in the staff record; informative only, because the laboratory in specialty_id is the qualification (D-84) (proposed) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### patient

Person who receives care, adult or minor (D-34). Holds the composite name, birth date, optional gender, identity, and contact data, and the optional login account; self-reported height and weight are rows of `self_reported_health_entry` (D-46). Adult registration requires name, birth date, CURP (D-60), e-mail, and password, the last two in `user_account`; every other personal column is optional, and any further required field is open in P-09. A new adult who wants a consultation registers on the website and books from that account (D-45), or reception registers them (D-124). A minor's record has no account and no e-mail and requires a CURP; the guardian adds it from the portal or reception registers it, its one active guardian is linked through `patient_guardian`, and until the minor's own adult account is linked the guardian sees what the patient's own portal shows about the minor (D-45; D-67). Minority is derived from `birth_date`, and the persistent notice for a former minor without an account is derived (age 18 or more, no account, a guardian link) rather than stored; it is shown when a service or a consultation is booked (D-45). When that person creates their adult account through the linked-minor flow, the system links it to this record and history and ends every active guardian link and the guardian's access in the same operation, with no guardian verification step (D-45). That flow is "Active su cuenta": it finds the record by CURP, requires age 18 or more, no account, and an earlier guardian link, and locks the name and date of birth; a regular registration whose CURP belongs to such a record is sent to it (D-68). Records are never deleted; reception deactivates and reactivates them (D-35).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Surrogate key; also the identifier printed on documents |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Login account (patient role); null for a minor, for a person registered by reception without an account, and for a former minor until their own adult account is linked (D-34; D-45) |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name required by D-34 |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname; part of the composite name |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname; part of the composite name |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Birth date, required (D-34); age and minority are derived at the relevant date and never stored here |
| gender | varchar(20) | yes | | | CK gender is null or gender in ('female', 'male', 'other', 'undisclosed') | Gender as recorded, the same attribute that D-45 names for walk-in customers and guardians; not required by D-34; shown in Spanish as Femenino, Masculino, Otro, Prefiero no decir (D-63); editable by the patient (D-64); replaces the earlier proposed sex column, since S1 names neither |
| curp | char(18) | yes | | | UQ uq_patient_curp filtered where not null; CK format pattern; CK ck_patient_curp_account: user_account_id is null or curp is not null | CURP, uppercase; required and unique for every patient with an account, so each patient has a single account; registration checks it before the e-mail (D-60); also required for a minor's record (D-67), which a former minor uses to activate their account (D-68); null allowed only for an adult record registered by reception without an account, whose rule stays open (P-31); format validation only, not identity verification |
| contact_email | nvarchar(254) | yes | | | | Contact email; distinct from user_account.login_email, which is the patient's login identifier (D-27); a minor's record has none |
| phone | varchar(20) | yes | | | | Contact phone; optional (D-34) |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that registered the record: a receptionist, for an adult (D-35; D-124) or a minor (D-67), or the guardian's account that added a minor from the portal (D-67); null for self-registration |
| account_linked_at | datetime2(3) | yes | | | CK account_linked_at is null or user_account_id is not null | Instant the former minor's own adult account was linked automatically to this existing record and history, in the same transaction that ends every active guardian link with end_reason adult_account_linked and writes the adult_account_linked event; no guardian verification step (D-45); null for records created with their account |
| is_active | bit | no | 1 | | | Inactive patients cannot book; records are never deleted; reception deactivates and reactivates them (D-35), and a patient never deactivates their own account (D-71); a deactivation is rejected while the patient has a pending appointment or service or is the active guardian of a minor (D-125) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Registration instant in UTC |

### self_reported_health_entry

Insert-only log of the height and weight a patient reports about themself (D-34; D-46): one row per entry made at adult registration or in a later update of the patient's data. A new entry never overwrites or deletes an earlier one, and the current self-reported value of each measure is the latest row that carries it, derived and never stored. These values stay distinct from the heights and weights a doctor measures in a consultation (`consultation`, D-30), which a patient's edit never changes; self-reported allergies are versioned rows of `patient_allergy` with source self_reported. Each value is shown with its source and date, and the most recent value, self-reported or clinician-recorded, is shown as current (D-61). Insert and select only; no application role updates or deletes rows.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| self_reported_health_entry_id | bigint | no | identity | PK | | Surrogate key |
| patient_id | int | no | | FK → patient.patient_id | | Patient the values describe |
| height_cm | decimal(5,1) | yes | | | CK height_cm is null or height_cm > 0; CK at least one of height_cm, weight_kg is present | Height the patient reported, in centimeters; null when the entry reports only the weight |
| weight_kg | decimal(5,2) | yes | | | CK weight_kg is null or weight_kg > 0 | Weight the patient reported, in kilograms; null when the entry reports only the height |
| entry_context | varchar(16) | no | | | CK entry_context in (registration, profile_update) | Whether the value was entered at adult registration (D-34) or in a later update of the patient's data (D-46) |
| reported_by_account_id | int | no | | FK → user_account.user_account_id | | Account that entered the value: the patient's own (D-46) or, for a linked minor, a guardian's while the guardian's access lasts (D-61); the label "reported by the guardian" is derived from it |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() | | | Entry instant in UTC |

### guardian

Guardian of one or more minors (D-34): name and date of birth as recorded for the minor, and the guardian's own account when there is one. A guardian with an account signs in with the patient role and manages and books for linked minors; until a linked minor's own adult account is linked, the guardian may view all information about that minor, and afterwards none (D-45). A guardian without an account takes part in person only. When a guardian is present at a minor's in-person service, reception records the guardian's name, gender, date of birth, relationship to the minor, and one contact method, as a record and never an account (D-45); the relationship is stored on `walk_in_customer` or on the `patient_guardian` link. A minor never attends a consultation, receives a service, or buys medication without the guardian present (D-70), and a minor's walk-in record uses this guardian's contact method instead of one of its own (D-72). No identity or relationship verification is defined for the academic simulation (IQ-02). A guardian with an account adds minors from the portal, reception may also register a minor, and each minor has exactly one active guardian (D-67); how a guardian is matched to their own patient record is open (P-31); the gender value list is open (P-09).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_id | int | no | identity | PK | | Surrogate key |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_guardian_user_account filtered where not null | Guardian's own account (patient role), when the guardian has one (D-34); null for a guardian without an account |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Guardian's date of birth (D-34) |
| gender | varchar(20) | yes | | | CK gender is null or gender in ('female', 'male', 'other', 'undisclosed'); cross-table rule: present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45) | Guardian's gender as recorded (D-45); values per D-63 |
| contact_email | nvarchar(254) | yes | | | Cross-table rule: exactly one of phone, contact_email is present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45); it is also the contact method of the minor's walk-in record (D-72) | Contact e-mail; contact data only, never a login identifier; a guardian with an account signs in with user_account.login_email |
| phone | varchar(20) | yes | | | | Contact telephone (D-45) |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that recorded the guardian: a receptionist for a guardian present at a minor's in-person service (D-45) or when reception registers a minor (D-67), or the guardian's own account when they add a minor from the portal (D-67) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### patient_guardian

Link between a minor's patient record and a guardian, with the guardian's relationship to the child (D-34). A guardian with an account manages and books for the minors linked here while the link is active and sees what the patient's own portal shows about them (D-45; D-67). Unlinking only ends the link: the patient record and medical history are never deleted. When the former minor creates their own adult account through the linked-minor flow, the system links it to the existing record and history and ends every active link in the same operation, with end_reason adult_account_linked and no unlinking account; the guardian's access stops and no guardian approval is requested (D-45). Each new link is a new row, so ended links remain as history. A minor has at most one active link: the guardian creates it from the portal by the minor's CURP, or reception when it registers the minor, and only the guardian of an earlier link may relink the same minor (D-67); from the minor's 18th birthday the guardian may still view or unlink but books nothing (D-67). Only the guardian ends a link by unlinking, from "Mis menores"; reception never unlinks a minor (D-133), and the system ends it only through the adult account linking.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_guardian_id | int | no | identity | PK | | Surrogate key |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_patient_guardian_active filtered (patient_id) where is_active = 1 | Minor's patient record; one active guardian per minor (D-67) |
| guardian_id | int | no | | FK → guardian.guardian_id | | Linked guardian |
| relationship | nvarchar(40) | no | | | | Guardian's relationship to the child as recorded (D-34) |
| is_active | bit | no | 1 | | | 1 while the guardian may act for the minor |
| linked_at | datetime2(3) | no | SYSUTCDATETIME() | | | Link instant in UTC |
| linked_by_account_id | int | no | | FK → user_account.user_account_id | | Account that created the link: the guardian's own from the portal, or a receptionist (D-67); a relink by CURP is allowed only to the guardian of an earlier link of the same minor |
| unlinked_at | datetime2(3) | yes | | | CK present when is_active = 0; CK unlinked_at >= linked_at | Instant the link ended |
| unlinked_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that ended the link: always the guardian's own, because only the guardian unlinks and reception never does (D-133); null when the system ended it because the former minor's own adult account was linked (D-45) |
| end_reason | varchar(24) | yes | | | CK end_reason in (unlinked, adult_account_linked); CK present when is_active = 0 | Why the link ended: an unlinking, or the automatic linking of the former minor's own adult account (D-34; D-45) |

### walk_in_customer

Basic record of an in-person service customer who has no patient account (D-45): name, gender, date of birth, and exactly one contact method, telephone or e-mail, recorded by reception; no account is created and the record grants no access. A minor is served only with the guardian present (D-70), so a minor's record names the guardian, whose own data live in `guardian`, and the guardian's relationship to the minor; the minor's record needs no contact method of its own, because it uses the contact method of the guardian's record, which keeps the one D-45 requires (D-72). Service bookings registered by reception and the sales that pay them (D-83) reference this record by key instead of copying the customer's name. No identity or relationship verification is defined for the academic simulation (IQ-02). A returning customer reuses their record, found by reception from the form's name, telephone, and e-mail search fields (D-58). A walk-in record is never linked later to a patient record or account and is kept indefinitely; the customer has no portal access and receives each result printed on paper when the service is performed (D-129). The gender value list is open (P-09).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| walk_in_customer_id | int | no | identity | PK | | Surrogate key |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name (D-45) |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| gender | varchar(20) | no | | | CK gender in ('female', 'male', 'other', 'undisclosed') | Gender as recorded (D-45); values per D-63 |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Date of birth (D-45); minority is derived from it at the service date |
| phone | varchar(20) | yes | | | CK exactly one of phone, contact_email is present when guardian_id is null; at most one is present when guardian_id is not null (D-72) | Contact telephone, when that is the contact method given (D-45); a minor's record may omit it and uses the guardian's contact method (D-72) |
| contact_email | nvarchar(254) | yes | | | | Contact e-mail, when that is the contact method given (D-45); never a login identifier |
| guardian_id | int | yes | | FK → guardian.guardian_id | CK guardian_id and guardian_relationship are both present or both null; cross-table rule: present when the customer is a minor on the service date, enforced by the walk-in record and service procedures (D-70) | Guardian present with a minor customer, recorded by reception (D-45); a minor is never served without one (D-70), and the guardian's contact method serves the minor's record (D-72) |
| guardian_relationship | nvarchar(40) | yes | | | | Guardian's relationship to the minor as recorded (D-45) |
| registered_by_account_id | int | no | | FK → user_account.user_account_id | Cross-table rule: a receptionist account, enforced by the walk-in record procedure | Receptionist who recorded the customer in person (D-45) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### specialty

Medical specialty with its current consultation price (RN-19); at least ten rows are required (RN-18). The price in force when an appointment is booked is frozen on the appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(80) | no | | | UQ uq_specialty_name | Specialty name shown in Spanish |
| institutional_code | char(3) | no | | | UQ uq_specialty_institutional_code; CK institutional_code LIKE '[A-Z][A-Z][A-Z]' | Three-letter uppercase code used in doctor login identifiers at issuance, for example MGE, CAR, DER, GIN, NEF, NUT, OFT, ONC, ORT, PED (D-27; RN-41); required for every specialty because any of them can be assigned to a doctor; the doctor's current specialty still comes from doctor.specialty_id |
| consultation_price | decimal(12,2) | no | | | CK consultation_price > 0 | Current consultation price in MXN; strictly positive (proposed, §1) |
| is_active | bit | no | 1 | | | Inactive specialties are hidden from booking but keep their history; the administrator deactivates and reactivates them, never deletes them, and a deactivation is rejected while active doctors or future appointments use the specialty or when fewer than ten would stay active (D-62; RN-18) |

### consultation_room

Physical room where consultations take place; assigned through the doctor's schedule blocks, never to two doctors at overlapping times (D-73), and frozen on each appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_room_id | smallint | no | identity | PK | | Surrogate key |
| code | varchar(10) | no | | | UQ uq_consultation_room_code | Short room code printed on documents |
| name | nvarchar(60) | no | | | | Descriptive room name |
| floor | smallint | yes | | | | Floor or level where the room is located; optional, printed with the room on the confirmation document (proposed) |
| is_active | bit | no | 1 | | | Inactive rooms cannot be scheduled |

### service

Additional hospital service, distinct from consultations and medications; at least three are required (RN-18). General services are not tied to a specialty and are performed in the Laboratorio de Servicios generales; specialty services are grouped under their specialty through `specialty_service` and are performed in that specialty's laboratory, so the place shown to the patient is derived from the catalog (D-25; D-26; D-83). Since D-77 the doctor writes the indicated services as text on the prescription, without a catalog link. The administrator maintains every column (RN-38); the catalog adopted by D-26 is listed in `03-business-rules.md`. Every service is paid before it is performed, whether booked online or bought in the hospital through reception and the cashier, and lasts one hour, two 30-minute slots, in any shift (D-32; D-83); the patient checks in with reception before it is performed (D-33). There is no custom simple service: every service booked or sold is a row of this catalog (D-123).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(80) | no | | | UQ uq_service_name | Service name shown in Spanish |
| price | decimal(12,2) | no | | | CK price > 0 | Current price in MXN, strictly positive (proposed, §1); frozen on each service request and sale line |
| scope | varchar(10) | no | general | | CK scope in (general, specialty) | general: not tied to a specialty and performed in the Laboratorio de Servicios generales; specialty: grouped under its specialty in specialty_service and performed in that specialty's laboratory (D-25; PRN-15; D-83) |
| description | nvarchar(300) | yes | | | | Description shown in the catalog and on documents (RN-38) |
| is_online_bookable | bit | no | 0 | | | 1 when a patient may book it online (RN-35) |
| requires_prescription | bit | no | 0 | | | 1 when the service administers or supplies a medication that requires a prescription; a valid prescription is verified before the service is performed (RN-36) |
| is_active | bit | no | 1 | | | Inactive services cannot be booked or sold |
| payment_before_fulfillment | bit | no | 1 | | CK payment_before_fulfillment = 1 when is_custom = 1 | "Se paga antes de realizarse" (D-94 point 2): online it is always paid first; with 0 a purchase reception registers may be performed before it is paid and, if still unpaid, becomes an incident (D-105); fixed at 1 for the custom service (D-108); 0 only for Vacunación infantil, Examen de agudeza visual, and Antropometría completa in the test data (D-111) |

### specialty_service

Link between a specialty and the specialty-scoped services of its catalog (D-25). The rows load the academic catalog adopted by D-26, which resolved P-20 and superseded the candidate catalog of PRN-15; general services need no row. Since D-77 the doctor writes the services of a prescription as text, so the link no longer limits what a doctor indicates. Since D-96 (superseding D-83 in part) a specialty service is linked to one or more specialties, and the laboratory that performs a booked one is that of the specialty chosen when it is booked (the booking that records the choice belongs to module M6 and is not built): one current link per specialty of the service, at least one for a specialty service and none for a general one; retired links stay inactive and are ignored by the laboratory rules. Since D-104, deactivating a specialty retires its link (inactive, with `retired_at`, never deleted) in each active service that keeps another current link to an active specialty, and reactivating a service needs at least one current link to an active specialty, the links to inactive ones being retired.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK | | Surrogate key |
| specialty_id | smallint | no | | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Specialty whose catalog offers the service |
| service_id | smallint | no | | FK → service.service_id | Cross-table rule: service.scope = specialty, and each specialty service is linked to one or more specialties and a general service to none (D-96), enforced by the maintenance procedure | Specialty-scoped service offered |
| is_active | bit | no | 1 | | | Inactive links hide the service from that specialty's catalog; the current link's value follows service.is_active |
| retired_at | datetime2(3) | yes | | | Cross-table rule: a specialty service has one link with retired_at null per specialty it is currently linked to (its current links, active or inactive; D-96); links left behind by a change of scope or of the specialty list are kept with is_active = 0 and retired_at set, and a retired link that becomes current again has retired_at set back to null, enforced by the maintenance procedure | Instant the link was retired, null for the current link |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Link creation instant in UTC |

### medication

Pharmacy catalog item with its explicit sellable unit (D-24), its dispensing class and prescription requirement (D-38; D-49), and a cached stock balance reconciled against `stock_movement` (proposed, P-08). Inventory tracks stock but never expiration dates (D-38); batches are not modeled (P-08). For the academic, closed, simulated environment the class is the LGS art. 226 fraction researched in `12-prescription-medicines-mexico.md`: fractions I–IV require the cashier's prescription verification and fractions V–VI do not, and antibiotics, which fall within fraction IV, keep the additional simulated verification flag that the note describes (D-49). This is an academic model, not a claim of legal compliance; real-world validation stays open (P-08; IQ-12), and whether the academic catalog sells fractions I–III at all is open (P-08), so no constraint excludes them.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| medication_id | int | no | identity | PK | | Surrogate key |
| name | nvarchar(120) | no | | | UQ uq_medication_name_presentation (name, presentation) | Commercial or generic name |
| presentation | nvarchar(80) | no | | | | Presentation, for example 500 mg tablet box of 10 |
| sellable_unit | nvarchar(30) | no | | | | The one unit in which stock and sales are counted, for example box or tablet (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price > 0 | Current price per sellable unit in MXN, strictly positive (proposed, §1); frozen on each sale line |
| stock_quantity | int | no | 0 | | CK stock_quantity >= 0 | Cached balance in sellable units; every change is also a stock movement (PRN-03) |
| dispensing_class | varchar(3) | no | | | CK dispensing_class in (I, II, III, IV, V, VI) | LGS art. 226 fraction taken from the product's registration or label, fictional in fixtures; it determines the prescription requirement (D-49; real-world validation P-08; IQ-12) |
| requires_prescription | bit | no | | | CK requires_prescription = 1 exactly when dispensing_class in (I, II, III, IV) | 1 when the cashier must verify a prescription before recording the sale (D-38; RN-60): fractions I–IV, 0 for fractions V–VI (D-49); never set independently, and the CHECK keeps it consistent with the class |
| is_antibiotic | bit | no | 0 | | CK is_antibiotic = 0 or dispensing_class = IV | Antibiotic under the 2010 agreement, flagged for the additional simulated verification duties of the research note (stamping, retention, register, treatment-duration window), which go beyond fraction IV (D-49); the agreement's current force is not certified (P-08; IQ-12) |
| is_active | bit | no | 1 | | | Inactive medications cannot be sold |

### hospital_shift

Fixed catalog of the three hospital shifts in local time (D-32): morning 07:00–14:00, afternoon 14:00–21:00, and night 21:00–07:00 of the following day. Consultations are scheduled only in the morning and afternoon shifts and fit entirely within one of them; services may be scheduled in any shift, and a night service may cross midnight only inside the night window. The cash desk operates 24 hours and sells medications in every shift; since D-94 it sells services only in the morning and afternoon shifts (`cash_desk_sells_services`), so at night it sells medications only and a night service exists only when booked and paid online (D-94 point 1; D-106). Rows are seeded once; the row count is exempt from ten records (IQ-06).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| hospital_shift_id | tinyint | no | | PK | CK hospital_shift_id between 1 and 3 | Seeded key: 1 morning, 2 afternoon, 3 night |
| code | varchar(10) | no | | | UQ uq_hospital_shift_code; CK code in (morning, afternoon, night) | Stable shift code used by the scheduling and sale procedures |
| name_es | nvarchar(30) | no | | | | Display name shown in the Spanish interface, for example Matutino |
| start_local | time(0) | no | | | CK minutes in (0, 30) | Shift start in hospital local time (America/Mexico_City), inclusive |
| end_local | time(0) | no | | | CK minutes in (0, 30) | Shift end in hospital local time, exclusive; for the night shift it falls on the following day |
| crosses_midnight | bit | no | | | CK crosses_midnight = 1 exactly when end_local <= start_local | 1 only for the night shift (D-32) |
| allows_consultations | bit | no | | | | 1 for the morning and afternoon shifts, 0 for the night shift (D-32) |
| allows_services | bit | no | 1 | | | 1 for every shift (D-32) |
| cash_desk_sells_services | bit | no | 1 | | CK cash_desk_sells_services = 0 when code = night | Whether the cash desk sells services in the shift: 1 for morning and afternoon, 0 for night, when the cash desk sells medications only and a night service is only booked and paid online (D-94 point 1; D-106) |

### schedule_block

Weekly working block of a doctor: weekday, local start and end on the 30-minute grid, room, and effective dates (PRN-07). A working schedule has no breaks: its blocks are filled with consecutive two-hour consultations, each fitting both the block and the morning or afternoon shift, so there are no break rows and no separate alignment rule (RN-04; RN-47; D-127); the booking procedure checks both, and no shift constraint is placed on the block. Consultations are scheduled only in the morning and afternoon shifts (D-32). Doctor absences are not modeled: a doctor's availability is the blocks minus the appointments already booked, a doctor who will not attend requests the cancellation of each appointment, which reception approves (RN-08), and reception changes the blocks for the future (D-132). Each block names one room, so a doctor uses one room per shift, and a room is never assigned to two doctors at overlapping times; the schedule block procedure checks the overlap when a block is created or changed (D-73). Reception registers and changes each doctor's blocks and rooms, and the doctor reads them in "Mi perfil" (D-121).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| schedule_block_id | int | no | identity | PK | | Surrogate key |
| doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who works the block |
| weekday | tinyint | no | | | CK weekday between 1 and 7 | Day of week, 1 = Monday … 7 = Sunday |
| start_local | time(0) | no | | | CK start_local < end_local; CK minutes in (0, 30) | Block start in hospital local time |
| end_local | time(0) | no | | | CK minutes in (0, 30) | Block end in hospital local time, exclusive; blocks do not cross midnight |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | Cross-table rule: no block of another doctor has the same room and weekday with overlapping local times and overlapping effective dates, enforced by the schedule block procedure when a block is created or changed (D-73) | The block's one room (D-73) |
| effective_from | date | no | | | | First date the block applies |
| effective_to | date | yes | | | CK effective_to is null or effective_to >= effective_from | Last date the block applies; null while open-ended |
| created_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist who created the block (D-121) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| start_time_local | time(0) | yes | | | CK both times null or both set, on the 30-minute grid, and the interval is not empty (`ck_indisponibilidad_doctor_horas`) | Local time at which the first day starts; null means whole days (027, SPEC-011; PROVISIONAL, no ID: the owner's reading that an absence has a start and end time) |
| end_time_local | time(0) | yes | | | Same check | Local time at which the last day ends, exclusive; null means whole days (027) |

### appointment_status

Fixed catalog of the eight appointment statuses: the seven of the source with its numbering (RN-09) and status 8 "Atención incompleta" (Incomplete care), set when a consultation is declared incomplete and not in S1 (D-81; IQ-15). Seeded rows (`name_es`): 1 "Agendada pendiente de pago", 2 "Pagada pendiente por atender", 3 "Cancelada Falta de pago", 4 "Cancelada Paciente", 5 "Cancelada Doctor", 6 "Atendida", 7 "No acudió", and 8 "Atención incompleta". The row count is exempt from ten records (IQ-06).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_id | tinyint | no | | PK | CK appointment_status_id between 1 and 8 | Source number of the status; 8 added by D-81 |
| name_es | nvarchar(60) | no | | | UQ uq_appointment_status_name_es | Status name as written in the source, or as set by D-81 for status 8 |
| is_terminal | bit | no | | | | 1 for statuses 3 to 8, which allow no further transition |

### cancellation_policy

Versioned refund policy for consultations (RN-07): thresholds in hours before the frozen start and the percentages they grant. Seeded version: consultations 48 and 24 hours with 100, 50, and 0% (RN-07; D-75). The version in force is frozen on each appointment (PRN-05); the refund of an incomplete consultation is 100%, takes precedence over the bands, and needs no administrator validation (D-36; D-79). Services are not cancelable, so no services version exists (D-78). The row count is exempt from ten records (IQ-06).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(60) | no | | | UQ uq_cancellation_policy_name | Version name shown on the confirmation document |
| full_refund_min_hours | smallint | no | | | CK full_refund_min_hours > half_refund_min_hours | Minimum hours before start for the full percentage: 48 for consultations (RN-07) |
| half_refund_min_hours | smallint | no | | | CK half_refund_min_hours > 0 | Minimum hours before start for the partial percentage: 24 for consultations (RN-07) |
| full_refund_percent | decimal(5,2) | no | 100.00 | | CK between 0 and 100 | Percentage when the full threshold is met |
| half_refund_percent | decimal(5,2) | no | 50.00 | | CK between 0 and 100 | Percentage between the two thresholds |
| late_refund_percent | decimal(5,2) | no | 0.00 | | CK between 0 and 100 | Percentage below the partial threshold, before the start |
| effective_from | date | no | | | | First booking date the version applies to |
| effective_to | date | yes | | | CK effective_to is null or effective_to >= effective_from; UQ uq_cancellation_policy_current filtered (effective_to) where effective_to is null | Last booking date; null while current; one current version |

### appointment

Consultation appointment with the data frozen at booking (PRN-05), its status (RN-09), the inclusive payment deadline (D-24), and the cancellation record. It lasts two hours, four 30-minute slots, entirely within the morning or afternoon shift (D-32). Filtered unique indexes over active statuses 1 and 2 enforce RN-02, RN-03 with PRN-08, PRN-01, and the proposed PRN-13 for identical starts; because an appointment spans four slots, the booking procedure also rejects overlapping intervals for the same doctor, room, and patient under the resource lock (proposed). Reception records the check-in from 15 minutes before to 15 minutes after the frozen start (D-43; `check_in`); when no check-in exists once start + 15 minutes passes, the system sets status 7 (No-show) automatically, with no refund, and reception no longer records it (D-43; D-131; `usp_mark_consultation_no_shows`, proposed). A free replacement consultation appointment after a no-show (D-43), or a free follow-up appointment after an incomplete consultation (D-42), is a new row with price 0.00, no payment deadline, and an `appointment_replacement` row naming the original; it is created directly in status 2, booked by the patient, a guardian, or reception on the patient's behalf within 48 hours, and it is never charged (D-80). A consultation that cannot be completed moves to status 8 Incomplete care, which is terminal, and opens a `consultation_follow_up_case` in the same transaction (D-36; D-57; D-81).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_appointment_folio | Appointment reference number printed on the confirmation document; unique, gaps allowed |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_appointment_patient_doctor_active filtered (patient_id, doctor_id) where appointment_status_id in (1, 2); UQ uq_appointment_patient_start_active filtered (patient_id, start_at) where appointment_status_id in (1, 2), PRN-13 proposed | Patient who attends |
| doctor_id | int | no | | FK → doctor.doctor_id | UQ uq_appointment_doctor_start_active filtered (doctor_id, start_at) where appointment_status_id in (1, 2) | Doctor who attends; one active appointment per slot (RN-02) |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty frozen at booking |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | UQ uq_appointment_room_start_active filtered (consultation_room_id, start_at) where appointment_status_id in (1, 2), PRN-01 proposed | Room frozen at booking |
| hospital_shift_id | tinyint | no | | FK → hospital_shift.hospital_shift_id | Cross-table rule: the shift allows consultations and contains the whole interval in local time, enforced by the booking procedure | Shift that contains the consultation, frozen at booking as a validated fact (proposed; D-32) |
| cancellation_policy_id | smallint | no | | FK → cancellation_policy.cancellation_policy_id | | Consultation policy version frozen at booking |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id | | Current status 1–8; transitions follow the guards table in `03-business-rules.md`; a free replacement or follow-up appointment starts in status 2 (D-80) |
| start_at | datetime2(3) | no | | | CK minutes in (0, 30) and seconds = 0 | Start in UTC on the 30-minute grid; in local time from 07:00 to 12:00 or from 14:00 to 19:00, so that the consultation fits within one shift (D-32), checked by the booking procedure |
| end_at | datetime2(3) | no | | | CK end_at = dateadd(minute, 120, start_at) | End in UTC, exclusive: two hours, four slots, after the start (D-32) |
| price | decimal(12,2) | no | | | CK price >= 0; cross-table rule: price = 0 exactly when an appointment_replacement row exists for the appointment, enforced by the booking procedure | Consultation price frozen at booking (RN-19); 0.00 for a free replacement or follow-up appointment, which is never charged (D-42/D-43) |
| payment_deadline_at | datetime2(3) | yes | | | CK payment_deadline_at is null or payment_deadline_at = dateadd(hour, 8, created_at); cross-table rule: present unless an appointment_replacement row exists for the appointment | Payment deadline; a verified payment is accepted while now <= deadline (RN-06; D-24); a free replacement or follow-up appointment has none (D-80) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | | Account that booked: the patient, a guardian's account for a linked minor (D-34), or the receptionist acting on the patient's behalf; for a free follow-up or replacement appointment, the patient, a guardian, or the receptionist who booked it on the patient's behalf (D-80) |
| canceled_at | datetime2(3) | yes | | | CK null unless status in (3, 4, 5) | Cancellation instant in UTC |
| canceled_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that canceled; null for the system expiration (status 3) |
| cancellation_reason | nvarchar(300) | yes | | | | Reason recorded at cancellation |
| cancellation_evidence | nvarchar(300) | yes | | | CK required when status = 5 and canceled_at >= start_at | Evidence reference for the exceptional doctor cancellation after the start (D-24) |
| refund_entitlement | decimal(12,2) | yes | | | CK refund_entitlement >= 0 | Entitlement computed at cancellation from the verified payment, rounded half away from zero (D-24); zero is stored, not null |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Booking instant in UTC; origin of the payment deadline |

### cancellation_request

Doctor's request to cancel an appointment, decided by reception (RN-08); the doctor never cancels directly (D-36). It is a process attached to the appointment, not an appointment status; at most one request is pending per appointment. The doctor sends it with a mandatory reason before the start and cannot withdraw it, and reception approves or rejects it before the start, so none remains pending at the start; its states pending (Pendiente), approved (Aprobada), and rejected (Rechazada) are confirmed (D-122).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_cancellation_request_pending filtered (appointment_id) where state = pending | Appointment the doctor asks to cancel |
| requested_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who requests; must be the assigned doctor |
| reason | nvarchar(300) | no | | | CK len(trim(reason)) > 0 | Mandatory reason given by the doctor (D-122) |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | Cross-table rule: requested_at < appointment.start_at, enforced by the request procedure (D-122) | Request instant in UTC, before the start |
| state | varchar(10) | no | pending | | CK state in (pending, approved, rejected) | Pendiente, Aprobada, or Rechazada (D-122); there is no withdrawn state, because the doctor cannot withdraw a request |
| decided_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when state <> pending | Receptionist who decided |
| decided_at | datetime2(3) | yes | | | CK decided_at >= requested_at; cross-table rule: decided_at < appointment.start_at, enforced by the decision procedure (D-122) | Decision instant in UTC, before the start; approval cancels with status 5 |
| decision_note | nvarchar(300) | yes | | | | Note recorded with the decision; a rejection leaves the appointment unchanged |

### consultation_follow_up_case

Incomplete consultation (D-36; D-42; D-57; D-79–D-81), declared by the assigned doctor or, when the doctor cannot, by reception within the clinical window that ends 24 hours after the scheduled start, or by the system when that window ends with the consultation still in progress; the same transaction sets the appointment to status 8 Incomplete care (D-81). The case holds the administrative reason, shown to the patient, and the patient's choice between follow-up and a refund. Choosing follow-up is booking it: the follow-up appointment, created free of charge by the patient, a guardian, or reception on the patient's behalf within 48 hours from `opened_at`, links to the original appointment and to this case through `appointment_replacement`, and the choice is recorded in the same transaction; the original consultation is never resumed (D-42; D-80). The 48-hour deadline is derived as `opened_at` + 48 hours and is not stored. Choosing the refund, which has no deadline, makes the system create in the same transaction a `refund_request` for 100% of the verified consultation payment, with no administrator validation, approval, or rejection; that request carries the refund's own processing states (D-79). The case closes when the choice is recorded, and the appointment keeps status 8 whatever the choice (D-81). The case holds no clinical content; only the assigned doctor sees a consultation in progress, and the prescription of an incomplete consultation is kept and never issued (D-30; D-42; D-57). The choice is written once and later updates of its columns are rejected by a trigger (proposed), so the row is its own audit trail; withdrawing or changing a choice is open (P-28). Reception's approval of appointment cancellations stays separate, and reception processes no refund.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_follow_up_case_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_follow_up_case_appointment; cross-table rule: the appointment is in status 8 (D-81) | Appointment whose consultation could not be completed; one case per appointment |
| prescription_id | int | yes | | FK → prescription.prescription_id | CK care_provided in (none, partial) with or without a prescription (D-92) | Incomplete prescription of the consultation that began, kept whenever there is one, whether no care or partial care was declared (D-92); null when the consultation never started; the key gives the administrator no access to its content (D-42; D-57) |
| declared_by_kind | varchar(12) | no | | | CK declared_by_kind in (doctor, receptionist, system) | Who declared the consultation incomplete: the assigned doctor, reception when the doctor cannot, or the system when the clinical window ended (D-57) |
| opened_by_account_id | int | yes | | FK → user_account.user_account_id | CK present exactly when declared_by_kind <> system | Account that declared and recorded the case: the assigned doctor or a receptionist (D-57) |
| opened_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the case was recorded in UTC, the same as the change to status 8; origin of the 48-hour follow-up deadline (D-80) |
| reason | nvarchar(300) | no | | | | Administrative reason the consultation could not be completed, recorded without clinical detail and shown to the patient; for a system declaration, not closed within the 24-hour clinical window (D-42; D-57; D-79) |
| care_provided | varchar(8) | no | | | CK care_provided in (none, partial) | Whether no care or only partial care was provided; both give the 100% refund when the patient chooses it (D-36; D-79) |
| patient_choice | varchar(10) | yes | | | CK patient_choice in (follow_up, refund) | The patient's choice (D-36; D-79): follow_up when the follow-up appointment is booked, refund when the refund is requested; null until then |
| patient_choice_at | datetime2(3) | yes | | | CK present when patient_choice is not null; CK patient_choice_at >= opened_at; CK patient_choice_at <= dateadd(hour, 48, opened_at) when patient_choice = follow_up | Choice instant in UTC; a follow-up is booked within 48 hours from the opening, inclusive (proposed boundary), and the refund has no deadline (D-80) |
| patient_choice_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when patient_choice is not null | Account that recorded the choice: the patient, a guardian for a linked minor, or a receptionist who booked the follow-up on the patient's behalf (D-80); a receptionist recording the refund choice is P-28 |
| case_state | varchar(18) | no | awaiting_choice | | CK case_state in (awaiting_choice, closed); CK case_state = closed exactly when patient_choice is not null | Case state (D-79): awaiting the patient's choice, or closed once the choice is recorded; kept with the check that ties it to patient_choice so the pending-case notice filters on one column (proposed) |

### appointment_replacement

One-to-one extension of a free consultation appointment created to replace another (D-42; D-43; D-80): the replacement consultation appointment at no additional cost after a no-show, set by the system since D-131, whose original payment is not refunded (D-43), or the follow-up appointment after an incomplete consultation, linked to the original appointment and to its case (D-42). The patient, a guardian for a linked minor, or reception on the patient's behalf when the patient is present books it within 48 hours from the No-show record (the `appointment_status_log` entry, written by the system, that set status 7; D-131) or from the case's `opened_at`; the deadline is derived and not stored, and `appointment.booked_by_account_id` records who booked it (D-80). It keeps the original's specialty, with any doctor of that specialty, and is created directly in status 2 with price 0.00, no payment deadline, and no payment reference, and it is never charged. One free appointment per original appointment, so a case has at most one follow-up; a missed free appointment gives no further free appointment, and a canceled one is forfeited with no refund (D-80). The original consultation is never resumed. Free replacement applies to consultations only, never to services. A doctor's cancellation of a free appointment is open (P-34), and whether a free appointment that itself ends incomplete gives another is open (P-28). The extension keeps ordinary appointments free of replacement columns.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_replacement_id | int | no | | PK, FK → appointment.appointment_id | | Same value as the key of the free replacement or follow-up appointment; one row per such appointment |
| replaces_appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_appointment_replacement_original; CK replaces_appointment_id <> appointment_replacement_id | Original appointment the free appointment replaces, kept for traceability (D-42; D-43); at most one free appointment per original (D-80) |
| replacement_reason | varchar(24) | no | | | CK replacement_reason in (no_show, incomplete_consultation); cross-table rule: no_show requires the original in status 7, not itself a free appointment, and booked within 48 hours from its scheduled start plus 15 minutes (D-102); incomplete_consultation requires the original in status 8 with its case awaiting the choice and booked within 48 hours from the case's opened_at; both keep the original's specialty (D-80); enforced by the booking procedure | Why the free appointment exists: a no-show replacement (D-43) or an incomplete-consultation follow-up (D-42) |
| consultation_follow_up_case_id | int | yes | | FK → consultation_follow_up_case.consultation_follow_up_case_id | UQ uq_appointment_replacement_case filtered where not null; CK present exactly when replacement_reason = incomplete_consultation; cross-table rule: the case's appointment_id = replaces_appointment_id, and the booking records the case's follow_up choice in the same transaction | Incomplete-consultation case the follow-up appointment continues (D-42; D-80); null for a no-show replacement |

### payment_reference

Línea de captura issued when a consultation appointment is booked (D-04; D-54): the reference the patient pays online, the consultation fee, and its validity window, which equals the appointment's payment deadline. One reference per appointment; a free replacement or follow-up appointment has none (D-80). Services have no línea de captura: a service booking is paid in the same step in which it is created (D-83; `online_payment`). In the academic version the payment is simulated with a fictional reference and a simulated payment button, and no live provider is integrated (D-38); a production provider remains P-01.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_payment_reference_appointment; cross-table rule: never a free replacement or follow-up appointment (D-42/D-43; D-80) | Appointment whose consultation fee the reference charges |
| reference_code | varchar(30) | no | | | UQ uq_payment_reference_code | Línea de captura printed on the confirmation document; never a credential |
| amount | decimal(12,2) | no | | | CK amount > 0 | Amount due: the consultation fee frozen on the appointment (RN-19; PRN-05), frozen at issue (RN-33) |
| currency | char(3) | no | MXN | | CK currency = MXN | Currency; one full payment in MXN (proposed) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC |
| expires_at | datetime2(3) | no | | | CK expires_at > issued_at | Validity end: the appointment's payment deadline (D-24) |
| state | varchar(12) | no | issued | | CK state in (issued, paid, expired, canceled) | Reference state; derived from the appointment but stored for provider reconciliation |
| provider_reference | varchar(60) | yes | | | | Identifier assigned by the provider, if the selected provider issues one (P-01) |

### payment_provider_event

Every notification received from the online payment simulator of the academic version (D-38), or from a provider in a production design (P-01), stored raw before any decision, with a deduplication key, the provider's payment time kept apart from the system's receipt and verification times, the match result, and who or what resolved it, when, and with which financial outcome (D-24; PRN-04/PRN-09). In the academic version every use of the simulated payment button inserts one event, so the 8-hour deadline of an appointment is checked against a recorded verification time; no event claims a live provider (D-38; D-50). An event that pays a service booking matches no reference, because services have none: the booking, its service requests, and its `online_payment` are created from the verified event in the same transaction, and a failed or unverified payment creates nothing (D-83).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK | | Surrogate key |
| payment_reference_id | int | yes | | FK → payment_reference.payment_reference_id | | Reference the event was matched to; null while unmatched and for the payment of a service booking, which has no reference (D-83) |
| dedup_key | varchar(100) | no | | | UQ uq_payment_provider_event_dedup | Provider or simulator event identifier, or idempotency key; a repeated key is a duplicate, never a second payment |
| provider_transaction_id | varchar(60) | yes | | | | Transaction identifier reported by the provider or the simulator (D-50) |
| reference_code | varchar(30) | yes | | | | Línea de captura as reported by the provider; null for the payment of a service booking (D-83) |
| amount | decimal(12,2) | yes | | | CK amount is null or amount > 0 | Amount reported by the provider |
| currency | char(3) | yes | | | | Currency reported by the provider |
| provider_paid_at | datetime2(3) | yes | | | | Payment time asserted by the provider or the simulator; null when missing or untrusted, never invented (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the system received the notification, in UTC |
| verified_at | datetime2(3) | yes | | | CK verified_at is null or verified_at >= received_at; CK a declined event has no verified_at; CK matched and late events have one (SPEC-012, M3) | Instant the evidence was verified server-side; compared with the deadline (D-24) |
| raw_payload | nvarchar(max) | no | | | | Notification as received from the provider or the simulator, for audit and reconciliation |
| match_result | varchar(12) | no | pending | | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Outcome of matching the event against references and deadlines |
| resolved_by_kind | varchar(10) | yes | | | CK resolved_by_kind in (system, account) | Whether the system or a person resolved the event |
| resolved_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Person who resolved a parked event (exception owner, P-07) |
| resolved_at | datetime2(3) | yes | | | | Resolution instant in UTC |
| resolution_outcome | varchar(20) | yes | | | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Financial outcome of the resolution (D-24) |

### online_payment

Verified online payment (D-26 generalizes the consultation payment of D-04): either of one appointment's payment reference, which marks the appointment paid (status 2), or of one service booking, which is created in the same transaction from the verified event, so a booking paid online never exists without its payment and a failed payment creates nothing (D-83). Exactly one per reference or booking and one per provider transaction (PRN-04); the amount and times are copied from the verified event, which in the academic version is a simulator event (D-50).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| online_payment_id | int | no | identity | PK | | Surrogate key |
| payment_reference_id | int | yes | | FK → payment_reference.payment_reference_id | UQ uq_online_payment_reference filtered where not null; CK exactly one of payment_reference_id, service_booking_id is present | Appointment reference that was paid; the appointment is reached through it |
| service_booking_id | int | yes | | FK → service_booking.service_booking_id | UQ uq_online_payment_booking filtered where not null; cross-table rule: the booking's booking_channel = online, and the payment is inserted in the same transaction as the booking (D-83) | Service booking paid online in the same step in which it was created (D-83) |
| payment_provider_event_id | bigint | no | | FK → payment_provider_event.payment_provider_event_id | UQ uq_online_payment_event | Verified event that evidenced the payment |
| provider_transaction_id | varchar(60) | no | | | UQ uq_online_payment_transaction | Provider transaction identifier; a repeated identifier is never a second payment (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount > 0 | Amount verified in MXN; equals the reference amount or the total of the booking's service requests (D-83) |
| currency | char(3) | no | MXN | | | Currency |
| provider_paid_at | datetime2(3) | no | | | | Provider payment time (D-24) |
| verified_at | datetime2(3) | no | | | | Verification instant; for an appointment it must be at or before the deadline for status 2 (D-24); a service booking has no deadline (D-83) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Row creation instant in UTC |

### refund_request

Online refund entitlement created by a cancellation, by the patient's refund choice on an incomplete-consultation case (D-79; for a chain of free follow-ups, 100% of the verified payment of the original appointment, D-82), or by an unapplied verified payment, with a durable operation key and the financial processing state. Consultation cancellations follow the consultation bands (RN-07), and an incomplete-consultation refund is 100%, takes precedence over them, and needs no administrator validation (D-36; D-79); services are not cancelable and have no refunds at all, so a refund never belongs to a service booking (D-78; D-83); a consultation no-show gives no refund (D-43). Refunds are simulated in the academic version (D-38); neither cashier nor reception executes refunds (RN-22), and production execution, timing, and exception ownership remain P-07.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | | Appointment the refund belongs to |
| consultation_follow_up_case_id | int | yes | | FK → consultation_follow_up_case.consultation_follow_up_case_id | UQ uq_refund_request_follow_up_case filtered where not null; CK present exactly when origin = incomplete_consultation | Incomplete-consultation case whose patient chose the refund (D-79); created in the same transaction as the choice, and its state is the refund's own processing |
| online_payment_id | int | no | | FK → online_payment.online_payment_id | UQ uq_refund_request_online_payment; cross-table rule: the payment of the appointment's reference, never of a service booking (D-83) | Verified online payment of the appointment being refunded |
| operation_key | uniqueidentifier | no | newid() | | UQ uq_refund_request_operation_key | Durable operation identifier; a retry with the same key returns the same request (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount >= 0 | Entitlement in MXN, rounded to two decimals with ties away from zero (D-24); 100% of the verified payment for an incomplete consultation (D-36; D-79); a consultation reference covers no services (D-54) |
| origin | varchar(28) | no | | | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment, incomplete_consultation) | Why the refund is due: an appointment canceled by the patient or the doctor, an incomplete-consultation case whose patient chose the refund (D-79), or an unapplied payment of an appointment; services have no refunds (D-78; D-83) |
| state | varchar(12) | no | processing | | CK state in (pending, processing, failed, completed) | Financial processing state; not an appointment status. A refund is born in processing (PAC-15) and the patient sees only processing and completed (UI-P08 still says realized or failed and is reconciled later, D-86); the unique index on `online_payment_id` (a verified payment is refunded at most once) is the implementation's provisional reading of SPEC-013 open question (4), not a decision: D-82 covers only a chain of incomplete consultations, and the index also blocks a new refund row after a `failed` one (open questions (1) and (8)) |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| executed_at | datetime2(3) | yes | | | CK present when state = completed | Instant the provider confirmed execution |
| provider_refund_id | varchar(60) | yes | | | | Provider refund identifier, the execution evidence |
| evidence_reference | nvarchar(200) | yes | | | | Reference to retained evidence |
| failure_reason | nvarchar(300) | yes | | | CK present when state = failed | Reason reported on failure |
| created_by_kind | varchar(10) | no | system | | CK created_by_kind in (system, account) | Whether the system or a person created the request |
| created_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when created_by_kind = account | Account whose decision led to the request, when applicable: the receptionist who approved a doctor cancellation, or the patient or guardian account that chose the refund on an incomplete-consultation case (D-79). The system creates the refund as a consequence of that decision or choice; reception's approval concerns the cancellation only, and reception holds no refund permission (D-04; RN-22) |

### guardian_access_grant

Time-limited access for a minor's verified guardian to one appointment's payment reference and payment or refund status, with no clinical data (D-24). It was designed for the reception-managed minors model of PRN-12, which D-34 replaced; whether a guardian without an account still needs it is open (P-31), so the table is retained as a proposal. The payment reference itself is never a credential.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_access_grant_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | | The one appointment the grant covers |
| patient_id | int | no | | FK → patient.patient_id | | Minor patient |
| guardian_id | int | no | | FK → guardian.guardian_id | Cross-table rule: an active patient_guardian link exists for patient_id | Guardian who receives the access (D-34; P-31) |
| guardian_contact | nvarchar(254) | no | | | | Verified contact (email or phone) the access was delivered to |
| contact_verified_at | datetime2(3) | no | | | | Instant the contact was verified by reception |
| token_hash | varchar(255) | no | | | UQ uq_guardian_access_grant_token | Hash of the access token; the token is never stored in clear |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC |
| expires_at | datetime2(3) | no | | | CK expires_at <= dateadd(hour, 24, issued_at) | Expiry within 24 hours; reissue requires a new grant after contact verification |
| revoked_at | datetime2(3) | yes | | | | Revocation instant, if revoked before expiry |
| issued_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist who issued the grant |

### service_booking

Service booking (D-26; D-54; D-83), the only way to book services, which are never added to an appointment or linked to a consultation or prescription (D-77): the header that groups the booked services, each scheduled from the next 30-minute slot up to three months ahead, in any shift, for one hour (D-32; D-74; D-83). It is never a consultation, and it is created already paid. Online, the patient or a guardian chooses the services, date, and time, reviews, and pays in the same step through the simulated online payment (D-38); the booking, its service requests, and its `online_payment` are created in the same transaction from the verified event, so a failed payment creates nothing. In the hospital, reception registers the purchase, for a registered patient or a walk-in customer (D-45), and the cashier collects it at that moment, at any hour, so the booking and its requests are created in the same transaction that finalizes the sale, whose lines link each request (`sale_line.service_request_id`). There is no línea de captura, payment deadline, pending-payment state, or expiration (D-83). A booking is never canceled by the patient, a guardian, or reception and has no refund (D-78; D-83), so it freezes no cancellation policy and records no cancellation. Since D-94 (`019_servicios.sql`): a purchase reception registers is created before it is paid, each request in pending_collection when the service is paid before it is performed (until the cashier collects it) or in to_perform when it is paid after (PROVISIONAL, RN-39); the cashier may add a service straight to a sale, booked by a cashier account and paid in that sale; and whether a request is paid is derived (an online_payment of its booking or a line of a finalized sale, `fn_pago_solicitud`), never stored.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_booking_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_service_booking_folio | Booking reference number shown to the patient on the receipt; distinct from appointment folios |
| booking_channel | varchar(10) | no | online | | CK booking_channel in (online, cashier); cross-table rule: online exactly when an online_payment row references the booking, and cashier exactly when every request of the booking is paid by a line of one finalized sale, both inserted in the same transaction as the booking (D-83) | How the booking was made and paid: online by the patient or a guardian, paid in the same step, or in the hospital, registered by reception and collected by the cashier at that moment (D-83) |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Registered patient the services are for, when applicable |
| walk_in_customer_id | int | yes | | FK → walk_in_customer.walk_in_customer_id | CK walk_in_customer_id is null when booking_channel = online | Walk-in customer without an account whose purchase reception registered in the hospital (D-45; D-83) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | Cross-table rule: a receptionist or cashier account exactly when booking_channel = cashier (D-94 point 4; checked by 019 before migrating, 50020) | Account that booked: the patient, or a guardian's account for a linked minor (D-34), online; the receptionist who registered the purchase in the hospital (D-83) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Booking and payment instant in UTC; the services start from the next 30-minute slot after it (D-83) |
| registration_key | varchar(40) | yes | | | UQ uq_service_booking_registration_key filtered where not null; binary collation | Durable key of a purchase reception registers; a retry with the same key creates no second one (D-94 point 3) |

### medical_record

One medical record per patient (S1): blood type and an explicit allergy-status marker that distinguishes unknown from no known allergies. Allergies and previous conditions are child tables; weight and height are recorded per consultation (IQ-04). Patients never modify their medical history, and doctors view it without modifying it directly; corrections follow D-24 and D-30 (D-34). A patient's self-reported allergies, height, and weight are separate self-reported rows that never change a clinician entry (D-46). The administrator may read it (D-35).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| medical_record_id | int | no | identity | PK | | Medical record identifier printed on clinical documents |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_medical_record_patient | Patient the record belongs to |
| blood_type | varchar(3) | yes | | | CK blood_type in (A+, A-, B+, B-, AB+, AB-, O+, O-) | Blood type; null when not yet recorded |
| allergy_status | varchar(12) | no | unknown | | CK allergy_status in (unknown, none_known, recorded) | Unknown, no known allergies, or allergies recorded in `patient_allergy` |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### patient_allergy

Multivalued allergies of a medical record as linked versions: an update creates a new row that references the one it supersedes and keeps the original values, author, time, and reason; rows are deactivated, never deleted (D-24; PRN-14). A patient may enter allergies at registration (D-34) and update them later (D-46): each update adds a self-reported version and keeps the earlier one, and a self-reported version never supersedes or edits a clinician entry, which only a doctor records, during a consultation, never as a correction after closure (D-30; D-120). Self-reported and clinician entries stay distinct through `source`; each version is shown with its source and date and the most recent one is current; a patient may withdraw an allergy they reported, which deactivates that self-reported version with the reason and keeps it, and never withdraws a clinician-recorded one; a guardian may do the same for a linked minor while the guardian's access lasts (D-61).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK | | Surrogate key |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | UQ uq_patient_allergy_line (medical_record_id, line_number) | Record the allergy belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Entry number within the record, assigned by the recording procedure; an update takes the next number, and the version it supersedes keeps its own (partial key of the weak entity in the conceptual model) |
| description | nvarchar(200) | no | | | | Allergy as recorded |
| source | varchar(14) | no | clinician | | CK source in (clinician, self_reported) | Who provided the entry: a doctor, or the patient at registration or in a later update (D-34; D-46) |
| recorded_by_doctor_id | int | yes | | FK → doctor.doctor_id | CK present when source = clinician | Doctor who recorded this version; null for a self-reported entry |
| reported_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when source = self_reported | Account that entered a self-reported version: the patient's own (D-34; D-46) or, for a linked minor, a guardian's while the guardian's access lasts (D-61) |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| is_active | bit | no | 1 | | | 0 when superseded or deactivated; content is preserved |
| inactivated_at | datetime2(3) | yes | | | CK present when is_active = 0 | Deactivation instant in UTC |
| inactivation_reason | nvarchar(300) | yes | | | CK present when is_active = 0 | Why the version was deactivated or corrected |
| supersedes_patient_allergy_id | int | yes | | FK → patient_allergy.patient_allergy_id | Cross-row rule: the superseded version belongs to the same medical record and has the same source, enforced by the recording procedures (D-46) | Version this row updates; null for the first version |

### patient_condition

Multivalued previous conditions of a medical record, with the same linked-version pattern as `patient_allergy` (D-24; PRN-14); a doctor updates them only in a later consultation, never as a correction after closure (D-120).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK | | Surrogate key |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | UQ uq_patient_condition_line (medical_record_id, line_number) | Record the condition belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Entry number within the record, assigned by the recording procedure; an update in a later consultation takes the next number, and the version it supersedes keeps its own (partial key of the weak entity in the conceptual model) |
| description | nvarchar(200) | no | | | | Previous condition as recorded |
| recorded_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who recorded this version |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| is_active | bit | no | 1 | | | 0 when superseded or deactivated; content is preserved |
| inactivated_at | datetime2(3) | yes | | | CK present when is_active = 0 | Deactivation instant in UTC |
| inactivation_reason | nvarchar(300) | yes | | | CK present when is_active = 0 | Why the version was deactivated or corrected |
| supersedes_patient_condition_id | int | yes | | FK → patient_condition.patient_condition_id | | Version this row updates; null for the first version |

### prescription

Record of a consultation and its prescription (D-55): the assigned doctor starts it with "Iniciar consulta" after reception has recorded the check-in, it is the authoritative server-side state of the consultation in progress (D-30), and the explicit closure issues it as the final prescription (RF-12). While in progress it autosaves the measurements, findings, diagnosis, treatment, observations, outcome, medication lines (`prescription_item`), and service lines (`prescription_service_item`, D-77), is visible only to the assigned doctor, never to the administrator (D-35; D-42), and is never shown as a prescription, sent, or presented at the cashier. Closure is allowed until the clinical window ends 24 hours after the scheduled start (D-24; D-57); it assigns the folio and issue instant, freezes the doctor and patient data so later profile edits cannot alter the document, and moves the appointment to status 6 (RF-16). The weight and height are printed on the prescription (D-55), whose sections follow the order findings, diagnosis, treatment, medications, services, and observations (D-77). An issued prescription is final: it is never modified or superseded and has no addenda, corrections, or linked versions (D-55; D-120). A consultation that cannot be completed becomes incomplete, is never issued or resumed, and is followed in `consultation_follow_up_case` (D-36; D-42; D-57).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_prescription_appointment; cross-table rule: a paid appointment with a recorded check-in, enforced by the start procedure (D-43; D-55) | Appointment attended; one consultation record per appointment |
| doctor_id | int | no | | FK → doctor.doctor_id | | Attending doctor; must be the appointment's doctor |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | | Record of the attended patient |
| state | varchar(12) | no | in_progress | | CK state in (in_progress, issued, incomplete) | Consultation in progress, issued final prescription, or incomplete consultation that is never issued (D-55; D-57) |
| folio | varchar(20) | yes | | | UQ uq_prescription_folio filtered where not null; CK present exactly when state = issued | Prescription reference assigned at closure; the only value reception may see, as an opaque reference, and the value the cashier looks up (RN-14; D-56) |
| started_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the doctor started the consultation, in UTC; not earlier than the scheduled start (D-24) |
| last_saved_at | datetime2(3) | no | SYSUTCDATETIME() | | CK last_saved_at >= started_at | Most recent server-confirmed save of the consultation in progress; updated only after a successful save (D-30) |
| prescription_row_version | rowversion | no | | | | Concurrency token returned with the consultation in progress and required on the next save; a stale token is rejected (D-30) |
| issued_at | datetime2(3) | yes | | | CK present exactly when state = issued; CK issued_at is null or issued_at >= started_at | Issue instant in UTC, assigned by the explicit closure |
| weight_kg | decimal(5,2) | yes | | | CK weight_kg is null or weight_kg > 0 | Weight measured in this consultation and printed on the prescription (IQ-04; D-55) |
| height_cm | decimal(5,1) | yes | | | CK height_cm is null or height_cm > 0 | Height measured in this consultation and printed on the prescription (IQ-04; D-55) |
| findings | nvarchar(max) | yes | | | | Clinical findings of the visit (D-25), printed first on the prescription (D-77) |
| diagnosis | nvarchar(max) | yes | | | CK required when state = issued | Diagnosis, printed |
| treatment | nvarchar(max) | yes | | | CK required when state = issued | Treatment, printed |
| treatment_duration | nvarchar(100) | yes | | | CK required when state = issued | Duration of the treatment as short text, written by the doctor, autosaved, frozen at closure and printed with the treatment (owner decision of 2026-12-04; the integrator records its number in docs/00-context.md) |
| observations | nvarchar(max) | yes | | | | Observations, printed |
| outcome | nvarchar(300) | yes | | | CK required when state = issued | Consultation outcome recorded at closure, for example follow-up, referral, or discharge (D-26) |
| doctor_name_snapshot | nvarchar(200) | yes | | | CK present exactly when state = issued | Doctor name as printed, frozen at issue |
| doctor_license_snapshot | varchar(20) | yes | | | CK present exactly when state = issued | Professional license as printed, frozen at issue |
| patient_name_snapshot | nvarchar(200) | yes | | | CK present exactly when state = issued | Patient name as printed, frozen at issue |
| patient_age_years | tinyint | yes | | | CK present exactly when state = issued; CK patient_age_years is null or patient_age_years between 0 and 130 | Age at issuance, frozen; never recalculated |

### prescription_item

Medication lines of a prescription (D-55; D-56): the doctor writes each medication and its instructions as text, without a link to the medication catalog, so a medicine the hospital does not stock never blocks the prescription. While the consultation is in progress the lines are autosaved working data visible only to the assigned doctor (D-30); the closure freezes them with the issued prescription, after which they never change.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_item_id | int | no | identity | PK | | Surrogate key |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_item_line (prescription_id, line_number) | Prescription the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order of the line on the document |
| medication_text | nvarchar(200) | no | | | | Medication as written by the doctor and printed |
| instructions | nvarchar(300) | no | | | | Dose and instructions as printed; never shown to the cashier (RN-31) |

### prescription_service_item

Service lines of a prescription (D-77): the doctor writes each indicated service and its indication as text, without a link to the service catalog, so a service the hospital does not offer never blocks the prescription; getting it is a separate, optional booking that is never linked to the prescription. While the consultation is in progress the lines are autosaved working data visible only to the assigned doctor (D-30); the closure freezes them with the issued prescription, after which they never change.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_service_item_id | int | no | identity | PK | | Surrogate key |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_service_item_line (prescription_id, line_number) | Prescription the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order of the line on the document |
| service_text | nvarchar(200) | no | | | | Service as written by the doctor and printed |
| indication | nvarchar(300) | no | | | | Indication as printed; never shown to reception or the cashier (RN-14; RN-31) |

### service_request

One additional service of a service booking (D-26; D-54; RF-22): the authoritative record of what was booked, what it cost, where it is performed, and how it ended. Every request belongs to a service booking, online or registered by reception and collected by the cashier, and is created already paid, so payment is not a state of the request (D-83); the person served is the booking's registered patient or walk-in customer (D-45), and a service is never linked to a consultation, appointment, or prescription (D-77). Each service lasts one hour, two 30-minute slots, from the next 30-minute slot up to three months ahead, in any shift, and a night service may cross midnight only inside the night window (D-32; D-83). There are no capacity limits, because each laboratory has several technicians (D-83); the booking procedure rejects only overlapping intervals for the same patient (proposed), and the check-in procedure never assigns a technician to two overlapping services. Its realization state is set as follows (D-83): to_perform (Por realizar) by the system when the booking is paid; arrival_registered (Llegada registrada) by reception, which records the check-in from 15 minutes before to 15 minutes after the start (`check_in`) and assigns an available technician of the service's laboratory as the performer of record (D-33); performed (Realizado) by the system when the service hour ends with the arrival registered, in the same operation that generates the simulated result (D-48; `service_result`); and no_show (No acudió) by the system once start + 15 minutes passes without a registered arrival, with no refund and no free rebooking (D-43; D-78). Every change is written to `service_request_log`. Since D-94 (`019_servicios.sql`): a request is not always created paid. Its payment is derived (`fn_pago_solicitud`); pending_collection precedes to_perform for a prepaid reception purchase and never becomes no_show (PROVISIONAL, D-109); a service the cashier adds has no schedule until check-in, which assigns the first grid start that fits a daytime shift (D-110); a pay-after service may be checked in and performed unpaid, and the system turns it into a `service_payment_incident` (D-105). The sweep sets performed at the end of the hour (outcome_at = scheduled_end_at) with the simulated result, and no_show one millisecond after start + 15 minutes.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_id | int | no | identity | PK | | Surrogate key |
| service_id | smallint | no | | FK → service.service_id | | Catalog service booked |
| service_name_snapshot | nvarchar(80) | no | | | | Service name as printed; frozen at booking |
| service_booking_id | int | no | | FK → service_booking.service_booking_id | | Service booking the request belongs to; the person, channel, and payment are reached through it (D-83) |
| quantity | smallint | no | 1 | | CK quantity > 0 | Number of times the service is booked |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Catalog price frozen at booking and paid with it (RN-33; D-83) |
| scheduled_at | datetime2(3) | no | | | CK minutes in (0, 30) and seconds = 0; cross-table rule: from the next 30-minute slot after the booking's created_at up to three months ahead (D-74), enforced by the booking procedure (D-83) | Scheduled start in UTC on the 30-minute grid (D-32); every service has one, whether booked online or in the hospital (D-83) |
| scheduled_end_at | datetime2(3) | no | | | CK scheduled_end_at = dateadd(minute, 60, scheduled_at) | Scheduled end in UTC, exclusive: one hour, two slots, after the start (D-32); when it arrives with the arrival registered, the system sets performed (D-83) |
| scheduled_shift_id | tinyint | no | | FK → hospital_shift.hospital_shift_id | Cross-table rule: the interval lies within this shift, a night interval possibly crossing midnight, enforced by the scheduling procedure | Shift that contains the scheduled service, frozen at booking (proposed; D-32); whether a service may span two shifts is P-24 |
| laboratory_name_snapshot | nvarchar(80) | no | | | | Laboratory where the service is performed, derived from the catalog at booking and frozen: Laboratorio de followed by the specialty chosen at booking among the current links of a specialty service (specialty_service), or Laboratorio de Servicios generales for a general service; shown to the patient (D-83; D-96) |
| fulfillment_state | varchar(18) | no | to_perform | | CK fulfillment_state in (to_perform, arrival_registered, performed, no_show) | Realization state (RN-39; D-83): to_perform (Por realizar) once paid; arrival_registered (Llegada registrada) by reception at check-in; performed (Realizado) by the system when the service hour ends; no_show (No acudió) by the system after scheduled_at + 15 minutes without a check-in; there is no canceled or failed state (D-78; D-83) |
| performed_by_technician_id | int | yes | | FK → technician.technician_id | CK present exactly when fulfillment_state in (arrival_registered, performed); cross-table rule: an active technician of the service's laboratory, that is, whose technician.specialty_id is the specialty of the service's current specialty_service row (retired_at null), or is null for a general service (D-84), and not assigned to another service with an overlapping interval, enforced by the check-in procedure | Technician of the laboratory assigned by reception at check-in and recorded as the performer of record; the doctor never performs services (D-33; D-54; D-83) |
| technician_assigned_at | datetime2(3) | yes | | | CK present exactly when performed_by_technician_id is present | Assignment instant in UTC, the check-in instant (D-83) |
| technician_assigned_by_account_id | int | yes | | FK → user_account.user_account_id | CK present exactly when performed_by_technician_id is present | Receptionist who registered the arrival and assigned the technician (D-33; D-83) |
| outcome_at | datetime2(3) | yes | | | CK present exactly when fulfillment_state in (performed, no_show); CK outcome_at >= scheduled_end_at when fulfillment_state = performed; CK outcome_at > dateadd(minute, 15, scheduled_at) when fulfillment_state = no_show | Instant the system set the final state: when the service hour ended for performed, or once start + 15 minutes passed without a check-in for no_show (D-83) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Row creation instant in UTC, the booking and payment instant |

### check_in

In-person check-in of a patient or walk-in customer with reception before a consultation or an additional service, whether the booking was made online or in person (D-33; RN-51); a medication-only sale needs none. Reception verifies the identity of the patient, or of the guardian for a minor, with an official identification at check-in, so the doctor no longer verifies it (D-55). One row per appointment or per service request; rows are insert-only and serve as the record of the check-in. No row is inserted without an official identification (INE, passport, or another): the person may come back within the window, and once it passes the no-show rule applies (D-128). For a consultation, the check-in procedure accepts the check-in only when start − 15 minutes ≤ checked_in_at ≤ start + 15 minutes, with the appointment's frozen start; after start + 15 minutes without a check-in, the system sets the appointment to status 7 (No-show) automatically, with no refund and the possibility of a free replacement appointment (D-43; D-131; `appointment_replacement`). A minor's check-in is recorded only with the guardian present, whose official identification reception verifies (D-55; D-70). For a service the same window applies around its scheduled start, and the check-in assigns a technician of the service's laboratory and sets the request to arrival_registered; after start + 15 minutes without a check-in the system sets the request to no_show, with no refund and no free rebooking (D-83). A recorded check-in is final: no application role updates or deletes the row, and there is no correction or annulment; the same rules apply in every shift, including the night for services, with no exception (D-128).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| check_in_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | yes | | FK → appointment.appointment_id | UQ uq_check_in_appointment filtered where not null; CK exactly one of appointment_id, service_request_id is present; cross-table rule: dateadd(minute, -15, appointment.start_at) <= checked_in_at <= dateadd(minute, 15, appointment.start_at), enforced by the check-in procedure (D-43) | Consultation appointment checked in, within the 15-minute window around its start (D-43) |
| service_request_id | int | yes | | FK → service_request.service_request_id | UQ uq_check_in_service_request filtered where not null; cross-table rule: dateadd(minute, -15, service_request.scheduled_at) <= checked_in_at <= dateadd(minute, 15, service_request.scheduled_at), enforced by the check-in procedure (D-83) | Additional service checked in, within the 15-minute window around its start (D-83); the window does not apply while scheduled_at is null, because check-in assigns the slot of a service the cashier added (D-110) |
| checked_in_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist who recorded the check-in in person (D-33) |
| checked_in_at | datetime2(3) | no | SYSUTCDATETIME() | | | Check-in instant in UTC |
| identity_document_type | varchar(10) | no | | | CK identity_document_type in (ine, passport, other) | Official identification reception verified at check-in: the patient's or walk-in customer's, or the guardian's for a minor (D-55); without one no check-in is recorded (D-128) |
| guardian_id | int | yes | | FK → guardian.guardian_id | Cross-table rule: present when the patient or walk-in customer is a minor at checked_in_at, enforced by the check-in procedure (D-70) | Guardian present with a minor, required for a minor's check-in (D-34; D-45; D-70); for a walk-in minor, the guardian named on walk_in_customer; the guardian's identity is the one verified (D-55) |
| notes | nvarchar(300) | yes | | | | Non-clinical remarks recorded by reception |

### service_result

Simulated result of a performed service (D-33; RN-53), generated from the one generic template: a PDF with the service, date, time, laboratory, technician, and example values, with no per-service graphs (D-122). The system generates it when the service hour ends with the arrival registered, in the same operation that sets the request to performed (D-48; D-83); a service set to no_show has none. It is clinical content: the patient sees their own results in their service history, the doctor sees all of the patient's results within the authorized window (D-24; D-122), and the administrator can read them; reception and the cashier never do (D-48). One row per performed service: a result is never corrected and is kept indefinitely, so the table has no versions or correction columns (D-122). A walk-in customer without an account receives the PDF printed on paper when the result is generated and keeps it, with no portal access; handing over the printed copy is not an action of any role in the system (D-129).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_result_id | int | no | identity | PK | | Surrogate key |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_result_request | Performed service the result belongs to; one result per service, never corrected or replaced (D-122) |
| result_summary | nvarchar(500) | yes | | | | Example values printed on the generic PDF (D-122) |
| report_document_ref | nvarchar(260) | yes | | | | Reference to the generated PDF report in document storage, which depends on the stack (P-10) |
| is_simulated | bit | no | 1 | | CK is_simulated = 1 | Every result is simulated in this version (D-33) |
| generated_at | datetime2(3) | no | SYSUTCDATETIME() | | Cross-table rule: a check_in row exists for the request and generated_at >= service_request.scheduled_end_at, enforced by the generation procedure (D-48; D-83) | Generation instant in UTC, when the service hour ends; the result is never regenerated (D-122) |

### service_request_log

Insert-only history of every service request (RN-17; RN-39): the creation of the paid request, its realization state changes (D-83), and later corrections, each with actor, reason, and time. No application role updates or deletes rows; the original request row is never rewritten by a correction, and a recorded check-in, with the arrival_registered state and the technician assignment it sets, is never corrected or annulled (D-128).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_log_id | bigint | no | identity | PK | | Surrogate key |
| service_request_id | int | no | | FK → service_request.service_request_id | | Request concerned |
| aspect | varchar(12) | no | | | CK aspect in (request, fulfillment, correction, payment) | The creation of the paid request, a change of its realization state, or a correction (D-83); or the payment: collection, the "Servicio realizado sin pagar" incident, later payment, and review (D-94; D-105–D-107) |
| old_value | nvarchar(100) | yes | | | | Previous value or state |
| new_value | nvarchar(100) | yes | | | | New value or state |
| detail | nvarchar(500) | yes | | | | Free text: what was corrected, evidence reference, technician assignment |
| actor_kind | varchar(14) | no | | | CK actor_kind in (patient, receptionist, cashier, administrator, system) | Who acted: the patient or guardian who booked online, the receptionist who registered the purchase or the arrival, the cashier who collected it, an administrator, or the system, which sets performed and no_show (D-83); technicians have no account and never act in the application (D-33), and doctors never create, correct, or perform a service request (D-54; D-77) |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Account of the actor |
| reason | nvarchar(300) | yes | | | CK present when aspect = correction | Reason recorded with corrections |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### service_payment_incident

"Servicio realizado sin pagar" incident (D-94 point 2; D-105–D-107; `019_servicios.sql`): one per service request, forever. Only the system records it, at the first sweep from the start of the night shift (when the cash desk stops selling services) of the day the service became performed, or when it becomes performed if that moment already falls at night (D-105), and only for a purchase that reception registered of a service whose "Se paga antes de realizarse" flag is off and that is still unpaid. Before that moment reception and the cashier read "Realizado, por cobrar", a derived label with no incident. A no-show owes nothing. The daytime cash desk closes it by collecting it (`paid_later`, D-106) or the administrator reviews it (`reviewed`, D-107), and the review never forgives the debt: a later sale moves it from reviewed to paid later. The trigger `trg_incidencia_servicio_sin_pagar_transiciones` rejects every delete, every change of the request, amount, recording, and reason, and every transition other than pending → paid_later, pending → reviewed, and reviewed → paid_later; the application has no UPDATE or DELETE.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_payment_incident_id | int | no | identity | PK | | Surrogate key |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_payment_incident_request | Performed and unpaid service; one incident per request |
| amount_due | decimal(12,2) | no | | | CK amount_due > 0 | Frozen price times quantity, in MXN |
| recorded_by_kind | varchar(10) | no | system | | CK recorded_by_kind in (system) | Only the system records it; the cashier never does (D-105) |
| recorded_by_account_id | int | yes | | FK → user_account.user_account_id | CK null when recorded_by_kind = system | Reserved; always null while only the system records |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant of the sweep that recorded it, in UTC |
| reason | nvarchar(300) | no | | | CK not blank | Reason, for example "Servicio realizado sin pagar al cerrar la caja de servicios del día" |
| state | varchar(12) | no | pending | | CK state in (pending, paid_later, reviewed) | Pending, paid later, or reviewed (D-107) |
| paid_by_sale_id | int | yes | | FK → sale.sale_id | CK present exactly when state = paid_later | Sale that settled it |
| paid_at | datetime2(3) | yes | | | CK present exactly with paid_by_sale_id; CK paid_at >= recorded_at | Collection instant |
| reviewed_by_account_id | int | yes | | FK → user_account.user_account_id | CK the three review columns go together; present when state = reviewed | Administrator who reviewed it (D-107) |
| reviewed_at | datetime2(3) | yes | | | CK reviewed_at >= recorded_at | Review instant |
| review_reason | nvarchar(500) | yes | | | CK not blank when present | Mandatory review reason (D-107) |

### sale

Cashier sale of medications and of service purchases to a registered patient, to a walk-in service customer recorded by reception (D-45), or to a named buyer of medications only (RN-16; RN-22). A sale is a draft until collection; a finalized sale is never edited or deleted, and the database refuses it with a trigger for every identity (SPEC-015), errors become incidents (D-24), and a void is requested separately (D-38). A sale stands alone: there is no in-hospital payment order, and buying prescribed medications is optional (D-56). The cash desk operates 24 hours and at any hour sells medications and collects the service purchases reception registers; finalizing such a sale creates the service booking and its requests in the same transaction (D-83).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK | | Surrogate key |
| receipt_folio | varchar(20) | yes | | | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized; CK ck_sale_folio_format: null or VTA-YYYY-NNNNNN (four digits, hyphen, six digits, compared in binary collation) | Sales receipt number, assigned at finalization |
| cashier_account_id | int | no | | FK → user_account.user_account_id | | Cashier who registers the sale |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id, customer_name is present | Registered patient buying, when applicable |
| walk_in_customer_id | int | yes | | FK → walk_in_customer.walk_in_customer_id | Cross-table rule: equals the walk_in_customer_id of the booking of every service request the sale pays, enforced by the sale procedure | Walk-in service customer without an account whose services the sale collects (D-45) |
| customer_name | nvarchar(150) | yes | | | | Name of a walk-in buyer of medications only, for whom no walk-in record is defined (RN-16); a medication for a minor is sold to the guardian present (D-70); whether that guardian is recorded is P-31 |
| state | varchar(10) | no | draft | | CK state in (draft, finalized) | Draft until payment is collected (D-24) |
| total_amount | decimal(12,2) | yes | | | CK present when state = finalized; CK total_amount >= 0 | Total frozen at finalization; equals the sum of the lines |
| finalized_at | datetime2(3) | yes | | | CK present when state = finalized | Collection instant in UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Draft creation instant in UTC |
| collection_token | varchar(40) | yes | | | UQ uq_sale_collection_token filtered where not null; binary collation, so tokens that differ only in letter case are different | Token the browser sends once per collection attempt: it makes the collection idempotent, so a repeated request with the same sale returns the original receipt and the same token with another sale is rejected (SPEC-015); null for the fixture sales and drafts |

### sale_line

Line of a sale: exactly one medication or one service, the quantity in the sellable unit, and the unit price frozen at the time of sale. A line is insert-only: a trigger refuses every update or delete for every identity (SPEC-015; RN-61). The cashier's prescription verification of a sale lives in `sale_prescription_verification` (one row per sale), no longer on each line.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK | | Surrogate key |
| sale_id | int | no | | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Sale the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order on the receipt |
| medication_id | int | yes | | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medication sold, when applicable |
| service_id | smallint | yes | | FK → service.service_id | | Service sold, when applicable |
| service_request_id | int | yes | | FK → service_request.service_request_id | CK present when service_id is present; UQ uq_sale_line_service_request filtered where not null | Service request this line pays: the sale collects a purchase reception already registered (D-94 point 3) or a pay-after service, and creates in the same transaction only the booking and requests of the services the cashier adds (D-94 point 4; D-110); a request paid online is never sold (RN-33) |
| quantity | int | no | | | CK quantity > 0 | Quantity in the medication's sellable unit, or number of services (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Price per unit frozen at sale time |

### sale_prescription_verification

The cashier's prescription verification of one sale (D-38; D-49; RN-60; SPEC-015): one row per sale that carries a verification, required when any line is a medication that requires a prescription (fractions I–IV) and optional otherwise, for example for a sale started from a hospital folio. It replaces the eight verification columns that each sale line carried: the evidence belongs to the sale, not to a line. No prescriber name, license number, or prescription date is captured; whether the academic catalog sells fractions I–III at all, retention of the prescription and of the verification, validity windows, and matching the prescription's names to the sale stay open (P-08; IQ-12). The simulation is academic and not a legal-compliance claim (D-49). A trigger refuses every update or delete for every identity (SPEC-015). Cross-table rules, enforced by the collect procedure and not by a CHECK: the row exists when any line of the sale requires a prescription; the three antibiotic columns are present exactly when any line of the sale is an antibiotic; and a hospital prescription must exist and be issued. The cashier sees only the folio of a hospital prescription, never dosage, instructions, or diagnosis (RN-31).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | | PK, FK → sale.sale_id | | Sale verified; one verification per sale |
| prescription_source | varchar(10) | no | | | CK prescription_source in (hospital, external) | Whether the presented prescription was issued by this hospital or is an external paper prescription |
| prescription_id | int | yes | | FK → prescription.prescription_id | CK present exactly when prescription_source = hospital | Hospital prescription presented, an issued one found by its folio; the key grants no read access, and the cashier sees its folio only (RN-31) |
| verified_by_account_id | int | no | | FK → user_account.user_account_id | | Cashier who verified the prescription (D-38; D-87) |
| verified_at | datetime2(3) | no | SYSUTCDATETIME() | | | Verification instant in UTC; the same instant as the sale's finalization |
| antibiotic_register_recorded | bit | yes | | | CK null or 1; CK ck_sale_prescription_verification_antibiotic_complete: the three antibiotic columns are all null or all present | The cashier entered the sale in the antibiotics register (fraction IV antibiotic only); null for any other sale |
| validity_and_remaining_confirmed | bit | yes | | | CK null or 1; same CK on the three columns | The cashier confirmed that the prescription is valid and has quantity left (antibiotic only) |
| document_action | varchar(16) | yes | | | CK null or document_action in (stamped_returned, retained); same CK on the three columns | Destination of the prescription document for an antibiotic: stamped and returned, or retained |

### stock_movement

Immutable record of every change to a medication's stock, in its sellable unit (a trigger refuses every update or delete for every identity, SPEC-015): entries and adjustments by the administrator, and decrements produced by finalized sales. The cached balance in `medication` is reconciled against these rows (proposed, PRN-03). Movements are never altered (D-38); whether an approved sale void restores stock is open (P-07), and any such effect would be a new compensating row.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| stock_movement_id | bigint | no | identity | PK | | Surrogate key |
| medication_id | int | no | | FK → medication.medication_id | | Medication moved |
| movement_type | varchar(12) | no | | | CK movement_type in (entry, sale, adjustment) | Kind of movement |
| quantity | int | no | | | CK quantity <> 0; CK quantity > 0 when movement_type = entry; CK quantity < 0 when movement_type = sale | Signed quantity in sellable units |
| sale_line_id | int | yes | | FK → sale_line.sale_line_id | CK present when movement_type = sale | Sale line that consumed stock |
| reason | nvarchar(300) | yes | | | CK present when movement_type = adjustment | Explicit reason for adjustments |
| created_by_kind | varchar(10) | no | | | CK created_by_kind in (system, account) | Account for entries, adjustments, and sale decrements (the cashier who collected the sale); system is kept for automatic movements |
| created_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when created_by_kind = account | Administrator who recorded the entry or adjustment, or the cashier who collected the sale |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Movement instant in UTC |

### sale_incident

Error reported on a finalized sale for administrator review (D-24). Recording an incident changes no money and no stock; a financial reversal workflow remains open in P-07. A request to void the sale is a separate `sale_void_request` (D-38).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_incident_id | int | no | identity | PK | | Surrogate key |
| sale_id | int | no | | FK → sale.sale_id | | Finalized sale the incident refers to |
| reported_by_account_id | int | no | | FK → user_account.user_account_id | | Cashier who reported it |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() | | | Report instant in UTC |
| description | nvarchar(500) | no | | | | What went wrong |
| review_state | varchar(12) | no | open | | CK review_state in (open, reviewed, closed) | Review state |
| reviewed_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when review_state <> open | Administrator who reviewed it |
| reviewed_at | datetime2(3) | yes | | | | Review instant in UTC |
| review_outcome | nvarchar(500) | yes | | | | Outcome recorded by the administrator |

### sale_void_request

Cashier's request to void a finalized sale, with a reason, and the administrator's approval or rejection (D-38; RN-62): requester, decision-maker, reason, evidence, state, and instants. The decision is written once and later updates are rejected by a trigger (proposed), so the row is its own audit trail. The money and stock effect of an approved void is open (P-07); no effect is modeled until P-07 is decided.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_void_request_id | int | no | identity | PK | | Surrogate key |
| sale_id | int | no | | FK → sale.sale_id | UQ uq_sale_void_request_pending filtered (sale_id) where state = pending | Finalized sale the request refers to; at most one pending request per sale |
| requested_by_account_id | int | no | | FK → user_account.user_account_id | | Cashier who requested the void (D-38) |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Request instant in UTC |
| reason | nvarchar(300) | no | | | | Reason given by the cashier (D-38) |
| evidence_reference | nvarchar(300) | yes | | | | Reference to the supporting evidence |
| state | varchar(10) | no | pending | | CK state in (pending, approved, rejected) | Decision state |
| decided_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when state <> pending; CK decided_by_account_id <> requested_by_account_id | Administrator who approved or rejected the request (D-38) |
| decided_at | datetime2(3) | yes | | | CK present when state <> pending; CK decided_at >= requested_at | Decision instant in UTC |
| decision_note | nvarchar(500) | yes | | | | Note recorded with the decision |

### appointment_status_log

Appointment status audit log with the fields the source requires (S1 p. 4) plus old and new status, actor, and reason. Insert and select only; no role may update or delete rows (RN-17).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_log_id | bigint | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | | Appointment whose status changed |
| appointment_folio | varchar(20) | no | | | | Appointment reference number, snapshot |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Activity date and time in UTC |
| old_status_id | tinyint | yes | | FK → appointment_status.appointment_status_id | | Previous status; null on creation |
| new_status_id | tinyint | no | | FK → appointment_status.appointment_status_id | | Resulting appointment status |
| appointment_start_at | datetime2(3) | no | | | | Appointment date and time, snapshot |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty identifier, snapshot |
| price | decimal(12,2) | no | | | CK price >= 0 | Cost of the appointment, snapshot |
| cancellation_policy_id | smallint | no | | FK → cancellation_policy.cancellation_policy_id | | Cancellation policy applied, snapshot |
| refunded_amount | decimal(12,2) | no | 0 | | CK refunded_amount >= 0 | Refund entitlement recorded with the change; zero is stored explicitly |
| actor_kind | varchar(12) | no | | | CK actor_kind in (patient, doctor, receptionist, system) | Who performed the change; system for payment verification and expiration and for the consultation no-show (D-131) |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Account that performed the change |
| reason | nvarchar(300) | yes | | | | Reason recorded with cancellations and resolutions |

### consultation_history_log

Doctor–patient consultation history audit log with the fields the source requires (S1 p. 4), written on consultation outcomes and on cancellation-request decisions. The prescription reference is an opaque value for reception (RN-14). Insert and select only (RN-17). An incomplete consultation is recorded with the outcome incomplete (D-57).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_history_log_id | bigint | no | identity | PK | | History identifier |
| actor_kind | varchar(12) | no | | | CK actor_kind in (patient, doctor, receptionist, system) | User performing the action; system for the consultation no-show (D-131) |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Account of the actor |
| client_ip | varchar(45) | yes | | | | Machine or IP address, optional in the source |
| appointment_id | int | no | | FK → appointment.appointment_id | | Appointment concerned |
| appointment_folio | varchar(20) | no | | | | Appointment reference number, snapshot |
| appointment_date | date | no | | | | Appointment date in hospital local time, snapshot |
| appointment_time | time(0) | no | | | | Appointment time in hospital local time, snapshot |
| patient_id | int | no | | FK → patient.patient_id | | Patient identifier |
| prescription_folio | varchar(20) | yes | | | | Prescription reference number, opaque for reception |
| doctor_id | int | no | | FK → doctor.doctor_id | | Doctor identifier |
| consultation_outcome | varchar(20) | no | | | CK consultation_outcome in (completed, incomplete, no_show, canceled_by_doctor, request_rejected) | Consultation status; the source names completed and no-show, which the system records once the 15-minute grace period passes without a check-in (D-43; D-131); incomplete records a consultation declared or marked incomplete (D-57); the other two record the cancellation process |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty, snapshot |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | | Consultation room, snapshot |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### account_event_log

Insert-only log of account and record events (D-27; RN-44), keyed by internal keys and never by the formatted login identifier: staff account creation, institutional identifier issuance, deactivation, reactivation, role changes, doctor specialty changes, rejected attempts to modify an identifier, login attempts, the registration, deactivation, and reactivation of records without an account (technicians, D-33, and patients without an account), changes of a technician's laboratory (D-84), reception's corrections of a doctor's sensitive data and the doctor's own contact-data changes (D-121), and the automatic linking of a former minor's own adult account to their record, written by the system in the same transaction that ends the guardian links (D-34; D-45). Actors follow D-35 and D-47: a receptionist for doctor, receptionist, technician, and cashier registrations, for patient, doctor, cashier, and technician deactivations and reactivations, and for technician laboratory changes (D-84) and corrections of a doctor's data (D-121); the doctor for their own contact-data and password changes (D-121); the administrator for receptionist account creation, deactivation, and reactivation (D-47); no role holds role changes (P-02). Insert and select only (RN-17); no application role updates or deletes rows.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| account_event_log_id | bigint | no | identity | PK | | Surrogate key |
| user_account_id | int | yes | | FK → user_account.user_account_id | CK present unless event_type = login_failed or the event concerns a record without an account (employee_id or patient_id present) | Account concerned, by internal key; null for a failed login that matched no account and for events on records without an account |
| employee_id | int | yes | | FK → employee.employee_id | CK present when event_type = technician_laboratory_changed, or when event_type in (record_registered, record_deactivated, record_reactivated) and patient_id is null | Technician record concerned, which has no account (D-33; D-35; D-84) |
| patient_id | int | yes | | FK → patient.patient_id | CK present when event_type = adult_account_linked | Patient record concerned when it has no account, or the record a former minor's own adult account was linked to (D-34; D-35; D-45) |
| event_type | varchar(32) | no | | | CK event_type in (account_created, identifier_issued, deactivated, reactivated, role_changed, specialty_changed, identifier_change_rejected, login_succeeded, login_failed, record_registered, record_deactivated, record_reactivated, adult_account_linked, login_email_changed, password_changed, attends_minors_set, attends_minors_reset_rejected, technician_laboratory_changed, contact_data_changed, doctor_data_corrected) | What happened; a doctor's "Atiende a menores" set by reception, or a rejected attempt to reset it (D-69); a technician's laboratory changed by reception (D-84); a patient's own e-mail or password change is logged without old or new values (D-64); a doctor's own contact-data or password change is logged without values, and reception's correction of a doctor's data names only the corrected fields (D-121) |
| attempted_login | nvarchar(254) | yes | | | CK present when event_type = login_failed and user_account_id is null | Login value typed in a failed attempt that matched no account, normalized; never a password |
| old_value | nvarchar(100) | yes | | | | Previous value for role, specialty, and technician laboratory changes (the specialty or Servicios generales, D-84), or the identifier an edit tried to change |
| new_value | nvarchar(100) | yes | | | | New value for role, specialty, and technician laboratory changes, the laboratory recorded at a technician's registration, the issued identifier, or the rejected replacement; for `doctor_data_corrected`, the names of the corrected fields only (D-121) |
| actor_kind | varchar(14) | no | | | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Who acted; system for automatic events |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Internal key of the actor |
| client_ip | varchar(45) | yes | | | | Client address when known |
| reason | nvarchar(300) | yes | | | CK present when event_type in (deactivated, reactivated, record_deactivated, record_reactivated, identifier_change_rejected) | Reason recorded with deactivations, reactivations of accounts and of records without an account, and rejected edits (RF-03; RN-15) |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### catalog_change_log

Insert-only log of changes to the service catalog (ADM-28; PROVISIONAL, a canvas proposal built for the final submission and not recorded as a decision). A trigger on `service` writes one row per field of a service that is created (all fields, with the new value) or changed (only the fields whose value differs); a trigger on `specialty_service` writes a `specialty_link` row when a link with a specialty is added or withdrawn. Stock quantities of medications are not recorded here (their movements are in `stock_movement`). The actor is the administrator account that the procedure marked in the connection context (`CONTEXT_INFO`) less than 10 seconds before; without it the row is stored with no actor. Insert and select only; no role may update or delete rows (RN-17), and the application reads it only through `usp_listar_bitacora_catalogo`.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| catalog_change_log_id | bigint | no | identity | PK | | Surrogate key |
| entity | varchar(24) | no | | | CK entity in (service) | Catalog entity changed; only the service catalog for now |
| entity_id | int | no | | | | Identifier of the changed row of the entity (the service) |
| operation | varchar(10) | no | | | CK operation in (insert, update) | Creation or change |
| field | varchar(40) | no | | | | Changed field: name, price, scope, description, bookable_online, requires_prescription, is_custom, active, payment_before_fulfillment, or specialty_link |
| previous_value | nvarchar(400) | yes | | | | Value before the change; null on creation and for an added link |
| new_value | nvarchar(400) | yes | | | | Value after the change; null for a withdrawn link |
| actor_account_id | int | yes | | FK → user_account.user_account_id | | Administrator account that made the change; null when no recent administrator mark exists |
| reason | nvarchar(300) | yes | | | | Reason, not captured yet |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |
