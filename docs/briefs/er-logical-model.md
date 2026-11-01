# Brief: logical entity-relationship diagram

Status: draft v0.9, 2026-10-31; the redundant identifier-issuance instant removed from `user_account` in panel 2 (see Result); `line_number` and its composite unique index added to `patient_allergy` and `patient_condition` (41 composite or filtered unique indexes; see Result); v0.8 of 2026-10-27 corrected the key markers so that `UK` marks only an unconditional single-column unique constraint, with the 39 composite or filtered unique indexes listed at table level (see Result); v0.7 of 2026-10-22 covered the tables and columns of D-42–D-49; v0.6 of 2026-10-21 covered the tables and columns of D-32–D-41, for the proposed medication and sale-line columns of the research note `12-prescription-medicines-mexico.md`, and for the corrected application of decision G-1 to `cancellation_request.appointment_id`; earlier updates covered D-30/D-31 and G-1. Producer: Claude Design (Design artifact type), the only producer; the repository renders no diagram. Input for Claude Design: the Spanish mirror of this brief, [`../../espanol/docs/briefs/er-logical-model.md`](../../espanol/docs/briefs/er-logical-model.md), never this English version. Result: see the last section.

## Purpose

First-assessment deliverable "entity-relationship diagram with PK, FK, cardinality, multivalued and composite attributes" (S2, 30%). Readers: the instructor and the team. The academic deliverable is intentionally produced in Spanish only, for the Spanish submission PDF together with the attribute mapping and the dictionary workbook; this English brief is the synchronized project documentation and is not an input for artifact generation, and no English artifact is created.

Sources and decisions: `../07-data-model.md` (the dictionary is canonical for entities, attributes, and keys; the relationship tables between the `er-relationships` markers, generated and checked by `scripts/er_relationships.py`, are canonical for relationships, crow's-foot ends, and panel assignment; section 4 maps composite and multivalued attributes). The model reflects D-24 to D-49 in `../00-context.md` (D-28 as amended by D-35, D-31 as amended by D-40, D-35 as amended by D-47); the medication classification follows D-49, and table-level and column-level proposals, including the prescription-evidence columns taken from `12-prescription-medicines-mexico.md` (P-08; IQ-12), stay labeled in the dictionary. Editable draw.io XML sources of this diagram exist in `espanol/diagramas/` (`er-logical-model-es.xml`) as support for later edits; they are not an input that can override anything, and this brief and the canonical tables of `../07-data-model.md` prevail over them. If this brief and `../07-data-model.md` ever differ, the document prevails and the brief is corrected before commissioning.

## Content

58 entities and 166 relationships in five panels. Each relationship appears in exactly one panel, the one whose home tables include the child; home tables are drawn with all their attributes, and parent tables from other panels are repeated as context boxes with name only. A sixth artboard is an index: the panel map (which entities each panel shows), the notation legend, and the composite and multivalued mapping below. Every entity box shows the Spanish presentation label as its title and the canonical English identifier beneath it; attribute and relationship labels keep the canonical column names. Key markers are `PK`, `FK`, and `UK`, where `UK` marks only a column with an unconditional single-column unique constraint (30 in the dictionary). The other 39 unique indexes, composite (9), filtered (24, of which 19 only to non-null values), or both (6), are listed under their table with their name, ordered columns, and `WHERE` clause, and give none of their columns a `UK` marker; a foreign key that is unique only in such an index keeps its zero-or-more child end (G-1).

### Entities and their Spanish labels

| Identifier | Spanish label | Home panel |
| --- | --- | --- |
| `schedule_block` | Bloque de horario | 1 |
| `doctor_unavailability` | Ausencia del doctor | 1 |
| `appointment_status` | Estado de cita | 1 |
| `cancellation_policy` | Política de cancelación | 1 |
| `appointment` | Cita | 1 |
| `cancellation_request` | Solicitud de cancelación | 1 |
| `service_booking` | Reserva de servicios | 1 |
| `payment_reference` | Línea de captura | 1 |
| `payment_reference_item` | Concepto de línea de captura | 1 |
| `payment_provider_event` | Evento del proveedor de pago | 1 |
| `online_payment` | Pago en línea | 1 |
| `refund_request` | Solicitud de reembolso | 1 |
| `guardian_access_grant` | Acceso temporal del tutor | 1 |
| `consultation_follow_up_case` | Caso de seguimiento de consulta | 1 |
| `appointment_replacement` | Cita de reposición o seguimiento | 1 |
| `role` | Rol | 2 |
| `user_account` | Cuenta de usuario | 2 |
| `employee` | Empleado | 2 |
| `doctor` | Doctor | 2 |
| `patient` | Paciente | 2 |
| `self_reported_health_entry` | Medida reportada por el paciente | 2 |
| `medical_record` | Expediente clínico | 2 |
| `patient_allergy` | Alergia del paciente | 2 |
| `patient_condition` | Padecimiento previo | 2 |
| `consultation` | Consulta | 2 |
| `consultation_addendum` | Adenda de consulta | 2 |
| `consultation_prescription_entry` | Entrada de receta en consulta | 2 |
| `prescription` | Receta | 2 |
| `prescription_item` | Partida de receta | 2 |
| `prescription_email_delivery` | Entrega de receta por correo | 2 |
| `prescription_email_attempt` | Intento de envío de receta | 2 |
| `technician` | Técnico | 2 |
| `technician_qualification` | Habilitación de técnico | 2 |
| `guardian` | Tutor | 2 |
| `patient_guardian` | Vínculo de tutela | 2 |
| `hospital_shift` | Turno hospitalario | 3 |
| `specialty` | Especialidad | 3 |
| `consultation_room` | Consultorio | 3 |
| `service` | Servicio | 3 |
| `specialty_service` | Servicio por especialidad | 3 |
| `medication` | Medicamento | 3 |
| `appointment_status_log` | Bitácora de estados de cita | 3 |
| `consultation_history_log` | Bitácora de historial de consultas | 3 |
| `account_event_log` | Bitácora de eventos de cuenta | 3 |
| `service_order` | Orden de servicio | 4 |
| `service_request` | Solicitud de servicio | 4 |
| `service_request_log` | Historial de solicitud de servicio | 4 |
| `service_payment_incident` | Incidencia de pago de servicio | 4 |
| `check_in` | Registro de llegada | 4 |
| `service_result` | Resultado de servicio | 4 |
| `walk_in_customer` | Cliente sin cuenta | 4 |
| `payment_order` | Orden de pago | 5 |
| `payment_order_item` | Partida de orden de pago | 5 |
| `sale` | Venta | 5 |
| `sale_line` | Línea de venta | 5 |
| `stock_movement` | Movimiento de inventario | 5 |
| `sale_incident` | Incidencia de venta | 5 |
| `sale_void_request` | Solicitud de anulación de venta | 5 |

### Panel 1: scheduling and online payments (`er-logical-scheduling-payments-es`)

Home tables, drawn with every attribute (base type; PK and FK markers as in the dictionary, UK only for an unconditional single-column unique constraint), each followed by its table-level unique indexes:

- `schedule_block` (Bloque de horario): `schedule_block_id` int PK; `doctor_id` int FK; `weekday` tinyint; `start_local` time; `end_local` time; `consultation_room_id` smallint FK; `effective_from` date; `effective_to` date; `created_by_account_id` int FK; `created_at` datetime2.
- `doctor_unavailability` (Ausencia del doctor): `doctor_unavailability_id` int PK; `doctor_id` int FK; `start_at` datetime2; `end_at` datetime2; `reason` nvarchar; `created_by_account_id` int FK; `created_at` datetime2.
- `appointment_status` (Estado de cita): `appointment_status_id` tinyint PK; `name_es` nvarchar UK; `is_terminal` bit.
- `cancellation_policy` (Política de cancelación): `cancellation_policy_id` smallint PK; `name` nvarchar UK; `applies_to` varchar; `full_refund_min_hours` smallint; `half_refund_min_hours` smallint; `full_refund_percent` decimal; `half_refund_percent` decimal; `late_refund_percent` decimal; `effective_from` date; `effective_to` date.
  - Unique index `uq_cancellation_policy_current` (`applies_to`) `WHERE effective_to IS NULL`: filtered.
- `appointment` (Cita): `appointment_id` int PK; `folio` varchar UK; `patient_id` int FK; `doctor_id` int FK; `specialty_id` smallint FK; `consultation_room_id` smallint FK; `hospital_shift_id` tinyint FK; `cancellation_policy_id` smallint FK; `appointment_status_id` tinyint FK; `start_at` datetime2; `end_at` datetime2; `price` decimal; `payment_deadline_at` datetime2; `booked_by_account_id` int FK; `canceled_at` datetime2; `canceled_by_account_id` int FK; `cancellation_reason` nvarchar; `cancellation_evidence` nvarchar; `refund_entitlement` decimal; `created_at` datetime2.
  - Unique index `uq_appointment_patient_doctor_active` (`patient_id`, `doctor_id`) `WHERE appointment_status_id IN (1, 2)`: composite and filtered; RN-03; pending = statuses 1 and 2 per PRN-08 (proposed).
  - Unique index `uq_appointment_patient_start_active` (`patient_id`, `start_at`) `WHERE appointment_status_id IN (1, 2)`: composite and filtered; PRN-13 (proposed).
  - Unique index `uq_appointment_doctor_start_active` (`doctor_id`, `start_at`) `WHERE appointment_status_id IN (1, 2)`: composite and filtered; RN-02; identical starts only.
  - Unique index `uq_appointment_room_start_active` (`consultation_room_id`, `start_at`) `WHERE appointment_status_id IN (1, 2)`: composite and filtered; PRN-01 (proposed).
  - These indexes reject only identical active starts and a second pending appointment with the same doctor; they do not prevent every interval overlap. An appointment lasts two hours (four slots, D-32), so two appointments with different `start_at` values can still overlap: the future booking procedure must also reject intersecting intervals under the resource lock, for the doctor as RN-02 requires and for the patient and the room as PRN-13 and PRN-01 propose. Nothing of this is implemented.
- `cancellation_request` (Solicitud de cancelación): `cancellation_request_id` int PK; `appointment_id` int FK; `requested_by_doctor_id` int FK; `reason` nvarchar; `requested_at` datetime2; `state` varchar; `decided_by_account_id` int FK; `decided_at` datetime2; `decision_note` nvarchar.
  - Unique index `uq_cancellation_request_pending` (`appointment_id`) `WHERE state = 'pending'`: filtered.
- `service_booking` (Reserva de servicios): `service_booking_id` int PK; `folio` varchar UK; `booking_channel` varchar; `patient_id` int FK; `walk_in_customer_id` int FK; `booked_by_account_id` int FK; `cancellation_policy_id` smallint FK; `state` varchar; `payment_deadline_at` datetime2; `canceled_at` datetime2; `canceled_by_account_id` int FK; `cancel_reason` nvarchar; `created_at` datetime2.
- `payment_reference` (Línea de captura): `payment_reference_id` int PK; `appointment_id` int FK; `service_booking_id` int FK; `reference_code` varchar UK; `amount` decimal; `currency` char; `issued_at` datetime2; `expires_at` datetime2; `state` varchar; `provider_reference` varchar.
  - Unique index `uq_payment_reference_appointment` (`appointment_id`) `WHERE appointment_id IS NOT NULL`: filtered to non-null values.
  - Unique index `uq_payment_reference_booking` (`service_booking_id`) `WHERE service_booking_id IS NOT NULL`: filtered to non-null values.
- `payment_reference_item` (Concepto de línea de captura): `payment_reference_item_id` int PK; `payment_reference_id` int FK; `line_number` smallint; `item_kind` varchar; `appointment_id` int FK; `service_request_id` int FK; `description_snapshot` nvarchar; `amount` decimal.
  - Unique index `uq_payment_reference_item_line` (`payment_reference_id`, `line_number`): composite.
  - Unique index `uq_payment_reference_item_appointment` (`appointment_id`) `WHERE appointment_id IS NOT NULL`: filtered to non-null values.
  - Unique index `uq_payment_reference_item_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtered to non-null values.
- `payment_provider_event` (Evento del proveedor de pago): `payment_provider_event_id` bigint PK; `payment_reference_id` int FK; `dedup_key` varchar UK; `provider_transaction_id` varchar; `reference_code` varchar; `amount` decimal; `currency` char; `provider_paid_at` datetime2; `received_at` datetime2; `verified_at` datetime2; `raw_payload` nvarchar; `match_result` varchar; `resolved_by_kind` varchar; `resolved_by_account_id` int FK; `resolved_at` datetime2; `resolution_outcome` varchar.
- `online_payment` (Pago en línea): `online_payment_id` int PK; `payment_reference_id` int FK, UK; `payment_provider_event_id` bigint FK, UK; `provider_transaction_id` varchar UK; `amount` decimal; `currency` char; `provider_paid_at` datetime2; `verified_at` datetime2; `created_at` datetime2.
- `refund_request` (Solicitud de reembolso): `refund_request_id` int PK; `appointment_id` int FK; `service_booking_id` int FK; `consultation_follow_up_case_id` int FK; `online_payment_id` int FK; `operation_key` uniqueidentifier UK; `amount` decimal; `origin` varchar; `state` varchar; `requested_at` datetime2; `executed_at` datetime2; `provider_refund_id` varchar; `evidence_reference` nvarchar; `failure_reason` nvarchar; `created_by_kind` varchar; `created_by_account_id` int FK.
  - Unique index `uq_refund_request_follow_up_case` (`consultation_follow_up_case_id`) `WHERE consultation_follow_up_case_id IS NOT NULL`: filtered to non-null values.
- `guardian_access_grant` (Acceso temporal del tutor): `guardian_access_grant_id` int PK; `appointment_id` int FK; `patient_id` int FK; `guardian_id` int FK; `guardian_contact` nvarchar; `contact_verified_at` datetime2; `token_hash` varchar UK; `issued_at` datetime2; `expires_at` datetime2; `revoked_at` datetime2; `issued_by_account_id` int FK.
- `consultation_follow_up_case` (Caso de seguimiento de consulta): `consultation_follow_up_case_id` int PK; `appointment_id` int FK, UK; `consultation_id` int FK; `opened_by_account_id` int FK; `opened_at` datetime2; `reason` nvarchar; `care_provided` varchar; `patient_choice` varchar; `patient_choice_at` datetime2; `patient_choice_by_account_id` int FK; `case_state` varchar; `refund_decision` varchar; `decided_by_account_id` int FK; `decided_at` datetime2; `decision_reason` nvarchar.
- `appointment_replacement` (Cita de reposición o seguimiento): `appointment_replacement_id` int PK, FK; `replaces_appointment_id` int FK; `replacement_reason` varchar; `consultation_follow_up_case_id` int FK.

Context tables, drawn as a box with name only: `doctor` (Doctor), `consultation_room` (Consultorio), `user_account` (Cuenta de usuario), `patient` (Paciente), `specialty` (Especialidad), `hospital_shift` (Turno hospitalario), `consultation` (Consulta), `service_request` (Solicitud de servicio), `guardian` (Tutor), `walk_in_customer` (Cliente sin cuenta).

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

### Panel 2: people and clinical records (`er-logical-people-clinical-es`)

Home tables, drawn with every attribute (base type; PK and FK markers as in the dictionary, UK only for an unconditional single-column unique constraint), each followed by its table-level unique indexes:

- `role` (Rol): `role_id` tinyint PK; `code` varchar UK; `name_es` nvarchar; `login_prefix` char.
  - Unique index `uq_role_login_prefix` (`login_prefix`) `WHERE login_prefix IS NOT NULL`: filtered to non-null values.
- `user_account` (Cuenta de usuario): `user_account_id` int PK; `role_id` tinyint FK; `login_email` nvarchar; `institutional_login_id` varchar; `password_hash` varchar; `is_active` bit; `created_at` datetime2; `deactivated_at` datetime2; `reactivated_at` datetime2.
  - Unique index `uq_user_account_login_email` (`login_email`) `WHERE login_email IS NOT NULL`: filtered to non-null values.
  - Unique index `uq_user_account_institutional_login_id` (`institutional_login_id`) `WHERE institutional_login_id IS NOT NULL`: filtered to non-null values.
- `employee` (Empleado): `employee_id` int PK; `user_account_id` int FK; `employee_number` varchar UK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `curp` char UK; `hire_date` date; `contact_email` nvarchar; `phone` varchar; `registered_by_account_id` int FK; `is_active` bit; `created_at` datetime2.
  - Unique index `uq_employee_user_account` (`user_account_id`) `WHERE user_account_id IS NOT NULL`: filtered to non-null values.
- `doctor` (Doctor): `doctor_id` int PK, FK; `professional_license` varchar UK; `specialty_id` smallint FK; `identifier_specialty_id` smallint FK; `is_active` bit; `created_at` datetime2.
- `patient` (Paciente): `patient_id` int PK; `user_account_id` int FK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `birth_date` date; `gender` varchar; `curp` char; `contact_email` nvarchar; `phone` varchar; `registered_by_account_id` int FK; `account_linked_at` datetime2; `is_active` bit; `created_at` datetime2.
  - Unique index `uq_patient_user_account` (`user_account_id`) `WHERE user_account_id IS NOT NULL`: filtered to non-null values.
  - Unique index `uq_patient_curp` (`curp`) `WHERE curp IS NOT NULL`: filtered to non-null values.
- `self_reported_health_entry` (Medida reportada por el paciente): `self_reported_health_entry_id` bigint PK; `patient_id` int FK; `height_cm` decimal; `weight_kg` decimal; `entry_context` varchar; `reported_by_account_id` int FK; `reported_at` datetime2.
- `medical_record` (Expediente clínico): `medical_record_id` int PK; `patient_id` int FK, UK; `blood_type` varchar; `allergy_status` varchar; `created_at` datetime2.
- `patient_allergy` (Alergia del paciente): `patient_allergy_id` int PK; `medical_record_id` int FK; `line_number` smallint; `description` nvarchar; `source` varchar; `recorded_by_doctor_id` int FK; `reported_by_account_id` int FK; `recorded_at` datetime2; `is_active` bit; `inactivated_at` datetime2; `inactivation_reason` nvarchar; `supersedes_patient_allergy_id` int FK.
  - Unique index `uq_patient_allergy_line` (`medical_record_id`, `line_number`): composite.
- `patient_condition` (Padecimiento previo): `patient_condition_id` int PK; `medical_record_id` int FK; `line_number` smallint; `description` nvarchar; `recorded_by_doctor_id` int FK; `recorded_at` datetime2; `is_active` bit; `inactivated_at` datetime2; `inactivation_reason` nvarchar; `supersedes_patient_condition_id` int FK.
  - Unique index `uq_patient_condition_line` (`medical_record_id`, `line_number`): composite.
- `consultation` (Consulta): `consultation_id` int PK; `appointment_id` int FK, UK; `doctor_id` int FK; `medical_record_id` int FK; `started_at` datetime2; `identity_verified_at` datetime2; `last_saved_at` datetime2; `consultation_row_version` rowversion; `closed_at` datetime2; `weight_kg` decimal; `height_cm` decimal; `findings` nvarchar; `diagnosis` nvarchar; `treatment` nvarchar; `observations` nvarchar; `outcome` nvarchar.
- `consultation_addendum` (Adenda de consulta): `consultation_addendum_id` int PK; `consultation_id` int FK; `doctor_id` int FK; `addendum_text` nvarchar; `reason` nvarchar; `created_at` datetime2.
- `consultation_prescription_entry` (Entrada de receta en consulta): `consultation_prescription_entry_id` int PK; `consultation_id` int FK; `line_number` smallint; `medication_id` int FK; `medication_text` nvarchar; `instructions` nvarchar; `updated_at` datetime2.
  - Unique index `uq_consultation_prescription_entry_line` (`consultation_id`, `line_number`): composite.
- `prescription` (Receta): `prescription_id` int PK; `folio` varchar UK; `consultation_id` int FK; `issued_at` datetime2; `doctor_name_snapshot` nvarchar; `doctor_license_snapshot` varchar; `patient_name_snapshot` nvarchar; `patient_age_years` tinyint; `diagnosis` nvarchar; `treatment` nvarchar; `observations` nvarchar; `supersedes_prescription_id` int FK; `is_superseded` bit.
  - Unique index `uq_prescription_original_consultation` (`consultation_id`) `WHERE supersedes_prescription_id IS NULL`: filtered; at most one original prescription per consultation; a linked correction (PRN-14, proposed) may reference the same consultation.
- `prescription_item` (Partida de receta): `prescription_item_id` int PK; `prescription_id` int FK; `line_number` smallint; `medication_id` int FK; `medication_text` nvarchar; `instructions` nvarchar.
  - Unique index `uq_prescription_item_line` (`prescription_id`, `line_number`): composite.
- `prescription_email_delivery` (Entrega de receta por correo): `prescription_email_delivery_id` bigint PK; `prescription_id` int FK, UK; `recipient_email_snapshot` nvarchar; `idempotency_key` uniqueidentifier UK; `state` varchar; `attempt_count` smallint; `queued_at` datetime2; `first_attempt_at` datetime2; `next_attempt_at` datetime2; `sent_at` datetime2; `failed_at` datetime2.
- `prescription_email_attempt` (Intento de envío de receta): `prescription_email_attempt_id` bigint PK; `prescription_email_delivery_id` bigint FK; `attempt_number` tinyint; `scheduled_for` datetime2; `attempted_at` datetime2; `outcome` varchar; `provider_message_id` nvarchar; `error_code` nvarchar.
  - Unique index `uq_prescription_email_attempt_number` (`prescription_email_delivery_id`, `attempt_number`): composite.
  - Unique index `uq_prescription_email_attempt_provider_message` (`provider_message_id`) `WHERE provider_message_id IS NOT NULL`: filtered to non-null values.
- `technician` (Técnico): `technician_id` int PK, FK; `qualification_note` nvarchar; `created_at` datetime2.
- `technician_qualification` (Habilitación de técnico): `technician_qualification_id` int PK; `technician_id` int FK; `service_id` smallint FK; `specialty_id` smallint FK; `is_active` bit; `granted_by_account_id` int FK; `granted_at` datetime2; `revoked_by_account_id` int FK; `revoked_at` datetime2.
  - Unique index `uq_technician_qualification_active` (`technician_id`, `service_id`, `specialty_id`) `WHERE is_active = 1`: composite and filtered.
- `guardian` (Tutor): `guardian_id` int PK; `user_account_id` int FK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `birth_date` date; `gender` varchar; `contact_email` nvarchar; `phone` varchar; `registered_by_account_id` int FK; `created_at` datetime2.
  - Unique index `uq_guardian_user_account` (`user_account_id`) `WHERE user_account_id IS NOT NULL`: filtered to non-null values.
- `patient_guardian` (Vínculo de tutela): `patient_guardian_id` int PK; `patient_id` int FK; `guardian_id` int FK; `relationship` nvarchar; `is_active` bit; `linked_at` datetime2; `linked_by_account_id` int FK; `unlinked_at` datetime2; `unlinked_by_account_id` int FK; `end_reason` varchar.
  - Unique index `uq_patient_guardian_active` (`patient_id`, `guardian_id`) `WHERE is_active = 1`: composite and filtered.

Context tables, drawn as a box with name only: `specialty` (Especialidad), `service` (Servicio), `appointment` (Cita), `medication` (Medicamento).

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

### Panel 3: catalogs and audit logs (`er-logical-catalogs-audit-es`)

Home tables, drawn with every attribute (base type; PK and FK markers as in the dictionary, UK only for an unconditional single-column unique constraint), each followed by its table-level unique indexes:

- `hospital_shift` (Turno hospitalario): `hospital_shift_id` tinyint PK; `code` varchar UK; `name_es` nvarchar; `start_local` time; `end_local` time; `crosses_midnight` bit; `allows_consultations` bit; `allows_services` bit; `cash_desk_sells_services` bit.
- `specialty` (Especialidad): `specialty_id` smallint PK; `name` nvarchar UK; `institutional_code` char UK; `consultation_price` decimal; `is_active` bit.
- `consultation_room` (Consultorio): `consultation_room_id` smallint PK; `code` varchar UK; `name` nvarchar; `floor` smallint; `is_active` bit.
- `service` (Servicio): `service_id` smallint PK; `name` nvarchar UK; `price` decimal; `scope` varchar; `description` nvarchar; `is_online_bookable` bit; `requires_scheduling` bit; `payment_before_fulfillment` bit; `requires_prescription` bit; `is_custom` bit; `is_active` bit.
  - Unique index `uq_service_custom` (`is_custom`) `WHERE is_custom = 1`: filtered.
- `specialty_service` (Servicio por especialidad): `specialty_service_id` int PK; `specialty_id` smallint FK; `service_id` smallint FK; `is_active` bit; `created_at` datetime2.
  - Unique index `uq_specialty_service` (`specialty_id`, `service_id`): composite.
- `medication` (Medicamento): `medication_id` int PK; `name` nvarchar; `presentation` nvarchar; `sellable_unit` nvarchar; `unit_price` decimal; `stock_quantity` int; `dispensing_class` varchar; `requires_prescription` bit; `is_antibiotic` bit; `is_active` bit.
  - Unique index `uq_medication_name_presentation` (`name`, `presentation`): composite.
- `appointment_status_log` (Bitácora de estados de cita): `appointment_status_log_id` bigint PK; `appointment_id` int FK; `appointment_folio` varchar; `logged_at` datetime2; `old_status_id` tinyint FK; `new_status_id` tinyint FK; `appointment_start_at` datetime2; `specialty_id` smallint FK; `price` decimal; `cancellation_policy_id` smallint FK; `refunded_amount` decimal; `actor_kind` varchar; `actor_account_id` int FK; `reason` nvarchar.
- `consultation_history_log` (Bitácora de historial de consultas): `consultation_history_log_id` bigint PK; `actor_kind` varchar; `actor_account_id` int FK; `client_ip` varchar; `appointment_id` int FK; `appointment_folio` varchar; `appointment_date` date; `appointment_time` time; `patient_id` int FK; `prescription_folio` varchar; `doctor_id` int FK; `consultation_outcome` varchar; `specialty_id` smallint FK; `consultation_room_id` smallint FK; `logged_at` datetime2.
- `account_event_log` (Bitácora de eventos de cuenta): `account_event_log_id` bigint PK; `user_account_id` int FK; `employee_id` int FK; `patient_id` int FK; `event_type` varchar; `attempted_login` nvarchar; `old_value` nvarchar; `new_value` nvarchar; `actor_kind` varchar; `actor_account_id` int FK; `client_ip` varchar; `reason` nvarchar; `logged_at` datetime2.

Context tables, drawn as a box with name only: `appointment` (Cita), `appointment_status` (Estado de cita), `cancellation_policy` (Política de cancelación), `user_account` (Cuenta de usuario), `patient` (Paciente), `doctor` (Doctor), `employee` (Empleado).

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

### Panel 4: service requests and fulfillment (`er-logical-service-fulfillment-es`)

Home tables, drawn with every attribute (base type; PK and FK markers as in the dictionary, UK only for an unconditional single-column unique constraint), each followed by its table-level unique indexes:

- `service_order` (Orden de servicio): `service_order_id` int PK; `consultation_id` int FK, UK; `state` varchar; `issued_at` datetime2; `clinical_note` nvarchar; `created_at` datetime2.
- `service_request` (Solicitud de servicio): `service_request_id` int PK; `service_id` smallint FK; `service_name_snapshot` nvarchar; `origin` varchar; `service_order_id` int FK; `consultation_id` int FK; `appointment_id` int FK; `service_booking_id` int FK; `patient_id` int FK; `walk_in_customer_id` int FK; `quantity` smallint; `unit_price` decimal; `custom_description` nvarchar; `custom_reason` nvarchar; `clinical_indication` nvarchar; `payment_timing` varchar; `payment_state` varchar; `payment_channel` varchar; `paid_at` datetime2; `requested_by_kind` varchar; `requested_by_account_id` int FK; `requested_at` datetime2; `scheduled_at` datetime2; `scheduled_end_at` datetime2; `scheduled_shift_id` tinyint FK; `scheduled_room_id` smallint FK; `fulfillment_state` varchar; `performed_by_kind` varchar; `performed_by_doctor_id` int FK; `performed_by_technician_id` int FK; `technician_assigned_at` datetime2; `technician_assigned_by_account_id` int FK; `started_at` datetime2; `completed_at` datetime2; `location` nvarchar; `outcome_reason` nvarchar; `created_at` datetime2.
- `service_request_log` (Historial de solicitud de servicio): `service_request_log_id` bigint PK; `service_request_id` int FK; `aspect` varchar; `old_value` nvarchar; `new_value` nvarchar; `detail` nvarchar; `actor_kind` varchar; `actor_account_id` int FK; `reason` nvarchar; `logged_at` datetime2.
- `service_payment_incident` (Incidencia de pago de servicio): `service_payment_incident_id` int PK; `service_request_id` int FK, UK; `payment_order_id` int FK; `patient_id` int FK; `walk_in_customer_id` int FK; `amount_due` decimal; `recorded_by_kind` varchar; `recorded_by_account_id` int FK; `recorded_at` datetime2; `reason` nvarchar; `state` varchar; `review_state` varchar; `reviewed_by_account_id` int FK; `reviewed_at` datetime2; `review_outcome` nvarchar; `settled_sale_id` int FK.
- `check_in` (Registro de llegada): `check_in_id` int PK; `appointment_id` int FK; `service_request_id` int FK; `checked_in_by_account_id` int FK; `checked_in_at` datetime2; `guardian_id` int FK; `notes` nvarchar.
  - Unique index `uq_check_in_appointment` (`appointment_id`) `WHERE appointment_id IS NOT NULL`: filtered to non-null values.
  - Unique index `uq_check_in_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtered to non-null values.
- `service_result` (Resultado de servicio): `service_result_id` int PK; `service_request_id` int FK; `version_number` smallint; `template_code` varchar; `result_summary` nvarchar; `report_document_ref` nvarchar; `graph_data` nvarchar; `is_simulated` bit; `generated_by_kind` varchar; `generated_by_account_id` int FK; `generated_at` datetime2.
  - Unique index `uq_service_result_version` (`service_request_id`, `version_number`): composite.
- `walk_in_customer` (Cliente sin cuenta): `walk_in_customer_id` int PK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `gender` varchar; `birth_date` date; `phone` varchar; `contact_email` nvarchar; `guardian_id` int FK; `guardian_relationship` nvarchar; `registered_by_account_id` int FK; `created_at` datetime2.

Context tables, drawn as a box with name only: `guardian` (Tutor), `user_account` (Cuenta de usuario), `consultation` (Consulta), `service` (Servicio), `appointment` (Cita), `service_booking` (Reserva de servicios), `patient` (Paciente), `hospital_shift` (Turno hospitalario), `consultation_room` (Consultorio), `doctor` (Doctor), `technician` (Técnico), `payment_order` (Orden de pago), `sale` (Venta).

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

### Panel 5: payment orders and sales (`er-logical-orders-sales-es`)

Home tables, drawn with every attribute (base type; PK and FK markers as in the dictionary, UK only for an unconditional single-column unique constraint), each followed by its table-level unique indexes:

- `payment_order` (Orden de pago): `payment_order_id` int PK; `folio` varchar UK; `consultation_id` int FK, UK; `patient_id` int FK; `patient_name_snapshot` nvarchar; `state` varchar; `total_amount` decimal; `issued_at` datetime2; `expires_at` datetime2; `closed_at` datetime2; `close_reason` nvarchar.
- `payment_order_item` (Partida de orden de pago): `payment_order_item_id` int PK; `payment_order_id` int FK; `line_number` smallint; `service_id` smallint FK; `medication_id` int FK; `service_request_id` int FK; `prescription_item_id` int FK; `description_snapshot` nvarchar; `sellable_unit_snapshot` nvarchar; `quantity` int; `unit_price` decimal; `is_optional` bit.
  - Unique index `uq_payment_order_item_line` (`payment_order_id`, `line_number`): composite.
  - Unique index `uq_payment_order_item_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtered to non-null values.
- `sale` (Venta): `sale_id` int PK; `receipt_folio` varchar; `cashier_account_id` int FK; `patient_id` int FK; `walk_in_customer_id` int FK; `customer_name` nvarchar; `payment_order_id` int FK; `state` varchar; `total_amount` decimal; `finalized_at` datetime2; `created_at` datetime2.
  - Unique index `uq_sale_receipt_folio` (`receipt_folio`) `WHERE receipt_folio IS NOT NULL`: filtered to non-null values.
  - Unique index `uq_sale_payment_order` (`payment_order_id`) `WHERE payment_order_id IS NOT NULL`: filtered to non-null values.
- `sale_line` (Línea de venta): `sale_line_id` int PK; `sale_id` int FK; `line_number` smallint; `medication_id` int FK; `service_id` smallint FK; `service_request_id` int FK; `quantity` int; `unit_price` decimal; `prescription_source` varchar; `prescription_id` int FK; `prescriber_name` nvarchar; `prescriber_license` varchar; `prescribed_on` date; `document_action` varchar; `prescription_verified_by_account_id` int FK; `prescription_verified_at` datetime2.
  - Unique index `uq_sale_line_number` (`sale_id`, `line_number`): composite.
  - Unique index `uq_sale_line_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtered to non-null values.
- `stock_movement` (Movimiento de inventario): `stock_movement_id` bigint PK; `medication_id` int FK; `movement_type` varchar; `quantity` int; `sale_line_id` int FK; `reason` nvarchar; `created_by_kind` varchar; `created_by_account_id` int FK; `created_at` datetime2.
- `sale_incident` (Incidencia de venta): `sale_incident_id` int PK; `sale_id` int FK; `reported_by_account_id` int FK; `reported_at` datetime2; `description` nvarchar; `review_state` varchar; `reviewed_by_account_id` int FK; `reviewed_at` datetime2; `review_outcome` nvarchar.
- `sale_void_request` (Solicitud de anulación de venta): `sale_void_request_id` int PK; `sale_id` int FK; `requested_by_account_id` int FK; `requested_at` datetime2; `reason` nvarchar; `evidence_reference` nvarchar; `state` varchar; `decided_by_account_id` int FK; `decided_at` datetime2; `decision_note` nvarchar.
  - Unique index `uq_sale_void_request_pending` (`sale_id`) `WHERE state = 'pending'`: filtered.

Context tables, drawn as a box with name only: `consultation` (Consulta), `patient` (Paciente), `service` (Servicio), `medication` (Medicamento), `service_request` (Solicitud de servicio), `prescription_item` (Partida de receta), `user_account` (Cuenta de usuario), `walk_in_customer` (Cliente sin cuenta), `prescription` (Receta).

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

### Composite and multivalued attributes (for the index artboard)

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

Decision G-1 (2026-10-19): a foreign key that is unique only together with other columns, or only for some rows, has a zero-or-more child end. This changed nine relationships from zero or one to zero or more: `appointment.patient_id`, `appointment.doctor_id`, `appointment.consultation_room_id`, `payment_reference_item.payment_reference_id`, `consultation_prescription_entry.consultation_id`, `prescription_item.prescription_id`, `specialty_service.specialty_id`, `payment_order_item.payment_order_id`, `sale_line.sale_id`.

Correction of the G-1 application (2026-10-21): `scripts/er_relationships.py` now gives a zero-or-more child end to a single-column unique constraint whose where-clause is anything other than a plain not-null filter. `cancellation_request.appointment_id`, unique only while the request is pending, therefore changes from zero or one to zero or more (Panel 1, relationship 15), and `sale_void_request.sale_id` follows the same rule; the 2026-10-19 artifact still shows the earlier end for `cancellation_request`.

Changes of 2026-10-22 (D-42–D-49), for the update of the artifact: three new tables, `appointment_replacement` (panel 1; one-to-one extension of a free replacement or follow-up consultation appointment, with zero or more replacements per original because P-34 leaves the number open), `self_reported_health_entry` (panel 2), and `walk_in_customer` (panel 4); new columns `service_booking.booking_channel` and `service_booking.walk_in_customer_id`, `sale.walk_in_customer_id`, `guardian.gender`, `guardian.contact_email`, and `guardian.phone`; `service_request.customer_name` and `service_payment_incident.customer_name` replaced by `walk_in_customer_id`; `patient.sex` renamed `patient.gender`, and `patient.self_reported_height_cm` and `patient.self_reported_weight_kg` moved to `self_reported_health_entry`; on `consultation_follow_up_case`, `review_outcome`, `reviewed_by_account_id`, `reviewed_at`, and `review_note` renamed `refund_decision`, `decided_by_account_id`, `decided_at`, and `decision_reason`, and `follow_up_appointment_id` and `follow_up_note` removed (the follow-up appointment now references its case from `appointment_replacement`); `appointment.payment_deadline_at` and `service_booking.payment_deadline_at` and `service_booking.patient_id` became nullable. The relationship numbers of each panel are regenerated in dictionary order, so the numbers after a new relationship shift.

## Style and notation

- Crow's-foot notation on every relationship line: at each end the symbol of the table above (`||` two bars, exactly one; `|o` or `o|` a circle and a bar, zero or one; `o{` a circle and a crow's foot, zero or more). The parent end sits on the parent box and the child end on the child box.
- Entity box: title band with the Spanish label in bold and the English identifier in monospace beneath it; for home tables, one attribute per line as `column type` with the markers `PK`, `FK`, or `UK` at the right (`UK` only for an unconditional single-column unique constraint); context boxes show only the title band and are drawn with a dashed outline.
- Table-level unique indexes: each panel has a section «Índices únicos compuestos y filtrados» below its tables, grouped by home table (Spanish label and identifier), one entry per index with its name and ordered columns in monospace, the `WHERE` clause on the next line, and its kind and notes in italics; the `appointment` group also carries the note on interval overlaps. Grouped per-column markers such as `UQ1` are not used.
- Relationship label: the foreign-key column, placed beside its line.
- A context table may be repeated inside a panel, as a dashed box next to each home table that references it, so that every relationship line stays straight; each home table appears once per panel.
- A legend on each panel explains the crow's-foot symbols and the PK, FK, and UK markers in Spanish, with UK defined as an unconditional single-column unique constraint, and the index board adds that composite or filtered unique indexes are in the section at the foot of each panel; the index adds the panel map and the composite and multivalued mapping.
- Monochrome or one neutral accent; no icons, gradients, or shadows.

## Format

- Artifact: one Claude Design canvas holding six artboards named exactly `er-logical-model-es` (index), `er-logical-scheduling-payments-es`, `er-logical-people-clinical-es`, `er-logical-catalogs-audit-es`, `er-logical-service-fulfillment-es`, and `er-logical-orders-sales-es`.
- Language: Spanish for titles, entity labels, legends, notes, and annotations; canonical table and column identifiers stay in English and are always accompanied by the Spanish entity label.
- Canvas sizes (CSS px at 100 %): each panel up to about 3600 × 2800 (tabloid landscape when printed); the index about 2000 × 1400 (letter landscape). Panels 1, 2, and 4 now hold 48, 43, and 31 relationships; if a panel cannot meet the legibility rules at that size, it is split into boards with the suffixes `-a` and `-b` (and `-c` if needed), each relationship staying on exactly one board, and the Result records the split.
- Legibility at 100 %: attribute text at least 12 px, entity titles at least 15 px, relationship labels at least 12 px, panel titles at least 28 px; no label overlaps a line, box, or another label; nothing clipped.
- Exports: none are imported into the repository unless the team accepts an artifact; an accepted export goes to `design/er-logical-model/`.

## Constraints

- Do not add, remove, rename, merge, or reinterpret any entity, attribute, key marker, relationship, cardinality, or label; draw the cardinalities exactly as the tables say, including every relationship whose foreign key is unique only with other columns or only for some rows, which is zero or more (G-1 and its 2026-10-21 correction).
- Do not mark a column `UK` when its uniqueness depends on other columns or on a filter, including a filter to non-null values, and do not suggest that the `start_at` indexes of `appointment` prevent every interval overlap.
- Every one of the 166 relationships is drawn exactly once across the five panels.
- Fictional system; nothing is presented as implemented.

## Instructions for Claude Design

Input: only the Spanish brief `espanol/docs/briefs/er-logical-model.md` (this file's mirror). Prompt: create one Spanish canvas with the six artboards named above; draw each panel from its tables in the brief in crow's-foot notation, home tables with all attributes and key markers and, in the section at the foot of the panel, their table-level unique indexes, context tables with name only, every listed relationship with its foreign-key label and the exact ends; build the index with the panel map, the legend, and the composite and multivalued mapping; add nothing, remove nothing, rename nothing; record any inconsistency found as a note on the canvas. The draw.io XML source `espanol/diagramas/er-logical-model-es.xml` may be consulted as editable support for layout; where it differs from this brief, the brief and the canonical tables prevail.

## Acceptance checklist

- [ ] Six artboards exist with the exact names, created from the Spanish brief, entirely in Spanish apart from canonical identifiers.
- [ ] Every entity, attribute, key marker, and relationship of each panel table appears exactly once with its ends and label; 166 relationships in total.
- [ ] `UK` appears only on the 30 columns with an unconditional single-column unique constraint; each of the 41 composite or filtered unique indexes appears once at table level with its name, ordered columns, and `WHERE` clause.
- [ ] Crow's-foot symbols as specified; legend on every panel.
- [ ] Composite and multivalued mapping present on the index.
- [ ] Legibility rules met at 100 %; no overlaps or clipping.
- [ ] Reviewed visually and semantically by the team (pending; an artifact is a review candidate until then), including the relationships drawn as zero or more under G-1 and the 2026-10-21 correction of `cancellation_request`.
- [ ] Readable inside the Spanish submission PDF (checked when the PDF exists).

## Result

2026-10-18, superseded: Mermaid PNG references were rendered by the retired `scripts/export_diagrams.py` from panels generated by the retired `scripts/er_panels.py`, and deleted the same day when the repository stopped rendering diagrams (the tracked ones are recoverable from Git history). Their relationship content is preserved, identical, in the relationship tables of `../07-data-model.md`.

2026-10-18, current review candidate: Claude Design artifact "Modelo entidad-relación lógico (pata de gallo)", https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv, created from the Claude Code session with the Artifact tool's Design type and only the Spanish brief as input (45 entities, 116 relationships, after D-30/D-31). Language: Spanish; canonical identifiers kept in English beside the Spanish labels; no English artifact exists. Artboards: `er-logical-model-es` (index: panel map, legend, composite and multivalued mapping, and the nine relationships for review), `er-logical-scheduling-payments-es` (34 relationships), `er-logical-people-clinical-es` (27), `er-logical-catalogs-audit-es` (16), `er-logical-service-fulfillment-es` (19), and `er-logical-orders-sales-es` (20). A text comparison against the Spanish brief matched every home table's attributes and key markers, every foreign-key label, and every pair of crow's-foot ends; which end sits on which box follows the layout and is part of the visual review. In this session "Claude Design" is the Design artifact type, laid out by Claude from the brief. Status: not accepted; visual and semantic review by the team pending, including the nine relationships listed for review; no export imported into the repository. The artifact is private until it is shared from its Share menu.

2026-10-18, update of the same artifact (version id 1792388179-b81b): the board `er-logical-people-clinical-es` still showed relationship 23 (`consultation` → `prescription`) with a zero-or-one child end and `prescription.consultation_id` as UK. It now shows zero or more, `consultation_id` as FK only, and a note that a filtered unique index allows one original prescription per consultation with linked corrections, as in the brief. The text comparison against the Spanish brief now matches attributes, FK labels, and end symbols on all five panels (34, 27, 16, 19, 20). The change was not visually inspected. Status unchanged: not accepted; team review pending; no export imported.

2026-10-19, update of the same artifact (version id 1792391170-d859) for decision G-1: the child ends of the nine relationships whose foreign key is unique only with other columns or only for some rows were redrawn as zero or more (four on `er-logical-scheduling-payments-es`, two on `er-logical-people-clinical-es`, one on `er-logical-catalogs-audit-es`, two on `er-logical-orders-sales-es`), and the index note now states the G-1 rule instead of a review request. The text comparison against the Spanish brief matches attributes, FK labels, and end symbols on all five panels (34, 27, 16, 19, 20). The change was not visually inspected. Status unchanged: not accepted; pending the project owner's visual review; no export imported.

2026-10-19, verification without changes (live 1792391170-d859): no decision recorded since the last update changes this diagram's content, so no artboard was edited. Checked: the live files equal the published sources; attributes, FK labels, and crow's-foot end pairs match the brief on all five panels (34, 27, 16, 19, 20), the brief matches the dictionary column for column (45 tables, 461 columns), `consultation_prescription_entry` is a separate working table and only `prescription`/`prescription_item` hold final content. Legibility, checked geometrically from the board sources because the browser extension was not connected: no text overlaps another label or box, no label line is likely to overflow its box, and the smallest font is 11 px (the filtered-index note) and 12 px elsewhere. Known limitation: the boards are up to 3608 × 2460 px per panel; placed on a single portrait page, their text would shrink to roughly 2–4 pt, so the report needs a landscape or multi-page layout or exported detail crops. Not visually inspected. Status: updated, pending the project owner's visual review; not accepted; no export imported.

2026-10-21, out of date (not re-commissioned): the dictionary grew to 55 tables, 579 columns, and 156 relationships (45, 41, 18, 27, and 25 per panel) with the D-32–D-41 tables and columns and the proposed columns of `12-prescription-medicines-mexico.md`, and the G-1 correction changed `cancellation_request.appointment_id` to zero or more. The artifact https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv (version 1792391170-d859) predates D-32–D-41 and no longer matches this brief. Re-commissioning from the updated Spanish brief is pending and was not done in this update; no artifact was created or edited. Status: out of date; not accepted; no export imported.

2026-10-22, updated in place (stage 2): the existing Claude Design artifact https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv was updated in place, without creating a new canvas, to version 1792694229-32ac (version 19; the live version read before the update was 1792693478-a601). All six artboards were rebuilt by a scratchpad script from the Spanish mirror of this brief and the generated relationship tables of `espanol/docs/07-data-model.md`: `er-logical-model-es` (index: 58 entities and 166 relationships, the panel map with 48, 43, 18, 31, and 26 relationships, the legend, the 15-row composite and multivalued mapping, and the notes on G-1, its 2026-10-21 correction, and the changes of 2026-10-22) and the five panels (`er-logical-scheduling-payments-es` 15 home tables and 48 relationships, `er-logical-people-clinical-es` 20 and 43, `er-logical-catalogs-audit-es` 9 and 18, `er-logical-service-fulfillment-es` 7 and 31, `er-logical-orders-sales-es` 7 and 26), including `appointment_replacement`, `self_reported_health_entry`, `walk_in_customer`, and the changed columns. Layout: home tables in columns; each context table is repeated as a dashed box next to each home table that references it and joined to it by straight lines; relationships between two home tables are orthogonal lines through channels beside the columns and a band at the top of the board; each FK label sits beside the child end. Board sizes: 2000 × 2540 (index), 4145 × 2340, 4393 × 2946, 1914 × 1990, 2610 × 1935, and 2490 × 1872; panels 1 and 2 exceed the guideline of about 3600 × 2800 and were not split into `-a`/`-b` boards, a deviation from the Format section so that each panel stays one board. Checks, by script on the files re-read from the live version, which are byte-identical to the files published: each panel's home tables, with their attributes and PK, FK, and UK markers, equal this brief; the set of context tables equals the brief; the end boxes, both crow's-foot ends, and the FK label of every line, found geometrically, equal the 166 relationship rows, with none missing or extra (the check reported a deliberately altered label and end in a test copy); no box overlaps another box; no label or text overlaps a box, another text, a line, or a line-end symbol; no line passes through a box; no two lines share a segment; everything lies inside its board; each board's `$preview` equals its frame, and frames do not overlap. Text fit was checked with estimated character widths (IBM Plex Mono 12 px, IBM Plex Sans 15 px), not by rendering; sizes are 12 px for attributes and FK labels, 15 px for entity titles, and 30 px for panel titles. Visual inspection was not possible: the Claude in Chrome extension reported that it was not connected. Editable draw.io XML source: `espanol/diagramas/er-logical-model-es.xml`, maintained separately and not used as input. Status: updated in place; the team's visual and semantic review is pending; not accepted; no export imported; not in any submitted PDF.

2026-10-27, key-marker correction, updated in place: root cause: the brief carried a `UK` marker on every column whose dictionary Constraints cell contained any `UQ`, so 37 columns that are unique only together with other columns or only for some rows read as individually unique; read literally, `appointment.patient_id`, `appointment.doctor_id`, and `appointment.consultation_room_id` would each have allowed one appointment in the whole database, against the canonical one-to-zero-or-more relationships. It was a representation defect only: the generated relationship ends already followed G-1, and no SQL schema exists. In `../07-data-model.md`, the ten unique indexes that had no name received one (`uq_appointment_patient_doctor_active`, `uq_appointment_patient_start_active`, `uq_appointment_doctor_start_active`, `uq_appointment_room_start_active`, `uq_cancellation_request_pending`, `uq_service_custom`, `uq_payment_reference_item_appointment`, `uq_payment_reference_item_service_request`, `uq_payment_order_item_service_request`, `uq_sale_line_service_request`), the appointment predicates use `appointment_status_id` instead of the shorthand `status`, `ux_prescription_original_consultation` became `uq_prescription_original_consultation` with its column listed, and `scripts/er_relationships.py` now parses each unique index's tuple and where-clause instead of guessing from its wording and rejects an unnamed one; no relationship end changed. This brief, the draw.io sources, and the artifact now keep `UK` on the 30 unconditional single-column constraints only and list the 39 composite or filtered unique indexes at table level. The live version read before the update was 1793150732-de02, newer than the 1792694229-32ac recorded on 2026-10-22 (its origin is not recorded here; its board sizes equal the recorded ones and every home table's attribute set equals the dictionary). It was updated in place to version 22, id 1793150866-4dc9, by a scratchpad script working on the files read from that version: 37 attribute markers changed in the five panels (for example `FK, UK` to `FK`); each panel legend now defines UK as an unconditional single-column constraint; each panel gained the section «Índices únicos compuestos y filtrados» below its legend, with one group per table (6, 11, 3, 2, and 4 groups) and the interval-overlap note in the `appointment` group; the index board's legend changed the same way and gained a dated correction note. Board heights grew to fit (2740, 2944, 3530, 2504, 2259, and 2366 px; widths unchanged) and the canvas rows moved down accordingly; relationship lines, ends, and labels were not touched. Checks by script: the files read back from the live version are byte-identical to those published; `UK` appears 30 times; each of the 39 index names appears exactly once; the markup is balanced. Text fit of the new sections was estimated from character widths, not rendered, and the canvas was not inspected visually. The draw.io sources (`espanol/diagramas/er-logical-model-es.xml` and its six split pages) received the same marker, legend, and index-section changes in a band below the existing layout, without moving any existing element, and a script check found every marker equal to the dictionary, every index once, and all 166 line ends equal to the generated tables. Status: updated in place; the team's visual and semantic review is pending; not accepted; no export imported; not in any submitted PDF.

2026-10-31, out of date (not re-commissioned): `patient_allergy` and `patient_condition` gained `line_number` smallint and the composite unique indexes `uq_patient_allergy_line` and `uq_patient_condition_line` (`medical_record_id`, `line_number`), so that the conceptual Chen model can draw Alergia and Padecimiento previo as weak entities (U-1 of `er-conceptual-chen.md`); the dictionary now has 58 tables, 606 columns, and 166 relationships, and no relationship or cardinality changed. The draw.io sources `espanol/diagramas/er-logical-model-es.xml` and `espanol/diagramas/er-logical-model-es/02-er-logical-people-clinical-es.xml` were edited by hand to match; the Claude Design artifact https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv does not show the new column or indexes, and re-commissioning it from the Spanish brief is pending. Status: out of date; not accepted; no export imported.

2026-10-31, brief and draw.io sources only; artifact not updated: at the project owner's explicit authorization, the redundant identifier-issuance instant column was removed from `user_account` in `../07-data-model.md`, because the account and its institutional identifier are created in one transaction, `created_at` records the creation, and the `identifier_issued` event of `account_event_log` records the issuance; D-27 and RN-40–RN-44 are unchanged. In panel 2 (`er-logical-people-clinical-es`), `user_account` now lists nine attributes instead of ten; no relationship, key marker, or unique index changed (166 relationships, 30 `UK`, 39 composite or filtered unique indexes). The draw.io sources `espanol/diagramas/er-logical-model-es.xml` and `espanol/diagramas/er-logical-model-es/02-er-logical-people-clinical-es.xml` lost that attribute row; the rows below it moved up one row, and the table box kept its height so that no relationship line or end moved, which leaves one empty row at the foot of the box. Checked by `xmllint` and by script against the dictionary; not rendered or visually inspected. The Claude Design artifact https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv was neither edited nor re-commissioned and still shows the removed attribute on `user_account`; updating it in place is pending. Status: artifact out of date in that one attribute; not accepted; no export imported.

2026-10-31, later the same day, updated in place: the Claude Design artifact https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv was updated in place to version 26, id 1793509130-f49d; the live version read before the update was 1793509062-cf06, newer than the 1793150866-4dc9 recorded on 2026-10-27 (its origin is not recorded here). Only the board `er-logical-people-clinical-es` changed: the line of the removed attribute was deleted from the `user_account` box, which keeps its size so that no relationship line, end, or label moved; the space of one line stays empty at its foot. In the draw.io sources the `user_account` box was then shrunk from 280 to 258 px, closing the empty row left by the earlier entry: four side anchors were re-expressed so that their absolute positions stay the same; the fifth, `guardian.user_account_id`, left the box at 260 px, below the new bottom, and now leaves it at 240 px with its first waypoint moved to match; the six bottom anchors moved up 22 px; and each label's relative position was recomputed so that its absolute position stays the same. A script compared the result with the previous geometry: every label and far end unchanged, every line orthogonal, and the moved segment crossing no line, box, or label. Not rendered or visually inspected. Status: updated in place; the team's visual and semantic review is pending; not accepted; no export imported.

2026-10-31, merge of the two changes of the day: the removal of the identifier-issuance instant and the `line_number` change were merged, so the dictionary has 58 tables, 605 columns, and 166 relationships, and panel 2 shows `user_account` with nine attributes and `patient_allergy` and `patient_condition` with `line_number` (41 composite or filtered unique indexes in total). The merged draw.io sources combine both edits; a script checked them again (the `user_account` lines, ends, and labels as described above) and `xmllint` found them well-formed; not rendered. The Claude Design artifact (1793509130-f49d) includes the removal of the identifier-issuance attribute but not the `line_number` change, whose update remains pending. Status: out of date in the `line_number` change; not accepted; no export imported.
