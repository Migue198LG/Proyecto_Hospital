# Data model and data dictionary

Status: draft v0.2, 2026-10-17. Canonical source for the data dictionary (the Excel workbook is generated from the "Data dictionary" section by `../scripts/data_dictionary_xlsx.py`), for the logical entity-relationship model, and for the normalization notes. Entities come from S1 (`06-source-requirements.md`); shapes marked "(proposed)" come from `../plans/2026-10-16-project-plan.md` through PRN-07–PRN-14 and are not approved; clauses marked "(D-24)" follow the review corrections recorded in `00-context.md`; tables and clauses marked "(D-25)" follow the consultation workflow decided on 2026-10-17 (service order and pending payment order). Nothing described here is implemented; the SQL schema will be derived from this document in a later milestone.

## 1. Status and conventions

- Names: English `snake_case`; singular table names; surrogate key `<table>_id`; `created_at` for the insertion instant; actor columns `actor_account_id` (nullable) with `actor_kind`, whose values include `system` for jobs and integrations (proposed).
- Types: instants are `datetime2(3)` in UTC with `SYSUTCDATETIME()` as the clock; calendar dates are `date`; recurring local times are `time(0)`; money is `decimal(12,2)` in MXN; free text is `nvarchar`; codes are `varchar` (proposed).
- Fixed catalogs: the seven appointment statuses keep the source numbering (RN-09); the five roles follow D-01.
- Money: refund entitlements round to two decimals with ties away from zero; each medication has one explicit sellable unit shared by stock and sales (D-24).
- Time of payment: the provider's verified payment time and the system's receipt and verification times are separate columns; the deadline check is inclusive (D-24).
- Freezing: an appointment stores the specialty, room, price, policy, start, and end that applied when it was booked (PRN-05); an issued prescription stores the doctor and patient data as printed (PRN-14).
- Dictionary format: one `### table_name` heading per table, one paragraph stating its purpose, then a table with exactly the columns Column, Type, Null, Default, Key, Constraints, and Description. `Null` is `yes` or `no`; `Key` is `PK`, `FK → table.column`, or empty. The exporter rejects any deviation.

## 2. Entity inventory

Basis legend: S1 = entity required by the source; S1\* = source entity whose shape follows a proposal; P = table that exists only because of a proposal. The count is 38 tables; it is a starting point, not a commitment.

| Group | Table | Purpose | Basis |
| --- | --- | --- | --- |
| Access | `role` | Five fixed roles | D-01; row-count exemption (IQ-06) |
| Access | `user_account` | Login identity with one role; optional for patients | S1 login module; one role per account proposed (P-02) |
| People | `employee` | Employee number, hire date, structured name, CURP, contact, active flag | S1 |
| People | `doctor` | One-to-one extension of employee: professional license, current specialty | S1; RN-12/RN-13 |
| People | `patient` | Structured name, birth date, sex, CURP, contact data, optional account, responsible adult for minors | S1\*; PRN-12 (P-09) |
| Catalog | `specialty` | Name, current consultation price, active flag | S1; RN-18/RN-19 |
| Catalog | `consultation_room` | Room code and name | S1 |
| Catalog | `service` | Additional services with price and scope (general or specialty) | S1; RN-18; scope D-25 |
| Catalog | `specialty_service` | Candidate link between a specialty and the services its doctors may indicate in a consultation | P; D-25; PRN-15 (P-20) |
| Catalog | `medication` | Name, presentation, explicit sellable unit, unit price, cached stock balance | S1\*; sellable unit D-24; stock balance proposed (P-08) |
| Scheduling | `schedule_block` | Weekly working block: doctor, weekday, local start and end, room, effective dates | S1\* working schedule; PRN-07 (P-03) |
| Scheduling | `doctor_unavailability` | Dated intervals when a doctor is not available | P; PRN-07 |
| Scheduling | `appointment_status` | Seven fixed statuses | S1; RN-09; exemption (IQ-06) |
| Scheduling | `cancellation_policy` | Versioned refund thresholds and percentages frozen on appointments | PRN-05; exemption (IQ-06) |
| Scheduling | `appointment` | Reference folio, patient, doctor, frozen specialty/room/price/policy, UTC start and end, status, payment deadline, cancellation data | S1\*; RN-01–RN-09; PRN-07/PRN-13 |
| Scheduling | `cancellation_request` | Doctor's cancellation request with reception's decision | S1\*; RN-08 |
| Payments | `payment_reference` | Línea de captura per appointment: reference, amount, issue and expiry instants, state | S1\* payment; D-04; PRN-09 (P-01) |
| Payments | `payment_provider_event` | Raw provider notifications with deduplication key, provider payment time, system receipt and verification times, match result, and who or what resolved it, when, and with which financial outcome | P; D-24; PRN-04/PRN-09 (P-01/P-05) |
| Payments | `consultation_payment` | Verified payment: amount, provider transaction id, authoritative paid-at instant | S1\*; PRN-04 |
| Payments | `refund_request` | Entitlement amount, operation key, processing state, evidence | P; RN-07/RN-08 (P-07) |
| Payments | `guardian_access_grant` | Time-limited access for a verified responsible adult to one appointment's payment reference and payment/refund status, with expiry and reissue after contact verification | D-24, only if PRN-12 is adopted (P-09) |
| Clinical | `medical_record` | One per patient: blood type and allergy-status marker | S1\* |
| Clinical | `patient_allergy` | Multivalued allergies as linked versions with author, instant, inactive state, reason, and the version they correct | S1\*; D-24; PRN-14 |
| Clinical | `patient_condition` | Multivalued previous conditions, same versioned pattern | S1\*; D-24; PRN-14 |
| Clinical | `consultation` | Per appointment: start and closure, weight, height, diagnosis, treatment, observations | S1\*; RF-11/RF-16 (IQ-04) |
| Clinical | `consultation_addendum` | Reasoned, linked corrections after closure | D-24; PRN-14 (P-12) |
| Clinical | `prescription` | Folio, issue instant, frozen doctor name and license, patient name and age, text; supersedes link | S1\*; RF-12; PRN-14 |
| Clinical | `prescription_item` | Multivalued medications: free-text snapshot, optional catalog reference, instructions | S1\* |
| Clinical | `service_order` | Services indicated by the doctor during a consultation; draft until closure, then issued | D-25; RN-29; lifecycle PRN-16 (P-19) |
| Clinical | `service_order_item` | One row per indicated service with quantity and clinical indication | D-25 |
| Sales | `payment_order` | Pending payment order issued at consultation closure for the cashier: folio, patient, state, frozen total, validity; no clinical content | D-25; RN-30/RN-31; PRN-16 (P-18/P-19) |
| Sales | `payment_order_item` | Exactly one service or one medication per line with quantity, frozen price, optional flag, and the clinical line it came from | D-25; P-18 |
| Sales | `sale` | Cashier, registered patient or named walk-in customer, optional pending payment order collected, draft or finalized state, instant, receipt folio | S1; RN-16/RN-22; draft state D-24; order link D-25 |
| Sales | `sale_line` | Exactly one medication or one service, quantity, frozen unit price | S1 |
| Sales | `stock_movement` | Immutable entries, decrements, and adjustments in the sellable unit, reconciling the cached balance | P; D-24; PRN-03 (P-08) |
| Sales | `sale_incident` | Recorded error on a finalized sale with reason, cashier, and administrator review outcome; no money or stock change | D-24; reversal workflow P-07 |
| Audit | `appointment_status_log` | Source fields plus old and new status, actor, reason | S1; RN-17 |
| Audit | `consultation_history_log` | Source fields including optional IP and the opaque prescription reference | S1; RN-17; RN-14 |

## 3. Logical entity-relationship model

<!-- er-panels:start -->
Generated by `../scripts/er_panels.py` from the dictionary below; edit the dictionary, not the diagrams. Crow's foot notation: `||` exactly one, `|o` zero or one, `o{` zero or more, `|{` one or more. Each relationship is labeled with the foreign-key column and drawn once, in the panel where the child table shows its attributes; tables repeated without attributes are context. Attribute types omit length and precision, which the dictionary gives. Composite and multivalued attributes appear as columns and child tables; see the mapping in section 4.

### Overview: entities and relationships

```mermaid
%% export: er-logical-overview xd
erDiagram
    role ||--o{ user_account : ""
    user_account ||--o| employee : ""
    employee ||--o| doctor : ""
    specialty ||--o{ doctor : ""
    user_account |o--o| patient : ""
    user_account |o--o{ patient : ""
    specialty ||--o| specialty_service : ""
    service ||--o{ specialty_service : ""
    doctor ||--o{ schedule_block : ""
    consultation_room ||--o{ schedule_block : ""
    user_account ||--o{ schedule_block : ""
    doctor ||--o{ doctor_unavailability : ""
    user_account ||--o{ doctor_unavailability : ""
    patient ||--o| appointment : ""
    doctor ||--o| appointment : ""
    specialty ||--o{ appointment : ""
    consultation_room ||--o| appointment : ""
    cancellation_policy ||--o{ appointment : ""
    appointment_status ||--o{ appointment : ""
    user_account ||--o{ appointment : ""
    user_account |o--o{ appointment : ""
    appointment ||--o| cancellation_request : ""
    doctor ||--o{ cancellation_request : ""
    user_account |o--o{ cancellation_request : ""
    appointment ||--o| payment_reference : ""
    payment_reference |o--o{ payment_provider_event : ""
    user_account |o--o{ payment_provider_event : ""
    appointment ||--o| consultation_payment : ""
    payment_reference ||--o{ consultation_payment : ""
    payment_provider_event ||--o| consultation_payment : ""
    appointment ||--o{ refund_request : ""
    consultation_payment ||--o{ refund_request : ""
    user_account |o--o{ refund_request : ""
    appointment ||--o{ guardian_access_grant : ""
    patient ||--o{ guardian_access_grant : ""
    user_account ||--o{ guardian_access_grant : ""
    patient ||--o| medical_record : ""
    medical_record ||--o{ patient_allergy : ""
    doctor ||--o{ patient_allergy : ""
    patient_allergy |o--o| patient_allergy : ""
    medical_record ||--o{ patient_condition : ""
    doctor ||--o{ patient_condition : ""
    patient_condition |o--o| patient_condition : ""
    appointment ||--o| consultation : ""
    doctor ||--o{ consultation : ""
    medical_record ||--o{ consultation : ""
    consultation ||--o{ consultation_addendum : ""
    doctor ||--o{ consultation_addendum : ""
    consultation ||--o{ prescription : ""
    prescription |o--o| prescription : ""
    prescription ||--o| prescription_item : ""
    medication |o--o{ prescription_item : ""
    consultation ||--o| service_order : ""
    service_order ||--o| service_order_item : ""
    service ||--o{ service_order_item : ""
    consultation ||--o| payment_order : ""
    patient ||--o{ payment_order : ""
    payment_order ||--o| payment_order_item : ""
    service |o--o{ payment_order_item : ""
    medication |o--o{ payment_order_item : ""
    service_order_item |o--o{ payment_order_item : ""
    prescription_item |o--o{ payment_order_item : ""
    user_account ||--o{ sale : ""
    patient |o--o{ sale : ""
    payment_order |o--o| sale : ""
    sale ||--o| sale_line : ""
    medication |o--o{ sale_line : ""
    service |o--o{ sale_line : ""
    medication ||--o{ stock_movement : ""
    sale_line |o--o{ stock_movement : ""
    user_account |o--o{ stock_movement : ""
    sale ||--o{ sale_incident : ""
    user_account ||--o{ sale_incident : ""
    user_account |o--o{ sale_incident : ""
    appointment ||--o{ appointment_status_log : ""
    appointment_status |o--o{ appointment_status_log : ""
    appointment_status ||--o{ appointment_status_log : ""
    specialty ||--o{ appointment_status_log : ""
    cancellation_policy ||--o{ appointment_status_log : ""
    user_account |o--o{ appointment_status_log : ""
    user_account |o--o{ consultation_history_log : ""
    appointment ||--o{ consultation_history_log : ""
    patient ||--o{ consultation_history_log : ""
    doctor ||--o{ consultation_history_log : ""
    specialty ||--o{ consultation_history_log : ""
    consultation_room ||--o{ consultation_history_log : ""
```

### Panel 1: scheduling and online payments

```mermaid
%% export: er-logical-scheduling-payments xd
erDiagram
    doctor ||--o{ schedule_block : doctor_id
    consultation_room ||--o{ schedule_block : consultation_room_id
    user_account ||--o{ schedule_block : created_by_account_id
    doctor ||--o{ doctor_unavailability : doctor_id
    user_account ||--o{ doctor_unavailability : created_by_account_id
    patient ||--o| appointment : patient_id
    doctor ||--o| appointment : doctor_id
    specialty ||--o{ appointment : specialty_id
    consultation_room ||--o| appointment : consultation_room_id
    cancellation_policy ||--o{ appointment : cancellation_policy_id
    appointment_status ||--o{ appointment : appointment_status_id
    user_account ||--o{ appointment : booked_by_account_id
    user_account |o--o{ appointment : canceled_by_account_id
    appointment ||--o| cancellation_request : appointment_id
    doctor ||--o{ cancellation_request : requested_by_doctor_id
    user_account |o--o{ cancellation_request : decided_by_account_id
    appointment ||--o| payment_reference : appointment_id
    payment_reference |o--o{ payment_provider_event : payment_reference_id
    user_account |o--o{ payment_provider_event : resolved_by_account_id
    appointment ||--o| consultation_payment : appointment_id
    payment_reference ||--o{ consultation_payment : payment_reference_id
    payment_provider_event ||--o| consultation_payment : payment_provider_event_id
    appointment ||--o{ refund_request : appointment_id
    consultation_payment ||--o{ refund_request : consultation_payment_id
    user_account |o--o{ refund_request : created_by_account_id
    appointment ||--o{ guardian_access_grant : appointment_id
    patient ||--o{ guardian_access_grant : patient_id
    user_account ||--o{ guardian_access_grant : issued_by_account_id
    schedule_block {
        int schedule_block_id PK
        int doctor_id FK
        tinyint weekday
        time start_local
        time end_local
        smallint consultation_room_id FK
        date effective_from
        date effective_to
        int created_by_account_id FK
        datetime2 created_at
    }
    doctor_unavailability {
        int doctor_unavailability_id PK
        int doctor_id FK
        datetime2 start_at
        datetime2 end_at
        nvarchar reason
        int created_by_account_id FK
        datetime2 created_at
    }
    appointment_status {
        tinyint appointment_status_id PK
        nvarchar name_es UK
        bit is_terminal
    }
    cancellation_policy {
        smallint cancellation_policy_id PK
        nvarchar name UK
        smallint full_refund_min_hours
        smallint half_refund_min_hours
        decimal full_refund_percent
        decimal half_refund_percent
        decimal late_refund_percent
        date effective_from
        date effective_to
    }
    appointment {
        int appointment_id PK
        varchar folio UK
        int patient_id FK, UK
        int doctor_id FK, UK
        smallint specialty_id FK
        smallint consultation_room_id FK, UK
        smallint cancellation_policy_id FK
        tinyint appointment_status_id FK
        datetime2 start_at
        datetime2 end_at
        decimal price
        datetime2 payment_deadline_at
        int booked_by_account_id FK
        datetime2 canceled_at
        int canceled_by_account_id FK
        nvarchar cancellation_reason
        nvarchar cancellation_evidence
        decimal refund_entitlement
        datetime2 created_at
    }
    cancellation_request {
        int cancellation_request_id PK
        int appointment_id FK, UK
        int requested_by_doctor_id FK
        nvarchar reason
        datetime2 requested_at
        varchar state
        int decided_by_account_id FK
        datetime2 decided_at
        nvarchar decision_note
    }
    payment_reference {
        int payment_reference_id PK
        int appointment_id FK, UK
        varchar reference_code UK
        decimal amount
        char currency
        datetime2 issued_at
        datetime2 expires_at
        varchar state
        varchar provider_reference
    }
    payment_provider_event {
        bigint payment_provider_event_id PK
        int payment_reference_id FK
        varchar dedup_key UK
        varchar provider_transaction_id
        varchar reference_code
        decimal amount
        char currency
        datetime2 provider_paid_at
        datetime2 received_at
        datetime2 verified_at
        nvarchar raw_payload
        varchar match_result
        varchar resolved_by_kind
        int resolved_by_account_id FK
        datetime2 resolved_at
        varchar resolution_outcome
    }
    consultation_payment {
        int consultation_payment_id PK
        int appointment_id FK, UK
        int payment_reference_id FK
        bigint payment_provider_event_id FK, UK
        varchar provider_transaction_id UK
        decimal amount
        char currency
        datetime2 provider_paid_at
        datetime2 verified_at
        datetime2 created_at
    }
    refund_request {
        int refund_request_id PK
        int appointment_id FK
        int consultation_payment_id FK
        uniqueidentifier operation_key UK
        decimal amount
        varchar origin
        varchar state
        datetime2 requested_at
        datetime2 executed_at
        varchar provider_refund_id
        nvarchar evidence_reference
        nvarchar failure_reason
        varchar created_by_kind
        int created_by_account_id FK
    }
    guardian_access_grant {
        int guardian_access_grant_id PK
        int appointment_id FK
        int patient_id FK
        nvarchar guardian_contact
        datetime2 contact_verified_at
        varchar token_hash UK
        datetime2 issued_at
        datetime2 expires_at
        datetime2 revoked_at
        int issued_by_account_id FK
    }
```

### Panel 2: people and clinical records

```mermaid
%% export: er-logical-people-clinical xd
erDiagram
    role ||--o{ user_account : role_id
    user_account ||--o| employee : user_account_id
    employee ||--o| doctor : doctor_id
    specialty ||--o{ doctor : specialty_id
    user_account |o--o| patient : user_account_id
    user_account |o--o{ patient : registered_by_account_id
    patient ||--o| medical_record : patient_id
    medical_record ||--o{ patient_allergy : medical_record_id
    doctor ||--o{ patient_allergy : recorded_by_doctor_id
    patient_allergy |o--o| patient_allergy : supersedes_patient_allergy_id
    medical_record ||--o{ patient_condition : medical_record_id
    doctor ||--o{ patient_condition : recorded_by_doctor_id
    patient_condition |o--o| patient_condition : supersedes_patient_condition_id
    appointment ||--o| consultation : appointment_id
    doctor ||--o{ consultation : doctor_id
    medical_record ||--o{ consultation : medical_record_id
    consultation ||--o{ consultation_addendum : consultation_id
    doctor ||--o{ consultation_addendum : doctor_id
    consultation ||--o{ prescription : consultation_id
    prescription |o--o| prescription : supersedes_prescription_id
    prescription ||--o| prescription_item : prescription_id
    medication |o--o{ prescription_item : medication_id
    role {
        tinyint role_id PK
        varchar code UK
        nvarchar name_es
    }
    user_account {
        int user_account_id PK
        tinyint role_id FK
        nvarchar login_email UK
        varchar password_hash
        bit is_active
        datetime2 created_at
        datetime2 deactivated_at
    }
    employee {
        int employee_id PK
        int user_account_id FK, UK
        varchar employee_number UK
        nvarchar first_name
        nvarchar last_name_paternal
        nvarchar last_name_maternal
        char curp UK
        date hire_date
        nvarchar contact_email
        varchar phone
        bit is_active
        datetime2 created_at
    }
    doctor {
        int doctor_id PK, FK
        varchar professional_license UK
        smallint specialty_id FK
        bit is_active
        datetime2 created_at
    }
    patient {
        int patient_id PK
        int user_account_id FK, UK
        nvarchar first_name
        nvarchar last_name_paternal
        nvarchar last_name_maternal
        date birth_date
        char sex
        char curp UK
        nvarchar contact_email
        varchar phone
        nvarchar guardian_name
        nvarchar guardian_relationship
        varchar guardian_phone
        int registered_by_account_id FK
        bit is_active
        datetime2 created_at
    }
    medical_record {
        int medical_record_id PK
        int patient_id FK, UK
        varchar blood_type
        varchar allergy_status
        datetime2 created_at
    }
    patient_allergy {
        int patient_allergy_id PK
        int medical_record_id FK
        nvarchar description
        int recorded_by_doctor_id FK
        datetime2 recorded_at
        bit is_active
        datetime2 inactivated_at
        nvarchar inactivation_reason
        int supersedes_patient_allergy_id FK
    }
    patient_condition {
        int patient_condition_id PK
        int medical_record_id FK
        nvarchar description
        int recorded_by_doctor_id FK
        datetime2 recorded_at
        bit is_active
        datetime2 inactivated_at
        nvarchar inactivation_reason
        int supersedes_patient_condition_id FK
    }
    consultation {
        int consultation_id PK
        int appointment_id FK, UK
        int doctor_id FK
        int medical_record_id FK
        datetime2 started_at
        datetime2 closed_at
        decimal weight_kg
        decimal height_cm
        nvarchar findings
        nvarchar diagnosis
        nvarchar treatment
        nvarchar observations
    }
    consultation_addendum {
        int consultation_addendum_id PK
        int consultation_id FK
        int doctor_id FK
        nvarchar addendum_text
        nvarchar reason
        datetime2 created_at
    }
    prescription {
        int prescription_id PK
        varchar folio UK
        int consultation_id FK
        datetime2 issued_at
        nvarchar doctor_name_snapshot
        varchar doctor_license_snapshot
        nvarchar patient_name_snapshot
        tinyint patient_age_years
        nvarchar diagnosis
        nvarchar treatment
        nvarchar observations
        int supersedes_prescription_id FK
        bit is_superseded
    }
    prescription_item {
        int prescription_item_id PK
        int prescription_id FK, UK
        smallint line_number
        int medication_id FK
        nvarchar medication_text
        nvarchar instructions
    }
```

### Panel 3: catalogs and audit logs

```mermaid
%% export: er-logical-catalogs-audit xd
erDiagram
    specialty ||--o| specialty_service : specialty_id
    service ||--o{ specialty_service : service_id
    appointment ||--o{ appointment_status_log : appointment_id
    appointment_status |o--o{ appointment_status_log : old_status_id
    appointment_status ||--o{ appointment_status_log : new_status_id
    specialty ||--o{ appointment_status_log : specialty_id
    cancellation_policy ||--o{ appointment_status_log : cancellation_policy_id
    user_account |o--o{ appointment_status_log : actor_account_id
    user_account |o--o{ consultation_history_log : actor_account_id
    appointment ||--o{ consultation_history_log : appointment_id
    patient ||--o{ consultation_history_log : patient_id
    doctor ||--o{ consultation_history_log : doctor_id
    specialty ||--o{ consultation_history_log : specialty_id
    consultation_room ||--o{ consultation_history_log : consultation_room_id
    specialty {
        smallint specialty_id PK
        nvarchar name UK
        decimal consultation_price
        bit is_active
    }
    consultation_room {
        smallint consultation_room_id PK
        varchar code UK
        nvarchar name
        bit is_active
    }
    service {
        smallint service_id PK
        nvarchar name UK
        decimal price
        varchar scope
        bit is_active
    }
    specialty_service {
        int specialty_service_id PK
        smallint specialty_id FK, UK
        smallint service_id FK
        bit is_active
        datetime2 created_at
    }
    medication {
        int medication_id PK
        nvarchar name UK
        nvarchar presentation
        nvarchar sellable_unit
        decimal unit_price
        int stock_quantity
        bit is_active
    }
    appointment_status_log {
        bigint appointment_status_log_id PK
        int appointment_id FK
        varchar appointment_folio
        datetime2 logged_at
        tinyint old_status_id FK
        tinyint new_status_id FK
        datetime2 appointment_start_at
        smallint specialty_id FK
        decimal price
        smallint cancellation_policy_id FK
        decimal refunded_amount
        varchar actor_kind
        int actor_account_id FK
        nvarchar reason
    }
    consultation_history_log {
        bigint consultation_history_log_id PK
        varchar actor_kind
        int actor_account_id FK
        varchar client_ip
        int appointment_id FK
        varchar appointment_folio
        date appointment_date
        time appointment_time
        int patient_id FK
        varchar prescription_folio
        int doctor_id FK
        varchar consultation_outcome
        smallint specialty_id FK
        smallint consultation_room_id FK
        datetime2 logged_at
    }
```

### Panel 4: service orders, payment orders, and sales

```mermaid
%% export: er-logical-orders-sales xd
erDiagram
    consultation ||--o| service_order : consultation_id
    service_order ||--o| service_order_item : service_order_id
    service ||--o{ service_order_item : service_id
    consultation ||--o| payment_order : consultation_id
    patient ||--o{ payment_order : patient_id
    payment_order ||--o| payment_order_item : payment_order_id
    service |o--o{ payment_order_item : service_id
    medication |o--o{ payment_order_item : medication_id
    service_order_item |o--o{ payment_order_item : service_order_item_id
    prescription_item |o--o{ payment_order_item : prescription_item_id
    user_account ||--o{ sale : cashier_account_id
    patient |o--o{ sale : patient_id
    payment_order |o--o| sale : payment_order_id
    sale ||--o| sale_line : sale_id
    medication |o--o{ sale_line : medication_id
    service |o--o{ sale_line : service_id
    medication ||--o{ stock_movement : medication_id
    sale_line |o--o{ stock_movement : sale_line_id
    user_account |o--o{ stock_movement : created_by_account_id
    sale ||--o{ sale_incident : sale_id
    user_account ||--o{ sale_incident : reported_by_account_id
    user_account |o--o{ sale_incident : reviewed_by_account_id
    service_order {
        int service_order_id PK
        int consultation_id FK, UK
        varchar state
        datetime2 issued_at
        nvarchar clinical_note
        datetime2 created_at
    }
    service_order_item {
        int service_order_item_id PK
        int service_order_id FK, UK
        smallint service_id FK
        smallint quantity
        nvarchar indication
    }
    payment_order {
        int payment_order_id PK
        varchar folio UK
        int consultation_id FK, UK
        int patient_id FK
        nvarchar patient_name_snapshot
        varchar state
        decimal total_amount
        datetime2 issued_at
        datetime2 expires_at
        datetime2 closed_at
        nvarchar close_reason
    }
    payment_order_item {
        int payment_order_item_id PK
        int payment_order_id FK, UK
        smallint line_number
        smallint service_id FK
        int medication_id FK
        int service_order_item_id FK
        int prescription_item_id FK
        nvarchar description_snapshot
        int quantity
        decimal unit_price
        bit is_optional
    }
    sale {
        int sale_id PK
        varchar receipt_folio UK
        int cashier_account_id FK
        int patient_id FK
        nvarchar customer_name
        int payment_order_id FK, UK
        varchar state
        decimal total_amount
        datetime2 finalized_at
        datetime2 created_at
    }
    sale_line {
        int sale_line_id PK
        int sale_id FK, UK
        smallint line_number
        int medication_id FK
        smallint service_id FK
        int quantity
        decimal unit_price
    }
    stock_movement {
        bigint stock_movement_id PK
        int medication_id FK
        varchar movement_type
        int quantity
        int sale_line_id FK
        nvarchar reason
        varchar created_by_kind
        int created_by_account_id FK
        datetime2 created_at
    }
    sale_incident {
        int sale_incident_id PK
        int sale_id FK
        int reported_by_account_id FK
        datetime2 reported_at
        nvarchar description
        varchar review_state
        int reviewed_by_account_id FK
        datetime2 reviewed_at
        nvarchar review_outcome
    }
```

Coverage: 86 foreign keys in the dictionary, 86 relationships drawn across the four panels (28 in er-logical-scheduling-payments, 22 in er-logical-people-clinical, 14 in er-logical-catalogs-audit, 22 in er-logical-orders-sales).
<!-- er-panels:end -->

## 4. Composite and multivalued attributes

The logical model shows composite attributes as separate columns and multivalued attributes as child tables, as crow's foot notation requires. This table keeps the conceptual attributes visible for the rubric.

| Conceptual attribute | Entity | Representation in the logical model | Reason |
| --- | --- | --- | --- |
| Full name (composite: given names, paternal surname, maternal surname) | Patient, employee | Columns `first_name`, `last_name_paternal`, `last_name_maternal` | Atomic values (1NF); Mexican naming |
| Responsible adult (composite: name, relationship, phone) | Patient | Columns `guardian_name`, `guardian_relationship`, `guardian_phone` | PRN-12 (P-09) |
| Allergies (multivalued) | Medical record | Child table `patient_allergy` | PRN-14; linked versions, never deleted (D-24) |
| Previous conditions (multivalued) | Medical record | Child table `patient_condition` | PRN-14; linked versions (D-24) |
| Medications and treatments (multivalued) | Prescription | Child table `prescription_item` | S1 prescription fields |
| Patient age (derived) | Patient, prescription | Not stored in `patient`; calculated from `birth_date` at the relevant date; frozen as `patient_age_years` on the prescription at issuance | Historical documents must not change when time passes |
| Weight and height (per care episode) | Consultation | Columns `weight_kg`, `height_cm` on `consultation`; the record shows the latest values | Proposed relocation (IQ-04) |
| Indicated services (multivalued) | Consultation | Child tables `service_order` and `service_order_item` | D-25; the indication is a clinical record, separate from the prescription |
| Items to pay (multivalued) | Pending payment order | Child table `payment_order_item`, each line pointing to the prescription or service-order line it came from | D-25; the cashier reads only this table and its header (RN-31) |

## 5. Normalization notes

Every table has a single-column surrogate key except the composite uniqueness of line tables, so partial dependencies (2NF) can only arise on those; the notes below concentrate on atomicity (1NF), transitive dependencies (3NF), and the difference between a frozen historical fact and uncontrolled duplication.

| Entity | Key | Notable functional dependencies | 1NF | 2NF | 3NF | Snapshot versus duplication |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | patient → name parts, birth date, sex, CURP, contact, guardian fields | Composite name split into atomic columns; allergies and conditions moved to child tables | Single-column key | Guardian fields depend only on the patient; age is never stored | One responsible adult per minor in this version, so the guardian is an attribute group, not a repeating group |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; child ids | record → blood type, allergy status; version → description, author, time, state, superseded version | Repeating groups became rows | Single-column keys | A description determines nothing else | Linked versions are deliberate clinical history (D-24), not duplication |
| `employee`, `doctor` | `employee_id`; `doctor_id` = `employee_id` | employee → person data; doctor → license, specialty | Atomic | Single-column keys | The specialty name lives in `specialty`; `doctor` holds only the id | The one-to-one extension avoids null license columns for non-doctors |
| `specialty`, `consultation_room`, `service`, `medication` | own ids | id → name, current price, unit, active flag | Atomic | Single-column keys | Prices depend on the catalog id only | Current values; `appointment` and `sale_line` freeze the price in force (PRN-05), a time-stamped fact rather than a transitive dependency |
| `schedule_block`, `doctor_unavailability` | own ids | block → doctor, weekday, local times, room, effective dates | Breaks are separate blocks, not a list inside one row | Single-column keys | Room referenced by id | Effective dates version the schedule without overwriting history |
| `appointment` | `appointment_id` | appointment → patient, doctor, slot, status, deadline, frozen specialty, room, price, policy, cancellation group | Atomic; cancellation data is one optional group | Single-column key | `specialty_id`, `price`, and `cancellation_policy_id` are copies of the facts in force at booking and depend on the appointment, not on the doctor's current specialty | Required by PRN-05 and by the audit log fields; `end_at` is derived from `start_at` and kept with a CHECK for indexing |
| `payment_reference`, `payment_provider_event`, `consultation_payment` | own ids; unique appointment on reference and payment; unique `dedup_key`; unique `provider_transaction_id` | event → raw payload, three instants, match result, resolution | Raw payload kept as one text attribute | Single-column keys | Match result and resolution depend on the event | `provider_paid_at`, `received_at`, and `verified_at` are distinct facts (D-24); `consultation_payment` copies amount and times from the verified event as the snapshot that produced status 2 |
| `refund_request` | `refund_request_id`; unique `operation_key` | request → amount, origin, state, evidence | Atomic | Single-column key | Amount depends on the request, not on the current policy | Entitlement is a computed snapshot with the D-24 rounding rule |
| `consultation`, `consultation_addendum` | `consultation_id`; unique `appointment_id` | consultation → instants, measurements, texts | Atomic; corrections are addendum rows | Single-column keys | `doctor_id` and `medical_record_id` are determined by the appointment and patient; kept as controlled redundancy guarded by a CHECK or trigger that they match | Weight and height per consultation (IQ-04) |
| `prescription`, `prescription_item` | `prescription_id`; unique `folio`; (`prescription_id`, `line_number`) | prescription → snapshots, texts; item → medication text, instructions | Items are rows | Line attributes depend on the whole (prescription, line) key | `medication_text` depends on the item; the catalog reference is optional | Doctor and patient snapshots are issuance facts; immutability and supersession remain PRN-14 |
| `sale`, `sale_line`, `stock_movement`, `sale_incident` | `sale_id`; (`sale_id`, `line_number`); movement and incident ids | sale → cashier, buyer, state, total; line → item, quantity, unit price | Exclusive-or columns (patient or customer name; medication or service) enforced by CHECK | Line attributes depend on the whole line key | `total_amount` is derived from the lines; it is stored only at finalization as the frozen receipt value | `unit_price` is frozen; `medication.stock_quantity` is a controlled derived balance reconciled against movements |
| `service_order`, `service_order_item` | `service_order_id`; unique `consultation_id`; (`service_order_id`, `service_id`) | order → consultation, state, issue instant; item → service, quantity, indication | Indicated services are rows, not a list in the consultation | Item attributes depend on the whole (order, service) key | State and issue instant depend on the order only | The clinical indication stays here and is never copied to the payment order (RN-31) |
| `payment_order`, `payment_order_item` | `payment_order_id`; unique `folio`; unique `consultation_id`; (`payment_order_id`, `line_number`) | order → patient, state, total, instants; line → item, quantity, unit price, origin line | Exclusive-or columns (service or medication) enforced by CHECK | Line attributes depend on the whole line key | `patient_name_snapshot` and `unit_price` are issuance facts that depend on the order, not on the current patient or catalog rows | Frozen for the cashier's document (D-25); the sale freezes its own lines again at collection, so a later catalog change alters neither |
| `appointment_status_log`, `consultation_history_log` | log ids | entry → snapshot fields | Atomic | Single-column keys | Deliberately denormalized to the field lists the source requires | Insert-only snapshots; recomputing them from current rows would change history |

### Planned views and functions (proposed names for the second assessment)

Names come from the project plan and are not implemented; definitions belong to M3. Views: `vw_doctor_schedule` (a doctor's agenda from blocks, unavailability, and appointments), `vw_patient_appointments` (a patient's appointments with status and payment state), `vw_appointment_payment_status` (payment and refund state for the online workflow, never granted to the cashier), and `vw_reception_follow_up_queue` (paid appointments past their end with no recorded outcome, D-24). Functions: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)`, `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)`, and `fn_sale_total(sale_id)`; every function receives its reference instant explicitly instead of reading the clock.

## 6. Deferred tables

Not modeled in this milestone because they depend on the stack or on later decisions: `user_session` (server sessions), `schema_migration` (applied-version ledger), `operation_request` (durable operation identifiers for retries), and an optional `account_audit_log`. Not modeled at all in this version: a separate reconciliation table (covered by the match result in `payment_provider_event`), sale voids, medication batches or expiry dates (P-08), and the fulfillment of an ordered service (who performs it and when, P-19).

## Data dictionary

### role

Fixed catalog of the five roles (D-01). Rows are seeded once; the application never creates roles at runtime.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| role_id | tinyint | no | | PK | | Surrogate key |
| code | varchar(20) | no | | | UQ uq_role_code; CK code in (patient, doctor, receptionist, cashier, administrator) | Stable role code used by authorization checks (RN-20) |
| name_es | nvarchar(40) | no | | | | Display name shown in the Spanish interface |

### user_account

Login identity for every person who signs in. Each account has exactly one role (proposed, P-02); patients registered by reception may have no account.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Surrogate key |
| role_id | tinyint | no | | FK → role.role_id | | Role of the account; changes are audited (proposed) |
| login_email | nvarchar(254) | no | | | UQ uq_user_account_login_email | Login identifier; distinct from a patient's contact email |
| password_hash | varchar(255) | no | | | | Password hash produced by the algorithm chosen in the technical design; never plaintext (RNF-06) |
| is_active | bit | no | 1 | | | Deactivated accounts cannot sign in; accounts are never deleted |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| deactivated_at | datetime2(3) | yes | | | CK deactivated_at is null or deactivated_at >= created_at | Deactivation instant in UTC |

### employee

Hospital staff member (doctor, receptionist, cashier, or administrator) with the employee data the source lists; every employee has exactly one account.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK | | Surrogate key |
| user_account_id | int | no | | FK → user_account.user_account_id | UQ uq_employee_user_account | Login account of the employee |
| employee_number | varchar(20) | no | | | UQ uq_employee_number | Employee number printed on staff records; doctors cannot change it (RN-12) |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname |
| curp | char(18) | no | | | UQ uq_employee_curp; CK format pattern | CURP; format validation only |
| hire_date | date | no | | | CK hire_date <= cast(SYSUTCDATETIME() as date) | Hire date |
| contact_email | nvarchar(254) | yes | | | | Contact email |
| phone | varchar(20) | yes | | | | Contact phone |
| is_active | bit | no | 1 | | | Inactive employees keep their history; records are never deleted |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Registration instant in UTC |

### doctor

One-to-one extension of employee for doctors: professional license and the single active specialty (RN-13). Sensitive fields are read-only for the doctor (RN-12; D-24).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_id | int | no | | PK, FK → employee.employee_id | | Same value as the employee key; one doctor row per doctor employee |
| professional_license | varchar(20) | no | | | UQ uq_doctor_license | Professional license number (cédula) printed on prescriptions |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Current specialty; exactly one at a time (RN-13); changes must not invalidate future appointments (PRN-05) |
| is_active | bit | no | 1 | | | Inactive doctors receive no new bookings |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### patient

Person who receives care. Holds the composite name, identity data, contact data, the optional login account, and the responsible adult required for minors registered by reception (PRN-12).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Surrogate key; also the identifier printed on documents |
| user_account_id | int | yes | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Login account; null when the patient was registered by reception without an account |
| first_name | nvarchar(60) | no | | | | Given names; part of the composite name |
| last_name_paternal | nvarchar(60) | no | | | | Paternal surname; part of the composite name |
| last_name_maternal | nvarchar(60) | yes | | | | Maternal surname; part of the composite name |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Birth date; age is derived at the relevant date and never stored here |
| sex | char(1) | no | | | CK against the value list to be fixed in P-09 | Sex as recorded at registration |
| curp | char(18) | yes | | | UQ uq_patient_curp filtered where not null; CK format pattern | CURP; format validation only, not identity verification |
| contact_email | nvarchar(254) | yes | | | | Contact email; distinct from the login email |
| phone | varchar(20) | yes | | | | Contact phone |
| guardian_name | nvarchar(150) | yes | | | CK the three guardian columns are all null or all present | Responsible adult's full name for minors (PRN-12) |
| guardian_relationship | nvarchar(40) | yes | | | | Relationship of the responsible adult to the minor |
| guardian_phone | varchar(20) | yes | | | | Responsible adult's phone |
| registered_by_account_id | int | yes | | FK → user_account.user_account_id | | Receptionist account that registered the patient; null for self-registration |
| is_active | bit | no | 1 | | | Inactive patients cannot book; records are never deleted |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Registration instant in UTC |

### specialty

Medical specialty with its current consultation price (RN-19); at least ten rows are required (RN-18). The price in force when an appointment is booked is frozen on the appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(80) | no | | | UQ uq_specialty_name | Specialty name shown in Spanish |
| consultation_price | decimal(12,2) | no | | | CK consultation_price >= 0 | Current consultation price in MXN |
| is_active | bit | no | 1 | | | Inactive specialties are hidden from booking but keep their history |

### consultation_room

Physical room where consultations take place; assigned through the doctor's schedule blocks and frozen on each appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_room_id | smallint | no | identity | PK | | Surrogate key |
| code | varchar(10) | no | | | UQ uq_consultation_room_code | Short room code printed on documents |
| name | nvarchar(60) | no | | | | Descriptive room name |
| is_active | bit | no | 1 | | | Inactive rooms cannot be scheduled |

### service

Additional hospital service sold by the cashier, distinct from consultations and medications; at least three are required (RN-18). General services appear in every consultation's catalog; specialty services appear through `specialty_service` (D-25; PRN-15).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(80) | no | | | UQ uq_service_name | Service name shown in Spanish |
| price | decimal(12,2) | no | | | CK price >= 0 | Current price in MXN; frozen on each payment-order line and sale line |
| scope | varchar(10) | no | general | | CK scope in (general, specialty) | general: offered in every consultation and to walk-in customers; specialty: offered through the specialties linked in specialty_service (D-25; PRN-15); walk-in eligibility of specialty services is P-19 |
| is_active | bit | no | 1 | | | Inactive services cannot be indicated or sold |

### specialty_service

Candidate link between a specialty and the specialty-scoped services its doctors may indicate during a consultation (D-25). Rows are proposals until the team approves the catalog (PRN-15; P-20); general services need no row.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK | | Surrogate key |
| specialty_id | smallint | no | | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Specialty whose doctors may indicate the service |
| service_id | smallint | no | | FK → service.service_id | Cross-table rule: service.scope = specialty, enforced by the maintenance procedure | Specialty-scoped service offered |
| is_active | bit | no | 1 | | | Inactive links hide the service from that specialty's consultation catalog |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Link creation instant in UTC |

### medication

Pharmacy catalog item with its explicit sellable unit (D-24) and a cached stock balance reconciled against `stock_movement` (proposed, P-08). Batches and expiry dates are out of scope in this version.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| medication_id | int | no | identity | PK | | Surrogate key |
| name | nvarchar(120) | no | | | UQ uq_medication_name_presentation (name, presentation) | Commercial or generic name |
| presentation | nvarchar(80) | no | | | | Presentation, for example 500 mg tablet box of 10 |
| sellable_unit | nvarchar(30) | no | | | | The one unit in which stock and sales are counted, for example box or tablet (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Current price per sellable unit in MXN; frozen on each sale line |
| stock_quantity | int | no | 0 | | CK stock_quantity >= 0 | Cached balance in sellable units; every change is also a stock movement (PRN-03) |
| is_active | bit | no | 1 | | | Inactive medications cannot be sold |

### schedule_block

Weekly working block of a doctor: weekday, local start and end on the 30-minute grid, room, and effective dates (PRN-07). Breaks are simply gaps between blocks; appointments must fall inside a block (RN-04).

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

Versioned refund policy (RN-07): thresholds in hours before the frozen start and the percentages they grant. The version in force is frozen on each appointment (PRN-05); the row count is exempt from ten records (IQ-06).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK | | Surrogate key |
| name | nvarchar(60) | no | | | UQ uq_cancellation_policy_name | Version name shown on the confirmation document |
| full_refund_min_hours | smallint | no | 48 | | CK full_refund_min_hours > half_refund_min_hours | Minimum hours before start for the full percentage |
| half_refund_min_hours | smallint | no | 24 | | CK half_refund_min_hours > 0 | Minimum hours before start for the partial percentage |
| full_refund_percent | decimal(5,2) | no | 100.00 | | CK between 0 and 100 | Percentage when the full threshold is met |
| half_refund_percent | decimal(5,2) | no | 50.00 | | CK between 0 and 100 | Percentage between the two thresholds |
| late_refund_percent | decimal(5,2) | no | 0.00 | | CK between 0 and 100 | Percentage below the partial threshold, before the start |
| effective_from | date | no | | | | First booking date the version applies to |
| effective_to | date | yes | | | CK effective_to is null or effective_to >= effective_from | Last booking date; null while current |

### appointment

Appointment with the data frozen at booking (PRN-05), its status (RN-09), the inclusive payment deadline (D-24), and the cancellation record. Filtered unique indexes over active statuses 1 and 2 enforce RN-02, RN-03 with PRN-08, PRN-01, and the proposed PRN-13.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_appointment_folio | Appointment reference number printed on the confirmation document; unique, gaps allowed |
| patient_id | int | no | | FK → patient.patient_id | UQ filtered (patient_id, doctor_id) where status in (1, 2); UQ filtered (patient_id, start_at) where status in (1, 2), PRN-13 proposed | Patient who attends |
| doctor_id | int | no | | FK → doctor.doctor_id | UQ filtered (doctor_id, start_at) where status in (1, 2) | Doctor who attends; one active appointment per slot (RN-02) |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty frozen at booking |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | UQ filtered (consultation_room_id, start_at) where status in (1, 2), PRN-01 | Room frozen at booking |
| cancellation_policy_id | smallint | no | | FK → cancellation_policy.cancellation_policy_id | | Policy version frozen at booking |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id | | Current status 1–7; transitions follow the guards table in `03-business-rules.md` |
| start_at | datetime2(3) | no | | | CK minutes in (0, 30) and seconds = 0 | Slot start in UTC on the 30-minute grid (PRN-07) |
| end_at | datetime2(3) | no | | | CK end_at = dateadd(minute, 30, start_at) | Slot end in UTC, exclusive |
| price | decimal(12,2) | no | | | CK price >= 0 | Consultation price frozen at booking (RN-19) |
| payment_deadline_at | datetime2(3) | no | | | CK payment_deadline_at = dateadd(hour, 8, created_at) | Payment deadline; a verified payment is accepted while now <= deadline (RN-06; D-24) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | | Account that booked: the patient or the receptionist acting on their behalf |
| canceled_at | datetime2(3) | yes | | | CK null unless status in (3, 4, 5) | Cancellation instant in UTC |
| canceled_by_account_id | int | yes | | FK → user_account.user_account_id | | Account that canceled; null for the system expiration (status 3) |
| cancellation_reason | nvarchar(300) | yes | | | | Reason recorded at cancellation |
| cancellation_evidence | nvarchar(300) | yes | | | CK required when status = 5 and canceled_at >= start_at | Evidence reference for the exceptional doctor cancellation after the start (D-24) |
| refund_entitlement | decimal(12,2) | yes | | | CK refund_entitlement >= 0 | Entitlement computed at cancellation from the verified payment, rounded half away from zero (D-24); zero is stored, not null |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Booking instant in UTC; origin of the payment deadline |

### cancellation_request

Doctor's request to cancel an appointment, decided by reception (RN-08). It is a process attached to the appointment, not an eighth status; at most one request is pending per appointment.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ filtered (appointment_id) where state = pending | Appointment the doctor asks to cancel |
| requested_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who requests; must be the assigned doctor |
| reason | nvarchar(300) | no | | | | Reason given by the doctor |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Request instant in UTC |
| state | varchar(10) | no | pending | | CK state in (pending, approved, rejected) | Decision state |
| decided_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when state <> pending | Receptionist who decided |
| decided_at | datetime2(3) | yes | | | CK decided_at >= requested_at | Decision instant in UTC; approval before the start cancels with status 5 |
| decision_note | nvarchar(300) | yes | | | | Note recorded with the decision; a rejection leaves the appointment unchanged |

### payment_reference

Línea de captura issued for an appointment at booking (D-04): the reference the patient pays online, its amount, and its validity window, which equals the appointment's payment deadline. One reference per appointment; the issuing provider is open in P-01.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_payment_reference_appointment | Appointment the reference pays for |
| reference_code | varchar(30) | no | | | UQ uq_payment_reference_code | Línea de captura printed on the confirmation document; never a credential |
| amount | decimal(12,2) | no | | | CK amount > 0 | Amount due, equal to the frozen appointment price |
| currency | char(3) | no | MXN | | CK currency = MXN | Currency; one full payment in MXN (proposed) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC |
| expires_at | datetime2(3) | no | | | CK expires_at > issued_at | Validity end, equal to the appointment payment deadline (D-24) |
| state | varchar(12) | no | issued | | CK state in (issued, paid, expired, canceled) | Reference state; derived from the appointment but stored for provider reconciliation |
| provider_reference | varchar(60) | yes | | | | Identifier assigned by the provider, if the selected provider issues one (P-01) |

### payment_provider_event

Every notification received from the online payment service (or labeled simulator), stored raw before any decision, with a deduplication key, the provider's payment time kept apart from the system's receipt and verification times, the match result, and who or what resolved it, when, and with which financial outcome (D-24; PRN-04/PRN-09).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK | | Surrogate key |
| payment_reference_id | int | yes | | FK → payment_reference.payment_reference_id | | Reference the event was matched to; null while unmatched |
| dedup_key | varchar(100) | no | | | UQ uq_payment_provider_event_dedup | Provider event identifier or idempotency key; a repeated key is a duplicate, never a second payment |
| provider_transaction_id | varchar(60) | yes | | | | Transaction identifier reported by the provider |
| reference_code | varchar(30) | yes | | | | Línea de captura as reported by the provider |
| amount | decimal(12,2) | yes | | | CK amount is null or amount > 0 | Amount reported by the provider |
| currency | char(3) | yes | | | | Currency reported by the provider |
| provider_paid_at | datetime2(3) | yes | | | | Payment time asserted by the provider; null when missing or untrusted, never invented (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instant the system received the notification, in UTC |
| verified_at | datetime2(3) | yes | | | CK verified_at is null or verified_at >= received_at | Instant the evidence was verified server-side; compared with the deadline (D-24) |
| raw_payload | nvarchar(max) | no | | | | Notification as received, for audit and reconciliation |
| match_result | varchar(12) | no | pending | | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Outcome of matching the event against references and deadlines |
| resolved_by_kind | varchar(10) | yes | | | CK resolved_by_kind in (system, account) | Whether the system or a person resolved the event |
| resolved_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Person who resolved a parked event (exception owner, P-07) |
| resolved_at | datetime2(3) | yes | | | | Resolution instant in UTC |
| resolution_outcome | varchar(20) | yes | | | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Financial outcome of the resolution (D-24) |

### consultation_payment

Verified consultation payment that marked the appointment paid (status 2). Exactly one per appointment and one per provider transaction (PRN-04); the amount and times are copied from the verified event.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_payment_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_payment_appointment | Paid appointment |
| payment_reference_id | int | no | | FK → payment_reference.payment_reference_id | | Reference that was paid |
| payment_provider_event_id | bigint | no | | FK → payment_provider_event.payment_provider_event_id | UQ uq_consultation_payment_event | Verified event that evidenced the payment |
| provider_transaction_id | varchar(60) | no | | | UQ uq_consultation_payment_transaction | Provider transaction identifier; a repeated identifier is never a second payment (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount > 0 | Amount verified in MXN |
| currency | char(3) | no | MXN | | | Currency |
| provider_paid_at | datetime2(3) | no | | | | Provider payment time (D-24) |
| verified_at | datetime2(3) | no | | | | Verification instant; must be at or before the deadline for status 2 (D-24) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Row creation instant in UTC |

### refund_request

Online refund entitlement created by a cancellation or by an unapplied verified payment, with a durable operation key and the financial processing state. Execution through the selected online mechanism, timing, and exception ownership remain P-07; neither cashier nor reception executes refunds (RN-22).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | | Appointment the refund belongs to |
| consultation_payment_id | int | no | | FK → consultation_payment.consultation_payment_id | | Verified payment being refunded |
| operation_key | uniqueidentifier | no | newid() | | UQ uq_refund_request_operation_key | Durable operation identifier; a retry with the same key returns the same request (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount >= 0 | Entitlement in MXN, rounded to two decimals with ties away from zero (D-24) |
| origin | varchar(20) | no | | | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment) | Why the refund is due |
| state | varchar(12) | no | pending | | CK state in (pending, processing, failed, completed) | Financial processing state; not an appointment status |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |
| executed_at | datetime2(3) | yes | | | CK present when state = completed | Instant the provider confirmed execution |
| provider_refund_id | varchar(60) | yes | | | | Provider refund identifier, the execution evidence |
| evidence_reference | nvarchar(200) | yes | | | | Reference to retained evidence |
| failure_reason | nvarchar(300) | yes | | | CK present when state = failed | Reason reported on failure |
| created_by_kind | varchar(10) | no | system | | CK created_by_kind in (system, account) | Whether the system or a person created the request |
| created_by_account_id | int | yes | | FK → user_account.user_account_id | CK present when created_by_kind = account | Receptionist who approved a doctor cancellation, when applicable |

### guardian_access_grant

Time-limited access for a minor's verified responsible adult to one appointment's payment reference and payment or refund status, with no clinical data (D-24). Exists only if PRN-12 is adopted (P-09); the payment reference itself is never a credential.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_access_grant_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | | The one appointment the grant covers |
| patient_id | int | no | | FK → patient.patient_id | | Minor patient; the responsible adult comes from the patient's guardian columns |
| guardian_contact | nvarchar(254) | no | | | | Verified contact (email or phone) the access was delivered to |
| contact_verified_at | datetime2(3) | no | | | | Instant the contact was verified by reception |
| token_hash | varchar(255) | no | | | UQ uq_guardian_access_grant_token | Hash of the access token; the token is never stored in clear |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC |
| expires_at | datetime2(3) | no | | | CK expires_at <= dateadd(hour, 24, issued_at) | Expiry within 24 hours; reissue requires a new grant after contact verification |
| revoked_at | datetime2(3) | yes | | | | Revocation instant, if revoked before expiry |
| issued_by_account_id | int | no | | FK → user_account.user_account_id | | Receptionist who issued the grant |

### medical_record

One medical record per patient (S1): blood type and an explicit allergy-status marker that distinguishes unknown from no known allergies. Allergies and previous conditions are child tables; weight and height are recorded per consultation (IQ-04).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| medical_record_id | int | no | identity | PK | | Medical record identifier printed on clinical documents |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_medical_record_patient | Patient the record belongs to |
| blood_type | varchar(3) | yes | | | CK blood_type in (A+, A-, B+, B-, AB+, AB-, O+, O-) | Blood type; null when not yet recorded |
| allergy_status | varchar(12) | no | unknown | | CK allergy_status in (unknown, none_known, recorded) | Unknown, no known allergies, or allergies recorded in `patient_allergy` |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### patient_allergy

Multivalued allergies of a medical record as linked versions: a correction creates a new row that references the one it supersedes and keeps the original values, author, time, and reason; rows are deactivated, never deleted (D-24; PRN-14).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK | | Surrogate key |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | | Record the allergy belongs to |
| description | nvarchar(200) | no | | | | Allergy as recorded |
| recorded_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who recorded this version |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| is_active | bit | no | 1 | | | 0 when superseded or deactivated; content is preserved |
| inactivated_at | datetime2(3) | yes | | | CK present when is_active = 0 | Deactivation instant in UTC |
| inactivation_reason | nvarchar(300) | yes | | | CK present when is_active = 0 | Why the version was deactivated or corrected |
| supersedes_patient_allergy_id | int | yes | | FK → patient_allergy.patient_allergy_id | | Version this row corrects; null for the first version |

### patient_condition

Multivalued previous conditions of a medical record, with the same linked-version pattern as `patient_allergy` (D-24; PRN-14).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK | | Surrogate key |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | | Record the condition belongs to |
| description | nvarchar(200) | no | | | | Previous condition as recorded |
| recorded_by_doctor_id | int | no | | FK → doctor.doctor_id | | Doctor who recorded this version |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Recording instant in UTC |
| is_active | bit | no | 1 | | | 0 when superseded or deactivated; content is preserved |
| inactivated_at | datetime2(3) | yes | | | CK present when is_active = 0 | Deactivation instant in UTC |
| inactivation_reason | nvarchar(300) | yes | | | CK present when is_active = 0 | Why the version was deactivated or corrected |
| supersedes_patient_condition_id | int | yes | | FK → patient_condition.patient_condition_id | | Version this row corrects; null for the first version |

### consultation

Clinical encounter of a paid appointment (RF-11): start and closure instants, measurements, findings, diagnosis, treatment, and observations; services indicated during it are in `service_order` (D-25). Closing the consultation moves the appointment to status 6 (RF-16); writing is allowed from the scheduled start until the access window ends (D-24).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_id | int | no | identity | PK | | Surrogate key |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_appointment | Paid appointment being attended; one consultation per appointment |
| doctor_id | int | no | | FK → doctor.doctor_id | | Attending doctor; must be the appointment's doctor |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | | Record of the attended patient |
| started_at | datetime2(3) | no | SYSUTCDATETIME() | | | Start instant in UTC; not earlier than the scheduled start (D-24) |
| closed_at | datetime2(3) | yes | | | CK closed_at is null or closed_at >= started_at | Closure instant; null while open |
| weight_kg | decimal(5,2) | yes | | | CK weight_kg is null or weight_kg > 0 | Weight measured in this consultation (IQ-04) |
| height_cm | decimal(5,1) | yes | | | CK height_cm is null or height_cm > 0 | Height measured in this consultation (IQ-04) |
| findings | nvarchar(max) | yes | | | | Clinical findings of the visit (D-25) |
| diagnosis | nvarchar(max) | yes | | | CK required when closed_at is not null | Diagnosis text |
| treatment | nvarchar(max) | yes | | | CK required when closed_at is not null | Treatment text |
| observations | nvarchar(max) | yes | | | | Observations |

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

### prescription

Prescription issued during a consultation with the fields the source lists (RF-12). Doctor and patient data are frozen at issuance so later profile edits cannot alter the document; immutability and supersession by a corrected prescription are proposals (PRN-14).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_prescription_folio | Prescription reference number; the only value reception may see, as an opaque reference (RN-14) |
| consultation_id | int | no | | FK → consultation.consultation_id | | Consultation that issued it |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC (prescription date) |
| doctor_name_snapshot | nvarchar(180) | no | | | | Doctor name as printed |
| doctor_license_snapshot | varchar(20) | no | | | | Professional license as printed |
| patient_name_snapshot | nvarchar(180) | no | | | | Patient name as printed |
| patient_age_years | tinyint | no | | | CK patient_age_years between 0 and 130 | Age at issuance, frozen; never recalculated |
| diagnosis | nvarchar(max) | no | | | | Diagnosis as printed |
| treatment | nvarchar(max) | no | | | | Treatment as printed |
| observations | nvarchar(max) | yes | | | | Observations as printed |
| supersedes_prescription_id | int | yes | | FK → prescription.prescription_id | | Prescription this one corrects (proposed, PRN-14) |
| is_superseded | bit | no | 0 | | | 1 when a later prescription corrects this one; content stays intact |

### prescription_item

Multivalued medications of a prescription: the text as printed, an optional link to the catalog, and the instructions. A catalog edit never changes an issued prescription.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_item_id | int | no | identity | PK | | Surrogate key |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_item_line (prescription_id, line_number) | Prescription the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order of the line on the document |
| medication_id | int | yes | | FK → medication.medication_id | | Optional catalog reference |
| medication_text | nvarchar(200) | no | | | | Medication as printed, independent of the catalog |
| instructions | nvarchar(300) | no | | | | Dose and instructions as printed |

### service_order

Additional services indicated by the assigned doctor during a consultation (D-25; RN-29). One order per consultation; it is a clinical indication stored with the clinical records, and the cashier never reads it (RN-31).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_order_id | int | no | identity | PK | | Surrogate key |
| consultation_id | int | no | | FK → consultation.consultation_id | UQ uq_service_order_consultation | Consultation in which the services were indicated; one order per consultation |
| state | varchar(10) | no | draft | | CK state in (draft, issued, canceled) | Draft while the consultation is open; issued at closure; canceled only before issue (proposed, PRN-16; P-19) |
| issued_at | datetime2(3) | yes | | | CK present when state = issued | Issue instant in UTC, equal to the consultation closure |
| clinical_note | nvarchar(500) | yes | | | | Doctor's note about the indicated services; never shown to the cashier (RN-31) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Creation instant in UTC |

### service_order_item

Multivalued services of a service order: one row per indicated service with its quantity and clinical indication.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| service_order_item_id | int | no | identity | PK | | Surrogate key |
| service_order_id | int | no | | FK → service_order.service_order_id | UQ uq_service_order_item (service_order_id, service_id) | Order the item belongs to |
| service_id | smallint | no | | FK → service.service_id | Cross-table rule: the service is general or linked to the consultation's specialty in specialty_service, enforced by the indication procedure | Service indicated from the general or specialty catalog (PRN-15) |
| quantity | smallint | no | 1 | | CK quantity > 0 | Number of times the service is indicated |
| indication | nvarchar(300) | yes | | | | Clinical indication for this service; never copied to the payment order (RN-31) |

### payment_order

Pending payment order prepared by the system at consultation closure for the cashier (D-25; RN-30): the indicated services and the prescribed medications the patient will buy, with the data the sale needs and no clinical content (RN-31). The consultation fee is never included (RN-22). Lifecycle values are proposals (PRN-16; P-18/P-19).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_id | int | no | identity | PK | | Surrogate key |
| folio | varchar(20) | no | | | UQ uq_payment_order_folio | Order reference printed for the patient and entered by the cashier |
| consultation_id | int | no | | FK → consultation.consultation_id | UQ uq_payment_order_consultation | Consultation that produced the order; the cashier's view never joins the consultation row |
| patient_id | int | no | | FK → patient.patient_id | | Patient who will pay; the cashier sees name and identifier only |
| patient_name_snapshot | nvarchar(180) | no | | | | Patient name as printed on the order |
| state | varchar(10) | no | pending | | CK state in (pending, paid, canceled, expired) | pending until the collecting sale is finalized; canceled by reception with a reason or expired after the validity period (proposed, PRN-16; P-19) |
| total_amount | decimal(12,2) | no | | | CK total_amount >= 0 | Sum of the lines at issue; frozen reference for the cashier |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Issue instant in UTC, at consultation closure |
| expires_at | datetime2(3) | yes | | | CK expires_at is null or expires_at > issued_at | Validity limit, 30 days proposed (PRN-16; P-19) |
| closed_at | datetime2(3) | yes | | | CK present when state <> pending | Instant the order left the pending state |
| close_reason | nvarchar(300) | yes | | | CK present when state = canceled | Reason recorded by reception for a cancellation |

### payment_order_item

Lines of a pending payment order: exactly one service, from the service order, or one medication, from the prescription, with quantity and the catalog price frozen at issue. Medication lines are optional until P-18 is decided (PRN-16).

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_item_id | int | no | identity | PK | | Surrogate key |
| payment_order_id | int | no | | FK → payment_order.payment_order_id | UQ uq_payment_order_item_line (payment_order_id, line_number) | Order the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order on the document |
| service_id | smallint | yes | | FK → service.service_id | CK exactly one of service_id, medication_id is present | Service to pay, when applicable |
| medication_id | int | yes | | FK → medication.medication_id | | Medication to buy, when applicable |
| service_order_item_id | int | yes | | FK → service_order_item.service_order_item_id | CK present when service_id is present | Service-order line that originated the item |
| prescription_item_id | int | yes | | FK → prescription_item.prescription_item_id | CK present when medication_id is present | Prescription line that originated the item; the cashier sees medication and quantity, never the instructions |
| description_snapshot | nvarchar(200) | no | | | | Item name as printed; no dose or clinical indication (RN-31) |
| quantity | int | no | | | CK quantity > 0 | Number of services, or medication quantity in its sellable unit (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Catalog price frozen at issue; a later price change keeps this value (proposed, PRN-16; P-19) |
| is_optional | bit | no | 0 | | | 1 when the cashier may remove the line at the patient's request; medication lines until P-18 is decided, service lines 0 |

### sale

Cashier sale of medications and additional services to a registered patient or a named walk-in customer (RN-16; RN-22). A sale is a draft until collection; a finalized sale is never edited and errors become incidents (D-24). A sale may collect one pending payment order (D-25) or stand alone for a walk-in customer.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK | | Surrogate key |
| receipt_folio | varchar(20) | yes | | | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized | Sales receipt number, assigned at finalization |
| cashier_account_id | int | no | | FK → user_account.user_account_id | | Cashier who registers the sale |
| patient_id | int | yes | | FK → patient.patient_id | CK exactly one of patient_id, customer_name is present | Registered patient buying, when applicable |
| customer_name | nvarchar(150) | yes | | | | Walk-in customer name when there is no patient registration |
| payment_order_id | int | yes | | FK → payment_order.payment_order_id | UQ uq_sale_payment_order filtered where not null | Pending payment order this sale collects, when it starts from one; finalizing the sale marks the order paid; walk-in sales have none (RN-16; D-25) |
| state | varchar(10) | no | draft | | CK state in (draft, finalized) | Draft until payment is collected (D-24) |
| total_amount | decimal(12,2) | yes | | | CK present when state = finalized; CK total_amount >= 0 | Total frozen at finalization; equals the sum of the lines |
| finalized_at | datetime2(3) | yes | | | CK present when state = finalized | Collection instant in UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Draft creation instant in UTC |

### sale_line

Line of a sale: exactly one medication or one service, the quantity in the sellable unit, and the unit price frozen at the time of sale.

| Column | Type | Null | Default | Key | Constraints | Description |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK | | Surrogate key |
| sale_id | int | no | | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Sale the line belongs to |
| line_number | smallint | no | | | CK line_number > 0 | Order on the receipt |
| medication_id | int | yes | | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medication sold, when applicable |
| service_id | smallint | yes | | FK → service.service_id | | Service sold, when applicable |
| quantity | int | no | | | CK quantity > 0 | Quantity in the medication's sellable unit, or number of services (D-24) |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Price per unit frozen at sale time |

### stock_movement

Immutable record of every change to a medication's stock, in its sellable unit: entries and adjustments by the administrator, and decrements produced by finalized sales. The cached balance in `medication` is reconciled against these rows (proposed, PRN-03).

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

Error reported on a finalized sale for administrator review (D-24). Recording an incident changes no money and no stock; a financial reversal workflow remains open in P-07.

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

Doctor–patient consultation history audit log with the fields the source requires (S1 p. 4), written on consultation outcomes and on cancellation-request decisions. The prescription reference is an opaque value for reception (RN-14). Insert and select only (RN-17).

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
| consultation_outcome | varchar(20) | no | | | CK consultation_outcome in (completed, no_show, canceled_by_doctor, request_rejected) | Consultation status; the source names completed and no-show, the other two record the cancellation process |
| specialty_id | smallint | no | | FK → specialty.specialty_id | | Specialty, snapshot |
| consultation_room_id | smallint | no | | FK → consultation_room.consultation_room_id | | Consultation room, snapshot |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Record instant in UTC |
