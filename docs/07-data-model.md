# Data model and data dictionary

Status: draft v0.6, 2026-10-22 (update for D-42–D-49; v0.5 of 2026-10-21 covered D-32–D-41). Canonical source for the data dictionary (the Excel workbook is generated from the "Data dictionary" section by `../scripts/data_dictionary_xlsx.py`), for the logical entity-relationship model, and for the normalization notes. Entities come from S1 (`06-source-requirements.md`); shapes marked "(proposed)" come from `../plans/2026-10-16-project-plan.md` through PRN-07–PRN-14 and are not approved; clauses marked "(D-24)" follow the review corrections recorded in `00-context.md`; clauses marked "(D-27)" and "(D-28)" follow the login-identifier and cashier-account decisions of 2026-10-18; tables and clauses marked "(D-25)" follow the consultation workflow decided on 2026-10-17 (service order and pending payment order); those marked "(D-26)" follow the additional-services decisions of the same date (optional prescribed medications, payment before or after fulfillment, online service selection, service-only booking, fulfillment history, catalog); D-30 and D-31 define consultation autosave, final prescription creation, and post-commit e-mail delivery; clauses marked "(D-32)" to "(D-41)" follow the project owner's decisions of 2026-10-21 (shifts and grid, check-in and technicians, minors and guardians, account permissions, incomplete consultations, service cancellation, sales and voids, the custom-service price, automatic e-mail attempts, and hospital-network access); clauses marked "(D-42)" to "(D-49)" follow the project owner's decisions of 2026-10-22 (incomplete-consultation follow-up and refund validation, the consultation check-in window with no-show and free replacement appointments, night and same-day services, minors, guardians, adult accounts, and walk-in service records, self-reported health data, receptionist reactivation and the administrator's review scope, service result generation, and the academic prescription classification). The medication classification follows D-49, which adopts the classification researched in `12-prescription-medicines-mexico.md` for the academic model, and columns still marked "(proposed; docs/12; P-08; IQ-12)" follow that note pending validation. Nothing described here is implemented; the SQL schema will be derived from this document in a later milestone.

## 1. Status and conventions

- Names: English `snake_case`; singular table names; surrogate key `<table>_id`; `created_at` for the insertion instant; actor columns `actor_account_id` (nullable) with `actor_kind`, whose values include `system` for jobs and integrations (proposed).
- Types: instants are `datetime2(3)` in UTC with `SYSUTCDATETIME()` as the clock; calendar dates are `date`; recurring local times are `time(0)`; money is `decimal(12,2)` in MXN; free text is `nvarchar`; codes are `varchar` (proposed).
- Fixed catalogs: the seven appointment statuses keep the source numbering (RN-09); the five roles follow D-01, and technicians are staff records, not a role (D-33); the three hospital shifts follow D-32 (`hospital_shift`).
- Scheduling (D-32): a 30-minute `:00`/`:30` grid with start-inclusive, end-exclusive intervals; a consultation occupies four slots (two hours) entirely within the morning or afternoon shift; a service occupies two slots (one hour) in any shift and may cross midnight only inside the night window. Filtered unique indexes on start instants catch only identical starts, so the booking procedures also reject overlapping intervals for the same doctor, room, patient, and technician under the resource lock (proposed); a slot-occupancy table is deferred (section 6).
- Login identifiers (D-27): patients sign in with `user_account.login_email`; staff sign in with `user_account.institutional_login_id`, built by the system from the role prefix in `role.login_prefix`, the doctor's specialty code at issuance in `specialty.institutional_code`, and one SQL Server sequence per role (section 7). Internal keys never change and are the only values used in relationships and audit records. Technicians have no account and receive no identifier (D-33).
- Money: refund entitlements round to two decimals with ties away from zero; each medication has one explicit sellable unit shared by stock and sales (D-24). Catalog prices (consultation, service, medication) are strictly positive, so every payment reference has an amount to pay and no free catalog item exists in this version (proposed); the only document with a zero price is a free replacement or follow-up consultation appointment, which freezes 0.00 and is never charged (D-42/D-43); totals, entitlements, and refunds may be zero.
- Time of payment: the provider's verified payment time and the system's receipt and verification times are separate columns; the deadline check is inclusive (D-24).
- Freezing: an appointment stores the specialty, room, price, policy, start, and end that applied when it was booked (PRN-05); an issued prescription stores the doctor and patient data as printed (PRN-14).
- Person data (D-45/D-46): `gender` is one column with the same value list on `patient`, `guardian`, and `walk_in_customer`; the list is open (P-09), and S1 names no sex or gender field. Self-reported height, weight, and allergies are added as new rows that never overwrite an earlier value or a clinician entry.
- Dictionary format: one `### table_name` heading per table, one paragraph stating its purpose, then a table with exactly the columns Column, Type, Null, Default, Key, Constraints, and Description. `Null` is `yes` or `no`; `Key` is `PK`, `FK → table.column`, or empty. The exporter rejects any deviation. Every unique index is written `UQ uq_<name>` on the row of its first column, followed, when it is composite or filtered, by `filtered`, its ordered column tuple, and its where-clause; `scripts/er_relationships.py` rejects an unnamed unique index or one whose tuple omits the row's column (proposed naming convention).

## 2. Entity inventory

Basis legend: S1 = entity required by the source; S1\* = source entity whose shape follows a proposal; P = table that exists only because of a proposal. The count is 58 tables; it is a starting point, not a commitment.

| Group | Table | Purpose | Basis |
| --- | --- | --- | --- |
| Access | `role` | Five fixed roles with the login prefix of the staff roles | D-01; D-27; row-count exemption (IQ-06) |
| Access | `user_account` | Login identity with one role: registered e-mail for patients and guardians with an account, system-generated institutional identifier for staff, password hash, active state with deactivation and reactivation instants | S1 login module; D-27; D-34/D-35/D-47; one role per account proposed (P-02) |
| People | `employee` | Employee number, hire date, structured name, CURP, contact, registering account, active flag; account absent only for technicians | S1; D-33/D-35 |
| People | `doctor` | One-to-one extension of employee: professional license, current specialty, and the specialty frozen when the institutional identifier was issued | S1; RN-12/RN-13; D-27 |
| People | `technician` | One-to-one extension of employee for technicians: a managed staff record without an account or identifier | D-33; D-35 |
| People | `technician_qualification` | Services or specialties a technician is qualified to perform, with who recorded or withdrew each one | D-33; shape proposed (P-21) |
| People | `patient` | Structured name, birth date, optional gender, CURP and contact data, optional account and the instant a former minor's adult account was linked to the record | S1\*; D-34; D-45 (P-09/P-31) |
| People | `self_reported_health_entry` | Insert-only height and weight values that the patient reports at registration or updates later, kept apart from clinician measurements; earlier values preserved | D-34; D-46 (P-32) |
| People | `guardian` | Guardian of minors: structured name, birth date, gender, contact, optional own account; also the record of a guardian present at a minor's in-person service | D-34; D-45 (P-09/P-31) |
| People | `patient_guardian` | Link between a minor and a guardian with the relationship to the child, link and unlink actors and instants, end reason, including the automatic end when the former minor's adult account is linked | D-34; D-45 (P-31) |
| People | `walk_in_customer` | In-person service customer without an account: structured name, gender, birth date, one contact method (telephone or e-mail), registering receptionist, and, for a minor, the accompanying guardian and the relationship | D-45 (P-09/P-31) |
| Catalog | `specialty` | Name, three-letter institutional code, current consultation price, active flag | S1; RN-18/RN-19; D-27 |
| Catalog | `consultation_room` | Room code, name, and floor | S1 |
| Catalog | `service` | Additional services with description, price, scope (general or specialty), online availability, scheduling and payment-before flags, prescription requirement, and the marker of the custom simple service, whose configured price is MXN 100.00 | S1; RN-18; D-25; D-26; D-39; RN-37/RN-38 |
| Catalog | `specialty_service` | Link between a specialty and the services its doctors may indicate in a consultation, loaded with the adopted catalog | D-25; D-26 (resolved P-20) |
| Catalog | `medication` | Name, presentation, explicit sellable unit, unit price, cached stock balance, dispensing class, prescription requirement derived from the class, antibiotic indicator; no expiration dates | S1\*; sellable unit D-24; D-38; classes D-49 (real-world validation P-08; IQ-12); stock balance proposed (P-08) |
| Catalog | `hospital_shift` | Three fixed shifts in local time with the consultation, service, and night cash-desk flags | D-32; exemption (IQ-06) |
| Scheduling | `schedule_block` | Weekly working block: doctor, weekday, local start and end, room, effective dates | S1\* working schedule; PRN-07 (P-03) |
| Scheduling | `doctor_unavailability` | Dated intervals when a doctor is not available | P; PRN-07 |
| Scheduling | `appointment_status` | Seven fixed statuses | S1; RN-09; exemption (IQ-06) |
| Scheduling | `cancellation_policy` | Versioned refund thresholds and percentages for consultations or services, frozen on appointments and service bookings | PRN-05; D-37; exemption (IQ-06) |
| Scheduling | `appointment` | Reference folio, patient, doctor, frozen specialty/room/shift/price/policy, two-hour UTC interval, status, payment deadline, cancellation data; price 0.00 for a free replacement or follow-up appointment | S1\*; RN-01–RN-09; D-32; D-42/D-43; PRN-07/PRN-13 |
| Scheduling | `cancellation_request` | Doctor's cancellation request with reception's decision | S1\*; RN-08; D-36 |
| Scheduling | `consultation_follow_up_case` | Incomplete consultation: administrative reason, care provided, patient's choice, administrator's refund decision with reason, actor, and time; no clinical content | D-36; D-42; state list proposed (P-28) |
| Scheduling | `appointment_replacement` | One-to-one extension of a free consultation appointment: the original appointment it replaces, the reason (no-show or incomplete consultation), and the incomplete-consultation case it continues | D-42; D-43; details open (P-34) |
| Scheduling | `service_booking` | Service-only booking, online or same-day by reception: folio, patient or walk-in customer, booking channel, state, payment deadline `created_at` + 8 hours for an online booking, frozen service policy, cancellation data | D-26; D-37; D-44; RF-21 (P-22/P-24) |
| Payments | `payment_reference` | Línea de captura per appointment, with or without added services, or per service-only booking: reference, sum of its items, issue and expiry instants, state | S1\* payment; D-04; D-26; PRN-09 (P-01) |
| Payments | `payment_reference_item` | Items of one reference: the consultation fee and each service charged online, with frozen amounts; a service appears in at most one reference | D-26; RN-33/RN-35 |
| Payments | `payment_provider_event` | Raw provider notifications with deduplication key, provider payment time, system receipt and verification times, match result, and who or what resolved it, when, and with which financial outcome; in the academic version, the events of the simulated payment button | P; D-24; D-38; D-50; PRN-04/PRN-09 (P-01/P-05) |
| Payments | `online_payment` | Verified online payment of one reference: amount, provider transaction id, provider and verification times; marks the appointment or booking paid and its services prepaid | S1\*; D-26; PRN-04 |
| Payments | `refund_request` | Entitlement amount, operation key, processing state, evidence, for an appointment, a service-only booking, or an approved incomplete-consultation case | P; RN-07/RN-08; D-36/D-37/D-42; simulated D-38 (P-07) |
| Payments | `guardian_access_grant` | Time-limited access for a minor's guardian to one appointment's payment reference and payment/refund status, with expiry and reissue after contact verification | D-24; retained pending P-31 since D-34 replaced PRN-12 |
| Clinical | `medical_record` | One per patient: blood type and allergy-status marker | S1\* |
| Clinical | `patient_allergy` | Multivalued allergies as linked versions with source (clinician or self-reported), author, instant, inactive state, reason, and the version they correct; a patient update adds a self-reported version and never edits a clinician entry | S1\*; D-24; D-34; D-46; PRN-14; labeling and display P-32 |
| Clinical | `patient_condition` | Multivalued previous conditions, same versioned pattern | S1\*; D-24; PRN-14 |
| Clinical | `consultation` | Autosaved consultation in progress per appointment with identity verification, save time and concurrency token; frozen clinical encounter after closure | S1\*; D-30; RF-11/RF-16 (IQ-04) |
| Clinical | `consultation_addendum` | Reasoned, linked corrections after closure | D-24; PRN-14 (P-12) |
| Clinical | `consultation_prescription_entry` | Autosaved medication and instruction entries of the consultation in progress; copied into the final prescription at closure | D-30; RF-11/RF-12 |
| Clinical | `prescription` | Final document created at explicit closure with folio, issue instant and frozen doctor, patient and clinical text; supersedes link | S1\*; D-30; RF-12; PRN-14 |
| Clinical | `prescription_item` | Multivalued medications: free-text snapshot, optional catalog reference, instructions | S1\* |
| Clinical | `prescription_email_delivery` | Post-commit delivery of one final prescription PDF to the patient's registered e-mail, with frozen recipient, idempotency key, attempt schedule, and pending/sent/failed state | D-31; D-40; RF-12/RN-46 |
| Clinical | `prescription_email_attempt` | Insert-only record of each of the at most three automatic attempts: number, planned and actual instants, outcome, provider message or error code | D-40 |
| Clinical | `service_order` | Header of the services requested or performed during a consultation; draft until closure, then issued; its lines are `service_request` rows | D-25; D-26; RN-29 |
| Services | `service_request` | One requested or performed service of any origin: related consultation, appointment, or service booking, patient or walk-in customer, frozen name and price, payment timing, channel and state, one-hour scheduled interval and shift, fulfillment state, performer (doctor or assigned technician) with assignment actor and time, actual times, location, custom-service description | D-26; D-32; D-33; D-44; D-45; RN-32/RN-33/RN-36/RN-37/RN-39; PRN-18 (P-21/P-24) |
| Services | `check_in` | In-person check-in with reception for one appointment or one service request: receptionist, instant, guardian present; for a consultation, from 15 minutes before to 15 minutes after the start | D-33; D-43; RN-51; other details open (P-33) |
| Services | `service_result` | Simulated result of a performed service as versions: template, PDF report reference, graph data; generated once the scheduled start has arrived and check-in is recorded, or at the completion point of a same-day service | D-33; D-48; RN-53; templates and the rest open (P-30) |
| Services | `service_request_log` | Insert-only history of request, payment, fulfillment, and correction events with actor, reason, and time | D-26; RN-17/RN-39 |
| Services | `service_payment_incident` | Performed service left unpaid: registered patient or walk-in customer, amount due, who recorded it and why, administrator review, settling sale | D-26; D-45; D-47; RN-32 |
| Sales | `payment_order` | Pending payment order issued at consultation closure for the cashier: folio, patient, state, frozen total, validity; no clinical content | D-25; RN-30/RN-31; PRN-16 (P-18/P-19) |
| Sales | `payment_order_item` | Exactly one service or one medication per line with quantity, frozen price, mandatory or optional flag, and the service request or prescription line it came from | D-25; D-26; RN-32/RN-34 |
| Sales | `sale` | Cashier, registered patient, walk-in service customer, or named buyer of medications only, optional pending payment order collected, draft or finalized state, instant, receipt folio | S1; RN-16/RN-22; draft state D-24; order link D-25; D-45 |
| Sales | `sale_line` | Exactly one medication or one service, quantity, frozen unit price, the service request it pays when it is a service, and the cashier's prescription verification for a prescription-required medicine | S1; D-26; RN-33; D-38; evidence shape proposed (docs/12; P-08; IQ-12) |
| Sales | `stock_movement` | Immutable entries, decrements, and adjustments in the sellable unit, reconciling the cached balance | P; D-24; PRN-03 (P-08) |
| Sales | `sale_incident` | Recorded error on a finalized sale with reason, cashier, and administrator review outcome; no money or stock change | D-24; reversal workflow P-07 |
| Sales | `sale_void_request` | Cashier's request to void a finalized sale with reason and evidence, and the administrator's approval or rejection | D-38; RN-62; effect open (P-07) |
| Audit | `appointment_status_log` | Source fields plus old and new status, actor, reason | S1; RN-17 |
| Audit | `consultation_history_log` | Source fields including optional IP and the opaque prescription reference | S1; RN-17; RN-14 |
| Audit | `account_event_log` | Insert-only account and record events: creation, identifier issuance, deactivation, reactivation (of patient, doctor, cashier, and technician records by reception, D-35, and of receptionist accounts by the administrator, D-47), role and specialty changes, rejected identifier edits, login attempts, events of technician and patient records without an account, and automatic adult account linking, keyed by internal keys | D-27; D-34; D-35; D-45; D-47; RN-17/RN-44 |

## 3. Logical entity-relationship model

<!-- er-relationships:start -->
Generated by `../scripts/er_relationships.py` from the dictionary below; edit the dictionary, not these tables. This is the semantic content of the crow's-foot ER diagram, which is commissioned through Claude Design from the Spanish brief and is not drawn by the repository. Crow's-foot ends: `||` exactly one, `|o`/`o|` zero or one, `o{` zero or more. The parent end is optional (`|o`) when the foreign key accepts nulls; the child end is zero or one when the foreign-key column is the primary key or carries a single-column unique constraint that applies to every row; a column that is unique only together with other columns, or only for some rows (filtered), gives zero or more, and so does any other foreign key (decision G-1, 2026-10-19). Each relationship is listed once, in the panel whose home tables include the child; home tables show their attributes (columns with PK and FK markers, and a UK marker only on a column with an unconditional single-column unique constraint), context tables are repeated without attributes. Every other unique index of the dictionary, whether composite, filtered to some rows, or filtered to non-null values, is shown at table level with its name, ordered columns, and where-clause, and gives none of its columns a UK marker. Composite and multivalued attributes appear as columns and child tables; see the mapping in section 4.

### Panel 1: scheduling and online payments

Home tables (shown with attributes): `schedule_block`, `doctor_unavailability`, `appointment_status`, `cancellation_policy`, `appointment`, `cancellation_request`, `service_booking`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request`, `guardian_access_grant`, `consultation_follow_up_case`, `appointment_replacement`.

Context tables (shown without attributes): `doctor`, `consultation_room`, `user_account`, `patient`, `specialty`, `hospital_shift`, `consultation`, `service_request`, `guardian`, `walk_in_customer`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `doctor` | `schedule_block` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `consultation_room` | `schedule_block` | `consultation_room_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `user_account` | `schedule_block` | `created_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 4 | `doctor` | `doctor_unavailability` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 5 | `user_account` | `doctor_unavailability` | `created_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 6 | `patient` | `appointment` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 7 | `doctor` | `appointment` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 8 | `specialty` | `appointment` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 9 | `consultation_room` | `appointment` | `consultation_room_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 10 | `hospital_shift` | `appointment` | `hospital_shift_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 11 | `cancellation_policy` | `appointment` | `cancellation_policy_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `appointment_status` | `appointment` | `appointment_status_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 13 | `user_account` | `appointment` | `booked_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 14 | `user_account` | `appointment` | `canceled_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 15 | `appointment` | `cancellation_request` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 16 | `doctor` | `cancellation_request` | `requested_by_doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 17 | `user_account` | `cancellation_request` | `decided_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 18 | `appointment` | `consultation_follow_up_case` | `appointment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 19 | `consultation` | `consultation_follow_up_case` | `consultation_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 20 | `user_account` | `consultation_follow_up_case` | `opened_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 21 | `user_account` | `consultation_follow_up_case` | `patient_choice_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 22 | `user_account` | `consultation_follow_up_case` | `decided_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 23 | `appointment` | `appointment_replacement` | `appointment_replacement_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 24 | `appointment` | `appointment_replacement` | `replaces_appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 25 | `consultation_follow_up_case` | `appointment_replacement` | `consultation_follow_up_case_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 26 | `appointment` | `payment_reference` | `appointment_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 27 | `service_booking` | `payment_reference` | `service_booking_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 28 | `payment_reference` | `payment_reference_item` | `payment_reference_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 29 | `appointment` | `payment_reference_item` | `appointment_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 30 | `service_request` | `payment_reference_item` | `service_request_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 31 | `payment_reference` | `payment_provider_event` | `payment_reference_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 32 | `user_account` | `payment_provider_event` | `resolved_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 33 | `payment_reference` | `online_payment` | `payment_reference_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 34 | `payment_provider_event` | `online_payment` | `payment_provider_event_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 35 | `appointment` | `refund_request` | `appointment_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 36 | `service_booking` | `refund_request` | `service_booking_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 37 | `consultation_follow_up_case` | `refund_request` | `consultation_follow_up_case_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 38 | `online_payment` | `refund_request` | `online_payment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 39 | `user_account` | `refund_request` | `created_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 40 | `appointment` | `guardian_access_grant` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 41 | `patient` | `guardian_access_grant` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 42 | `guardian` | `guardian_access_grant` | `guardian_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 43 | `user_account` | `guardian_access_grant` | `issued_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 44 | `patient` | `service_booking` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 45 | `walk_in_customer` | `service_booking` | `walk_in_customer_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 46 | `user_account` | `service_booking` | `booked_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 47 | `cancellation_policy` | `service_booking` | `cancellation_policy_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 48 | `user_account` | `service_booking` | `canceled_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |

### Panel 2: people and clinical records

Home tables (shown with attributes): `role`, `user_account`, `employee`, `doctor`, `patient`, `self_reported_health_entry`, `medical_record`, `patient_allergy`, `patient_condition`, `consultation`, `consultation_addendum`, `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`, `prescription_email_attempt`, `technician`, `technician_qualification`, `guardian`, `patient_guardian`.

Context tables (shown without attributes): `specialty`, `service`, `appointment`, `medication`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `role` | `user_account` | `role_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `user_account` | `employee` | `user_account_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 3 | `user_account` | `employee` | `registered_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 4 | `employee` | `doctor` | `doctor_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 5 | `specialty` | `doctor` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 6 | `specialty` | `doctor` | `identifier_specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 7 | `employee` | `technician` | `technician_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 8 | `technician` | `technician_qualification` | `technician_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 9 | `service` | `technician_qualification` | `service_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 10 | `specialty` | `technician_qualification` | `specialty_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 11 | `user_account` | `technician_qualification` | `granted_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `user_account` | `technician_qualification` | `revoked_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 13 | `user_account` | `patient` | `user_account_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 14 | `user_account` | `patient` | `registered_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 15 | `patient` | `self_reported_health_entry` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 16 | `user_account` | `self_reported_health_entry` | `reported_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 17 | `user_account` | `guardian` | `user_account_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 18 | `user_account` | `guardian` | `registered_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 19 | `patient` | `patient_guardian` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 20 | `guardian` | `patient_guardian` | `guardian_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 21 | `user_account` | `patient_guardian` | `linked_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 22 | `user_account` | `patient_guardian` | `unlinked_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 23 | `patient` | `medical_record` | `patient_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 24 | `medical_record` | `patient_allergy` | `medical_record_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 25 | `doctor` | `patient_allergy` | `recorded_by_doctor_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 26 | `user_account` | `patient_allergy` | `reported_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 27 | `patient_allergy` | `patient_allergy` | `supersedes_patient_allergy_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 28 | `medical_record` | `patient_condition` | `medical_record_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 29 | `doctor` | `patient_condition` | `recorded_by_doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 30 | `patient_condition` | `patient_condition` | `supersedes_patient_condition_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 31 | `appointment` | `consultation` | `appointment_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 32 | `doctor` | `consultation` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 33 | `medical_record` | `consultation` | `medical_record_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 34 | `consultation` | `consultation_addendum` | `consultation_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 35 | `doctor` | `consultation_addendum` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 36 | `consultation` | `consultation_prescription_entry` | `consultation_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 37 | `medication` | `consultation_prescription_entry` | `medication_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 38 | `consultation` | `prescription` | `consultation_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 39 | `prescription` | `prescription` | `supersedes_prescription_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 40 | `prescription` | `prescription_item` | `prescription_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 41 | `medication` | `prescription_item` | `medication_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 42 | `prescription` | `prescription_email_delivery` | `prescription_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 43 | `prescription_email_delivery` | `prescription_email_attempt` | `prescription_email_delivery_id` | exactly one (`\|\|`) | zero or more (`o{`) |

### Panel 3: catalogs and audit logs

Home tables (shown with attributes): `hospital_shift`, `specialty`, `consultation_room`, `service`, `specialty_service`, `medication`, `appointment_status_log`, `consultation_history_log`, `account_event_log`.

Context tables (shown without attributes): `appointment`, `appointment_status`, `cancellation_policy`, `user_account`, `patient`, `doctor`, `employee`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `specialty` | `specialty_service` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 2 | `service` | `specialty_service` | `service_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `appointment` | `appointment_status_log` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 4 | `appointment_status` | `appointment_status_log` | `old_status_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 5 | `appointment_status` | `appointment_status_log` | `new_status_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 6 | `specialty` | `appointment_status_log` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 7 | `cancellation_policy` | `appointment_status_log` | `cancellation_policy_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 8 | `user_account` | `appointment_status_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 9 | `user_account` | `consultation_history_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 10 | `appointment` | `consultation_history_log` | `appointment_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 11 | `patient` | `consultation_history_log` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 12 | `doctor` | `consultation_history_log` | `doctor_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 13 | `specialty` | `consultation_history_log` | `specialty_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 14 | `consultation_room` | `consultation_history_log` | `consultation_room_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 15 | `user_account` | `account_event_log` | `user_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 16 | `employee` | `account_event_log` | `employee_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 17 | `patient` | `account_event_log` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 18 | `user_account` | `account_event_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |

### Panel 4: service requests and fulfillment

Home tables (shown with attributes): `service_order`, `service_request`, `service_request_log`, `service_payment_incident`, `check_in`, `service_result`, `walk_in_customer`.

Context tables (shown without attributes): `guardian`, `user_account`, `consultation`, `service`, `appointment`, `service_booking`, `patient`, `hospital_shift`, `consultation_room`, `doctor`, `technician`, `payment_order`, `sale`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `guardian` | `walk_in_customer` | `guardian_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 2 | `user_account` | `walk_in_customer` | `registered_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `consultation` | `service_order` | `consultation_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 4 | `service` | `service_request` | `service_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 5 | `service_order` | `service_request` | `service_order_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 6 | `consultation` | `service_request` | `consultation_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 7 | `appointment` | `service_request` | `appointment_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 8 | `service_booking` | `service_request` | `service_booking_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 9 | `patient` | `service_request` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 10 | `walk_in_customer` | `service_request` | `walk_in_customer_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 11 | `user_account` | `service_request` | `requested_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 12 | `hospital_shift` | `service_request` | `scheduled_shift_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 13 | `consultation_room` | `service_request` | `scheduled_room_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 14 | `doctor` | `service_request` | `performed_by_doctor_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 15 | `technician` | `service_request` | `performed_by_technician_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 16 | `user_account` | `service_request` | `technician_assigned_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 17 | `appointment` | `check_in` | `appointment_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 18 | `service_request` | `check_in` | `service_request_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 19 | `user_account` | `check_in` | `checked_in_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 20 | `guardian` | `check_in` | `guardian_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 21 | `service_request` | `service_result` | `service_request_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 22 | `user_account` | `service_result` | `generated_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 23 | `service_request` | `service_request_log` | `service_request_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 24 | `user_account` | `service_request_log` | `actor_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 25 | `service_request` | `service_payment_incident` | `service_request_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 26 | `payment_order` | `service_payment_incident` | `payment_order_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 27 | `patient` | `service_payment_incident` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 28 | `walk_in_customer` | `service_payment_incident` | `walk_in_customer_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 29 | `user_account` | `service_payment_incident` | `recorded_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 30 | `user_account` | `service_payment_incident` | `reviewed_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 31 | `sale` | `service_payment_incident` | `settled_sale_id` | zero or one (`\|o`) | zero or more (`o{`) |

### Panel 5: payment orders and sales

Home tables (shown with attributes): `payment_order`, `payment_order_item`, `sale`, `sale_line`, `stock_movement`, `sale_incident`, `sale_void_request`.

Context tables (shown without attributes): `consultation`, `patient`, `service`, `medication`, `service_request`, `prescription_item`, `user_account`, `walk_in_customer`, `prescription`.

| # | Parent | Child | Foreign-key column | Parent end | Child end |
| --- | --- | --- | --- | --- | --- |
| 1 | `consultation` | `payment_order` | `consultation_id` | exactly one (`\|\|`) | zero or one (`o\|`) |
| 2 | `patient` | `payment_order` | `patient_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 3 | `payment_order` | `payment_order_item` | `payment_order_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 4 | `service` | `payment_order_item` | `service_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 5 | `medication` | `payment_order_item` | `medication_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 6 | `service_request` | `payment_order_item` | `service_request_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 7 | `prescription_item` | `payment_order_item` | `prescription_item_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 8 | `user_account` | `sale` | `cashier_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 9 | `patient` | `sale` | `patient_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 10 | `walk_in_customer` | `sale` | `walk_in_customer_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 11 | `payment_order` | `sale` | `payment_order_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 12 | `sale` | `sale_line` | `sale_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 13 | `medication` | `sale_line` | `medication_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 14 | `service` | `sale_line` | `service_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 15 | `service_request` | `sale_line` | `service_request_id` | zero or one (`\|o`) | zero or one (`o\|`) |
| 16 | `prescription` | `sale_line` | `prescription_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 17 | `user_account` | `sale_line` | `prescription_verified_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 18 | `medication` | `stock_movement` | `medication_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 19 | `sale_line` | `stock_movement` | `sale_line_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 20 | `user_account` | `stock_movement` | `created_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 21 | `sale` | `sale_incident` | `sale_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 22 | `user_account` | `sale_incident` | `reported_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 23 | `user_account` | `sale_incident` | `reviewed_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |
| 24 | `sale` | `sale_void_request` | `sale_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 25 | `user_account` | `sale_void_request` | `requested_by_account_id` | exactly one (`\|\|`) | zero or more (`o{`) |
| 26 | `user_account` | `sale_void_request` | `decided_by_account_id` | zero or one (`\|o`) | zero or more (`o{`) |

Coverage: 166 foreign keys in the dictionary, 166 relationships listed across the five panels (48 in er-logical-scheduling-payments, 43 in er-logical-people-clinical, 18 in er-logical-catalogs-audit, 31 in er-logical-service-fulfillment, 26 in er-logical-orders-sales).
<!-- er-relationships:end -->

## 4. Composite and multivalued attributes

The logical model shows composite attributes as separate columns and multivalued attributes as child tables, as crow's foot notation requires. This table keeps the conceptual attributes visible for the rubric.

| Conceptual attribute | Entity | Representation in the logical model | Reason |
| --- | --- | --- | --- |
| Full name (composite: given names, paternal surname, maternal surname) | Patient, employee, guardian, walk-in customer | Columns `first_name`, `last_name_paternal`, `last_name_maternal` | Atomic values (1NF); Mexican naming |
| Guardians (multivalued; each with name, birth date, and relationship to the child) | Patient (minor) | Entity `guardian` with its composite name, and link table `patient_guardian`, whose `relationship` belongs to the link; a walk-in minor names one accompanying guardian on `walk_in_customer`, with the relationship there | D-34; D-45; the shape allows several guardians per minor, which P-31 decides |
| Allergies (multivalued) | Medical record | Child table `patient_allergy`, with `source` separating clinician entries from the self-reported ones that the patient enters at registration or updates later | PRN-14; linked versions, never deleted (D-24); D-34; D-46; labeling P-32 |
| Previous conditions (multivalued) | Medical record | Child table `patient_condition` | PRN-14; linked versions (D-24) |
| Medications and treatments (multivalued) | Prescription | Child table `prescription_item` | S1 prescription fields |
| Patient age (derived) | Patient, prescription | Not stored in `patient`; calculated from `birth_date` at the relevant date; frozen as `patient_age_years` on the prescription at issuance | Historical documents must not change when time passes |
| Weight and height (per care episode) | Consultation | Columns `weight_kg`, `height_cm` on `consultation`; the record shows the latest values | Proposed relocation (IQ-04) |
| Weight and height (self-reported; multivalued: successive values) | Patient | Child table `self_reported_health_entry`, one insert-only row per entry, kept apart from measured values; the current self-reported value is the latest row | D-34; D-46; which value is shown beside a clinician value is P-32 |
| Contact method (exactly one: telephone or e-mail) | Walk-in customer, guardian recorded at a minor's in-person service | Columns `phone` and `contact_email`, exactly one present | D-45 |
| Technician qualifications (multivalued) | Technician | Child table `technician_qualification`, one service or one specialty per row | D-33; shape proposed (P-21) |
| Service results (multivalued: versions) | Service request | Child table `service_result`, one row per version | D-33; corrections and templates P-30 |
| Delivery attempts (multivalued, at most three) | Prescription e-mail delivery | Child table `prescription_email_attempt` | D-40 |
| Requested or performed services (multivalued) | Consultation, appointment booking, service-only booking | `service_request` rows with their origin; the consultation's rows hang from the `service_order` header | D-25; D-26; one record per service whatever its origin |
| Items to pay (multivalued) | Pending payment order | Child table `payment_order_item`, each line pointing to the prescription or service-order line it came from | D-25; the cashier reads only this table and its header (RN-31) |
| Items charged online (multivalued) | Payment reference | Child table `payment_reference_item` (consultation fee and services) | D-26; a service is charged in at most one reference (RN-33) |

## 5. Normalization notes

Every table has a single-column surrogate key except the composite uniqueness of line tables, so partial dependencies (2NF) can only arise on those; the notes below concentrate on atomicity (1NF), transitive dependencies (3NF), and the difference between a frozen historical fact and uncontrolled duplication.

| Entity | Key | Notable functional dependencies | 1NF | 2NF | 3NF | Snapshot versus duplication |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | patient → name parts, birth date, optional gender, CURP, contact, account and its link instant | Composite name split into atomic columns; allergies, conditions, and self-reported measurements moved to child tables; guardians moved to their own entity | Single-column key | Age and minority are never stored; the guardian's data depend on the guardian and the relationship on the link | Self-reported height and weight are insert-only rows of `self_reported_health_entry`, kept apart from each consultation's measurements (D-46; IQ-04) |
| `self_reported_health_entry` | `self_reported_health_entry_id` | entry → patient, height, weight, context, reporting account, instant | One entry is one row; height and weight are separate atomic columns | Single-column key | The current self-reported value of each measure is derived from the latest row and never stored on `patient` | Insert-only: an update adds a row and never overwrites an earlier value or a clinician measurement (D-46) |
| `guardian`, `patient_guardian` | `guardian_id`; link id; filtered unique active (`patient_id`, `guardian_id`) | guardian → name parts, birth date, gender, contact, account; link → relationship, state, actors, instants, end reason | A minor's guardians are rows, not a repeating group | Single-column keys | The relationship depends on the pair, so it lives on the link, not on the guardian or the patient | A guardian who also has a patient record is recorded independently; matching the two is P-31; ended links, including those ended by the automatic adult account linking (D-45), stay as history rows |
| `walk_in_customer` | `walk_in_customer_id` | customer → name parts, gender, birth date, contact, registering account, accompanying guardian and relationship | Composite name split into atomic columns; the contact method is two atomic columns, exactly one present | Single-column key | The relationship depends on the walk-in record, which names at most one accompanying guardian, so it lives on the record; the guardian's own data live in `guardian` | `service_request`, `service_booking`, `sale`, and `service_payment_incident` reference the record by key instead of copying the name (D-45); reuse by a returning customer and matching to a patient record are P-31 |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; child ids; (`medical_record_id`, `line_number`) on each child | record → blood type, allergy status; version → description, author, time, state, superseded version | Repeating groups became rows | Single-column keys | A description determines nothing else | Linked versions are deliberate clinical history (D-24), not duplication |
| `employee`, `doctor`, `technician`, `technician_qualification` | `employee_id`; `doctor_id` = `technician_id` = `employee_id`; qualification id with filtered unique active (`technician_id`, `service_id`, `specialty_id`) | employee → person data; doctor → license, specialty; technician → qualification note; qualification → service or specialty, state, actors | Atomic; qualifications are rows; exclusive-or service or specialty enforced by CHECK | Single-column keys | The specialty name lives in `specialty`; `doctor` holds only the id | The one-to-one extensions avoid null license or qualification columns for other employees; a technician's employee row has no account (D-33) |
| `role`, `user_account`, `account_event_log` | `role_id`; `user_account_id`; log id; unique `login_prefix`, `login_email`, and `institutional_login_id` | role → code, prefix; account → role, login identifier, hash, state, instants; event → type, values, actor, time | One login identifier column per channel, each atomic; events are rows | Single-column keys | The identifier's prefix is determined by the role and its specialty code by the doctor's specialty at issuance: both are copied into the identifier at creation as issuance facts validated once, never recomputed (D-27) | `institutional_login_id` is a frozen, immutable snapshot by rule (RN-43); `doctor.identifier_specialty_id` keeps the issuance specialty apart from the current `specialty_id`; the event log is insert-only history (RN-17) |
| `specialty`, `consultation_room`, `service`, `medication`, `hospital_shift` | own ids; unique shift code | id → name, current price, unit, active flag; medication → dispensing class, prescription requirement, antibiotic indicator; shift → local times and flags | Atomic | Single-column keys | Prices depend on the catalog id only; `requires_prescription` is determined by `dispensing_class` (D-49) and `crosses_midnight` by the shift times; both are kept with a CHECK that ties them (proposed) | Current values; `appointment` and `sale_line` freeze the price in force (PRN-05), a time-stamped fact rather than a transitive dependency |
| `schedule_block`, `doctor_unavailability` | own ids | block → doctor, weekday, local times, room, effective dates | Breaks are separate blocks, not a list inside one row | Single-column keys | Room referenced by id | Effective dates version the schedule without overwriting history |
| `appointment` | `appointment_id` | appointment → patient, doctor, interval, shift, status, deadline, frozen specialty, room, price, policy, cancellation group | Atomic; cancellation data is one optional group | Single-column key | `specialty_id`, `price`, and `cancellation_policy_id` are copies of the facts in force at booking and depend on the appointment, not on the doctor's current specialty; `hospital_shift_id` is determined by the start and the shift catalog and kept as a validated frozen fact (proposed) | Required by PRN-05 and by the audit log fields; `end_at` is derived from `start_at` (two hours, D-32) and kept with a CHECK for indexing; a free replacement freezes the price 0.00 (D-42/D-43) |
| `appointment_replacement` | `appointment_replacement_id` = `appointment_id` of the free appointment | replacement → original appointment, reason, case | Atomic | Single-column key | The case is determined by the original appointment, whose case is unique; it is kept as a validated reference because D-42 links the follow-up appointment to its case (cross-table rule) | One-to-one extension, like `doctor`, so that ordinary appointments carry no replacement columns; the number of replacements per original is open (P-34) |
| `consultation_follow_up_case` | `consultation_follow_up_case_id`; unique `appointment_id` | case → administrative reason, care provided, choice, state, administrator's decision | Choice and decision are optional column groups | Single-column key | The decision depends on the case; the refund amount and its execution live in `refund_request`; follow-up appointments reference the case from `appointment_replacement` | One case per appointment; no clinical content (D-42); the decision is written once; the state list is proposed (P-28) |
| `payment_reference`, `payment_reference_item`, `online_payment`, `payment_provider_event`, `service_booking` | own ids; unique appointment or booking on the reference and unique reference on the payment; unique `dedup_key`; unique `provider_transaction_id`; (`payment_reference_id`, `line_number`) | reference → appointment or booking, amount, validity, state; item → kind, charged document, amount; event → raw payload, three instants, match result, resolution; booking → patient or walk-in customer, channel, state, deadline, frozen service policy | Items are rows; the raw payload is one text attribute | Item attributes depend on the whole (reference, line) key | The reference amount equals the sum of its items and is stored as the frozen printed value; match result and resolution depend on the event; an online booking's deadline is derived from `created_at` (D-37) and kept with a CHECK | `provider_paid_at`, `received_at`, and `verified_at` are distinct facts (D-24); `online_payment` copies amount and times from the verified event as the snapshot that marked the appointment, booking, and services paid (D-26) |
| `refund_request` | `refund_request_id`; unique `operation_key`; unique follow-up case when present | request → amount, origin, state, evidence, case | Atomic | Single-column key | Amount depends on the request, not on the current policy | Entitlement is a computed snapshot with the D-24 rounding rule; 100% for an approved incomplete-consultation case (D-36; D-42) |
| `consultation`, `consultation_addendum` | `consultation_id`; unique `appointment_id` | consultation → instants, measurements, texts | Atomic; corrections are addendum rows | Single-column keys | `doctor_id` and `medical_record_id` are determined by the appointment and patient; kept as controlled redundancy guarded by a CHECK or trigger that they match | Weight and height per consultation (IQ-04) |
| `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`, `prescription_email_attempt` | working-entry id; `prescription_id`; unique `folio`; (`prescription_id`, `line_number`); delivery id with unique prescription; (`prescription_email_delivery_id`, `attempt_number`) | consultation entry → medication text and instructions; prescription → snapshots and texts; final item → medication text and instructions; delivery → recipient, idempotency key, schedule, state; attempt → instants, outcome, provider message or error | Medication entries, final items, and attempts are rows; one delivery is one row | Line and attempt attributes depend on their whole key; delivery attributes depend on one prescription | Catalog references are optional; the registered e-mail is copied only to the delivery row and does not determine the prescription; `attempt_count`, `first_attempt_at`, and `next_attempt_at` are a controlled summary of the attempt rows kept for the schedule check (D-40) | Working entries exist only while the consultation is in progress; doctor and patient snapshots are issuance facts; the recipient is frozen at closure (D-31); immutability and supersession remain PRN-14 |
| `sale`, `sale_line`, `stock_movement`, `sale_incident`, `sale_void_request` | `sale_id`; (`sale_id`, `line_number`); movement, incident, and void-request ids; filtered unique pending request per sale | sale → cashier, buyer, state, total; line → item, quantity, unit price, prescription verification; void request → requester, reason, evidence, state, decider | Exclusive-or columns (patient, walk-in customer, or buyer name; medication or service; hospital or external prescription) enforced by CHECK | Line attributes, including the verification evidence, depend on the whole line key | `total_amount` is derived from the lines; it is stored only at finalization as the frozen receipt value | `unit_price` and the evidence as read are frozen; `medication.stock_quantity` is a controlled derived balance reconciled against movements; a void decision is written once (D-38) |
| `service_order`, `service_request`, `service_request_log`, `service_payment_incident` | `service_order_id`; `service_request_id`; log and incident ids; unique `consultation_id` on the order; unique request on the incident | request → service, origin, related document, patient or walk-in customer, frozen name and price, payment timing, three states, interval and shift, performer and assignment, times; log entry → aspect, values, actor, time | One row per service unit; the three states are separate atomic columns (RN-39); history is rows, not a list | Single-column keys | Payment and fulfillment states depend on the request only; the performer is determined by the technician assignment or the doctor's record, not by the service; `scheduled_end_at` is derived from the start (one hour, D-32) and kept with a CHECK | `service_name_snapshot` and `unit_price` are request-time facts (RN-33); the log is insert-only history (RN-17); the incident freezes the amount due (RN-32) |
| `payment_order`, `payment_order_item` | `payment_order_id`; unique `folio`; unique `consultation_id`; (`payment_order_id`, `line_number`) | order → patient, state, total, instants; line → item, quantity, unit price, origin line | Exclusive-or columns (service or medication) enforced by CHECK | Line attributes depend on the whole line key | `patient_name_snapshot` and `unit_price` are issuance facts that depend on the order, not on the current patient or catalog rows | Frozen for the cashier's document (D-25); the sale freezes its own lines again at collection, so a later catalog change alters neither |
| `check_in`, `service_result` | ids; unique appointment or request on the check-in; (`service_request_id`, `version_number`) | check-in → target, receptionist, instant, guardian present; result → version, template, document, graph data, generation | Exclusive-or target columns enforced by CHECK; graph data is one text attribute | Result attributes depend on the whole (request, version) key | A check-in determines nothing about the appointment or request it records; the D-43 window and the D-48 generation point are rules checked against the frozen start, not stored values | Insert-only check-ins; result versions are kept, never overwritten (P-30) |
| `appointment_status_log`, `consultation_history_log` | log ids | entry → snapshot fields | Atomic | Single-column keys | Deliberately denormalized to the field lists the source requires | Insert-only snapshots; recomputing them from current rows would change history |

### Planned views and functions (proposed names for the second assessment)

Names come from the project plan and are not implemented; definitions belong to M3. Views: `vw_doctor_schedule` (a doctor's agenda from blocks, unavailability, and two-hour appointments), `vw_patient_appointments` (a patient's appointments with status and payment state, and those of linked minors for a guardian until the minor's adult account is linked, D-34/D-45), `vw_appointment_payment_status` (payment and refund state for the online workflow, never granted to the cashier), `vw_reception_follow_up_queue` (paid appointments past their end with no recorded outcome, D-24, and consultations past their start + 15 minutes without a check-in, for which reception records the no-show, D-43), and `vw_administrator_review_queue` (pending incomplete-consultation refund requests, sale void requests, and the incidents reviewed under D-24/D-26, which is the whole review scope of D-47). Functions: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)` (consultation or service bands, D-37), `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)` (four-slot starts that fit within the morning or afternoon shift, D-32), and `fn_sale_total(sale_id)`; every function receives its reference instant explicitly instead of reading the clock.

## 6. Deferred tables

Not modeled in this milestone because they depend on the stack or on later decisions: `user_session` (server sessions), `schema_migration` (applied-version ledger), `operation_request` (durable operation identifiers for retries), and `slot_reservation` (one row per occupied 30-minute slot, so that filtered unique indexes would reject overlapping multi-slot consultations and services by doctor, room, patient, and technician; until then the booking procedures reject overlapping intervals under the resource lock, proposed, D-32). The research note `12-prescription-medicines-mexico.md` suggests a separate `prescription_check` table (one row per prescription presented in a sale, with a retention number from a sequence); this version keeps the verification evidence on `sale_line` instead and defers that table until P-08 decides the evidence form. The account event log that an earlier version listed as optional was added on 2026-10-18 as `account_event_log` (D-27). Not modeled at all in this version: a separate reconciliation table (covered by the match result in `payment_provider_event`), medication batches (P-08; expiration dates are excluded by D-38), the money and stock effect of an approved sale void (P-07), rooms and equipment for scheduled services (P-24), technician availability and working schedules (P-21), result templates (P-30), and a stored notification for a former minor without an account, which is derived and shown when a service or a consultation is booked (D-34; D-45).

## 7. Institutional identifier generation (D-27)

Staff login identifiers are built by the account-creation procedure (`usp_create_staff_account`, proposed name) inside the same transaction that inserts the `user_account`, `employee`, and, for doctors, `doctor` rows, and the `account_event_log` entries for creation and issuance. The physical design uses one SQL Server sequence per role, which gives concurrency-safe, never-reused numbers without a counter table:

| Sequence | Used for | Definition (proposed) |
| --- | --- | --- |
| `seq_login_doctor` | Every doctor, whatever the specialty | `AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE` |
| `seq_login_administrator` | Administrators | same |
| `seq_login_receptionist` | Receptionists | same |
| `seq_login_cashier` | Cashiers | same |

Construction: `prefix + '-' + [specialty code + '-'] + RIGHT('00000' + CAST(NEXT VALUE FOR <sequence> AS varchar(5)), 5)`, where the prefix comes from `role.login_prefix` and the specialty code from `specialty.institutional_code` of the doctor's primary specialty at issuance, also stored in `doctor.identifier_specialty_id`. `NEXT VALUE FOR` is never rolled back, so an aborted creation leaves a gap and never a reused number; gaps are allowed, as with folios. Reaching `MAXVALUE` is an operational decision, not an automatic restart. The procedure also checks the registrar's role against the role being created before any sequence value is taken (D-35): a receptionist may create doctor, receptionist, and cashier accounts and never an administrator account; the administrator may create receptionist accounts only; how administrator accounts are created, including the first one provisioned by the deployment, is open (P-02). Technicians are registered by reception through `usp_register_technician` (proposed name), which inserts the `employee` and `technician` rows without an account, takes no sequence value, and issues no institutional identifier (D-33). Deactivation (`usp_deactivate_account`, proposed name, and its counterpart for records without an account) accepts a receptionist for patient, doctor, cashier, and technician records or accounts and the administrator for receptionist accounts only; reactivation accepts a receptionist for patient, doctor, cashier, and technician records or accounts and the administrator for receptionist accounts only (D-47); no role changes a role (P-02). Every one of these events is written to `account_event_log` (D-35; D-47). Validation layers: the `CHECK` on `institutional_login_id` enforces the four shapes with `LIKE` patterns; the filtered unique index enforces uniqueness among staff; the procedure verifies that the prefix matches the account's role and that the specialty code exists and is active; the trigger `trg_user_account_login_identifier` (proposed) rejects any `UPDATE` of the column and writes an `identifier_change_rejected` event. Login compares the uppercase-normalized input with the stored canonical value. None of this is implemented; it is the physical design the dictionary assumes.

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

Login identity for every person who signs in. Each account has exactly one role (proposed, P-02); patients registered by reception, minors, and guardians without an account have no account (D-34), and technicians and walk-in service customers never have one (D-33; D-45). Patients, and guardians with an account, sign in with `login_email` under the patient role; doctors, administrators, receptionists, and cashiers sign in with `institutional_login_id`, generated by the system as section 7 describes (D-27). The identifier is issued in the same transaction that creates the account, so the account keeps no separate issuance instant: `created_at` records the creation, and the `identifier_issued` event in `account_event_log` records the issuance with its `logged_at`. `user_account_id` is the internal key used by every relationship, audit record, and authentication event; the formatted identifier is a login name only (RN-44). Accounts are never deleted: deactivation and reactivation are recorded here and in `account_event_log` with the actors D-35 and D-47 allow (section 7), and the identifier survives both (RN-43).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Surrogate key |
| role_id | tinyint | no | | FK → role.role_id | | Role of the account; changes are audited (proposed) |
| login_email | nvarchar(254) | yes | | | UQ uq_user_account_login_email filtered where not null; CK exactly one of login_email, institutional_login_id is present | Patient login identifier (D-27; RN-40): the registered e-mail, stored trimmed and lowercase and compared in that form; null for staff accounts, whose e-mail is contact data in employee; distinct from patient.contact_email |
| institutional_login_id | varchar(20) | yes | | | UQ uq_user_account_institutional_login_id filtered where not null; CK institutional_login_id LIKE 'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'ADM-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'CAJ-[0-9][0-9][0-9][0-9][0-9]'; prefix = role.login_prefix and doctor code present in specialty.institutional_code, enforced by usp_create_staff_account; UPDATE rejected and logged by trg_user_account_login_identifier | Staff login name generated by the system at account creation from the role sequence (RN-42), for example DOC-CAR-00027, ADM-00003, REC-00018, CAJ-00007; uppercase canonical form, 13 characters today, length 20 leaves room for catalog evolution; unique across staff, immutable, never reused, kept after deactivation (RN-43); null for patients; a username, never a password, token, or key (D-27) |
| password_hash | varchar(255) | no | | | | Password hash produced by the algorithm chosen in the technical design; never plaintext (RNF-06) |
| is_active | bit | no | 1 | | | Active, or deactivated; deactivated accounts cannot sign in; accounts are never deleted and keep their identifier (RN-43) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| deactivated_at | datetime2(3) | yes | | | CK deactivated_at is null or deactivated_at >= created_at | Last deactivation instant in UTC; the event log keeps every earlier one |
| reactivated_at | datetime2(3) | yes | | | CK reactivated_at is null or (deactivated_at is not null and reactivated_at >= deactivated_at) | Last reactivation instant in UTC; the same account and identifier come back (RN-43) |

### employee

Hospital staff member (doctor, receptionist, cashier, administrator, or technician) with the employee data the source lists. Every employee has exactly one account except technicians, who are managed staff records without an application account (D-33); `technician` extends the row as `doctor` does.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK | | Surrogate key |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_employee_user_account filtered where user_account_id is not null; cross-table rule: null exactly when a technician row exists, enforced by usp_register_technician and usp_create_staff_account | Login account of the employee; null only for technicians, who have no account (D-33) |
| employee_number | varchar(20) | no | | | UQ uq_employee_number | Employee number printed on staff records; doctors cannot change it (RN-12) |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| curp | char(18) | no | | | UQ uq_employee_curp; CK format pattern | CURP; format validation only |
| hire_date | date | no | | | CK hire_date <= cast(SYSUTCDATETIME() as date) | Hire date |
| contact_email | nvarchar(254) | yes | | | | Contact email; never a login identifier, staff sign in with the institutional identifier (D-27) |
| phone | varchar(20) | yes | | | | Contact phone |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | CK registered_by_account_id is null or registered_by_account_id <> user_account_id | Account that registered the employee (RN-11; RN-15): a receptionist for doctors, receptionists, technicians, and cashiers, or the administrator for receptionists only (D-35), which the registration procedures enforce; never the employee's own account; null only for the initial administrator provisioned by the deployment (proposed; administrator accounts P-02) |
| is_active | bit | no | 1 | | | Inactive employees keep their history; records are never deleted; for a technician this flag is the record's state, which reception deactivates and reactivates (D-35) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Registration instant in UTC |

### doctor

One-to-one extension of employee for doctors: professional license and the single active specialty (RN-13). Sensitive fields are read-only for the doctor (RN-12; D-24).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_id | int | no | | PK, FK → employee.employee_id | | Same value as the employee key; one doctor row per doctor employee |
| professional_license | varchar(20) | no | | | UQ uq_doctor_license | Professional license number (cédula) printed on prescriptions |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Current specialty; exactly one at a time (RN-13); changes must not invalidate future appointments (PRN-05); a change keeps the institutional identifier and is audited (RN-43/RN-44) |
| identifier_specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty whose institutional code was placed in the doctor's login identifier at issuance; written once and never updated, so the identifier is never parsed to recover it (D-27; RN-43) |
| is_active | bit | no | 1 | | | Inactive doctors receive no new bookings |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### technician

One-to-one extension of employee for technicians (D-33): a managed staff record that performs additional services, never an application account and never a sixth role (D-01). The employee row has no account and the technician receives no institutional login identifier (section 7). Reception registers, deactivates, and reactivates the record (D-35); assigning a technician to a service records the technician as its performer (`service_request`), and qualifications are rows of `technician_qualification`.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| technician_id | int | no | | PK, FK → employee.employee_id | Cross-table rule: employee.user_account_id is null | Same value as the employee key; one technician row per technician employee |
| qualification_note | nvarchar(300) | yes | | | | Free-text summary of training or certification shown in the staff record (proposed; qualification model P-21) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### technician_qualification

Service or specialty a technician is qualified to perform (D-33: reception assigns an available technician qualified for the service or specialty). Each row names exactly one service or one specialty; the shape, who maintains it, and how availability is recorded remain open (proposed, P-21). Rows are deactivated, never deleted.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| technician_qualification_id | int | no | identity | PK | | Surrogate key |
| technician_id | int | no | | FK → technician.technician_id | UQ uq_technician_qualification_active filtered (technician_id, service_id, specialty_id) where is_active = 1 | Qualified technician |
| service_id | smallint | yes | | FK → service.service_id | CK exactly one of service_id, specialty_id is present | Service the technician may perform, when the qualification is per service |
| specialty_id | smallint | yes | | FK → specialty.specialty_id | | Specialty whose services the technician may perform, when the qualification is per specialty |
| is_active | bit | no | 1 | | | 0 when the qualification was withdrawn; the row is kept |
| granted_by_account_id | int | no | | FK → user_account.user_account_id | | Account that recorded the qualification; reception in this proposal (P-21) |
| granted_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| revoked_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when is_active = 0 | Account that withdrew the qualification |
| revoked_at | datetime2(3) | yes | | | CK present when is_active = 0; CK revoked_at >= granted_at | Withdrawal instant in UTC |

### patient

Person who receives care, adult or minor (D-34). Holds the composite name, birth date, optional gender, identity, and contact data, and the optional login account; self-reported height and weight are rows of `self_reported_health_entry` (D-46). Adult registration requires only name, birth date, e-mail, and password, the last two in `user_account`; every other personal column is optional, and any further required field is open in P-09. A new adult who wants a consultation registers on the website and books from that account (D-45). A minor's record has no account and no e-mail; its guardians are linked through `patient_guardian`, and until the minor's own adult account is linked a guardian may view all information about the minor (D-45). Minority is derived from `birth_date`, and the persistent notice for a former minor without an account is derived (age 18 or more, no account, a guardian link) rather than stored; it is shown when a service or a consultation is booked (D-45). When that person creates their adult account through the linked-minor flow, the system links it to this record and history and ends every active guardian link and the guardian's access in the same operation, with no guardian verification step (D-45); matching an adult account to a record outside that flow is open (P-31). Records are never deleted; reception deactivates and reactivates them (D-35).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Surrogate key; also the identifier printed on documents |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Login account (patient role); null for a minor, for a person registered by reception without an account, and for a former minor until their own adult account is linked (D-34; D-45) |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name required by D-34 |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname; part of the composite name |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname; part of the composite name |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Birth date, required (D-34); age and minority are derived at the relevant date and never stored here |
| gender | varchar(20) | yes | | | CK gender is null or in the value list to be fixed in P-09 | Gender as recorded, the same attribute that D-45 names for walk-in customers and guardians; not required by D-34; value list and length open (P-09); replaces the earlier proposed sex column, since S1 names neither |
| curp | char(18) | yes | | | UQ uq_patient_curp filtered where not null; CK format pattern | CURP; optional, not required by D-34 (P-09); format validation only, not identity verification |
| contact_email | nvarchar(254) | yes | | | | Contact email; distinct from user_account.login_email, which is the patient's login identifier (D-27); a minor's record has none, and whether a guardian receives a minor's documents is P-31 |
| phone | varchar(20) | yes | | | | Contact phone; optional (D-34) |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that registered the record: a receptionist (D-35), or a guardian's account creating a minor's record if P-31 allows it; null for self-registration |
| account_linked_at | datetime2(3) | yes | | | CK account_linked_at is null or user_account_id is not null | Instant the former minor's own adult account was linked automatically to this existing record and history, in the same transaction that ends every active guardian link with end_reason adult_account_linked and writes the adult_account_linked event; no guardian verification step (D-45); null for records created with their account |
| is_active | bit | no | 1 | | | Inactive patients cannot book; records are never deleted; reception deactivates and reactivates them (D-35); the effect on pending bookings and linked minors is P-02 |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Registration instant in UTC |

### self_reported_health_entry

Insert-only log of the height and weight a patient reports about themself (D-34; D-46): one row per entry made at adult registration or in a later update of the patient's data. A new entry never overwrites or deletes an earlier one, and the current self-reported value of each measure is the latest row that carries it, derived and never stored. These values stay distinct from the heights and weights a doctor measures in a consultation (`consultation`, D-30), which a patient's edit never changes; self-reported allergies are versioned rows of `patient_allergy` with source self_reported. How each source is labeled for the patient and the doctor and which value is shown as current beside a clinician value are open (P-32). Insert and select only; no application role updates or deletes rows.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| self_reported_health_entry_id | bigint | no | identity | PK | | Surrogate key |
| patient_id | int | no | | FK → patient.patient_id | | Patient the values describe |
| height_cm | decimal(5,1) | yes | | | CK height_cm is null or height_cm > 0; CK at least one of height_cm, weight_kg is present | Height the patient reported, in centimeters; null when the entry reports only the weight |
| weight_kg | decimal(5,2) | yes | | | CK weight_kg is null or weight_kg > 0 | Weight the patient reported, in kilograms; null when the entry reports only the height |
| entry_context | varchar(16) | no | | | CK entry_context in (registration, profile_update) | Whether the value was entered at adult registration (D-34) or in a later update of the patient's data (D-46) |
| reported_by_account_id | int | no | | FK → user_account.user_account_id | | Account that entered the value: the patient's own under D-46; whether a guardian may enter values for a linked minor is open (P-32) |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() | | | Entry instant in UTC |

### guardian

Guardian of one or more minors (D-34): name and date of birth as recorded for the minor, and the guardian's own account when there is one. A guardian with an account signs in with the patient role and manages and books for linked minors; until a linked minor's own adult account is linked, the guardian may view all information about that minor, and afterwards none (D-45). A guardian without an account takes part in person only. When a guardian is present at a minor's in-person service, reception records the guardian's name, gender, date of birth, relationship to the minor, and one contact method, as a record and never an account (D-45); the relationship is stored on `walk_in_customer` or on the `patient_guardian` link. No identity or relationship verification is defined for the academic simulation (IQ-02). Who creates guardian records in other cases, multiple guardians, and how a guardian is matched to their own patient record are open (P-31); the gender value list is open (P-09).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_id | int | no | identity | PK | | Surrogate key |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_guardian_user_account filtered where not null | Guardian's own account (patient role), when the guardian has one (D-34); null for a guardian without an account |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Guardian's date of birth (D-34) |
| gender | varchar(20) | yes | | | CK gender is null or in the value list to be fixed in P-09; cross-table rule: present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45) | Guardian's gender as recorded (D-45); value list open (P-09) |
| contact_email | nvarchar(254) | yes | | | Cross-table rule: exactly one of phone, contact_email is present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45) | Contact e-mail; contact data only, never a login identifier; a guardian with an account signs in with user_account.login_email |
| phone | varchar(20) | yes | | | | Contact telephone (D-45) |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that recorded the guardian: a receptionist for a guardian present at a minor's in-person service (D-45), or the guardian's own account; who may do it in other cases is P-31 |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### patient_guardian

Link between a minor's patient record and a guardian, with the guardian's relationship to the child (D-34). A guardian with an account manages and books for the minors linked here while the link is active and may view all information about them (D-45). Unlinking only ends the link: the patient record and medical history are never deleted. When the former minor creates their own adult account through the linked-minor flow, the system links it to the existing record and history and ends every active link in the same operation, with end_reason adult_account_linked and no unlinking account; the guardian's access stops and no guardian approval is requested (D-45). Each new link is a new row, so ended links remain as history. Whether a minor may have several guardians and who may create or end a link are open (P-31).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_guardian_id | int | no | identity | PK | | Surrogate key |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_patient_guardian_active filtered (patient_id, guardian_id) where is_active = 1 | Minor's patient record |
| guardian_id | int | no | | FK → guardian.guardian_id | | Linked guardian |
| relationship | nvarchar(40) | no | | | | Guardian's relationship to the child as recorded (D-34) |
| is_active | bit | no | 1 | | | 1 while the guardian may act for the minor |
| linked_at | datetime2(3) | no | SYSUTCDATETIME() | | | Link instant in UTC |
| linked_by_account_id | int | no | | FK → user_account.user_account_id | | Account that created the link; who may do it is P-31 |
| unlinked_at | datetime2(3) | yes | | | CK present when is_active = 0; CK unlinked_at >= linked_at | Instant the link ended |
| unlinked_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that ended the link; null when the system ended it because the former minor's own adult account was linked (D-45) |
| end_reason | varchar(24) | yes | | | CK end_reason in (unlinked, adult_account_linked); CK present when is_active = 0 | Why the link ended: an unlinking, or the automatic linking of the former minor's own adult account (D-34; D-45) |

### walk_in_customer

Basic record of an in-person service customer who has no patient account (D-45): name, gender, date of birth, and exactly one contact method, telephone or e-mail, recorded by reception; no account is created and the record grants no access. For a minor receiving an in-person service with a guardian present, the record names the guardian, whose own data live in `guardian`, and the guardian's relationship to the minor. Service requests, same-day service bookings made by reception, sales, and unpaid-service incidents reference this record by key instead of copying the customer's name. No identity or relationship verification is defined for the academic simulation (IQ-02). Whether a returning customer reuses a record, how a record is matched to a patient record or account, and whether a minor may be served without a guardian present are open (P-31); the gender value list is open (P-09).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| walk_in_customer_id | int | no | identity | PK | | Surrogate key |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name (D-45) |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| gender | varchar(20) | no | | | CK gender in the value list to be fixed in P-09 | Gender as recorded (D-45); value list open (P-09) |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Date of birth (D-45); minority is derived from it at the service date |
| phone | varchar(20) | yes | | | CK exactly one of phone, contact_email is present | Contact telephone, when that is the contact method given (D-45) |
| contact_email | nvarchar(254) | yes | | | | Contact e-mail, when that is the contact method given (D-45); never a login identifier |
| guardian_id | int | yes | | FK → guardian.guardian_id | CK guardian_id and guardian_relationship are both present or both null | Guardian present with a minor customer, recorded by reception (D-45); whether a minor may be served without one is P-31 |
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
| is_active | bit | no | 1 | | | Inactive specialties are hidden from booking but keep their history |

### consultation_room

Physical room where consultations take place; assigned through the doctor's schedule blocks and frozen on each appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_room_id | smallint | no | identity | PK | | Surrogate key |
| code | varchar(10) | no | | | UQ uq_consultation_room_code | Short room code printed on documents |
| name | nvarchar(60) | no | | | | Descriptive room name |
| floor | smallint | yes | | | | Floor or level where the room is located; optional, printed with the room on the confirmation document (proposed) |
| is_active | bit | no | 1 | | | Inactive rooms cannot be scheduled |

### service

Additional hospital service sold by the cashier, distinct from consultations and medications; at least three are required (RN-18). General services appear in every consultation's catalog; specialty services appear through `specialty_service` (D-25; D-26). The administrator maintains every column (RN-38); the catalog adopted by D-26 is listed in `03-business-rules.md`. Every service lasts one hour, two 30-minute slots, in any shift (D-32), and the patient checks in with reception before it is performed (D-33).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(80) | no | | | UQ uq_service_name | Service name shown in Spanish |
| price | decimal(12,2) | no | | | CK price > 0 | Current price in MXN, strictly positive (proposed, §1); frozen on each payment-order line and sale line; for Servicio personalizado the configured value is MXN 100.00 (D-39) |
| scope | varchar(10) | no | general | | CK scope in (general, specialty) | general: offered in every consultation and to walk-in customers; specialty: offered through the specialties linked in specialty_service (D-25; PRN-15); walk-in eligibility of specialty services is P-19 |
| description | nvarchar(300) | yes | | | | Description shown in the catalog and on documents (RN-38) |
| is_online_bookable | bit | no | 0 | | CK is_online_bookable = 0 when is_custom = 1 | 1 when a patient may add it to a booking or book it alone online (RN-35); never for the custom service (RN-37) |
| requires_scheduling | bit | no | 0 | | | 1 when the service needs a date and time before fulfillment; the duration is one hour on the 30-minute grid (D-32); rooms and equipment remain P-24 |
| payment_before_fulfillment | bit | no | 1 | | | 1 when payment precedes fulfillment; 0 when it may be performed in the room and collected afterwards (D-26) |
| requires_prescription | bit | no | 0 | | | 1 when the service administers or supplies a medication that requires a prescription; a valid prescription is verified before fulfillment (RN-36) |
| is_custom | bit | no | 0 | | UQ uq_service_custom filtered (is_custom) where is_custom = 1 | 1 only for the row shown as Servicio personalizado; exactly one such row; its centrally configured fixed price is MXN 100.00 (D-39; RN-37), frozen per use; who may change it later is P-02 |
| is_active | bit | no | 1 | | | Inactive services cannot be requested, booked, or sold |

### specialty_service

Link between a specialty and the specialty-scoped services its doctors may indicate during a consultation (D-25). The rows load the academic catalog adopted by D-26, which resolved P-20 and superseded the candidate catalog of PRN-15; general services need no row.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK | | Surrogate key |
| specialty_id | smallint | no | | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Specialty whose doctors may indicate the service |
| service_id | smallint | no | | FK → service.service_id | Cross-table rule: service.scope = specialty, enforced by the maintenance procedure | Specialty-scoped service offered |
| is_active | bit | no | 1 | | | Inactive links hide the service from that specialty's consultation catalog |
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

Fixed catalog of the three hospital shifts in local time (D-32): morning 07:00–14:00, afternoon 14:00–21:00, and night 21:00–07:00 of the following day. Consultations are scheduled only in the morning and afternoon shifts and fit entirely within one of them; services may be scheduled in any shift, and a night service may cross midnight only inside the night window. The cash desk operates 24 hours but sells only medications at night; a night service exists only when booked and paid online in advance (D-44), and how a service line still unpaid when the night begins is settled is open (P-26). Rows are seeded once; the row count is exempt from ten records (IQ-06).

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
| cash_desk_sells_services | bit | no | | | | 0 for the night shift, when the cash desk sells only medications and collects no service line (D-32; D-44; RN-50); unpaid service lines at night are P-26 |

### schedule_block

Weekly working block of a doctor: weekday, local start and end on the 30-minute grid, room, and effective dates (PRN-07). Breaks are simply gaps between blocks; appointments must fall inside a block (RN-04). Consultations are scheduled only in the morning and afternoon shifts (D-32); how working blocks align with the shifts and how breaks are represented remain open (P-03), so no shift constraint is placed on the block.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| schedule_block_id | int | no | identity | PK | | Surrogate key |
| doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who works the block |
| weekday | tinyint | no | | | CK weekday between 1 and 7 | Day of week, 1 = Monday … 7 = Sunday |
| start_local | time(0) | no | | | CK start_local < end_local; CK minutes in (0, 30) | Block start in hospital local time |
| end_local | time(0) | no | | | CK minutes in (0, 30) | Block end in hospital local time, exclusive; blocks do not cross midnight |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | | Room used during the block |
| effective_from | date | no | | | | First date the block applies |
| effective_to | date | yes | | | CK effective_to is null or effective_to >= effective_from | Last date the block applies; null while open-ended |
| created_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist or administrator who created the block (P-02) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### doctor_unavailability

Dated interval during which a doctor is not available despite the weekly blocks (proposed, PRN-07). Existing appointments inside the interval must be resolved through cancellation first.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_unavailability_id | int | no | identity | PK | | Surrogate key |
| doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who is unavailable |
| start_at | datetime2(3) | no | | | CK start_at < end_at | Interval start in UTC |
| end_at | datetime2(3) | no | | | | Interval end in UTC, exclusive |
| reason | nvarchar(200) | yes | | | | Optional reason |
| created_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist or administrator who recorded it |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### appointment_status

Fixed catalog of the seven appointment statuses with the numbering of the source (RN-09).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_id | tinyint | no | | PK | CK appointment_status_id between 1 and 7 | Source number of the status |
| name_es | nvarchar(60) | no | | | UQ uq_appointment_status_name_es | Status name as written in the source |
| is_terminal | bit | no | | | | 1 for statuses 3 to 7, which allow no further transition |

### cancellation_policy

Versioned refund policy for consultations (RN-07) and for services (D-37): thresholds in hours before the frozen start and the percentages they grant. Seeded versions: consultations 48 and 24 hours with 100, 50, and 0% (RN-07), and services 24 and 8 hours with 100, 50, and 0% (D-37). The version in force is frozen on each appointment and each service booking (PRN-05); an administrator-approved refund for an incomplete consultation is 100% and takes precedence over the bands (D-36; D-42); the service bands are confirmed by D-44. The row count is exempt from ten records (IQ-06).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(60) | no | | | UQ uq_cancellation_policy_name | Version name shown on the confirmation document |
| applies_to | varchar(12) | no | | | CK applies_to in (consultation, service); UQ uq_cancellation_policy_current filtered (applies_to) where effective_to is null | Whether the version governs consultations or services (D-37); one current version per kind |
| full_refund_min_hours | smallint | no | | | CK full_refund_min_hours > half_refund_min_hours | Minimum hours before start for the full percentage: 48 for consultations, 24 for services |
| half_refund_min_hours | smallint | no | | | CK half_refund_min_hours > 0 | Minimum hours before start for the partial percentage: 24 for consultations, 8 for services |
| full_refund_percent | decimal(5,2) | no | 100.00 | | CK between 0 and 100 | Percentage when the full threshold is met |
| half_refund_percent | decimal(5,2) | no | 50.00 | | CK between 0 and 100 | Percentage between the two thresholds |
| late_refund_percent | decimal(5,2) | no | 0.00 | | CK between 0 and 100 | Percentage below the partial threshold, before the start |
| effective_from | date | no | | | | First booking date the version applies to |
| effective_to | date | yes | | | CK effective_to is null or effective_to >= effective_from | Last booking date; null while current |

### appointment

Consultation appointment with the data frozen at booking (PRN-05), its status (RN-09), the inclusive payment deadline (D-24), and the cancellation record. It lasts two hours, four 30-minute slots, entirely within the morning or afternoon shift (D-32). Filtered unique indexes over active statuses 1 and 2 enforce RN-02, RN-03 with PRN-08, PRN-01, and the proposed PRN-13 for identical starts; because an appointment spans four slots, the booking procedure also rejects overlapping intervals for the same doctor, room, and patient under the resource lock (proposed). Reception records the check-in from 15 minutes before to 15 minutes after the frozen start (D-43; `check_in`); when no check-in exists by start + 15 minutes, reception records status 7 (No-show), a recorded action that is never inferred automatically and gives no refund (D-24; D-43). A free replacement consultation appointment after a no-show (D-43), or a free follow-up appointment after an incomplete consultation (D-42), is a new row with price 0.00 and an `appointment_replacement` row naming the original, and it is never charged. How such an appointment enters the seven statuses, who books a no-show replacement and within which limits, and how many replacements one original allows are open (P-34). A consultation that cannot be completed keeps the seven statuses and opens a `consultation_follow_up_case` (D-36; D-42; P-28).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_appointment_folio | Appointment reference number printed on the confirmation document; unique, gaps allowed |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_appointment_patient_doctor_active filtered (patient_id, doctor_id) where appointment_status_id in (1, 2); UQ uq_appointment_patient_start_active filtered (patient_id, start_at) where appointment_status_id in (1, 2), PRN-13 proposed | Patient who attends |
| doctor_id | int | no | | FK → doctor.doctor_id | UQ uq_appointment_doctor_start_active filtered (doctor_id, start_at) where appointment_status_id in (1, 2) | Doctor who attends; one active appointment per slot (RN-02) |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty frozen at booking |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | UQ uq_appointment_room_start_active filtered (consultation_room_id, start_at) where appointment_status_id in (1, 2), PRN-01 proposed | Room frozen at booking |
| hospital_shift_id | tinyint | no | | FK → hospital_shift.hospital_shift_id | Cross-table rule: the shift allows consultations and contains the whole interval in local time, enforced by the booking procedure | Shift that contains the consultation, frozen at booking as a validated fact (proposed; D-32) |
| cancellation_policy_id | smallint | no | | FK → cancellation_policy.cancellation_policy_id | Cross-table rule: applies_to = consultation | Consultation policy version frozen at booking |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id | | Current status 1–7; transitions follow the guards table in `03-business-rules.md` |
| start_at | datetime2(3) | no | | | CK minutes in (0, 30) and seconds = 0 | Start in UTC on the 30-minute grid; in local time from 07:00 to 12:00 or from 14:00 to 19:00, so that the consultation fits within one shift (D-32), checked by the booking procedure |
| end_at | datetime2(3) | no | | | CK end_at = dateadd(minute, 120, start_at) | End in UTC, exclusive: two hours, four slots, after the start (D-32) |
| price | decimal(12,2) | no | | | CK price >= 0; cross-table rule: price = 0 exactly when an appointment_replacement row exists for the appointment, enforced by the booking procedure | Consultation price frozen at booking (RN-19); 0.00 for a free replacement or follow-up appointment, which is never charged (D-42/D-43) |
| payment_deadline_at | datetime2(3) | yes | | | CK payment_deadline_at is null or payment_deadline_at = dateadd(hour, 8, created_at); cross-table rule: present unless an appointment_replacement row exists for the appointment | Payment deadline; a verified payment is accepted while now <= deadline (RN-06; D-24); whether a deadline applies to a free replacement appointment is P-34 |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | | Account that booked: the patient, a guardian's account for a linked minor (D-34), or the receptionist acting on the patient's behalf; reception for a follow-up appointment (D-42); who books a no-show replacement is P-34 |
| canceled_at | datetime2(3) | yes | | | CK null unless status in (3, 4, 5) | Cancellation instant in UTC |
| canceled_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that canceled; null for the system expiration (status 3) |
| cancellation_reason | nvarchar(300) | yes | | | | Reason recorded at cancellation |
| cancellation_evidence | nvarchar(300) | yes | | | CK required when status = 5 and canceled_at >= start_at | Evidence reference for the exceptional doctor cancellation after the start (D-24) |
| refund_entitlement | decimal(12,2) | yes | | | CK refund_entitlement >= 0 | Entitlement computed at cancellation from the verified payment, rounded half away from zero (D-24); zero is stored, not null |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Booking instant in UTC; origin of the payment deadline |

### cancellation_request

Doctor's request to cancel an appointment, decided by reception (RN-08); the doctor never cancels directly (D-36). It is a process attached to the appointment, not an eighth status; at most one request is pending per appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_cancellation_request_pending filtered (appointment_id) where state = pending | Appointment the doctor asks to cancel |
| requested_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who requests; must be the assigned doctor |
| reason | nvarchar(300) | no | | | | Reason given by the doctor |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Request instant in UTC |
| state | varchar(10) | no | pending | | CK state in (pending, approved, rejected) | Decision state |
| decided_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when state <> pending | Receptionist who decided |
| decided_at | datetime2(3) | yes | | | CK decided_at >= requested_at | Decision instant in UTC; approval before the start cancels with status 5 |
| decision_note | nvarchar(300) | yes | | | | Note recorded with the decision; a rejection leaves the appointment unchanged |

### consultation_follow_up_case

Incomplete consultation kept pending (D-36; D-42): the administrative reason it could not be completed, the patient's choice between follow-up and a refund request, and the administrator's decision on that request. Follow-up is a new consultation appointment that reception creates free of charge and links to the original appointment and to this case through `appointment_replacement`; the original consultation is never resumed (D-42). A refund request goes to the administrator's review section (D-47); the administrator validates it by speaking with the doctor in person, outside the system, and the case stores only the decision, its reason, the acting administrator, and the time, while the refund outcome is the linked `refund_request`. The case holds no clinical content and never the conversation with the doctor; only the assigned doctor sees a consultation in progress (D-30; D-42). An approved request creates a 100% refund, whether no care or only partial care was provided, which takes precedence over the time-based bands, and the case closes after the refund; a rejected one keeps the case pending for follow-up (D-36; D-42). The decision is written once and later updates of its columns are rejected by a trigger (proposed), so the row is its own audit trail. Reception's approval of appointment cancellations stays separate, and reception processes no refund. The case is a process attached to the appointment, not an eighth status; who declares it and when, the original appointment's status in each outcome, the fate of its autosaved consultation in progress, and whether the 100% covers services prepaid in the same reference are open (P-28), so the state list is proposed.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_follow_up_case_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_follow_up_case_appointment | Paid appointment whose consultation could not be completed; one case per appointment |
| consultation_id | int | yes | | FK → consultation.consultation_id | | Consultation that began, when partial care was provided; null when no care was provided; the key gives the administrator no access to its content (D-42); how a case without a started consultation relates to the exceptional status-5 cancellation of D-24 is P-28 |
| opened_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that recorded the case; who declares an incomplete consultation, and when, is P-28 |
| opened_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the case was recorded in UTC |
| reason | nvarchar(300) | no | | | | Administrative reason the consultation could not be completed, recorded without clinical detail (D-42) |
| care_provided | varchar(8) | no | | | CK care_provided in (none, partial) | Whether no care or only partial care was provided; both qualify for the 100% refund when approved (D-36; D-42) |
| patient_choice | varchar(10) | yes | | | CK patient_choice in (follow_up, refund) | The patient's choice between follow-up and a refund request (D-36); null until the patient chooses |
| patient_choice_at | datetime2(3) | yes | | | CK present when patient_choice is not null | Choice instant in UTC |
| patient_choice_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when patient_choice is not null | Account that recorded the choice: the patient, or a guardian for a linked minor; any part for reception is P-28 |
| case_state | varchar(18) | no | awaiting_choice | | CK case_state in (awaiting_choice, follow_up_pending, refund_review, refund_approved, closed) | Case state (proposed; P-28): awaiting the patient's choice; pending follow-up, also after a rejected refund request (D-36); awaiting the administrator; refund approved and in process; closed after the approved refund (D-42) |
| refund_decision | varchar(10) | yes | | | CK refund_decision in (approved, rejected); CK refund_decision = approved when case_state in (refund_approved, closed) | Administrator's decision on the refund request (D-36; D-42) |
| decided_by_account_id | int | yes | | FK → user_account.user_account_id | CK present exactly when refund_decision is not null; cross-table rule: an administrator account | Administrator who decided (D-42; D-47) |
| decided_at | datetime2(3) | yes | | | CK present exactly when refund_decision is not null; CK decided_at >= patient_choice_at | Decision instant in UTC |
| decision_reason | nvarchar(300) | yes | | | CK present exactly when refund_decision is not null | Administrative reason recorded with the decision; never clinical details or the conversation with the doctor (D-42) |

### appointment_replacement

One-to-one extension of a free consultation appointment created to replace another (D-42; D-43): the replacement consultation appointment at no additional cost after a no-show recorded by reception, whose original payment is not refunded (D-43), or the follow-up appointment that reception creates free of charge after an incomplete consultation whose patient chose follow-up, linked to the original appointment and to its case (D-42). The original consultation is never resumed. The free appointment's own row carries price 0.00 and is never charged. Free replacement applies to consultations only, never to services. Who books a no-show replacement and until when, whether RN-01 and RN-03 apply, whether the doctor or specialty must stay the same, how many replacements one original allows and what happens when a replacement is also missed, the status entry of an appointment without a charge, and whether services prepaid in the original reference carry over are open (P-34), so no constraint limits the number of replacements per original. The extension keeps ordinary appointments free of replacement columns.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_replacement_id | int | no | | PK, FK → appointment.appointment_id | | Same value as the key of the free replacement or follow-up appointment; one row per such appointment |
| replaces_appointment_id | int | no | | FK → appointment.appointment_id | CK replaces_appointment_id <> appointment_replacement_id | Original appointment the free appointment replaces, kept for traceability (D-42; D-43); several replacements of one original are not excluded while P-34 is open |
| replacement_reason | varchar(24) | no | | | CK replacement_reason in (no_show, incomplete_consultation); cross-table rule: no_show requires the original in status 7 (D-43), and incomplete_consultation requires a case on the original whose patient_choice = follow_up (D-42), enforced by the booking procedure | Why the free appointment exists: a no-show replacement (D-43) or an incomplete-consultation follow-up (D-42) |
| consultation_follow_up_case_id | int | yes | | FK → consultation_follow_up_case.consultation_follow_up_case_id | CK present exactly when replacement_reason = incomplete_consultation; cross-table rule: the case's appointment_id = replaces_appointment_id | Incomplete-consultation case the follow-up appointment continues (D-42); null for a no-show replacement |

### payment_reference

Línea de captura issued at booking for an appointment, with or without added services, or for a service-only booking (D-04; D-26): the reference the patient pays online, the sum of its items, and its validity window. For an appointment the window equals the payment deadline; for a service-only booking it equals the booking's deadline, `created_at` + 8 hours (D-37). One reference per appointment or booking. In the academic version the payment is simulated with a fictional reference and a simulated payment button, and no live provider is integrated (D-38); a production provider remains P-01.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | yes | | FK → appointment.appointment_id | UQ uq_payment_reference_appointment filtered where not null; CK exactly one of appointment_id, service_booking_id is present | Appointment the reference pays for, when applicable |
| service_booking_id | int | yes | | FK → service_booking.service_booking_id | UQ uq_payment_reference_booking filtered where not null | Service-only booking the reference pays for (D-26) |
| reference_code | varchar(30) | no | | | UQ uq_payment_reference_code | Línea de captura printed on the confirmation document; never a credential |
| amount | decimal(12,2) | no | | | CK amount > 0 | Amount due: the sum of the reference items (consultation fee plus added services, or the booked services), frozen at issue (RN-33) |
| currency | char(3) | no | MXN | | CK currency = MXN | Currency; one full payment in MXN (proposed) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC |
| expires_at | datetime2(3) | no | | | CK expires_at > issued_at | Validity end: the appointment or service-booking payment deadline (D-24; D-37) |
| state | varchar(12) | no | issued | | CK state in (issued, paid, expired, canceled) | Reference state; derived from the appointment but stored for provider reconciliation |
| provider_reference | varchar(60) | yes | | | | Identifier assigned by the provider, if the selected provider issues one (P-01) |

### payment_reference_item

Items covered by one payment reference (D-26): the consultation fee of the appointment and each service added to the booking, or the services of a service-only booking. Amounts are frozen at issue (RN-33); a service request appears in at most one reference, which prevents a second online charge, and a prepaid service is never sold again at the cashier.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_item_id | int | no | identity | PK | | Surrogate key |
| payment_reference_id | int | no | | FK → payment_reference.payment_reference_id | UQ uq_payment_reference_item_line (payment_reference_id, line_number) | Reference the item belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order on the document |
| item_kind | varchar(12) | no | | | CK item_kind in (consultation, service) | Consultation fee or additional service |
| appointment_id | int | yes | | FK → appointment.appointment_id | CK present when item_kind = consultation; UQ uq_payment_reference_item_appointment filtered where not null; cross-table rule: never a free replacement appointment (D-42/D-43) | Appointment whose fee is charged; one fee line per appointment, and none for a free replacement or follow-up appointment |
| service_request_id | int | yes | | FK → service_request.service_request_id | CK present when item_kind = service; UQ uq_payment_reference_item_service_request filtered where not null | Service charged online; at most one reference per request (RN-33) |
| description_snapshot | nvarchar(120) | no | | | | Item name as printed on the reference |
| amount | decimal(12,2) | no | | | CK amount >= 0 | Frozen amount in MXN |

### payment_provider_event

Every notification received from the online payment simulator of the academic version (D-38), or from a provider in a production design (P-01), stored raw before any decision, with a deduplication key, the provider's payment time kept apart from the system's receipt and verification times, the match result, and who or what resolved it, when, and with which financial outcome (D-24; PRN-04/PRN-09). In the academic version every use of the simulated payment button inserts one event, so the 8-hour deadline is checked against a recorded verification time; no event claims a live provider (D-38; D-50).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK | | Surrogate key |
| payment_reference_id | int | yes | | FK → payment_reference.payment_reference_id | | Reference the event was matched to; null while unmatched |
| dedup_key | varchar(100) | no | | | UQ uq_payment_provider_event_dedup | Provider or simulator event identifier, or idempotency key; a repeated key is a duplicate, never a second payment |
| provider_transaction_id | varchar(60) | yes | | | | Transaction identifier reported by the provider or the simulator (D-50) |
| reference_code | varchar(30) | yes | | | | Línea de captura as reported by the provider |
| amount | decimal(12,2) | yes | | | CK amount is null or amount > 0 | Amount reported by the provider |
| currency | char(3) | yes | | | | Currency reported by the provider |
| provider_paid_at | datetime2(3) | yes | | | | Payment time asserted by the provider or the simulator; null when missing or untrusted, never invented (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the system received the notification, in UTC |
| verified_at | datetime2(3) | yes | | | CK verified_at is null or verified_at >= received_at | Instant the evidence was verified server-side; compared with the deadline (D-24) |
| raw_payload | nvarchar(max) | no | | | | Notification as received from the provider or the simulator, for audit and reconciliation |
| match_result | varchar(12) | no | pending | | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Outcome of matching the event against references and deadlines |
| resolved_by_kind | varchar(10) | yes | | | CK resolved_by_kind in (system, account) | Whether the system or a person resolved the event |
| resolved_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Person who resolved a parked event (exception owner, P-07) |
| resolved_at | datetime2(3) | yes | | | | Resolution instant in UTC |
| resolution_outcome | varchar(20) | yes | | | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Financial outcome of the resolution (D-24) |

### online_payment

Verified online payment of one payment reference (D-26 generalizes the consultation payment of D-04): it marks the appointment paid (status 2) or the service booking paid, and every service item of the reference prepaid (RN-33). Exactly one per reference and one per provider transaction (PRN-04); the amount and times are copied from the verified event, which in the academic version is a simulator event (D-50).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| online_payment_id | int | no | identity | PK | | Surrogate key |
| payment_reference_id | int | no | | FK → payment_reference.payment_reference_id | UQ uq_online_payment_reference | Reference that was paid; the appointment or service booking is reached through it |
| payment_provider_event_id | bigint | no | | FK → payment_provider_event.payment_provider_event_id | UQ uq_online_payment_event | Verified event that evidenced the payment |
| provider_transaction_id | varchar(60) | no | | | UQ uq_online_payment_transaction | Provider transaction identifier; a repeated identifier is never a second payment (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount > 0 | Amount verified in MXN; equals the reference amount |
| currency | char(3) | no | MXN | | | Currency |
| provider_paid_at | datetime2(3) | no | | | | Provider payment time (D-24) |
| verified_at | datetime2(3) | no | | | | Verification instant; for an appointment it must be at or before the deadline for status 2 (D-24) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Row creation instant in UTC |

### refund_request

Online refund entitlement created by a cancellation, by an administrator-approved incomplete-consultation case, or by an unapplied verified payment, with a durable operation key and the financial processing state. Consultation cancellations follow the consultation bands (RN-07), service cancellations the service bands (D-37), and an approved incomplete-consultation case is 100% and takes precedence over both (D-36; D-42); a consultation no-show gives no refund (D-43). Refunds are simulated in the academic version (D-38); neither cashier nor reception executes refunds (RN-22), and production execution, timing, and exception ownership remain P-07.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | yes | | FK → appointment.appointment_id | CK exactly one of appointment_id, service_booking_id is present | Appointment the refund belongs to, when applicable |
| service_booking_id | int | yes | | FK → service_booking.service_booking_id | | Service-only booking the refund belongs to, under the service bands (D-37) |
| consultation_follow_up_case_id | int | yes | | FK → consultation_follow_up_case.consultation_follow_up_case_id | UQ uq_refund_request_follow_up_case filtered where not null; CK present exactly when origin = incomplete_consultation | Incomplete-consultation case whose refund the administrator approved (D-36; D-42); this request and its state are the case's refund outcome |
| online_payment_id | int | no | | FK → online_payment.online_payment_id | | Verified online payment being refunded |
| operation_key | uniqueidentifier | no | newid() | | UQ uq_refund_request_operation_key | Durable operation identifier; a retry with the same key returns the same request (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount >= 0 | Entitlement in MXN, rounded to two decimals with ties away from zero (D-24); 100% of the verified payment for an approved incomplete consultation (D-36; D-42), whether that includes services prepaid in the same reference being P-28 |
| origin | varchar(28) | no | | | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment, service_booking_cancellation, incomplete_consultation) | Why the refund is due: an appointment canceled by the patient or the doctor, a service booking canceled by the patient under the service bands (D-37), an approved incomplete-consultation case (D-36), or an unapplied payment; partial cancellation of a booking is P-22 |
| state | varchar(12) | no | pending | | CK state in (pending, processing, failed, completed) | Financial processing state; not an appointment status |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| executed_at | datetime2(3) | yes | | | CK present when state = completed | Instant the provider confirmed execution |
| provider_refund_id | varchar(60) | yes | | | | Provider refund identifier, the execution evidence |
| evidence_reference | nvarchar(200) | yes | | | | Reference to retained evidence |
| failure_reason | nvarchar(300) | yes | | | CK present when state = failed | Reason reported on failure |
| created_by_kind | varchar(10) | no | system | | CK created_by_kind in (system, account) | Whether the system or a person created the request |
| created_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when created_by_kind = account | Account whose decision led to the request, when applicable: the receptionist who approved a doctor cancellation, or the administrator who approved an incomplete-consultation refund (D-36; D-42). The system creates the refund as a consequence of that decision; reception's approval concerns the cancellation only, and reception holds no refund permission (D-04; RN-22) |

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

Service-only booking (D-26; D-44): the header that groups the services booked without a consultation, either online by the patient (RF-21) or, during the morning and afternoon shifts, same-day or immediately by reception for a person at the hospital (D-44). It is never a consultation. An online booking places each service from 24 hours to three months ahead, in any shift, for one hour (D-32), and is paid through one payment reference with deadline `created_at` + 8 hours, inclusive acceptance, and strict expiration (D-37); a service in the night shift exists only when booked and paid online in advance (D-44). A same-day reception booking has no 24-hour minimum, follows the same technician assignment, check-in, and fulfillment (D-33), and is paid under the in-hospital service rules (D-26); reception collects nothing (D-04), and whether it may also be paid online is open (P-24). The person is a registered patient or, only for a reception booking, a walk-in customer without an account (D-45). The service cancellation policy is frozen here and its bands are those of D-37, confirmed by D-44; the patient may cancel only before the service starts; whether the bands apply per service or per booking, partial cancellation, and refund execution for a service paid at the cashier are open (P-22).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_booking_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_service_booking_folio | Booking reference number shown to the patient; distinct from appointment folios |
| booking_channel | varchar(20) | no | online | | CK booking_channel in (online, reception_same_day); cross-table rule: reception_same_day only while the morning or afternoon shift is in force, with every service scheduled on the same local date within the morning or afternoon shift, enforced by the booking procedure (D-44) | How the booking was made: online by the patient or a guardian, 24 hours to three months ahead (D-32; D-37), or same-day by reception for a person at the hospital, without the 24-hour minimum (D-44); whether a service may span two daytime shifts is P-24 |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Registered patient the services are for, when applicable |
| walk_in_customer_id | int | yes | | FK → walk_in_customer.walk_in_customer_id | CK walk_in_customer_id is null when booking_channel = online | Walk-in customer without an account, booked in person by reception (D-44; D-45) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | Cross-table rule: a receptionist account when booking_channel = reception_same_day | Account that booked: the patient, a guardian's account for a linked minor (D-34), or a receptionist on the patient's behalf, and the receptionist of a same-day booking (D-44) |
| cancellation_policy_id | smallint | no | | FK → cancellation_policy.cancellation_policy_id | Cross-table rule: applies_to = service | Service cancellation policy version frozen at booking (D-37) |
| state | varchar(16) | no | awaiting_payment | | CK state in (awaiting_payment, paid, canceled, expired) | Booking state; each service keeps its own states in service_request; expired applies only to a booking with a payment deadline |
| payment_deadline_at | datetime2(3) | yes | | | CK payment_deadline_at is null or payment_deadline_at = dateadd(hour, 8, created_at); CK present when booking_channel = online | Payment deadline of an online booking; a verified payment is accepted while now <= deadline and the booking expires when now > deadline (D-37; RN-06; D-24); a same-day reception booking is paid under the in-hospital rules (D-26), and whether it may be paid online is P-24 |
| canceled_at | datetime2(3) | yes | | | CK present when state = canceled | Cancellation instant in UTC; only before the service starts (D-37) |
| canceled_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when state = canceled | Account that canceled: the patient, a guardian for a linked minor, or a receptionist on the patient's behalf |
| cancel_reason | nvarchar(300) | yes | | | CK present when state = canceled | Reason recorded at cancellation |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Booking instant in UTC |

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

Multivalued allergies of a medical record as linked versions: a correction creates a new row that references the one it supersedes and keeps the original values, author, time, and reason; rows are deactivated, never deleted (D-24; PRN-14). A patient may enter allergies at registration (D-34) and update them later (D-46): each update adds a self-reported version and keeps the earlier one, and a self-reported version never supersedes or edits a clinician entry, which only a doctor records, during a consultation and under its correction rules (D-24; D-30). Self-reported and clinician entries stay distinct through `source`; how each is labeled for the patient and the doctor, which one is shown as current, and whether a patient may withdraw a self-reported entry or only supersede it are open (P-32).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK | | Surrogate key |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | UQ uq_patient_allergy_line (medical_record_id, line_number) | Record the allergy belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Entry number within the record, assigned by the recording procedure; a correction or update takes the next number, and the version it supersedes keeps its own (partial key of the weak entity in the conceptual model) |
| description | nvarchar(200) | no | | | | Allergy as recorded |
| source | varchar(14) | no | clinician | | CK source in (clinician, self_reported) | Who provided the entry: a doctor, or the patient at registration or in a later update (D-34; D-46) |
| recorded_by_doctor_id | int | yes | | FK → doctor.doctor_id | CK present when source = clinician | Doctor who recorded this version; null for a self-reported entry |
| reported_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when source = self_reported | Account that entered a self-reported version (D-34; D-46); whether a guardian may do it for a linked minor is P-32 |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| is_active | bit | no | 1 | | | 0 when superseded or deactivated; content is preserved |
| inactivated_at | datetime2(3) | yes | | | CK present when is_active = 0 | Deactivation instant in UTC |
| inactivation_reason | nvarchar(300) | yes | | | CK present when is_active = 0 | Why the version was deactivated or corrected |
| supersedes_patient_allergy_id | int | yes | | FK → patient_allergy.patient_allergy_id | Cross-row rule: the superseded version belongs to the same medical record and has the same source, enforced by the recording procedures (D-46) | Version this row corrects or updates; null for the first version |

### patient_condition

Multivalued previous conditions of a medical record, with the same linked-version pattern as `patient_allergy` (D-24; PRN-14).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK | | Surrogate key |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | UQ uq_patient_condition_line (medical_record_id, line_number) | Record the condition belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Entry number within the record, assigned by the recording procedure; a correction takes the next number, and the version it supersedes keeps its own (partial key of the weak entity in the conceptual model) |
| description | nvarchar(200) | no | | | | Previous condition as recorded |
| recorded_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who recorded this version |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| is_active | bit | no | 1 | | | 0 when superseded or deactivated; content is preserved |
| inactivated_at | datetime2(3) | yes | | | CK present when is_active = 0 | Deactivation instant in UTC |
| inactivation_reason | nvarchar(300) | yes | | | CK present when is_active = 0 | Why the version was deactivated or corrected |
| supersedes_patient_condition_id | int | yes | | FK → patient_condition.patient_condition_id | | Version this row corrects; null for the first version |

### consultation

Clinical encounter of a paid appointment (RF-11) and its authoritative server-side state while it is in progress (D-30): identity verification, save metadata, measurements, findings, diagnosis, treatment, and observations; prescription entries and service selections are saved as related working rows. Closing the consultation moves the appointment to status 6 (RF-16); writing is allowed from the scheduled start until the access window ends (D-24), and closed content is never reopened for editing. A consultation in progress is visible only to its assigned doctor, never to the administrator (D-35; D-42); a consultation that cannot be completed stays pending in `consultation_follow_up_case` and is never resumed, since follow-up is a new free appointment (D-36; D-42; P-28).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_appointment | Paid appointment being attended; one consultation per appointment |
| doctor_id | int | no | | FK → doctor.doctor_id | | Attending doctor; must be the appointment's doctor |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | | Record of the attended patient |
| started_at | datetime2(3) | no | SYSUTCDATETIME() | | | Start instant in UTC; not earlier than the scheduled start (D-24) |
| identity_verified_at | datetime2(3) | no | SYSUTCDATETIME() | | CK identity_verified_at >= started_at | Instant the assigned doctor confirmed the patient's identity before clinical entry (D-25/D-30) |
| last_saved_at | datetime2(3) | no | SYSUTCDATETIME() | | CK last_saved_at >= identity_verified_at | Most recent server-confirmed save of the consultation in progress; updated only after a successful save (D-30) |
| consultation_row_version | rowversion | no | | | | Concurrency token returned with the consultation and required on the next save; a stale token is rejected (D-30) |
| closed_at | datetime2(3) | yes | | | CK closed_at is null or closed_at >= started_at | Closure instant; null while open |
| weight_kg | decimal(5,2) | yes | | | CK weight_kg is null or weight_kg > 0 | Weight measured in this consultation (IQ-04) |
| height_cm | decimal(5,1) | yes | | | CK height_cm is null or height_cm > 0 | Height measured in this consultation (IQ-04) |
| findings | nvarchar(max) | yes | | | | Clinical findings of the visit (D-25) |
| diagnosis | nvarchar(max) | yes | | | CK required when closed_at is not null | Diagnosis text |
| treatment | nvarchar(max) | yes | | | CK required when closed_at is not null | Treatment text |
| observations | nvarchar(max) | yes | | | | Observations |
| outcome | nvarchar(300) | yes | | | CK required when closed_at is not null | Consultation outcome recorded at closure, for example follow-up, referral, or discharge (D-26) |

### consultation_addendum

Reasoned correction appended by the attending doctor after the consultation is closed; the original text is never modified and the addendum grants no broader record access (D-24; PRN-14).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_addendum_id | int | no | identity | PK | | Surrogate key |
| consultation_id | int | no | | FK → consultation.consultation_id | | Closed consultation being corrected |
| doctor_id | int | no | | FK → doctor.doctor_id | | Author; must be the consultation's doctor |
| addendum_text | nvarchar(max) | no | | | | Correction text |
| reason | nvarchar(300) | no | | | | Reason for the correction |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### consultation_prescription_entry

Medication and instruction entries captured and autosaved as part of the consultation in progress (D-30; RF-11/RF-12). They are working clinical data, never a prescription document. Explicit closure copies them into `prescription_item` rows and removes the working entries in the same transaction; an interrupted consultation can resume them from the last confirmed save.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_prescription_entry_id | int | no | identity | PK | | Surrogate key |
| consultation_id | int | no | | FK → consultation.consultation_id | UQ uq_consultation_prescription_entry_line (consultation_id, line_number) | Open consultation that owns the working entry |
| line_number | smallint | no | | | CK line_number > 0 | Display and copy order |
| medication_id | int | yes | | FK → medication.medication_id | | Optional catalog reference |
| medication_text | nvarchar(200) | no | | | | Medication text entered by the doctor |
| instructions | nvarchar(300) | no | | | | Dose and medical instructions entered by the doctor |
| updated_at | datetime2(3) | no | SYSUTCDATETIME() | | | Most recent successful autosave instant in UTC |

### prescription

Final prescription created only by explicit consultation closure (D-30; RF-12). Doctor and patient data and clinical text are frozen at creation so later profile edits cannot alter the document; immutability and supersession by a corrected prescription are proposals (PRN-14).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_prescription_folio | Prescription reference assigned at closure; the only value reception may see, as an opaque reference (RN-14) |
| consultation_id | int | no | | FK → consultation.consultation_id | UQ uq_prescription_original_consultation filtered (consultation_id) where supersedes_prescription_id is null | Closed consultation that created the final prescription; at most one original prescription per consultation, while a correction may reference the same consultation |
| issued_at | datetime2(3) | no | | | | Issue instant in UTC, assigned by explicit closure |
| doctor_name_snapshot | nvarchar(180) | no | | | | Doctor name as printed, frozen at issue |
| doctor_license_snapshot | varchar(20) | no | | | | Professional license as printed, frozen at issue |
| patient_name_snapshot | nvarchar(180) | no | | | | Patient name as printed, frozen at issue |
| patient_age_years | tinyint | no | | | CK patient_age_years between 0 and 130 | Age at issuance, frozen; never recalculated |
| diagnosis | nvarchar(max) | no | | | | Diagnosis copied from the closed consultation and printed |
| treatment | nvarchar(max) | no | | | | Treatment copied from the closed consultation and printed |
| observations | nvarchar(max) | yes | | | | Observations as printed |
| supersedes_prescription_id | int | yes | | FK → prescription.prescription_id | | Prescription this one corrects (proposed, PRN-14) |
| is_superseded | bit | no | 0 | | | 1 when a later prescription corrects this one; content stays intact |

### prescription_item

Multivalued medications of a final prescription: frozen text, optional catalog link, and instructions copied from the consultation entries at closure. A catalog edit never changes an issued prescription.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_item_id | int | no | identity | PK | | Surrogate key |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_item_line (prescription_id, line_number) | Prescription the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order of the line on the document |
| medication_id | int | yes | | FK → medication.medication_id | | Optional catalog reference |
| medication_text | nvarchar(200) | no | | | | Medication as printed, independent of the catalog |
| instructions | nvarchar(300) | no | | | | Dose and instructions as printed |

### prescription_email_delivery

Operational record for the automatic post-commit delivery of a final prescription PDF to the patient's registered e-mail (D-31; D-40; RN-46). The closure transaction inserts at most one pending row with the recipient frozen; after the commit the delivery worker makes at most three attempts: the first, a retry 5 minutes after it, and a second retry 1 hour after it (D-40), each recorded in `prescription_email_attempt`. The state becomes failed only after the third attempt fails; the patient sees pending, sent, or failed in their history and the doctor sees it read-only; no role initiates or retries a delivery. The e-mail body contains no clinical text, and a failed send never changes the prescription or reopens the consultation.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_email_delivery_id | bigint | no | identity | PK | | Surrogate key |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_email_delivery_prescription | Final prescription; at most one automatic delivery record |
| recipient_email_snapshot | nvarchar(254) | no | | | | Patient's registered e-mail as it existed at closure, trimmed and lowercase |
| idempotency_key | uniqueidentifier | no | newid() | | UQ uq_prescription_email_delivery_idempotency | Key sent with every attempt so that the provider never delivers the same e-mail twice; the provider remains P-25 |
| state | varchar(10) | no | pending | | CK state in (pending, sent, failed); CK state = failed only when attempt_count = 3 | Delivery state shown to the patient and, read-only, to the doctor; sent only after provider confirmation (D-40) |
| attempt_count | smallint | no | 0 | | CK attempt_count between 0 and 3 | Attempts made, equal to the rows in prescription_email_attempt (controlled count, D-40) |
| queued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the closure transaction queued the delivery; the first attempt follows the commit |
| first_attempt_at | datetime2(3) | yes | | | CK present when attempt_count >= 1; CK first_attempt_at >= queued_at | Instant of the first attempt, origin of the retry schedule (D-40) |
| next_attempt_at | datetime2(3) | yes | | | CK next_attempt_at = dateadd(minute, 5, first_attempt_at) when state = pending and attempt_count = 1; CK next_attempt_at = dateadd(hour, 1, first_attempt_at) when state = pending and attempt_count = 2; CK null when state <> pending | Instant of the next automatic attempt (D-40); null once the delivery is sent or failed |
| sent_at | datetime2(3) | yes | | | CK present only when state = sent and sent_at >= queued_at | Confirmed send instant |
| failed_at | datetime2(3) | yes | | | CK present only when state = failed | Instant the third attempt failed; the consultation stays closed and the printable copy remains (D-40) |

### prescription_email_attempt

Insert-only record of each automatic attempt to deliver a final prescription PDF (D-40): its number, the instant it was planned for and the instant it was made, the outcome, and the provider's message identifier or a non-clinical error code. A delivery has at most three attempts, and no attempt comes from a manual action.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_email_attempt_id | bigint | no | identity | PK | | Surrogate key |
| prescription_email_delivery_id | bigint | no | | FK → prescription_email_delivery.prescription_email_delivery_id | UQ uq_prescription_email_attempt_number (prescription_email_delivery_id, attempt_number) | Delivery the attempt belongs to |
| attempt_number | tinyint | no | | | CK attempt_number between 1 and 3 | 1 initial attempt, 2 retry 5 minutes after it, 3 retry 1 hour after it (D-40) |
| scheduled_for | datetime2(3) | no | | | | Planned instant: after the commit for attempt 1, first attempt + 5 minutes for attempt 2, first attempt + 1 hour for attempt 3 |
| attempted_at | datetime2(3) | no | SYSUTCDATETIME() | | CK attempted_at >= scheduled_for | Instant the attempt was made |
| outcome | varchar(8) | no | | | CK outcome in (sent, failed) | Provider result of the attempt |
| provider_message_id | nvarchar(200) | yes | | | UQ uq_prescription_email_attempt_provider_message filtered where provider_message_id is not null | Provider's message identifier; the provider remains P-25 |
| error_code | nvarchar(80) | yes | | | CK present when outcome = failed | Non-clinical provider error code; no prescription content |

### service_order

Header of the additional services requested or performed by the assigned doctor during a consultation (D-25; D-26; RN-29). One order per consultation; its lines are the `service_request` rows with origin consultation. While the consultation is in progress the order stays unissued and holds the autosaved service selections (D-30); it is never shown as an issued order until the explicit closure issues it. It is a clinical record separate from the prescription, and the cashier never reads it (RN-31).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_order_id | int | no | identity | PK | | Surrogate key |
| consultation_id | int | no | | FK → consultation.consultation_id | UQ uq_service_order_consultation | Consultation in which the services were indicated; one order per consultation |
| state | varchar(10) | no | draft | | CK state in (draft, issued, canceled) | Unissued working state while the consultation is in progress (D-30); issued at the explicit closure; canceled only before issue (proposed, PRN-16; P-19) |
| issued_at | datetime2(3) | yes | | | CK present when state = issued | Issue instant in UTC, equal to the consultation closure |
| clinical_note | nvarchar(500) | yes | | | | Doctor's note about the indicated services; never shown to the cashier (RN-31) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### service_request

One requested or performed additional service, whatever its origin (D-26; RF-22): the authoritative record of what was asked, what it costs, how it is paid, and how it was fulfilled. Lines of a consultation's service order, services added to a booking, services of a service-only booking (online, or same-day by reception, D-44), and walk-in sales all create rows here; the person served is a registered patient or a walk-in customer without an account (D-45). Request, payment, and fulfillment states are separate columns (RN-39); every change is written to `service_request_log`. The performer is the technician that reception assigns, recorded with the assignment actor and time (D-33), or the doctor who performs the service in the consultation (D-26); whether a service the doctor performs also needs a technician assignment, and who records start and completion, are open (P-21). Each service lasts one hour, two 30-minute slots, in any shift, and a night service may cross midnight only inside the night window (D-32); the booking procedure rejects overlapping intervals for the same technician, room, and patient under the resource lock (proposed). The patient checks in with reception before the service (D-33; `check_in`). A service in the night shift exists only when booked and paid online in advance, and no service line is sold or collected in person at night (D-44; RN-50); how a mandatory service line still unpaid when the night begins is settled is open (P-26). The scheduled room follows PRN-18 (P-24).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_id | int | no | identity | PK | | Surrogate key |
| service_id | smallint | no | | FK → service.service_id | | Catalog service requested |
| service_name_snapshot | nvarchar(80) | no | | | | Service name as printed; frozen at request |
| origin | varchar(20) | no | | | CK origin in (consultation, appointment_booking, service_booking, walk_in_sale) | Where the request came from |
| service_order_id | int | yes | | FK → service_order.service_order_id | CK present when origin = consultation | Consultation service order the line belongs to |
| consultation_id | int | yes | | FK → consultation.consultation_id | CK present when origin = consultation | Consultation in which it was requested or performed |
| appointment_id | int | yes | | FK → appointment.appointment_id | CK present when origin = appointment_booking | Appointment the service was added to at booking |
| service_booking_id | int | yes | | FK → service_booking.service_booking_id | CK present when origin = service_booking | Service-only booking header |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Registered patient, when applicable |
| walk_in_customer_id | int | yes | | FK → walk_in_customer.walk_in_customer_id | | Walk-in customer without an account, recorded by reception (D-45; RN-36) |
| quantity | smallint | no | 1 | | CK quantity > 0 | Number of times the service is requested |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Catalog price frozen at request (RN-33) |
| custom_description | nvarchar(300) | yes | | | CK present when the service row has is_custom = 1, enforced by the request procedure | Plain-language description of a Servicio personalizado (RN-37) |
| custom_reason | nvarchar(300) | yes | | | CK present when the service row has is_custom = 1 | Why the catalog lacked the service (RN-37) |
| clinical_indication | nvarchar(300) | yes | | | | Doctor's indication; never shown to the cashier or copied into sale data (RN-31) |
| payment_timing | varchar(10) | no | | | CK payment_timing in (before, after) | Whether payment precedes fulfillment; from the catalog flag, forced to after when recorded as already performed |
| payment_state | varchar(24) | no | awaiting_payment | | CK payment_state in (awaiting_payment, paid, unpaid_after_performance) | Payment state (RN-32; RN-39) |
| payment_channel | varchar(10) | yes | | | CK payment_channel in (online, cashier); CK present when payment_state = paid | How it was paid: an online reference item or a cashier sale line, never both |
| paid_at | datetime2(3) | yes | | | CK present when payment_state = paid | Verified payment instant or sale finalization instant in UTC |
| requested_by_kind | varchar(12) | no | | | CK requested_by_kind in (patient, doctor, receptionist, cashier, system) | Who requested it |
| requested_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when requested_by_kind <> system | Account of the requester |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Request instant in UTC |
| scheduled_at | datetime2(3) | yes | | | CK scheduled_at is null or (minutes in (0, 30) and seconds = 0); cross-table rule: scheduled_at >= dateadd(hour, 24, requested_at) when origin = service_booking and the booking's booking_channel = online, and on the booking's local date when it is reception_same_day, enforced by the booking procedure | Scheduled start in UTC on the 30-minute grid (D-32); for an online service-only booking at least 24 hours after the request (D-32; D-37), never required for a same-day reception booking (D-44); whether that minimum applies to services added to a consultation booking or scheduled from a consultation is P-24; the three-month limit is checked by the booking procedure (P-05); null for a service that requires no scheduling, and how the booking window and the cancellation bands apply to such a service is P-24 |
| scheduled_end_at | datetime2(3) | yes | | | CK present exactly when scheduled_at is present; CK scheduled_end_at = dateadd(minute, 60, scheduled_at) | Scheduled end in UTC, exclusive: one hour, two slots, after the start (D-32) |
| scheduled_shift_id | tinyint | yes | | FK → hospital_shift.hospital_shift_id | CK present when scheduled_at is present; cross-table rule: the interval lies within this shift, a night interval possibly crossing midnight, enforced by the scheduling procedure; cross-table rule: the night shift only for a service booked online and paid online before its start (D-44) | Shift that contains the scheduled service, frozen at scheduling (proposed; D-32; D-44); whether a daytime service may span two shifts is P-24 |
| scheduled_room_id | smallint | yes | | FK → consultation_room.consultation_room_id | | Room reserved for the service, when applicable (proposed, PRN-18; P-24) |
| fulfillment_state | varchar(12) | no | not_started | | CK fulfillment_state in (not_started, ready, in_progress, performed, canceled, failed) | Fulfillment state (RN-39) |
| performed_by_kind | varchar(10) | yes | | | CK performed_by_kind in (doctor, technician); CK present when fulfillment_state in (in_progress, performed, failed) | Doctor who performed it in the consultation, or the technician assigned by reception (D-33) |
| performed_by_doctor_id | int | yes | | FK → doctor.doctor_id | CK present when performed_by_kind = doctor | Doctor performer |
| performed_by_technician_id | int | yes | | FK → technician.technician_id | CK present when performed_by_kind = technician; cross-table rule: an active technician qualified for the service or its specialty, enforced by the assignment procedure | Technician assigned by reception and recorded as the performer of record (D-33) |
| technician_assigned_at | datetime2(3) | yes | | | CK present exactly when performed_by_technician_id is present | Assignment instant in UTC |
| technician_assigned_by_account_id | int | yes | | FK → user_account.user_account_id | CK present exactly when performed_by_technician_id is present | Receptionist who assigned the technician (D-33) |
| started_at | datetime2(3) | yes | | | CK present when fulfillment_state in (in_progress, performed, failed) | Actual start in UTC; who records it is P-21 |
| completed_at | datetime2(3) | yes | | | CK present when fulfillment_state in (performed, failed); CK completed_at >= started_at | Actual completion or failure instant in UTC |
| location | nvarchar(80) | yes | | | | Physical place of performance when it is not the scheduled room |
| outcome_reason | nvarchar(300) | yes | | | CK present when fulfillment_state in (canceled, failed) | Cancellation, refusal, failure, or non-performance reason |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Row creation instant in UTC |

### check_in

In-person check-in of a patient or walk-in customer with reception before a consultation or an additional service, whether the booking was made online or in person (D-33; RN-51); a medication-only sale needs none. One row per appointment or per service request; rows are insert-only and serve as the record of the check-in (proposed). For a consultation, the check-in procedure accepts the check-in only when start − 15 minutes ≤ checked_in_at ≤ start + 15 minutes, with the appointment's frozen start; after start + 15 minutes without a check-in, reception records status 7 (No-show) on the appointment, never automatically, with no refund and the possibility of a free replacement appointment (D-43; `appointment_replacement`). Whether the same window and a no-show apply to scheduled services, identity verification, how the guardian's presence for a minor is verified, the correction of a mistaken check-in, night check-ins, and any exception are open (P-33).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| check_in_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | yes | | FK → appointment.appointment_id | UQ uq_check_in_appointment filtered where not null; CK exactly one of appointment_id, service_request_id is present; cross-table rule: dateadd(minute, -15, appointment.start_at) <= checked_in_at <= dateadd(minute, 15, appointment.start_at), enforced by the check-in procedure (D-43) | Consultation appointment checked in, within the 15-minute window around its start (D-43) |
| service_request_id | int | yes | | FK → service_request.service_request_id | UQ uq_check_in_service_request filtered where not null | Additional service checked in; whether the consultation window applies to services is P-33 |
| checked_in_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist who recorded the check-in in person (D-33) |
| checked_in_at | datetime2(3) | no | SYSUTCDATETIME() | | | Check-in instant in UTC |
| guardian_id | int | yes | | FK → guardian.guardian_id | | Guardian present with a minor, when recorded (D-34; D-45); for a walk-in minor, the guardian named on walk_in_customer; how the presence is verified is P-33 |
| notes | nvarchar(300) | yes | | | | Non-clinical remarks recorded by reception |

### service_result

Simulated result of a performed service (D-33; RN-53): a PDF report and graphs. For a scheduled service the system generates it once the scheduled start has arrived and the check-in is recorded; for a same-day service booked by reception (D-44) the same check-in and fulfillment process applies and the result is generated at the service completion point (D-48). The templates are still to be designed and do not exist, so the template code list is open (P-30). It is clinical content: the patient sees their own results in their service history, the doctor sees relevant results during a consultation, and the administrator can read them; reception and the cashier never do (D-48). A correction adds a new version and keeps the earlier ones (proposed); the generation timing in edge cases, how a wrong result is corrected, and retention are open (P-30).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_result_id | int | no | identity | PK | | Surrogate key |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_result_version (service_request_id, version_number) | Performed service the result belongs to |
| version_number | smallint | no | 1 | | CK version_number > 0 | Version of the result; a correction adds the next number (proposed; P-30) |
| template_code | varchar(40) | yes | | | | Template the result was generated from; no template exists yet, so the code list is open (P-30) |
| result_summary | nvarchar(500) | yes | | | | Short result text shown with the report |
| report_document_ref | nvarchar(260) | yes | | | | Reference to the generated PDF report in document storage, which depends on the stack (P-10) |
| graph_data | nvarchar(max) | yes | | | | Data series for the result graphs; format open (P-30) |
| is_simulated | bit | no | 1 | | CK is_simulated = 1 | Every result is simulated in this version (D-33) |
| generated_by_kind | varchar(10) | no | system | | CK generated_by_kind in (system, account) | system for the automatic generation at the D-48 point; account for a later correction version, whose procedure is P-30 |
| generated_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when generated_by_kind = account | Account that generated a correction version, when applicable (P-30) |
| generated_at | datetime2(3) | no | SYSUTCDATETIME() | | Cross-table rule: a check_in row exists for the request; generated_at >= service_request.scheduled_at for a scheduled service, and at or after the completion point for a same-day reception booking, enforced by the generation procedure (D-48) | Generation instant in UTC; edge cases, such as a check-in recorded after the scheduled start, are P-30 |

### service_request_log

Insert-only history of every service request (RN-17; RN-39): request, payment, and fulfillment state changes and post-fulfillment corrections, each with actor, reason, and time. No application role updates or deletes rows; the original request row is never rewritten by a correction.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_log_id | bigint | no | identity | PK | | Surrogate key |
| service_request_id | int | no | | FK → service_request.service_request_id | | Request concerned |
| aspect | varchar(12) | no | | | CK aspect in (request, payment, fulfillment, correction) | Which state changed, or a correction after fulfillment |
| old_value | nvarchar(100) | yes | | | | Previous value or state |
| new_value | nvarchar(100) | yes | | | | New value or state |
| detail | nvarchar(500) | yes | | | | Free text: what was corrected, evidence reference, location, technician assignment |
| actor_kind | varchar(14) | no | | | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Who acted; technicians have no account and never act in the application (D-33) |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Account of the actor |
| reason | nvarchar(300) | yes | | | CK present when aspect = correction or new_value in (canceled, failed) | Reason recorded with corrections and negative outcomes |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### service_payment_incident

Performed service left unpaid when the patient or walk-in customer left (D-26; RN-32): an unpaid balance kept for administrator review in the review section (D-47), with the amount, who recorded it and why, the review, and the later sale that settled it, if any. Recording an incident changes no stock and writes nothing off; the performer and timestamps are in the service request.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_payment_incident_id | int | no | identity | PK | | Surrogate key |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_payment_incident_request | Performed, unpaid service |
| payment_order_id | int | yes | | FK → payment_order.payment_order_id | | In-hospital order that was not collected, when the service came from a consultation |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Registered patient who owes the amount |
| walk_in_customer_id | int | yes | | FK → walk_in_customer.walk_in_customer_id | | Walk-in customer without an account who owes the amount (D-45) |
| amount_due | decimal(12,2) | no | | | CK amount_due > 0 | Frozen price times quantity |
| recorded_by_kind | varchar(10) | no | system | | CK recorded_by_kind in (system, account) | System at end of visit, or the cashier who closed the visit |
| recorded_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when recorded_by_kind = account | Cashier account when recorded manually |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |
| reason | nvarchar(300) | no | | | | Why the service was not paid, as known at recording |
| state | varchar(12) | no | open | | CK state in (open, settled, closed) | open until paid or closed by the administrator with an outcome |
| review_state | varchar(12) | no | open | | CK review_state in (open, reviewed, closed) | Administrator review state |
| reviewed_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when review_state <> open | Administrator who reviewed it |
| reviewed_at | datetime2(3) | yes | | | | Review instant in UTC |
| review_outcome | nvarchar(500) | yes | | | | Outcome recorded by the administrator |
| settled_sale_id | int | yes | | FK → sale.sale_id | CK present when state = settled | Later sale that collected the amount |

### payment_order

Pending in-hospital payment order prepared by the system at consultation closure for the cashier (D-25; D-26; RN-30), payable during the same visit: the services requested or performed and every prescribed medication as an optional line, with the data the sale needs and no clinical content (RN-31). The consultation fee and services prepaid online are never included (RN-22; RN-33). An order with a performed-service line cannot be canceled or expired (RN-32); the remaining lifecycle values are proposals (PRN-16; P-19). No service line is collected at night (D-44); how a service line still unpaid when the night shift begins is settled is open (P-26).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_payment_order_folio | Order reference printed for the patient and entered by the cashier |
| consultation_id | int | no | | FK → consultation.consultation_id | UQ uq_payment_order_consultation | Consultation that produced the order; the cashier's view never joins the consultation row |
| patient_id | int | no | | FK → patient.patient_id | | Patient who will pay; the cashier sees name and identifier only |
| patient_name_snapshot | nvarchar(180) | no | | | | Patient name as printed on the order |
| state | varchar(24) | no | pending | | CK state in (pending, paid, canceled, expired, unpaid_after_performance) | pending until the collecting sale is finalized; an order with a performed-service line can only become paid or unpaid_after_performance (RN-32); canceled by reception with a reason or expired only when every line is unperformed (proposed, PRN-16; P-19) |
| total_amount | decimal(12,2) | no | | | CK total_amount >= 0 | Sum of the lines at issue; frozen reference for the cashier |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC, at consultation closure |
| expires_at | datetime2(3) | yes | | | CK expires_at is null or expires_at > issued_at | Validity limit, 30 days proposed (PRN-16; P-19) |
| closed_at | datetime2(3) | yes | | | CK present when state <> pending | Instant the order left the pending state |
| close_reason | nvarchar(300) | yes | | | CK present when state = canceled | Reason recorded by reception for a cancellation |

### payment_order_item

Lines of a pending in-hospital payment order: exactly one service, from a service request of the consultation, or one medication, from the prescription, with quantity and the catalog price frozen at issue (RN-33). Service lines are mandatory once the service was performed (RN-32); medication lines are optional purchases (RN-34).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_item_id | int | no | identity | PK | | Surrogate key |
| payment_order_id | int | no | | FK → payment_order.payment_order_id | UQ uq_payment_order_item_line (payment_order_id, line_number) | Order the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order on the document |
| service_id | smallint | yes | | FK → service.service_id | CK exactly one of service_id, medication_id is present | Service to pay, when applicable |
| medication_id | int | yes | | FK → medication.medication_id | | Medication to buy, when applicable |
| service_request_id | int | yes | | FK → service_request.service_request_id | CK present when service_id is present; UQ uq_payment_order_item_service_request filtered where not null | Service request the line charges; one order line per request, and never one already prepaid online |
| prescription_item_id | int | yes | | FK → prescription_item.prescription_item_id | CK present when medication_id is present | Prescription line that originated the item; the cashier sees medication and quantity, never the instructions |
| description_snapshot | nvarchar(200) | no | | | | Item name as printed: service name, or medication name and presentation; no dose or clinical indication (RN-31) |
| sellable_unit_snapshot | nvarchar(30) | yes | | | CK present when medication_id is present | Medication sellable unit as printed (RN-31) |
| quantity | int | no | | | CK quantity > 0 | Number of services, or medication quantity in its sellable unit (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Catalog price frozen at issue; a later price change keeps this value (RN-33) |
| is_optional | bit | no | 0 | | CK is_optional = 1 when medication_id is present | 1 for medication lines, which the patient may decline (RN-34); 0 for service lines, mandatory once performed (RN-32) |

### sale

Cashier sale of medications and additional services to a registered patient, to a walk-in service customer recorded by reception (D-45), or to a named buyer of medications only (RN-16; RN-22). A sale is a draft until collection; a finalized sale is never edited, errors become incidents (D-24), and a void is requested separately (D-38). A sale may collect one pending payment order (D-25) or stand alone for a walk-in customer. The cash desk operates 24 hours, but at night it sells only medications and collects no service line (D-32; D-44), which the sale procedure checks against `hospital_shift`.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK | | Surrogate key |
| receipt_folio | varchar(20) | yes | | | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized | Sales receipt number, assigned at finalization |
| cashier_account_id | int | no | | FK → user_account.user_account_id | | Cashier who registers the sale |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id, customer_name is present | Registered patient buying, when applicable |
| walk_in_customer_id | int | yes | | FK → walk_in_customer.walk_in_customer_id | Cross-table rule: equals the walk_in_customer_id of every service request the sale pays, enforced by the sale procedure | Walk-in service customer without an account whose services the sale collects (D-45) |
| customer_name | nvarchar(150) | yes | | | | Name of a walk-in buyer of medications only, for whom no walk-in record is defined (RN-16); whether a guardian present at a minor's medication sale is recorded is P-31 |
| payment_order_id | int | yes | | FK → payment_order.payment_order_id | UQ uq_sale_payment_order filtered where not null | Pending payment order this sale collects, when it starts from one; finalizing the sale marks the order paid; walk-in sales have none (RN-16; D-25) |
| state | varchar(10) | no | draft | | CK state in (draft, finalized) | Draft until payment is collected (D-24) |
| total_amount | decimal(12,2) | yes | | | CK present when state = finalized; CK total_amount >= 0 | Total frozen at finalization; equals the sum of the lines |
| finalized_at | datetime2(3) | yes | | | CK present when state = finalized | Collection instant in UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Draft creation instant in UTC |

### sale_line

Line of a sale: exactly one medication or one service, the quantity in the sellable unit, the unit price frozen at the time of sale, and, for a medicine that requires a prescription, the cashier's verification recorded before the sale is recorded (D-38; RN-60). The verification columns follow the research note `12-prescription-medicines-mexico.md` and are proposals; the evidence form, what is done with the prescription, and retention are open (P-08; IQ-12). The cashier sees only the folio of a hospital prescription and the evidence the sale needs, never dosage, instructions, or diagnosis (RN-31).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK | | Surrogate key |
| sale_id | int | no | | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Sale the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order on the receipt |
| medication_id | int | yes | | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medication sold, when applicable |
| service_id | smallint | yes | | FK → service.service_id | | Service sold, when applicable |
| service_request_id | int | yes | | FK → service_request.service_request_id | CK present when service_id is present; UQ uq_sale_line_service_request filtered where not null | Service request this line pays through the cashier channel; a walk-in service sale creates the request; a request prepaid online is never sold again (RN-33) |
| quantity | int | no | | | CK quantity > 0 | Quantity in the medication's sellable unit, or number of services (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Price per unit frozen at sale time |
| prescription_source | varchar(10) | yes | | | CK prescription_source in (hospital, external); CK present when the medication requires a prescription (fractions I–IV, D-49), enforced by the sale procedure (cross-table); CK null when medication_id is null | Whether the presented prescription was issued by this hospital or externally (proposed; docs/12; P-08; IQ-12) |
| prescription_id | int | yes | | FK → prescription.prescription_id | CK present exactly when prescription_source = hospital | Hospital prescription presented; the key grants no read access, which server-side authorization controls, and the cashier sees its folio only (RN-31) (proposed; docs/12; P-08; IQ-12) |
| prescriber_name | nvarchar(180) | yes | | | CK present exactly when prescription_source = external | Prescriber name as read from an external prescription (proposed; docs/12; P-08; IQ-12) |
| prescriber_license | varchar(20) | yes | | | CK present exactly when prescription_source = external | Prescriber's cédula profesional as read (proposed; docs/12; P-08; IQ-12) |
| prescribed_on | date | yes | | | CK present exactly when prescription_source = external | Prescription date as read (proposed; docs/12; P-08; IQ-12) |
| document_action | varchar(10) | yes | | | CK document_action in (returned, stamped, retained); CK present exactly when prescription_source is not null | What was done with the prescription; which action each class requires is open (proposed; docs/12; P-08; IQ-12) |
| prescription_verified_by_account_id | int | yes | | FK → user_account.user_account_id | CK present exactly when prescription_source is not null | Cashier who verified the prescription before recording the sale (D-38) |
| prescription_verified_at | datetime2(3) | yes | | | CK present exactly when prescription_source is not null | Verification instant in UTC, before the sale is finalized (D-38) |

### stock_movement

Immutable record of every change to a medication's stock, in its sellable unit: entries and adjustments by the administrator, and decrements produced by finalized sales. The cached balance in `medication` is reconciled against these rows (proposed, PRN-03). Movements are never altered (D-38); whether an approved sale void restores stock is open (P-07), and any such effect would be a new compensating row.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| stock_movement_id | bigint | no | identity | PK | | Surrogate key |
| medication_id | int | no | | FK → medication.medication_id | | Medication moved |
| movement_type | varchar(12) | no | | | CK movement_type in (entry, sale, adjustment) | Kind of movement |
| quantity | int | no | | | CK quantity <> 0; CK quantity > 0 when movement_type = entry; CK quantity < 0 when movement_type = sale | Signed quantity in sellable units |
| sale_line_id | int | yes | | FK → sale_line.sale_line_id | CK present when movement_type = sale | Sale line that consumed stock |
| reason | nvarchar(300) | yes | | | CK present when movement_type = adjustment | Explicit reason for adjustments |
| created_by_kind | varchar(10) | no | | | CK created_by_kind in (system, account) | System for sale decrements; account for entries and adjustments |
| created_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when created_by_kind = account | Administrator who recorded the entry or adjustment |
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
| actor_kind | varchar(12) | no | | | CK actor_kind in (patient, doctor, receptionist, system) | Who performed the change; system for payment verification and expiration |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Account that performed the change |
| reason | nvarchar(300) | yes | | | | Reason recorded with cancellations and resolutions |

### consultation_history_log

Doctor–patient consultation history audit log with the fields the source requires (S1 p. 4), written on consultation outcomes and on cancellation-request decisions. The prescription reference is an opaque value for reception (RN-14). Insert and select only (RN-17). How an incomplete consultation (D-36) is recorded here waits for P-28.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_history_log_id | bigint | no | identity | PK | | History identifier |
| actor_kind | varchar(12) | no | | | CK actor_kind in (patient, doctor, receptionist, system) | User performing the action |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Account of the actor |
| client_ip | varchar(45) | yes | | | | Machine or IP address, optional in the source |
| appointment_id | int | no | | FK → appointment.appointment_id | | Appointment concerned |
| appointment_folio | varchar(20) | no | | | | Appointment reference number, snapshot |
| appointment_date | date | no | | | | Appointment date in hospital local time, snapshot |
| appointment_time | time(0) | no | | | | Appointment time in hospital local time, snapshot |
| patient_id | int | no | | FK → patient.patient_id | | Patient identifier |
| prescription_folio | varchar(20) | yes | | | | Prescription reference number, opaque for reception |
| doctor_id | int | no | | FK → doctor.doctor_id | | Doctor identifier |
| consultation_outcome | varchar(20) | no | | | CK consultation_outcome in (completed, no_show, canceled_by_doctor, request_rejected) | Consultation status; the source names completed and no-show, which reception records after the 15-minute grace period (D-43); the other two record the cancellation process |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty, snapshot |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | | Consultation room, snapshot |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |

### account_event_log

Insert-only log of account and record events (D-27; RN-44), keyed by internal keys and never by the formatted login identifier: staff account creation, institutional identifier issuance, deactivation, reactivation, role changes, doctor specialty changes, rejected attempts to modify an identifier, login attempts, the registration, deactivation, and reactivation of records without an account (technicians, D-33, and patients without an account), and the automatic linking of a former minor's own adult account to their record, written by the system in the same transaction that ends the guardian links (D-34; D-45). Actors follow D-35 and D-47: a receptionist for doctor, receptionist, technician, and cashier registrations and for patient, doctor, cashier, and technician deactivations and reactivations; the administrator for receptionist account creation, deactivation, and reactivation (D-47); no role holds role changes (P-02). Insert and select only (RN-17); no application role updates or deletes rows.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| account_event_log_id | bigint | no | identity | PK | | Surrogate key |
| user_account_id | int | yes | | FK → user_account.user_account_id | CK present unless event_type = login_failed or the event concerns a record without an account (employee_id or patient_id present) | Account concerned, by internal key; null for a failed login that matched no account and for events on records without an account |
| employee_id | int | yes | | FK → employee.employee_id | CK present when event_type in (record_registered, record_deactivated, record_reactivated) and patient_id is null | Technician record concerned, which has no account (D-33; D-35) |
| patient_id | int | yes | | FK → patient.patient_id | CK present when event_type = adult_account_linked | Patient record concerned when it has no account, or the record a former minor's own adult account was linked to (D-34; D-35; D-45) |
| event_type | varchar(32) | no | | | CK event_type in (account_created, identifier_issued, deactivated, reactivated, role_changed, specialty_changed, identifier_change_rejected, login_succeeded, login_failed, record_registered, record_deactivated, record_reactivated, adult_account_linked) | What happened |
| attempted_login | nvarchar(254) | yes | | | CK present when event_type = login_failed and user_account_id is null | Login value typed in a failed attempt that matched no account, normalized; never a password |
| old_value | nvarchar(100) | yes | | | | Previous value for role and specialty changes, or the identifier an edit tried to change |
| new_value | nvarchar(100) | yes | | | | New value for role and specialty changes, the issued identifier, or the rejected replacement |
| actor_kind | varchar(14) | no | | | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Who acted; system for automatic events |
| actor_account_id | int | yes | | FK → user_account.user_account_id | CK present when actor_kind <> system | Internal key of the actor |
| client_ip | varchar(45) | yes | | | | Client address when known |
| reason | nvarchar(300) | yes | | | CK present when event_type in (deactivated, reactivated, record_deactivated, record_reactivated, identifier_change_rejected) | Reason recorded with deactivations, reactivations of accounts and of records without an account, and rejected edits (RF-03; RN-15) |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |
