# Brief: conceptual entity-relationship diagram in Chen notation

Status: draft v0.4, 2026-10-22; text updated for D-42–D-49 (stage 1, text only; the artifact is updated in a later step); v0.3 of 2026-10-21 updated the text for D-32–D-41 after the Claude Design artifact was produced, and the artifact is out of date. Producer: Claude Design (Design artifact type), the only producer; the repository renders no diagram. Input for Claude Design: the Spanish mirror of this brief, [`../../espanol/docs/briefs/er-conceptual-chen.md`](../../espanol/docs/briefs/er-conceptual-chen.md), never this English version. Result: see the last section.

## Purpose

A second, separate entity-relationship diagram for the first-assessment deliverable "entity-relationship diagram with PK, FK, cardinality, multivalued and composite attributes" (S2, 30%): the same hospital domain as a conceptual model in classic Chen notation, where composite, multivalued, and derived attributes and total participation are visible as notation rather than as a mapping table. Readers: the instructor and the team. It complements, and does not replace, the logical crow's-foot model of [`er-logical-model.md`](er-logical-model.md) and its artifact, which stay unchanged. The academic artifact is produced in Spanish only; no English artifact is created.

Sources: `../07-data-model.md` (the dictionary is canonical for entities, attributes, keys, and constraints; the generated relationship tables between the `er-relationships` markers are canonical for the 166 logical relationships; section 4 maps the composite and multivalued attributes; section 5 records derived and frozen values) and [`er-logical-model.md`](er-logical-model.md) (Spanish labels, panel grouping, and decision G-1). The model reflects D-24 to D-49 in `../00-context.md` (D-28 as amended by D-35, D-31 as amended by D-40, D-35 as amended by D-47); the medication classification follows D-49, and the sale-line proposals follow `12-prescription-medicines-mexico.md` (P-08; IQ-12). Editable draw.io XML sources exist in `espanol/diagramas/` (`er-conceptual-chen-es.xml`) as support for later edits; this brief and the canonical tables of `../07-data-model.md` prevail over them. This brief defines no identifier, adds no business rule, and resolves no open question. If it ever differs from `../07-data-model.md`, the document prevails and the brief is corrected before commissioning.

## Content

53 entity types (46 regular and 7 weak), 155 relationships (7 identifying), 3 multivalued attributes, 21 composite attributes, and 15 derived attributes, in seven panels plus an index artboard. Each relationship appears in exactly one panel; each entity is drawn with its attributes in exactly one panel, its home panel, and appears in other panels only as a context reference. Relationship numbers `R01`–`R155` (R110–R148 added on 2026-10-21 and R149–R155 on 2026-10-22; numbers are never reused) are local to this brief and are shown small beside each diamond for traceability; they are not project identifiers.

### Conceptual transformations from the logical model

| # | Logical construct | Conceptual representation | Effect on the count |
| --- | --- | --- | --- |
| T1 | Foreign-key column | A relationship (diamond) between the two entities, named with a Spanish verb phrase; the column is not drawn and its name is never a label | 166 foreign keys become relationships, minus T3, T4, and T12 |
| T2 | Surrogate primary key | The entity's identifier, an underlined attribute with a Spanish name ("id de cita"); for weak entities the line number is a partial key (dashed underline) and the full identity is owner plus line | No change |
| T3 | `patient_allergy`, `patient_condition` (child rows of `medical_record`); `self_reported_health_entry` (insert-only child rows of `patient`) | Multivalued composite attributes "Alergias" and "Padecimientos previos" of Expediente clínico and "Medidas reportadas por el paciente" of Paciente; each value keeps its author and, for allergies and conditions, the value it corrects in the logical rows (D-24; D-46; PRN-14), shown as an annotation | 3 tables and their 9 relationships (record, author doctor, and correction link of each allergy and condition, the account that entered a self-reported allergy, and the patient and reporting account of each self-reported measurement) are absorbed |
| T4 | `specialty_service` (junction with uniqueness on the pair) | Many-to-many relationship "ofrece" between Especialidad and Servicio with the relationship attributes "activo" and "dado de alta en"; its surrogate key is not drawn | 1 table and 2 foreign keys become 1 relationship |
| T5 | Tables whose dictionary uniqueness is (owner, sequence number): `payment_reference_item`, `consultation_prescription_entry`, `prescription_item`, `payment_order_item`, `sale_line` (`line_number`), `prescription_email_attempt` (`attempt_number`), `service_result` (`version_number`) | Weak entities identified by their owner through an identifying relationship (double diamond), with the sequence number as partial key | 7 weak entities, 7 identifying relationships |
| T6 | `doctor` and `technician` as one-to-one extensions of `employee` sharing its key | Regular entities Doctor and Técnico linked to Empleado by the one-to-one relationships "funge como" and "funge como técnico"; classic Chen has no specialization symbol | No change |
| T7 | Groups of columns describing one property | Composite attributes: Nombre completo, Contacto, Vigencia, Cancelación, Resolución, Servicio personalizado, Pago, Cumplimiento, Revisión, Término, Elección del paciente, Decisión, Verificación de receta | Presentation only; every component is a dictionary column |
| T8 | Columns whose value the dictionary or section 5 states is computed from other stored facts | Derived attributes (dashed ellipse), annotated when the logical model stores a frozen copy; patient age is derived and not stored, while the age printed on a prescription is a stored historical fact | 15 derived attributes |
| T9 | Technical columns | Not drawn; they stay in the dictionary: `user_account.password_hash`, `guardian_access_grant.token_hash`, `consultation.consultation_row_version`, `payment_provider_event.raw_payload`, and the insertion instants listed per entity below | None |
| T10 | Exclusive-or and filtered-uniqueness check constraints | Short annotations beside the affected diamonds or entities; Chen has no symbol for them and they do not change cardinality | None |
| T11 | Audit and history logs | Regular entities with their own identity; their snapshot foreign keys are relationships | No change |
| T12 | `appointment_replacement` (one-to-one extension of a free replacement or follow-up appointment holding the original it replaces, a reason, and an optional case) | Recursive relationship "repone a" on Cita (roles "repone" and "es repuesta por") with the relationship attribute motivo de reposición; its case column becomes the relationship R116 "continúa en" between Caso de seguimiento de consulta and Cita | 1 table and its 3 foreign keys become 2 relationships |

Result of the transformations: 58 tables − 3 (T3) − 1 (T4) − 1 (T12) = 53 entity types; 166 relationships − 9 (T3) − 2 + 1 (T4) − 3 + 2 (T12) = 155 relationships.

### Entities, identifiers, and essential attributes

Each entry gives the Spanish label (title of the rectangle), the logical table (small secondary reference under the title), the kind, the identifier, and the attributes to draw as ellipses with the column they come from. "Composite", "multivalued", "derived", and "partial key" are drawn as the notation section says. Foreign-key columns are never attributes (T1). "Not drawn" lists technical columns left out (T9).

| Spanish label | Logical table | Kind | Identifier | Attributes to draw (Spanish label `column`) | Not drawn | Home panel | Basis |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Rol | `role` | Regular | id de rol `role_id` | código `code`; nombre `name_es`; prefijo de acceso `login_prefix` | | 3 | D-01; D-27; IQ-06 |
| Cuenta de usuario | `user_account` | Regular | id de cuenta `user_account_id` | correo de acceso `login_email`; identificador institucional `institutional_login_id`; identificador emitido en `institutional_login_issued_at`; activa `is_active`; creada en `created_at`; desactivada en `deactivated_at`; reactivada en `reactivated_at` | `password_hash` | 3 | D-27; one role per account proposed (P-02) |
| Empleado | `employee` | Regular | id de empleado `employee_id` | número de empleado `employee_number`; Nombre completo (composite); CURP `curp`; fecha de ingreso `hire_date`; correo de contacto `contact_email`; teléfono `phone`; activo `is_active` | `created_at` | 3 | S1 |
| Doctor | `doctor` | Regular | id de doctor `doctor_id` | cédula profesional `professional_license`; activo `is_active` | `created_at` | 3 | S1; RN-12/RN-13; D-27 |
| Técnico | `technician` | Regular | id de técnico `technician_id` | nota de habilitación `qualification_note` (P-21) | `created_at` | 3 | D-33; D-35 |
| Habilitación de técnico | `technician_qualification` | Regular | id de habilitación `technician_qualification_id` | activa `is_active`; otorgada en `granted_at`; retirada en `revoked_at` | | 3 | D-33; shape proposed (P-21) |
| Paciente | `patient` | Regular | id de paciente `patient_id` | Nombre completo (composite); fecha de nacimiento `birth_date`; Edad (derived); género `gender` (optional; value list P-09); CURP `curp`; correo de contacto `contact_email`; teléfono `phone`; Medidas reportadas por el paciente (multivalued composite; D-46); cuenta vinculada en `account_linked_at` (D-45); activo `is_active` | `created_at` | 3 | S1\*; D-34; D-45; D-46 (P-09/P-31/P-32) |
| Tutor | `guardian` | Regular | id de tutor `guardian_id` | Nombre completo (composite); fecha de nacimiento `birth_date`; género `gender` (P-09); Contacto (composite) | `created_at` | 3 | D-34; D-45 (P-09/P-31) |
| Vínculo de tutela | `patient_guardian` | Regular | id de vínculo `patient_guardian_id` | parentesco `relationship`; activo `is_active`; vinculado en `linked_at`; Término (composite) | | 3 | D-34 (P-31) |
| Cliente sin cuenta | `walk_in_customer` | Regular | id de cliente `walk_in_customer_id` | Nombre completo (composite); género `gender` (P-09); fecha de nacimiento `birth_date`; Contacto (composite) | `created_at` | 3 | D-45 (P-09/P-31) |
| Especialidad | `specialty` | Regular | id de especialidad `specialty_id` | nombre `name`; código institucional `institutional_code`; precio de consulta `consultation_price`; activa `is_active` | | 5 | S1; RN-18/RN-19; D-27 |
| Consultorio | `consultation_room` | Regular | id de consultorio `consultation_room_id` | código `code`; nombre `name`; piso `floor` (proposed); activo `is_active` | | 5 | S1 |
| Servicio | `service` | Regular | id de servicio `service_id` | nombre `name`; precio `price`; alcance `scope`; descripción `description`; reservable en línea `is_online_bookable`; requiere programación `requires_scheduling` (P-24); pago antes de realizarse `payment_before_fulfillment`; requiere receta `requires_prescription`; personalizado `is_custom`; activo `is_active` | | 5 | S1; RN-18; D-25; D-26; RN-37/RN-38 |
| Medicamento | `medication` | Regular | id de medicamento `medication_id` | nombre `name`; presentación `presentation`; unidad de venta `sellable_unit`; precio unitario `unit_price`; Existencia (derived); clase de dispensación `dispensing_class` (D-49); Requiere receta (derived; D-49); antibiótico `is_antibiotic` (D-49); activo `is_active` | | 5 | S1\*; D-24; D-38; D-49 (real-world validation P-08; IQ-12); stock balance P-08 |
| Turno hospitalario | `hospital_shift` | Regular | id de turno `hospital_shift_id` | código `code`; nombre `name_es`; hora de inicio `start_local`; hora de fin `end_local`; Cruza medianoche (derived); admite consultas `allows_consultations`; admite servicios `allows_services`; caja vende servicios `cash_desk_sells_services` | | 5 | D-32; IQ-06 |
| Bloque de horario | `schedule_block` | Regular | id de bloque `schedule_block_id` | día de la semana `weekday`; hora de inicio `start_local`; hora de fin `end_local`; Vigencia (composite) | `created_at` | 1 | PRN-07 (P-03) |
| Ausencia del doctor | `doctor_unavailability` | Regular | id de ausencia `doctor_unavailability_id` | inicio `start_at`; fin `end_at`; motivo `reason` | `created_at` | 1 | PRN-07 (proposed) |
| Estado de cita | `appointment_status` | Regular | número de estado `appointment_status_id` | nombre `name_es`; terminal `is_terminal` | | 1 | S1; RN-09; IQ-06 |
| Política de cancelación | `cancellation_policy` | Regular | id de política `cancellation_policy_id` | nombre `name`; aplica a `applies_to`; horas para reembolso total `full_refund_min_hours`; horas para reembolso parcial `half_refund_min_hours`; porcentaje total `full_refund_percent`; porcentaje parcial `half_refund_percent`; porcentaje tardío `late_refund_percent`; Vigencia (composite) | | 1 | RN-07; D-37; PRN-05; IQ-06 |
| Cita | `appointment` | Regular | id de cita `appointment_id` | folio `folio`; inicio `start_at`; Fin (derived); precio `price` (0.00 for a free replacement or follow-up appointment, D-42/D-43); reservada en `created_at`; Fecha límite de pago (derived); Cancelación (composite) | | 1 | S1\*; RN-01–RN-09; PRN-05; PRN-07; D-24; D-42/D-43 |
| Solicitud de cancelación | `cancellation_request` | Regular | id de solicitud `cancellation_request_id` | motivo `reason`; solicitada en `requested_at`; estado `state`; decidida en `decided_at`; nota de decisión `decision_note` | | 1 | S1\*; RN-08 |
| Acceso temporal del tutor | `guardian_access_grant` | Regular | id de acceso `guardian_access_grant_id` | contacto verificado `guardian_contact`; contacto verificado en `contact_verified_at`; emitido en `issued_at`; vence en `expires_at`; revocado en `revoked_at` | `token_hash` | 1 | D-24; retained pending P-31 (D-34 replaced PRN-12) |
| Caso de seguimiento de consulta | `consultation_follow_up_case` | Regular | id de caso `consultation_follow_up_case_id` | abierto en `opened_at`; motivo administrativo `reason` (no clinical content, D-42); atención brindada `care_provided`; Elección del paciente (composite); estado del caso `case_state` (P-28); Decisión (composite) | | 1 | D-36; D-42; state list proposed (P-28) |
| Reserva de servicios | `service_booking` | Regular | id de reserva `service_booking_id` | folio `folio`; canal de reserva `booking_channel` (D-44); estado `state`; reservada en `created_at`; Fecha límite de pago (derived; online bookings); Cancelación (composite) | | 2 | D-26; D-37; D-44; RF-21 (P-22/P-24) |
| Línea de captura | `payment_reference` | Regular | id de línea de captura `payment_reference_id` | referencia `reference_code`; Monto (derived); moneda `currency`; emitida en `issued_at`; vence en `expires_at`; Estado (derived); referencia del proveedor `provider_reference` (P-01) | | 2 | S1\*; D-04; D-26; PRN-09 (P-01) |
| Concepto de línea de captura | `payment_reference_item` | Weak; owner Línea de captura | partial key: número de línea `line_number` | tipo de concepto `item_kind`; descripción impresa `description_snapshot`; monto `amount` | | 2 | D-26; RN-33/RN-35 |
| Evento del proveedor de pago | `payment_provider_event` | Regular | id de evento `payment_provider_event_id` | clave de deduplicación `dedup_key`; transacción del proveedor `provider_transaction_id`; referencia reportada `reference_code`; monto reportado `amount`; moneda `currency`; pagado según el proveedor `provider_paid_at`; recibido en `received_at`; verificado en `verified_at`; resultado de conciliación `match_result`; Resolución (composite) | `raw_payload` | 2 | D-24; PRN-04/PRN-09 (P-01/P-05) |
| Pago en línea | `online_payment` | Regular | id de pago `online_payment_id` | transacción del proveedor `provider_transaction_id`; monto `amount`; moneda `currency`; pagado según el proveedor `provider_paid_at`; verificado en `verified_at` | `created_at` | 2 | S1\*; D-04; D-26; PRN-04 |
| Solicitud de reembolso | `refund_request` | Regular | id de reembolso `refund_request_id` | clave de operación `operation_key`; monto `amount`; origen `origin`; estado `state`; solicitada en `requested_at`; ejecutada en `executed_at`; reembolso del proveedor `provider_refund_id`; evidencia `evidence_reference`; motivo de falla `failure_reason`; creada por `created_by_kind` | | 2 | RN-07/RN-08 (P-07); service bookings P-22 |
| Expediente clínico | `medical_record` | Regular | número de expediente `medical_record_id` | tipo de sangre `blood_type`; estado de alergias `allergy_status`; Alergias (multivalued composite); Padecimientos previos (multivalued composite) | `created_at` | 4 | S1\*; D-24; PRN-14 |
| Consulta | `consultation` | Regular | id de consulta `consultation_id` | iniciada en `started_at`; identidad verificada en `identity_verified_at`; último guardado `last_saved_at`; cerrada en `closed_at`; peso `weight_kg` (IQ-04); estatura `height_cm` (IQ-04); hallazgos `findings`; diagnóstico `diagnosis`; tratamiento `treatment`; observaciones `observations`; resultado `outcome` | `consultation_row_version` | 4 | S1\*; D-25; D-30; RF-11/RF-16 |
| Adenda de consulta | `consultation_addendum` | Regular | id de adenda `consultation_addendum_id` | texto `addendum_text`; motivo `reason`; creada en `created_at` | | 4 | D-24; PRN-14 (P-12) |
| Entrada de receta en consulta | `consultation_prescription_entry` | Weak; owner Consulta | partial key: número de línea `line_number` | texto del medicamento `medication_text`; indicaciones `instructions`; guardada en `updated_at` | | 4 | D-30; RF-11/RF-12 |
| Receta | `prescription` | Regular | id de receta `prescription_id` | folio `folio`; emitida en `issued_at`; nombre del doctor impreso `doctor_name_snapshot`; cédula impresa `doctor_license_snapshot`; nombre del paciente impreso `patient_name_snapshot`; edad del paciente al emitir `patient_age_years` (stored, not derived); diagnóstico `diagnosis`; tratamiento `treatment`; observaciones `observations`; sustituida `is_superseded` | | 4 | S1\*; D-30; RF-12; PRN-14 |
| Partida de receta | `prescription_item` | Weak; owner Receta | partial key: número de línea `line_number` | texto del medicamento `medication_text`; indicaciones `instructions` | | 4 | S1\* |
| Entrega de receta por correo | `prescription_email_delivery` | Regular | id de entrega `prescription_email_delivery_id` | correo del destinatario `recipient_email_snapshot`; clave de idempotencia `idempotency_key`; estado `state`; Intentos (derived); en cola desde `queued_at`; primer intento `first_attempt_at`; siguiente intento `next_attempt_at`; enviada en `sent_at`; fallida en `failed_at` | | 4 | D-31; D-40; RN-46 |
| Intento de envío de receta | `prescription_email_attempt` | Weak; owner Entrega de receta por correo | partial key: número de intento `attempt_number` | planeado para `scheduled_for`; intentado en `attempted_at`; resultado `outcome`; mensaje del proveedor `provider_message_id` (P-25); código de error `error_code` | | 4 | D-40 |
| Bitácora de estados de cita | `appointment_status_log` | Regular | id de registro `appointment_status_log_id` | folio de la cita `appointment_folio`; registrado en `logged_at`; inicio de la cita `appointment_start_at`; precio `price`; monto reembolsado `refunded_amount`; tipo de actor `actor_kind`; motivo `reason` | | 5 | S1; RN-17 |
| Bitácora de historial de consultas | `consultation_history_log` | Regular | id de historial `consultation_history_log_id` | tipo de actor `actor_kind`; IP del cliente `client_ip`; folio de la cita `appointment_folio`; fecha de la cita `appointment_date`; hora de la cita `appointment_time`; folio de la receta `prescription_folio`; resultado de la consulta `consultation_outcome`; registrado en `logged_at` | | 5 | S1; RN-14; RN-17 |
| Bitácora de eventos de cuenta | `account_event_log` | Regular | id de evento de cuenta `account_event_log_id` | tipo de evento `event_type`; acceso intentado `attempted_login`; valor anterior `old_value`; valor nuevo `new_value`; tipo de actor `actor_kind`; IP del cliente `client_ip`; motivo `reason`; registrado en `logged_at` | | 5 | D-27; D-45; D-47; RN-17/RN-44 |
| Orden de servicio | `service_order` | Regular | id de orden de servicio `service_order_id` | estado `state`; emitida en `issued_at`; nota clínica `clinical_note` | `created_at` | 6 | D-25; D-26; D-30; RN-29 |
| Solicitud de servicio | `service_request` | Regular | id de solicitud de servicio `service_request_id` | nombre del servicio `service_name_snapshot`; origen `origin`; cantidad `quantity`; precio unitario `unit_price`; Servicio personalizado (composite); indicación clínica `clinical_indication`; solicitada por `requested_by_kind`; solicitada en `requested_at`; programada para `scheduled_at` (P-24); Fin programado (derived); técnico asignado en `technician_assigned_at`; Pago (composite); Cumplimiento (composite) | `created_at` | 6 | D-26; D-32; D-33; D-44; D-45; RN-32/RN-33/RN-36/RN-37/RN-39; PRN-18 (P-21/P-24) |
| Registro de llegada | `check_in` | Regular | id de registro `check_in_id` | registrada en `checked_in_at`; notas `notes` | | 6 | D-33; D-43; RN-51; other details P-33 |
| Resultado de servicio | `service_result` | Weak; owner Solicitud de servicio | partial key: número de versión `version_number` | plantilla `template_code` (P-30); resumen `result_summary`; reporte PDF `report_document_ref`; datos de gráficas `graph_data`; simulado `is_simulated`; generado por `generated_by_kind`; generado en `generated_at` | | 6 | D-33; D-48; RN-53 (P-30) |
| Historial de solicitud de servicio | `service_request_log` | Regular | id de historial de solicitud `service_request_log_id` | aspecto `aspect`; valor anterior `old_value`; valor nuevo `new_value`; detalle `detail`; tipo de actor `actor_kind`; motivo `reason`; registrado en `logged_at` | | 6 | D-26; RN-17/RN-39 |
| Incidencia de pago de servicio | `service_payment_incident` | Regular | id de incidencia de pago `service_payment_incident_id` | Monto adeudado (derived); registrada por `recorded_by_kind`; registrada en `recorded_at`; motivo `reason`; estado `state`; Revisión (composite) | | 6 | D-26; D-45; RN-32 |
| Orden de pago | `payment_order` | Regular | id de orden de pago `payment_order_id` | folio `folio`; nombre del paciente impreso `patient_name_snapshot`; estado `state`; Monto total (derived); emitida en `issued_at`; vence en `expires_at` (PRN-16; P-19); cerrada en `closed_at`; motivo de cierre `close_reason` | | 7 | D-25; RN-30/RN-31; PRN-16 (P-19) |
| Partida de orden de pago | `payment_order_item` | Weak; owner Orden de pago | partial key: número de línea `line_number` | descripción impresa `description_snapshot`; unidad de venta impresa `sellable_unit_snapshot`; cantidad `quantity`; precio unitario `unit_price`; opcional `is_optional` | | 7 | D-25; D-26; RN-32/RN-34 |
| Venta | `sale` | Regular | id de venta `sale_id` | folio de recibo `receipt_folio`; nombre del cliente `customer_name` (buyer of medications only); estado `state`; Monto total (derived); finalizada en `finalized_at` | `created_at` | 7 | S1; RN-16/RN-22; D-24; D-25; D-45 |
| Línea de venta | `sale_line` | Weak; owner Venta | partial key: número de línea `line_number` | cantidad `quantity`; precio unitario `unit_price`; Verificación de receta (composite, proposed) | | 7 | S1; D-26; RN-33; D-38 (docs/12; P-08; IQ-12) |
| Movimiento de inventario | `stock_movement` | Regular | id de movimiento `stock_movement_id` | tipo de movimiento `movement_type`; cantidad `quantity`; motivo `reason`; creado por `created_by_kind`; fecha del movimiento `created_at` | | 7 | D-24; PRN-03 (P-08) |
| Incidencia de venta | `sale_incident` | Regular | id de incidencia de venta `sale_incident_id` | reportada en `reported_at`; descripción `description`; Revisión (composite) | | 7 | D-24; reversal workflow P-07 |
| Solicitud de anulación de venta | `sale_void_request` | Regular | id de solicitud de anulación `sale_void_request_id` | solicitada en `requested_at`; motivo `reason`; evidencia `evidence_reference`; Decisión (composite) | | 7 | D-38; RN-62; effect P-07 |

### Composite, multivalued, and derived attributes

| Attribute | Entity | Notation | Components or derivation | Logical representation | Basis |
| --- | --- | --- | --- | --- | --- |
| Nombre completo | Paciente; Empleado; Tutor; Cliente sin cuenta | Composite | nombres `first_name`; apellido paterno `last_name_paternal`; apellido materno `last_name_maternal` | Three atomic columns (1NF) | S1; Mexican naming |
| Contacto | Tutor; Cliente sin cuenta | Composite | teléfono `phone`; correo de contacto `contact_email` | Two columns; exactly one present for a walk-in customer and for a guardian recorded at a minor's in-person service: annotation | D-45 |
| Vigencia | Bloque de horario; Política de cancelación | Composite | desde `effective_from`; hasta `effective_to` | Two date columns | PRN-07; PRN-05 |
| Cancelación | Cita | Composite | cancelada en `canceled_at`; motivo `cancellation_reason`; evidencia `cancellation_evidence`; Derecho de reembolso (derived component) | Optional column group (normalization notes) | RN-07/RN-08; D-24 |
| Cancelación | Reserva de servicios | Composite | cancelada en `canceled_at`; motivo `cancel_reason` | Two columns | D-26 (P-22) |
| Resolución | Evento del proveedor de pago | Composite | tipo de resolutor `resolved_by_kind`; resuelto en `resolved_at`; resultado financiero `resolution_outcome` | Three columns; the resolving account is relationship R26 | D-24 |
| Servicio personalizado | Solicitud de servicio | Composite | descripción `custom_description`; motivo `custom_reason` | Two columns required for the custom service | RN-37 |
| Pago | Solicitud de servicio | Composite | momento `payment_timing`; estado `payment_state`; canal `payment_channel`; pagado en `paid_at` | Separate payment state columns | RN-32/RN-33/RN-39 |
| Cumplimiento | Solicitud de servicio | Composite | estado `fulfillment_state`; tipo de ejecutor `performed_by_kind` (D-33); iniciado en `started_at`; completado en `completed_at`; ubicación `location`; motivo del resultado `outcome_reason` | Separate fulfillment columns; the performer is relationship R80 or R81 | RN-39; D-33 |
| Revisión | Incidencia de pago de servicio; Incidencia de venta | Composite | estado de revisión `review_state`; revisada en `reviewed_at`; resultado `review_outcome` | Three columns; the reviewer is relationship R88 or R109 | D-24; RN-32 |
| Término | Vínculo de tutela | Composite | desvinculado en `unlinked_at`; motivo de término `end_reason` | Two columns; the account that ended the link is relationship R132 | D-34 |
| Elección del paciente | Caso de seguimiento de consulta | Composite | elección `patient_choice`; elegida en `patient_choice_at` | Two columns; who recorded it is relationship R114 | D-36 |
| Decisión | Caso de seguimiento de consulta | Composite | decisión de reembolso `refund_decision`; decidida en `decided_at`; motivo de la decisión `decision_reason` | Three columns, without clinical content; the administrator is relationship R115 | D-36; D-42 |
| Decisión | Solicitud de anulación de venta | Composite | estado `state`; decidida en `decided_at`; nota `decision_note` | Three columns; the administrator is relationship R148 | D-38 |
| Verificación de receta | Línea de venta | Composite, tagged as proposal | origen `prescription_source`; nombre de quien prescribe `prescriber_name`; cédula `prescriber_license`; fecha de la receta `prescribed_on`; acción sobre la receta `document_action`; verificada en `prescription_verified_at` | Columns of `sale_line`; the hospital prescription is relationship R144 and the cashier R145 | D-38; docs/12 (P-08; IQ-12) |
| Alergias | Expediente clínico | Multivalued composite (double ellipse with components) | descripción `description`; origen `source` (D-46; labeling P-32); registrada en `recorded_at`; vigente `is_active`; inactivada en `inactivated_at`; motivo de inactivación `inactivation_reason` | Child table `patient_allergy`; each value also keeps its author (`recorded_by_doctor_id`, or `reported_by_account_id` for a self-reported entry) and the value it corrects (`supersedes_patient_allergy_id`): annotation, not relationships (T3); a self-reported value never supersedes a clinician entry | PRN-14; linked versions, never deleted (D-24); D-46 |
| Padecimientos previos | Expediente clínico | Multivalued composite | descripción `description`; registrada en `recorded_at`; vigente `is_active`; inactivada en `inactivated_at`; motivo de inactivación `inactivation_reason` | Child table `patient_condition`, same annotation as Alergias except the patient-reported author; it has no origen component because `patient_condition` has no `source` column (D-46 covers allergies, height, and weight only) | PRN-14; D-24 |
| Medidas reportadas por el paciente | Paciente | Multivalued composite | estatura `height_cm`; peso `weight_kg`; contexto `entry_context`; reportada en `reported_at` | Insert-only child table `self_reported_health_entry`; each value also keeps the account that entered it (`reported_by_account_id`): annotation, not a relationship (T3); the current value is the latest entry | D-34; D-46 |
| Edad | Paciente | Derived | Calculated from fecha de nacimiento at the relevant date | Not stored in `patient` (proposed function `fn_patient_age`) | Section 4 of the data model |
| edad del paciente al emitir | Receta | Plain stored attribute, never derived | Frozen at issuance and never recalculated | `prescription.patient_age_years` | Historical documents do not change |
| Fin | Cita | Derived | inicio + 120 minutes (four slots) | Stored `end_at` with a check, for indexing | D-32 |
| Fecha límite de pago | Cita | Derived | reservada en + 8 hours | Stored `payment_deadline_at` with a check; whether a free replacement appointment has one is open (P-34) | RN-06; D-24 |
| Fecha límite de pago | Reserva de servicios | Derived | reservada en + 8 hours, for an online booking | Stored `payment_deadline_at` with a check; required only for an online booking (D-44) | D-37; RN-06; D-44 |
| Fin programado | Solicitud de servicio | Derived | programada para + 60 minutes (two slots) | Stored `scheduled_end_at` with a check | D-32 |
| Derecho de reembolso | Cita (component of Cancelación) | Derived | Computed at cancellation from the verified payment and the frozen policy, rounded half away from zero | Stored `refund_entitlement` | RN-07; D-24 |
| Monto | Línea de captura | Derived | Sum of its Conceptos, frozen at issue | Stored `amount` | RN-33 |
| Estado | Línea de captura | Derived | From the state of the paid appointment or booking | Stored `state` for provider reconciliation | D-04; D-26 |
| Existencia | Medicamento | Derived | Balance of its Movimientos de inventario | Cached `stock_quantity` | PRN-03 (P-08) |
| Requiere receta | Medicamento | Derived | True exactly when clase de dispensación is I, II, III, or IV | Stored `requires_prescription` with a check | D-38; D-49 (P-08; IQ-12) |
| Intentos | Entrega de receta por correo | Derived | Count of its Intentos de envío de receta, at most three | Stored `attempt_count` (controlled count) | D-40 |
| Cruza medianoche | Turno hospitalario | Derived | hora de fin ≤ hora de inicio | Stored `crosses_midnight` with a check | D-32 |
| Monto adeudado | Incidencia de pago de servicio | Derived | Frozen unit price × quantity of the service request | Stored `amount_due` | RN-32 |
| Monto total | Orden de pago | Derived | Sum of its Partidas at issue | Stored `total_amount` | D-25 |
| Monto total | Venta | Derived | Sum of its Líneas, frozen at finalization | Stored `total_amount` | RN-16 |

Relationship attributes: R56 "ofrece" has activo `specialty_service.is_active` and dado de alta en `specialty_service.created_at`; R149 "repone a" has motivo de reposición `appointment_replacement.replacement_reason`; R151 "acompaña a" has parentesco `walk_in_customer.guardian_relationship`.

### Weak entities and identifying relationships

An entity is drawn as weak only when all three hold: it cannot exist without its owner (non-null foreign key, total participation), the dictionary gives it no identity of its own beyond its position in the owner (uniqueness declared on the owner plus a sequence number: `line_number`, `attempt_number`, or `version_number`), and that number therefore works as a partial key. A foreign key alone, even a mandatory one, never makes an entity weak.

| Weak entity | Owner | Identifying relationship | Partial key | Evidence in the dictionary |
| --- | --- | --- | --- | --- |
| Concepto de línea de captura | Línea de captura | R22 "incluye" | número de línea | `uq_payment_reference_item_line (payment_reference_id, line_number)` |
| Entrada de receta en consulta | Consulta | R49 "captura" | número de línea | `uq_consultation_prescription_entry_line (consultation_id, line_number)` |
| Partida de receta | Receta | R53 "contiene" | número de línea | `uq_prescription_item_line (prescription_id, line_number)` |
| Partida de orden de pago | Orden de pago | R92 "desglosa" | número de línea | `uq_payment_order_item_line (payment_order_id, line_number)` |
| Línea de venta | Venta | R100 "se compone de" | número de línea | `uq_sale_line_number (sale_id, line_number)` |
| Intento de envío de receta | Entrega de receta por correo | R133 "intenta" | número de intento | `uq_prescription_email_attempt_number (prescription_email_delivery_id, attempt_number)` |
| Resultado de servicio | Solicitud de servicio | R142 "produce" | número de versión | `uq_service_result_version (service_request_id, version_number)` |

Existence-dependent entities drawn as regular entities with total participation, because they have an identity or lifecycle of their own and no partial key: Solicitud de cancelación, Acceso temporal del tutor, Pago en línea, Adenda de consulta, Entrega de receta por correo, Orden de servicio, Orden de pago, Historial de solicitud de servicio, Incidencia de pago de servicio, Incidencia de venta, Movimiento de inventario, Habilitación de técnico, Vínculo de tutela, Caso de seguimiento de consulta, Registro de llegada, Solicitud de anulación de venta, and the three audit logs. Doctor and Técnico share the key of Empleado in the logical model but are drawn as regular entities in one-to-one relationships (T6).

Associative concepts: Solicitud de servicio is the repeating "a service is requested or performed" relationship with its recorded lifecycle (D-26; RN-39); because it carries its own states and participates in twenty relationships it is an entity, drawn as a regular rectangle. Concepto de línea de captura, Partida de orden de pago, and Línea de venta are the charged items of their documents, each with its own attributes, drawn as weak entities. "ofrece" is the only junction table that stays a relationship; Vínculo de tutela and Habilitación de técnico link two entities but stay entities because the accounts that create and end them are relationships of their own (R125, R126, R131, R132). The free replacement link stays a relationship: `appointment_replacement` is absorbed into the recursive R149 "repone a", with its reason as a relationship attribute, and its case column becomes R116 (T12).

### Relationships by panel

Columns: the diamond label (Spanish verb phrase), how it reads, then each side with its cardinality label (`1`, `N`, or `M`, written on that side's line) and its participation (total = double line: every instance of that entity takes part; partial = single line). Source is the logical foreign-key column. Unless a note says otherwise, cardinality follows the generated tables of `../07-data-model.md`: a nullable foreign key gives partial participation on the child side; an owner side that the logical model draws as zero or more is partial.

#### Panel 1: scheduling and appointments (`er-chen-scheduling-es`)

Home entities: Bloque de horario, Ausencia del doctor, Estado de cita, Política de cancelación, Cita, Solicitud de cancelación, Acceso temporal del tutor, Caso de seguimiento de consulta. Context references: Doctor (panel 3), Consultorio (5), Cuenta de usuario (3), Paciente (3), Especialidad (5), Turno hospitalario (5), Consulta (4), Tutor (3).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R01 | trabaja en | Doctor trabaja en Bloque de horario | Doctor | 1 | partial | Bloque de horario | N | total | `schedule_block.doctor_id` | PRN-07 |
| R02 | ocupa | Bloque de horario ocupa Consultorio | Consultorio | 1 | partial | Bloque de horario | N | total | `schedule_block.consultation_room_id` | |
| R03 | crea | Cuenta de usuario crea Bloque de horario | Cuenta de usuario | 1 | partial | Bloque de horario | N | total | `schedule_block.created_by_account_id` | P-02 |
| R04 | se ausenta en | Doctor se ausenta en Ausencia del doctor | Doctor | 1 | partial | Ausencia del doctor | N | total | `doctor_unavailability.doctor_id` | PRN-07 |
| R05 | registra | Cuenta de usuario registra Ausencia del doctor | Cuenta de usuario | 1 | partial | Ausencia del doctor | N | total | `doctor_unavailability.created_by_account_id` | |
| R06 | acude a | Paciente acude a Cita | Paciente | 1 | partial | Cita | N | total | `appointment.patient_id` | One active appointment per patient and doctor, and per patient and start (PRN-13): annotation |
| R07 | atiende | Doctor atiende Cita | Doctor | 1 | partial | Cita | N | total | `appointment.doctor_id` | One active appointment per doctor and slot (RN-02): annotation |
| R08 | corresponde a | Cita corresponde a Especialidad | Especialidad | 1 | partial | Cita | N | total | `appointment.specialty_id` | Frozen at booking (PRN-05) |
| R09 | aloja | Consultorio aloja Cita | Consultorio | 1 | partial | Cita | N | total | `appointment.consultation_room_id` | Frozen at booking; no room overlap (PRN-01) |
| R10 | rige | Política de cancelación rige Cita | Política de cancelación | 1 | partial | Cita | N | total | `appointment.cancellation_policy_id` | Frozen at booking (PRN-05) |
| R11 | se encuentra en | Cita se encuentra en Estado de cita | Estado de cita | 1 | partial | Cita | N | total | `appointment.appointment_status_id` | RN-09 |
| R12 | reserva | Cuenta de usuario reserva Cita | Cuenta de usuario | 1 | partial | Cita | N | total | `appointment.booked_by_account_id` | |
| R13 | cancela | Cuenta de usuario cancela Cita | Cuenta de usuario | 1 | partial | Cita | N | partial | `appointment.canceled_by_account_id` | Null for system expiration |
| R14 | afecta a | Solicitud de cancelación afecta a Cita | Cita | 1 | partial | Solicitud de cancelación | N | total | `cancellation_request.appointment_id` | At most one pending request per appointment: annotation; the generated table now also gives zero or more (I-1 resolved 2026-10-21) |
| R15 | formula | Doctor formula Solicitud de cancelación | Doctor | 1 | partial | Solicitud de cancelación | N | total | `cancellation_request.requested_by_doctor_id` | RN-08 |
| R16 | decide | Cuenta de usuario decide Solicitud de cancelación | Cuenta de usuario | 1 | partial | Solicitud de cancelación | N | partial | `cancellation_request.decided_by_account_id` | Reception decides (RN-08) |
| R17 | cubre | Acceso temporal del tutor cubre Cita | Cita | 1 | partial | Acceso temporal del tutor | N | total | `guardian_access_grant.appointment_id` | Open tag P-31 |
| R18 | concierne a | Acceso temporal del tutor concierne a Paciente | Paciente | 1 | partial | Acceso temporal del tutor | N | total | `guardian_access_grant.patient_id` | Open tag P-31 |
| R19 | otorga | Cuenta de usuario otorga Acceso temporal del tutor | Cuenta de usuario | 1 | partial | Acceso temporal del tutor | N | total | `guardian_access_grant.issued_by_account_id` | Open tag P-31 |
| R110 | se programa en | Cita se programa en Turno hospitalario | Turno hospitalario | 1 | partial | Cita | N | total | `appointment.hospital_shift_id` | Frozen validated fact (proposed; D-32) |
| R111 | abre | Cita abre Caso de seguimiento de consulta | Cita | 1 | partial | Caso de seguimiento de consulta | 1 | total | `consultation_follow_up_case.appointment_id` | D-36; open tag P-28 |
| R112 | queda incompleta en | Consulta queda incompleta en Caso de seguimiento de consulta | Consulta | 1 | partial | Caso de seguimiento de consulta | N | partial | `consultation_follow_up_case.consultation_id` | Null when no care was provided |
| R113 | documenta | Cuenta de usuario documenta Caso de seguimiento de consulta | Cuenta de usuario | 1 | partial | Caso de seguimiento de consulta | N | partial | `consultation_follow_up_case.opened_by_account_id` | Declaring actor open (P-28) |
| R114 | elige en | Cuenta de usuario elige en Caso de seguimiento de consulta | Cuenta de usuario | 1 | partial | Caso de seguimiento de consulta | N | partial | `consultation_follow_up_case.patient_choice_by_account_id` | Patient or guardian (D-36) |
| R115 | valida | Cuenta de usuario valida Caso de seguimiento de consulta | Cuenta de usuario | 1 | partial | Caso de seguimiento de consulta | N | partial | `consultation_follow_up_case.decided_by_account_id` | Administrator, without clinical content (D-42; D-47); source column renamed on 2026-10-22 |
| R116 | continúa en | Caso de seguimiento de consulta continúa en Cita | Caso de seguimiento de consulta | 1 | partial | Cita | N | partial | `appointment_replacement.consultation_follow_up_case_id` | Free follow-up appointment created by reception (D-42); changed on 2026-10-22, formerly `consultation_follow_up_case.follow_up_appointment_id`; the number of follow-ups per case is open (P-34) |
| R117 | se otorga a | Acceso temporal del tutor se otorga a Tutor | Tutor | 1 | partial | Acceso temporal del tutor | N | total | `guardian_access_grant.guardian_id` | Open tag P-31 |
| R149 | repone a (recursive) | Cita repone a Cita | Cita in role "es repuesta por" (original) | 1 | partial | Cita in role "repone" (reposición) | N | partial | `appointment_replacement.appointment_replacement_id`; `appointment_replacement.replaces_appointment_id` | Relationship attribute motivo de reposición (no-show D-43, incomplete consultation D-42); the replacing appointment has precio 0.00 and is never charged; consultations only; the number of replacements per original is open (P-34); absorbs `appointment_replacement` (T12) |

#### Panel 2: online payments (`er-chen-online-payments-es`)

Home entities: Reserva de servicios, Línea de captura, Concepto de línea de captura (weak), Evento del proveedor de pago, Pago en línea, Solicitud de reembolso. Context references: Cita (panel 1), Paciente (3), Cuenta de usuario (3), Solicitud de servicio (6), Política de cancelación (1), Caso de seguimiento de consulta (1), Cliente sin cuenta (3).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R20 | se paga mediante | Cita se paga mediante Línea de captura | Cita | 1 | partial | Línea de captura | 1 | partial | `payment_reference.appointment_id` | Each Línea de captura pays exactly one of a Cita (R20) or a Reserva de servicios (R21): annotation |
| R21 | se liquida mediante | Reserva de servicios se liquida mediante Línea de captura | Reserva de servicios | 1 | partial | Línea de captura | 1 | partial | `payment_reference.service_booking_id` | Same exclusive-or annotation |
| R22 | incluye (identifying) | Línea de captura incluye Concepto de línea de captura | Línea de captura | 1 | partial | Concepto de línea de captura | N | total | `payment_reference_item.payment_reference_id` | Double diamond; partial key número de línea |
| R23 | se cobra en | Cita se cobra en Concepto de línea de captura | Cita | 1 | partial | Concepto de línea de captura | 1 | partial | `payment_reference_item.appointment_id` | One fee item per appointment; each Concepto charges exactly one of a Cita (R23) or a Solicitud de servicio (R24), by tipo de concepto: annotation |
| R24 | se prepaga en | Solicitud de servicio se prepaga en Concepto de línea de captura | Solicitud de servicio | 1 | partial | Concepto de línea de captura | 1 | partial | `payment_reference_item.service_request_id` | A service is charged in at most one reference (RN-33) |
| R25 | se concilia con | Evento del proveedor de pago se concilia con Línea de captura | Línea de captura | 1 | partial | Evento del proveedor de pago | N | partial | `payment_provider_event.payment_reference_id` | Null while unmatched |
| R26 | resuelve | Cuenta de usuario resuelve Evento del proveedor de pago | Cuenta de usuario | 1 | partial | Evento del proveedor de pago | N | partial | `payment_provider_event.resolved_by_account_id` | Exception owner P-07 |
| R27 | salda | Pago en línea salda Línea de captura | Línea de captura | 1 | partial | Pago en línea | 1 | total | `online_payment.payment_reference_id` | PRN-04 |
| R28 | evidencia | Evento del proveedor de pago evidencia Pago en línea | Evento del proveedor de pago | 1 | partial | Pago en línea | 1 | total | `online_payment.payment_provider_event_id` | |
| R29 | genera | Cita genera Solicitud de reembolso | Cita | 1 | partial | Solicitud de reembolso | N | partial | `refund_request.appointment_id` | Each Solicitud de reembolso belongs to exactly one of a Cita (R29) or a Reserva de servicios (R30): annotation |
| R30 | da lugar a | Reserva de servicios da lugar a Solicitud de reembolso | Reserva de servicios | 1 | partial | Solicitud de reembolso | N | partial | `refund_request.service_booking_id` | Pending tag P-22 |
| R31 | devuelve | Solicitud de reembolso devuelve Pago en línea | Pago en línea | 1 | partial | Solicitud de reembolso | N | total | `refund_request.online_payment_id` | P-07 |
| R32 | tramita | Cuenta de usuario tramita Solicitud de reembolso | Cuenta de usuario | 1 | partial | Solicitud de reembolso | N | partial | `refund_request.created_by_account_id` | Null when the system creates it |
| R33 | contrata | Paciente contrata Reserva de servicios | Paciente | 1 | partial | Reserva de servicios | N | partial | `service_booking.patient_id` | D-26; each Reserva de servicios is for exactly one of Paciente (R33) or Cliente sin cuenta (R153): annotation; changed on 2026-10-22 (now nullable) |
| R34 | agenda | Cuenta de usuario agenda Reserva de servicios | Cuenta de usuario | 1 | partial | Reserva de servicios | N | total | `service_booking.booked_by_account_id` | A receptionist for a same-day booking (D-44) |
| R118 | rige la reserva | Política de cancelación rige la reserva Reserva de servicios | Política de cancelación | 1 | partial | Reserva de servicios | N | total | `service_booking.cancellation_policy_id` | Service policy frozen at booking (D-37) |
| R119 | cancela la reserva | Cuenta de usuario cancela la reserva Reserva de servicios | Cuenta de usuario | 1 | partial | Reserva de servicios | N | partial | `service_booking.canceled_by_account_id` | Only before the service starts (D-37) |
| R120 | se reembolsa mediante | Caso de seguimiento de consulta se reembolsa mediante Solicitud de reembolso | Caso de seguimiento de consulta | 1 | partial | Solicitud de reembolso | 1 | partial | `refund_request.consultation_follow_up_case_id` | Approved 100% (D-36); takes precedence over the bands |
| R153 | solicita en persona | Cliente sin cuenta solicita en persona Reserva de servicios | Cliente sin cuenta | 1 | partial | Reserva de servicios | N | partial | `service_booking.walk_in_customer_id` | Only in a same-day reception booking (D-44; D-45); same exclusive-or annotation as R33 |

#### Panel 3: people and access (`er-chen-people-access-es`)

Home entities: Rol, Cuenta de usuario, Empleado, Doctor, Técnico, Habilitación de técnico, Paciente, Tutor, Vínculo de tutela, Cliente sin cuenta. Context references: Especialidad (panel 5), Servicio (5).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R35 | desempeña | Cuenta de usuario desempeña Rol | Rol | 1 | partial | Cuenta de usuario | N | total | `user_account.role_id` | One role per account proposed (P-02) |
| R36 | pertenece a | Cuenta de usuario pertenece a Empleado | Cuenta de usuario | 1 | partial | Empleado | 1 | partial | `employee.user_account_id` | Null only for technicians, who have no account (D-33) |
| R37 | da de alta | Cuenta de usuario da de alta Empleado | Cuenta de usuario | 1 | partial | Empleado | N | partial | `employee.registered_by_account_id` | Reception never registers administrators (D-28); null only for the seeded administrator (proposed) |
| R38 | funge como | Empleado funge como Doctor | Empleado | 1 | partial | Doctor | 1 | total | `doctor.doctor_id` | One-to-one extension sharing the key (T6) |
| R39 | ejerce | Doctor ejerce Especialidad | Especialidad | 1 | partial | Doctor | N | total | `doctor.specialty_id` | One current specialty (RN-13) |
| R40 | codifica el identificador de | Especialidad codifica el identificador de Doctor | Especialidad | 1 | partial | Doctor | N | total | `doctor.identifier_specialty_id` | Written once at issuance (D-27) |
| R41 | da acceso a | Cuenta de usuario da acceso a Paciente | Cuenta de usuario | 1 | partial | Paciente | 1 | partial | `patient.user_account_id` | A patient registered by reception may have no account; a former minor's adult account is linked automatically (D-45) |
| R42 | inscribe | Cuenta de usuario inscribe Paciente | Cuenta de usuario | 1 | partial | Paciente | N | partial | `patient.registered_by_account_id` | Null for self-registration |
| R121 | funge como técnico | Empleado funge como técnico Técnico | Empleado | 1 | partial | Técnico | 1 | total | `technician.technician_id` | One-to-one extension sharing the key (T6); no account (D-33) |
| R122 | se habilita en | Técnico se habilita en Habilitación de técnico | Técnico | 1 | partial | Habilitación de técnico | N | total | `technician_qualification.technician_id` | Open tag P-21 |
| R123 | habilita para | Habilitación de técnico habilita para Servicio | Servicio | 1 | partial | Habilitación de técnico | N | partial | `technician_qualification.service_id` | Each Habilitación names exactly one of Servicio (R123) or Especialidad (R124): annotation |
| R124 | abarca | Habilitación de técnico abarca Especialidad | Especialidad | 1 | partial | Habilitación de técnico | N | partial | `technician_qualification.specialty_id` | Same exclusive-or annotation |
| R125 | concede | Cuenta de usuario concede Habilitación de técnico | Cuenta de usuario | 1 | partial | Habilitación de técnico | N | total | `technician_qualification.granted_by_account_id` | Reception in this proposal (P-21) |
| R126 | retira | Cuenta de usuario retira Habilitación de técnico | Cuenta de usuario | 1 | partial | Habilitación de técnico | N | partial | `technician_qualification.revoked_by_account_id` |  |
| R127 | identifica a | Cuenta de usuario identifica a Tutor | Cuenta de usuario | 1 | partial | Tutor | 1 | partial | `guardian.user_account_id` | Guardian with an account, patient role (D-34) |
| R128 | registra a | Cuenta de usuario registra a Tutor | Cuenta de usuario | 1 | partial | Tutor | N | partial | `guardian.registered_by_account_id` | A receptionist for a guardian present at a minor's in-person service (D-45); otherwise open (P-31) |
| R129 | está bajo | Paciente está bajo Vínculo de tutela | Paciente | 1 | partial | Vínculo de tutela | N | total | `patient_guardian.patient_id` | Minor; several guardians open (P-31) |
| R130 | asume | Tutor asume Vínculo de tutela | Tutor | 1 | partial | Vínculo de tutela | N | total | `patient_guardian.guardian_id` | D-34 |
| R131 | vincula | Cuenta de usuario vincula Vínculo de tutela | Cuenta de usuario | 1 | partial | Vínculo de tutela | N | total | `patient_guardian.linked_by_account_id` | Who may link is open (P-31) |
| R132 | desvincula | Cuenta de usuario desvincula Vínculo de tutela | Cuenta de usuario | 1 | partial | Vínculo de tutela | N | partial | `patient_guardian.unlinked_by_account_id` | Null when the automatic linking of the adult account ended the link (D-45) |
| R150 | registra al cliente | Cuenta de usuario registra al cliente Cliente sin cuenta | Cuenta de usuario | 1 | partial | Cliente sin cuenta | N | total | `walk_in_customer.registered_by_account_id` | Receptionist, in person; no account is created (D-45) |
| R151 | acompaña a | Tutor acompaña a Cliente sin cuenta | Tutor | 1 | partial | Cliente sin cuenta | N | partial | `walk_in_customer.guardian_id` | Relationship attribute parentesco `guardian_relationship`; guardian present with a minor (D-45); serving a minor without a guardian is open (P-31) |

#### Panel 4: medical record, consultation, and prescription (`er-chen-clinical-es`)

Home entities: Expediente clínico (with the multivalued attributes Alergias and Padecimientos previos), Consulta, Adenda de consulta, Entrada de receta en consulta (weak), Receta, Partida de receta (weak), Entrega de receta por correo, Intento de envío de receta (weak). Context references: Paciente (panel 3), Cita (1), Doctor (3), Medicamento (5).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R43 | posee | Paciente posee Expediente clínico | Paciente | 1 | partial | Expediente clínico | 1 | total | `medical_record.patient_id` | |
| R44 | se atiende en | Cita se atiende en Consulta | Cita | 1 | partial | Consulta | 1 | total | `consultation.appointment_id` | RF-11 |
| R45 | conduce | Doctor conduce Consulta | Doctor | 1 | partial | Consulta | N | total | `consultation.doctor_id` | Must be the appointment's doctor: annotation |
| R46 | se registra en | Consulta se registra en Expediente clínico | Expediente clínico | 1 | partial | Consulta | N | total | `consultation.medical_record_id` | |
| R47 | se corrige con | Consulta se corrige con Adenda de consulta | Consulta | 1 | partial | Adenda de consulta | N | total | `consultation_addendum.consultation_id` | PRN-14 (P-12) |
| R48 | redacta | Doctor redacta Adenda de consulta | Doctor | 1 | partial | Adenda de consulta | N | total | `consultation_addendum.doctor_id` | |
| R49 | captura (identifying) | Consulta captura Entrada de receta en consulta | Consulta | 1 | partial | Entrada de receta en consulta | N | total | `consultation_prescription_entry.consultation_id` | Double diamond; working entries, never a prescription (D-30) |
| R50 | menciona | Entrada de receta en consulta menciona Medicamento | Medicamento | 1 | partial | Entrada de receta en consulta | N | partial | `consultation_prescription_entry.medication_id` | Optional catalog reference |
| R51 | emite | Consulta emite Receta | Consulta | 1 | partial | Receta | N | total | `prescription.consultation_id` | At most one original prescription per consultation; corrections may reference the same one: annotation |
| R52 | corrige (recursive) | Receta corrige Receta | Receta in role "corrige" | 1 | partial | Receta in role "es corregida por" | 1 | partial | `prescription.supersedes_prescription_id` | Proposal tag PRN-14; see inconsistency I-2 |
| R53 | contiene (identifying) | Receta contiene Partida de receta | Receta | 1 | partial | Partida de receta | N | total | `prescription_item.prescription_id` | Double diamond; partial key número de línea |
| R54 | se prescribe en | Medicamento se prescribe en Partida de receta | Medicamento | 1 | partial | Partida de receta | N | partial | `prescription_item.medication_id` | Optional catalog reference |
| R55 | se envía por | Receta se envía por Entrega de receta por correo | Receta | 1 | partial | Entrega de receta por correo | 1 | total | `prescription_email_delivery.prescription_id` | Only with a registered e-mail (D-31) |
| R133 | intenta (identifying) | Entrega de receta por correo intenta Intento de envío de receta | Entrega de receta por correo | 1 | partial | Intento de envío de receta | N | total | `prescription_email_attempt.prescription_email_delivery_id` | Double diamond; partial key número de intento; at most three (D-40) |

#### Panel 5: catalogs and audit logs (`er-chen-catalogs-audit-es`)

Home entities: Especialidad, Consultorio, Servicio, Medicamento, Turno hospitalario, Bitácora de estados de cita, Bitácora de historial de consultas, Bitácora de eventos de cuenta. Context references: Cita (panel 1), Estado de cita (1), Política de cancelación (1), Cuenta de usuario (3), Paciente (3), Doctor (3), Empleado (3).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R56 | ofrece | Especialidad ofrece Servicio | Especialidad | M | partial | Servicio | N | partial | `specialty_service.specialty_id`; `specialty_service.service_id` | Relationship attributes activo and dado de alta en; only services with alcance = especialidad (annotation); see inconsistency I-3 (resolved 2026-10-21) |
| R57 | cambia de estado en | Cita cambia de estado en Bitácora de estados de cita | Cita | 1 | partial | Bitácora de estados de cita | N | total | `appointment_status_log.appointment_id` | Insert-only (RN-17) |
| R58 | es estado anterior en | Estado de cita es estado anterior en Bitácora de estados de cita | Estado de cita | 1 | partial | Bitácora de estados de cita | N | partial | `appointment_status_log.old_status_id` | Null on creation |
| R59 | es estado nuevo en | Estado de cita es estado nuevo en Bitácora de estados de cita | Estado de cita | 1 | partial | Bitácora de estados de cita | N | total | `appointment_status_log.new_status_id` | |
| R60 | se anota en | Especialidad se anota en Bitácora de estados de cita | Especialidad | 1 | partial | Bitácora de estados de cita | N | total | `appointment_status_log.specialty_id` | Snapshot |
| R61 | se aplica en | Política de cancelación se aplica en Bitácora de estados de cita | Política de cancelación | 1 | partial | Bitácora de estados de cita | N | total | `appointment_status_log.cancellation_policy_id` | Snapshot |
| R62 | efectúa | Cuenta de usuario efectúa Bitácora de estados de cita | Cuenta de usuario | 1 | partial | Bitácora de estados de cita | N | partial | `appointment_status_log.actor_account_id` | Null when the actor is the system |
| R63 | actúa en | Cuenta de usuario actúa en Bitácora de historial de consultas | Cuenta de usuario | 1 | partial | Bitácora de historial de consultas | N | partial | `consultation_history_log.actor_account_id` | Null when the actor is the system |
| R64 | se resume en | Cita se resume en Bitácora de historial de consultas | Cita | 1 | partial | Bitácora de historial de consultas | N | total | `consultation_history_log.appointment_id` | |
| R65 | figura en | Paciente figura en Bitácora de historial de consultas | Paciente | 1 | partial | Bitácora de historial de consultas | N | total | `consultation_history_log.patient_id` | |
| R66 | aparece en | Doctor aparece en Bitácora de historial de consultas | Doctor | 1 | partial | Bitácora de historial de consultas | N | total | `consultation_history_log.doctor_id` | |
| R67 | se consigna en | Especialidad se consigna en Bitácora de historial de consultas | Especialidad | 1 | partial | Bitácora de historial de consultas | N | total | `consultation_history_log.specialty_id` | Snapshot |
| R68 | se reporta en | Consultorio se reporta en Bitácora de historial de consultas | Consultorio | 1 | partial | Bitácora de historial de consultas | N | total | `consultation_history_log.consultation_room_id` | Snapshot |
| R69 | es sujeto de | Cuenta de usuario es sujeto de Bitácora de eventos de cuenta | Cuenta de usuario | 1 | partial | Bitácora de eventos de cuenta | N | partial | `account_event_log.user_account_id` | Null only for a failed login matching no account |
| R70 | provoca | Cuenta de usuario provoca Bitácora de eventos de cuenta | Cuenta de usuario | 1 | partial | Bitácora de eventos de cuenta | N | partial | `account_event_log.actor_account_id` | Null when the actor is the system |
| R134 | figura como registro en | Empleado figura como registro en Bitácora de eventos de cuenta | Empleado | 1 | partial | Bitácora de eventos de cuenta | N | partial | `account_event_log.employee_id` | Technician records without an account (D-33; D-35) |
| R135 | consta en | Paciente consta en Bitácora de eventos de cuenta | Paciente | 1 | partial | Bitácora de eventos de cuenta | N | partial | `account_event_log.patient_id` | Records without an account and the automatic adult account linking (D-34; D-35; D-45) |

#### Panel 6: service requests and fulfillment (`er-chen-service-fulfillment-es`)

Home entities: Orden de servicio, Solicitud de servicio, Historial de solicitud de servicio, Incidencia de pago de servicio, Registro de llegada, Resultado de servicio (weak). Context references: Consulta (panel 4), Servicio (5), Cita (1), Reserva de servicios (2), Paciente (3), Cuenta de usuario (3), Consultorio (5), Doctor (3), Técnico (3), Orden de pago (7), Venta (7), Turno hospitalario (5), Tutor (3), Cliente sin cuenta (3).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R71 | origina | Consulta origina Orden de servicio | Consulta | 1 | partial | Orden de servicio | 1 | total | `service_order.consultation_id` | D-25 |
| R72 | se refiere a | Solicitud de servicio se refiere a Servicio | Servicio | 1 | partial | Solicitud de servicio | N | total | `service_request.service_id` | |
| R73 | agrupa | Orden de servicio agrupa Solicitud de servicio | Orden de servicio | 1 | partial | Solicitud de servicio | N | partial | `service_request.service_order_id` | Present when origen = consulta: annotation |
| R74 | requiere | Consulta requiere Solicitud de servicio | Consulta | 1 | partial | Solicitud de servicio | N | partial | `service_request.consultation_id` | Present when origen = consulta |
| R75 | se complementa con | Cita se complementa con Solicitud de servicio | Cita | 1 | partial | Solicitud de servicio | N | partial | `service_request.appointment_id` | Present when origen = reserva de cita |
| R76 | comprende | Reserva de servicios comprende Solicitud de servicio | Reserva de servicios | 1 | partial | Solicitud de servicio | N | partial | `service_request.service_booking_id` | Present when origen = reserva de servicios |
| R77 | recibe | Paciente recibe Solicitud de servicio | Paciente | 1 | partial | Solicitud de servicio | N | partial | `service_request.patient_id` | Exactly one of Paciente (R77) or Cliente sin cuenta (R152): annotation |
| R78 | pide | Cuenta de usuario pide Solicitud de servicio | Cuenta de usuario | 1 | partial | Solicitud de servicio | N | partial | `service_request.requested_by_account_id` | Null when the system requests |
| R79 | se programa en | Solicitud de servicio se programa en Consultorio | Consultorio | 1 | partial | Solicitud de servicio | N | partial | `service_request.scheduled_room_id` | Proposal tag PRN-18 (P-24) |
| R80 | realiza | Doctor realiza Solicitud de servicio | Doctor | 1 | partial | Solicitud de servicio | N | partial | `service_request.performed_by_doctor_id` | Exactly one performer once in progress, R80 or R81: annotation |
| R81 | ejecuta | Técnico ejecuta Solicitud de servicio | Técnico | 1 | partial | Solicitud de servicio | N | partial | `service_request.performed_by_technician_id` | Assigned by reception; performer of record (D-33) |
| R82 | deja rastro en | Solicitud de servicio deja rastro en Historial de solicitud de servicio | Solicitud de servicio | 1 | partial | Historial de solicitud de servicio | N | total | `service_request_log.service_request_id` | Insert-only (RN-17) |
| R83 | anota | Cuenta de usuario anota Historial de solicitud de servicio | Cuenta de usuario | 1 | partial | Historial de solicitud de servicio | N | partial | `service_request_log.actor_account_id` | |
| R84 | queda sin pago en | Solicitud de servicio queda sin pago en Incidencia de pago de servicio | Solicitud de servicio | 1 | partial | Incidencia de pago de servicio | 1 | total | `service_payment_incident.service_request_id` | RN-32 |
| R85 | deja pendiente | Orden de pago deja pendiente Incidencia de pago de servicio | Orden de pago | 1 | partial | Incidencia de pago de servicio | N | partial | `service_payment_incident.payment_order_id` | |
| R86 | adeuda | Paciente adeuda Incidencia de pago de servicio | Paciente | 1 | partial | Incidencia de pago de servicio | N | partial | `service_payment_incident.patient_id` | Exactly one of Paciente (R86) or Cliente sin cuenta (R155) |
| R87 | levanta | Cuenta de usuario levanta Incidencia de pago de servicio | Cuenta de usuario | 1 | partial | Incidencia de pago de servicio | N | partial | `service_payment_incident.recorded_by_account_id` | |
| R88 | revisa | Cuenta de usuario revisa Incidencia de pago de servicio | Cuenta de usuario | 1 | partial | Incidencia de pago de servicio | N | partial | `service_payment_incident.reviewed_by_account_id` | |
| R89 | liquida | Venta liquida Incidencia de pago de servicio | Venta | 1 | partial | Incidencia de pago de servicio | N | partial | `service_payment_incident.settled_sale_id` | |
| R136 | asigna técnico en | Cuenta de usuario asigna técnico en Solicitud de servicio | Cuenta de usuario | 1 | partial | Solicitud de servicio | N | partial | `service_request.technician_assigned_by_account_id` | Reception (D-33) |
| R137 | se agenda en | Solicitud de servicio se agenda en Turno hospitalario | Turno hospitalario | 1 | partial | Solicitud de servicio | N | partial | `service_request.scheduled_shift_id` | Proposal tag; spanning two shifts open (P-24) |
| R138 | registra la llegada de | Registro de llegada registra la llegada de Cita | Cita | 1 | partial | Registro de llegada | 1 | partial | `check_in.appointment_id` | Each Registro de llegada is for exactly one of Cita (R138) or Solicitud de servicio (R139): annotation; for a consultation, from 15 minutes before to 15 minutes after the start (D-43); other details P-33 |
| R139 | registra la llegada a | Registro de llegada registra la llegada a Solicitud de servicio | Solicitud de servicio | 1 | partial | Registro de llegada | 1 | partial | `check_in.service_request_id` | Same exclusive-or annotation |
| R140 | recibe | Cuenta de usuario recibe Registro de llegada | Cuenta de usuario | 1 | partial | Registro de llegada | N | total | `check_in.checked_in_by_account_id` | Receptionist in person (D-33) |
| R141 | acompaña en | Tutor acompaña en Registro de llegada | Tutor | 1 | partial | Registro de llegada | N | partial | `check_in.guardian_id` | Guardian present with a minor (D-45); verification open (P-33) |
| R142 | produce (identifying) | Solicitud de servicio produce Resultado de servicio | Solicitud de servicio | 1 | partial | Resultado de servicio | N | total | `service_result.service_request_id` | Double diamond; partial key número de versión; simulated; generated at the D-48 point; templates P-30 |
| R143 | genera | Cuenta de usuario genera Resultado de servicio | Cuenta de usuario | 1 | partial | Resultado de servicio | N | partial | `service_result.generated_by_account_id` | Null when the system generates it at the D-48 point; correction versions P-30 |
| R152 | es atendido en | Cliente sin cuenta es atendido en Solicitud de servicio | Cliente sin cuenta | 1 | partial | Solicitud de servicio | N | partial | `service_request.walk_in_customer_id` | In-person service without an account (D-45); exclusive-or with R77 |
| R155 | debe | Cliente sin cuenta debe Incidencia de pago de servicio | Cliente sin cuenta | 1 | partial | Incidencia de pago de servicio | N | partial | `service_payment_incident.walk_in_customer_id` | Exclusive-or with R86 (D-45) |

#### Panel 7: payment orders and sales (`er-chen-orders-sales-es`)

Home entities: Orden de pago, Partida de orden de pago (weak), Venta, Línea de venta (weak), Movimiento de inventario, Incidencia de venta, Solicitud de anulación de venta. Context references: Consulta (panel 4), Paciente (3), Servicio (5), Medicamento (5), Solicitud de servicio (6), Partida de receta (4, weak), Cuenta de usuario (3), Receta (4), Cliente sin cuenta (3).

| # | Diamond | Reading | Side A | A card. | A partic. | Side B | B card. | B partic. | Source | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R90 | produce | Consulta produce Orden de pago | Consulta | 1 | partial | Orden de pago | 1 | total | `payment_order.consultation_id` | D-25; no clinical content reaches the cashier (RN-31) |
| R91 | es titular de | Paciente es titular de Orden de pago | Paciente | 1 | partial | Orden de pago | N | total | `payment_order.patient_id` | |
| R92 | desglosa (identifying) | Orden de pago desglosa Partida de orden de pago | Orden de pago | 1 | partial | Partida de orden de pago | N | total | `payment_order_item.payment_order_id` | Double diamond; partial key número de línea |
| R93 | se cobra como | Servicio se cobra como Partida de orden de pago | Servicio | 1 | partial | Partida de orden de pago | N | partial | `payment_order_item.service_id` | Each Partida is exactly one Servicio (R93) or one Medicamento (R94): annotation |
| R94 | se ofrece en | Medicamento se ofrece en Partida de orden de pago | Medicamento | 1 | partial | Partida de orden de pago | N | partial | `payment_order_item.medication_id` | Optional purchase (RN-34) |
| R95 | se carga en | Solicitud de servicio se carga en Partida de orden de pago | Solicitud de servicio | 1 | partial | Partida de orden de pago | 1 | partial | `payment_order_item.service_request_id` | Never one already prepaid online (RN-33) |
| R96 | se traslada a | Partida de receta se traslada a Partida de orden de pago | Partida de receta | 1 | partial | Partida de orden de pago | N | partial | `payment_order_item.prescription_item_id` | D-26 |
| R97 | cobra | Cuenta de usuario cobra Venta | Cuenta de usuario | 1 | partial | Venta | N | total | `sale.cashier_account_id` | |
| R98 | adquiere mediante | Paciente adquiere mediante Venta | Paciente | 1 | partial | Venta | N | partial | `sale.patient_id` | Exactly one of Paciente (R98), Cliente sin cuenta (R154), or nombre del cliente (a buyer of medications only) |
| R99 | se cobra mediante | Orden de pago se cobra mediante Venta | Orden de pago | 1 | partial | Venta | 1 | partial | `sale.payment_order_id` | D-25 |
| R100 | se compone de (identifying) | Venta se compone de Línea de venta | Venta | 1 | partial | Línea de venta | N | total | `sale_line.sale_id` | Double diamond; partial key número de línea |
| R101 | se vende en | Medicamento se vende en Línea de venta | Medicamento | 1 | partial | Línea de venta | N | partial | `sale_line.medication_id` | Each Línea is exactly one Medicamento (R101) or one Servicio (R102): annotation |
| R102 | se paga en | Servicio se paga en Línea de venta | Servicio | 1 | partial | Línea de venta | N | partial | `sale_line.service_id` | |
| R103 | se cubre en | Solicitud de servicio se cubre en Línea de venta | Solicitud de servicio | 1 | partial | Línea de venta | 1 | partial | `sale_line.service_request_id` | RN-33 |
| R104 | se mueve en | Medicamento se mueve en Movimiento de inventario | Medicamento | 1 | partial | Movimiento de inventario | N | total | `stock_movement.medication_id` | PRN-03 (P-08) |
| R105 | descuenta | Línea de venta descuenta Movimiento de inventario | Línea de venta | 1 | partial | Movimiento de inventario | N | partial | `stock_movement.sale_line_id` | Present when tipo de movimiento = venta |
| R106 | asienta | Cuenta de usuario asienta Movimiento de inventario | Cuenta de usuario | 1 | partial | Movimiento de inventario | N | partial | `stock_movement.created_by_account_id` | |
| R107 | presenta | Venta presenta Incidencia de venta | Venta | 1 | partial | Incidencia de venta | N | total | `sale_incident.sale_id` | No money or stock change (D-24) |
| R108 | reporta | Cuenta de usuario reporta Incidencia de venta | Cuenta de usuario | 1 | partial | Incidencia de venta | N | total | `sale_incident.reported_by_account_id` | |
| R109 | dictamina | Cuenta de usuario dictamina Incidencia de venta | Cuenta de usuario | 1 | partial | Incidencia de venta | N | partial | `sale_incident.reviewed_by_account_id` | |
| R144 | se presenta en | Receta se presenta en Línea de venta | Receta | 1 | partial | Línea de venta | N | partial | `sale_line.prescription_id` | Proposal tag docs/12 (P-08; IQ-12); the cashier sees the folio only (RN-31) |
| R145 | verifica la receta en | Cuenta de usuario verifica la receta en Línea de venta | Cuenta de usuario | 1 | partial | Línea de venta | N | partial | `sale_line.prescription_verified_by_account_id` | Cashier, before recording the sale (D-38) |
| R146 | se pide anular en | Venta se pide anular en Solicitud de anulación de venta | Venta | 1 | partial | Solicitud de anulación de venta | N | total | `sale_void_request.sale_id` | At most one pending request per sale: annotation |
| R147 | solicita | Cuenta de usuario solicita Solicitud de anulación de venta | Cuenta de usuario | 1 | partial | Solicitud de anulación de venta | N | total | `sale_void_request.requested_by_account_id` | Cashier (D-38) |
| R148 | decide sobre | Cuenta de usuario decide sobre Solicitud de anulación de venta | Cuenta de usuario | 1 | partial | Solicitud de anulación de venta | N | partial | `sale_void_request.decided_by_account_id` | Administrator; effect open (P-07) |
| R154 | paga mediante | Cliente sin cuenta paga mediante Venta | Cliente sin cuenta | 1 | partial | Venta | N | partial | `sale.walk_in_customer_id` | The walk-in customer's services (D-45); same exclusive-or annotation as R98 |

### Index artboard (`er-conceptual-chen-es`)

- Panel map: the seven panels, their home entities, and the relationship range each holds (R01–R19, R110–R117, and R149; R20–R34, R118–R120, and R153; R35–R42, R121–R132, and R150–R151; R43–R55 and R133; R56–R70 and R134–R135; R71–R89, R136–R143, R152, and R155; R90–R109, R144–R148, and R154).
- Context reference map: for each entity that appears outside its home panel, its home panel and the panels where it is repeated as a reference (for example, Cuenta de usuario: home panel 3, referenced in 1, 2, 5, 6, 7; Cliente sin cuenta: home panel 3, referenced in 2, 6, 7).
- Notation legend (also on every panel), the totals (53 entity types, 7 weak, 155 relationships, 7 identifying), the transformations T1–T12 in one line each, and the list of elements that depend on proposals or open questions below.
- A note that this conceptual diagram does not replace the logical crow's-foot model `er-logical-model-es`, which holds keys, foreign keys, and every column.

### Elements that depend on proposals or open questions

Everything not listed here follows the source (S1) or a confirmed decision and carries no tag. Tags are small text, never a change of shape or line style.

| Element | Depends on | Tag on the diagram |
| --- | --- | --- |
| Acceso temporal del tutor and R17–R19, R117 | Retained pending P-31, since D-34 replaced PRN-12 | pendiente · P-31 |
| género value list (Paciente, Tutor, Cliente sin cuenta) | P-09 | pendiente · P-09 |
| Bloque de horario shape; Ausencia del doctor and R04 | PRN-07; P-03 | propuesta · PRN-07 (P-03) |
| Freezing of especialidad, consultorio, política, and precio on Cita (R08–R10) | PRN-05 | propuesta · PRN-05 |
| Cuenta de usuario with exactly one Rol (R35) | P-02 | pendiente · P-02 |
| Consultorio piso | Proposed in the dictionary | propuesta |
| Evento del proveedor de pago; referencia del proveedor (Línea de captura) | PRN-04/PRN-09; P-01, P-05 | propuesta · PRN-09 (P-01) |
| Solicitud de reembolso (execution and exception owner) | P-07 | pendiente · P-07 |
| Cancelación of Reserva de servicios (bands per service or per booking, partial cancellation); R30 | P-22 | pendiente · P-22 |
| Existencia (Medicamento); Movimiento de inventario and R104–R106 | PRN-03; P-08 | propuesta · PRN-03 (P-08) |
| Alergias and Padecimientos previos as linked versions | D-24 (confirmed) with PRN-14 | propuesta · PRN-14 on the correction annotation only |
| Adenda de consulta and R47–R48 | PRN-14; P-12 | propuesta · PRN-14 (P-12) |
| Correction of Receta (R52) and sustituida | PRN-14 | propuesta · PRN-14 |
| peso and estatura on Consulta | IQ-04 | pendiente · IQ-04 |
| mensaje del proveedor (Intento de envío de receta) | P-25 | pendiente · P-25 |
| Habilitación de técnico and R122–R126; how the technician's start and completion are recorded | P-21 | pendiente · P-21 |
| Consultorio programado (R79) | PRN-18; P-24 | propuesta · PRN-18 (P-24) |
| requiere programación (Servicio) | P-24 | pendiente · P-24 |
| canal de reserva (Reserva de servicios): online payment of a same-day reception booking and daytime services spanning two shifts | P-24 | pendiente · P-24 |
| Orden de pago vence en, cancellation, and expiration; Orden de servicio cancellation | PRN-16; P-19 | propuesta · PRN-16 (P-19) |
| Incidencia de venta reversal | P-07 | pendiente · P-07 |
| Turno on Cita and Solicitud de servicio (R110, R137) | Modeling proposal; a daytime service spanning two shifts is P-24 | propuesta |
| estado del caso, Caso de seguimiento de consulta, R113 | P-28 | pendiente · P-28 |
| R149 and R116: number of replacements or follow-ups per original, status entry and Fecha límite de pago of a free appointment | P-34 | pendiente · P-34 |
| Tutor, Vínculo de tutela, R127–R132 and R141; reuse and matching of Cliente sin cuenta, and R151 | P-31 | pendiente · P-31 |
| Labeling and display of Medidas reportadas por el paciente (Paciente) and of the origen of Alergias | P-32 | pendiente · P-32 |
| Registro de llegada and R138–R141, except the consultation window decided by D-43 | P-33 | pendiente · P-33 |
| Resultado de servicio (plantilla, versions, edge-case timing; the generation point is decided by D-48) and R142–R143 | P-30 | pendiente · P-30 |
| Verificación de receta, R144 and R145 (the medication classification is decided by D-49) | docs/12; P-08; IQ-12 | propuesta · docs/12 (P-08) |
| Effect of an approved Solicitud de anulación de venta | P-07 | pendiente · P-07 |

### Inconsistencies found while preparing this brief

They are recorded here for the team; nothing was changed in the owner documents, the generated tables, or the crow's-foot artifact.

| # | Finding | Effect on this brief | Owner to resolve |
| --- | --- | --- | --- |
| I-1 | `cancellation_request.appointment_id` is unique only where `state = pending` (a filtered uniqueness), so under decision G-1 its child end should be zero or more; `scripts/er_relationships.py` treats this filter as single-column uniqueness and the generated table, the logical brief, and the crow's-foot artifact show zero or one | R14 is drawn as 1:N, following the dictionary text "at most one request is pending per appointment" | `../07-data-model.md` and the script, by the team |
| I-2 | `prescription.supersedes_prescription_id` has no uniqueness constraint, but the generated table gives every self-reference zero-or-one ends | R52 is drawn 1:1 as in the logical model, with the note | Team, with PRN-14 |
| I-3 | The dictionary still describes `specialty_service` rows as proposals "until the team approves the catalog (PRN-15; P-20)", while PRN-15 is superseded and D-26 resolved P-20 by adopting the catalog | R56 carries no proposal tag; its basis is D-25/D-26 | `../07-data-model.md` |
| I-4 | The Spanish logical brief labels `medical_record` "Expediente clínico" in its entity list and "Historial médico" in its attribute mapping | This brief uses "Expediente clínico" throughout | Spanish mirror of the logical brief |

Status on 2026-10-21: I-1 is resolved by the corrected G-1 rule in `scripts/er_relationships.py`, so the generated table, the logical brief, and this brief agree that `cancellation_request.appointment_id` is zero or more; I-3 is resolved in `../07-data-model.md`, which now cites D-26 for `specialty_service`; I-4 is resolved in the Spanish logical brief, which now uses "Expediente clínico" throughout; I-2 remains open with PRN-14. On 2026-10-22 the free replacement link was modeled as the extension table `appointment_replacement` rather than a self-reference on `appointment`, so the generator's self-reference rule behind I-2 does not apply to it, and the generated tables show zero or more replacements per original (P-34).

### Modeling decisions that need team or instructor confirmation

| # | Decision taken in this brief | Alternative |
| --- | --- | --- |
| U-1 | Allergies and previous conditions are multivalued composite attributes; their author doctor and correction link stay in the logical rows and appear as an annotation (T3) | Weak or regular entities "Alergia" and "Padecimiento previo", which would keep the doctor and correction relationships as diamonds but show no multivalued attribute |
| U-2 | Doctor and Técnico are regular entities in one-to-one relationships with Empleado (T6) | Specialization (EER, outside classic Chen) or weak entities without partial key |
| U-3 | The owner side of every weak entity, and Línea de captura in R22, has partial participation, as in the logical model, although a positive amount implies at least one item | Total participation on the owner side, which would be a new minimum not stated in the dictionary |
| U-4 | R14 is one-to-many (I-1, resolved 2026-10-21: the generated table agrees) | None since the correction |
| U-5 | R52 is one-to-one (I-2) | One-to-many, if several corrections of one prescription are allowed |
| U-6 | Fixed catalogs (Rol, Estado de cita, Política de cancelación) remain entities | Single-valued attributes of Cuenta de usuario and Cita, which would lose the logs' links to the old and new status |
| U-7 | Composite groupings beyond Nombre completo (Vigencia, Cancelación, Resolución, Servicio personalizado, Pago, Cumplimiento, Revisión, Término, Elección del paciente, Decisión, Verificación de receta) are presentation groupings of existing columns | Plain attributes |
| U-8 | Stored totals and computed instants are derived attributes (T8) | Plain stored attributes, as frozen documents |
| U-9 | Exclusive-or rules and filtered uniqueness are annotations (T10) | Not shown at all |
| U-10 | Every actor and snapshot foreign key to Cuenta de usuario and to the catalogs stays a separate relationship (R03, R05, R12, …) | Grouping them into fewer generic relationships, which would break traceability |
| U-11 | Intento de envío de receta and Resultado de servicio are weak entities whose sequence number (`attempt_number`, `version_number`) is the partial key (T5) | Regular entities with their own identifier |
| U-12 | Vínculo de tutela and Habilitación de técnico are associative entities, not many-to-many relationships, because the accounts that create and end them are relationships of their own | Many-to-many diamonds with attributes, which would lose R125, R126, R131, and R132 |
| U-13 | Cliente sin cuenta is a regular entity in panel 3 (people and access), while the logical model places `walk_in_customer` in its panel 4 | Home panel 6, with the service requests in which the customer is served |
| U-14 | `appointment_replacement` is absorbed into the recursive relationship R149 "repone a" with the relationship attribute motivo de reposición, and its case column becomes R116 (T12) | A regular entity "Reposición de cita" in a one-to-one relationship with Cita |
| U-15 | Medidas reportadas por el paciente is a multivalued composite attribute of Paciente, with the reporting account as an annotation (T3, like U-1) | A regular entity with relationships to Paciente and Cuenta de usuario |
| U-16 | parentesco is an attribute of the relationship R151, although the logical model stores it on `walk_in_customer` | A plain attribute of Cliente sin cuenta |

## Style and notation

- Classic Chen notation only. Entity: rectangle with the Spanish label in bold and the canonical table name small, in monospace, beneath it. Weak entity: double rectangle. Relationship: diamond with the Spanish verb phrase and its number (`R01`) small beneath it. Identifying relationship: double diamond.
- Attribute: ellipse connected to its entity or relationship by a plain line. Identifier: underlined text. Partial key of a weak entity: dashed underline. Composite attribute: ellipse connected to the ellipses of its components. Multivalued attribute: double ellipse (with its component ellipses when composite). Derived attribute: dashed ellipse; when the logical model stores a frozen copy, a small note "se guarda congelado".
- Participation: double line between a diamond and an entity whose participation is total; single line when partial. Cardinality: `1`, `N`, or `M` written beside each line at the entity end; every line of every diamond has a label. Recursive relationship: the two lines carry their role names ("corrige", "es corregida por").
- Annotations (exclusive-or rules, filtered uniqueness, frozen copies, the allergy author note): short gray text placed beside the element they refer to, never inside a shape.
- Proposal and open-question tags: small text "propuesta · PRN-xx (P-xx)" or "pendiente · P-xx" beside the element; confirmed and source elements carry no tag.
- Context reference: a rectangle with a light gray fill, the entity name only, no attributes, and a small badge "ref. panel N"; a weak entity referenced as context stays a double rectangle. A reference may be repeated inside a panel to keep lines short; each home entity appears once per panel.
- Forbidden: database tables, table-shaped boxes, column lists, PK/FK/UK tags, crow's-foot or other line-end symbols, arrows, and foreign-key column names as labels.
- Legend on every panel, in Spanish: rectangle, double rectangle, diamond, double diamond, ellipse, underline, dashed underline, composite, double ellipse, dashed ellipse, double line, single line, `1`/`N`/`M`, context reference, proposal and open-question tags.
- Monochrome or one neutral accent; no icons, gradients, or shadows.

## Format

- Artifact: one Claude Design canvas holding eight artboards named exactly `er-conceptual-chen-es` (index), `er-chen-scheduling-es`, `er-chen-online-payments-es`, `er-chen-people-access-es`, `er-chen-clinical-es`, `er-chen-catalogs-audit-es`, `er-chen-service-fulfillment-es`, and `er-chen-orders-sales-es`. Visible artboard titles are in Spanish: "Índice del modelo conceptual (notación de Chen)", "Panel 1. Agenda y citas", "Panel 2. Pagos en línea", "Panel 3. Personas y acceso", "Panel 4. Expediente, consulta y receta", "Panel 5. Catálogos y bitácoras", "Panel 6. Solicitudes de servicio y su cumplimiento", "Panel 7. Órdenes de pago y ventas".
- Language: Spanish for every title, entity, attribute, relationship, legend, note, and tag; canonical table names, relationship numbers, and project identifiers appear only as small secondary references.
- Size: each panel at most about 2800 × 1900 CSS px at 100 % (one tabloid landscape page when printed); the index about 2400 × 1600. If a panel cannot meet the legibility rules at that size, it is split into two artboards with the suffixes `-a` and `-b`, and the Result records the split. Further boards (`-c`, `-d`) are allowed for the relationships added on 2026-10-21 and 2026-10-22 (R110–R155); each relationship stays on exactly one board.
- Legibility at 100 %: attribute and annotation text at least 13 px, relationship labels at least 14 px, entity titles at least 16 px, panel titles at least 28 px; no text overlaps a line, shape, or other text; no line crosses a shape; nothing clipped.
- Exports: none are imported into the repository unless the team accepts the artifact; an accepted export goes to `design/er-conceptual-chen/`.

## Constraints

- Draw exactly the entities, attributes, relationships, cardinalities, participations, annotations, and tags in this brief; add, remove, rename, merge, or reinterpret nothing.
- Every one of the 155 relationships is drawn exactly once across the seven panels, with both cardinality labels and both participation lines; each of the 53 entities is drawn with attributes exactly once, in its home panel.
- Weak entities and identifying relationships only where this brief says (seven of each).
- Proposals and open questions keep their tags; nothing tagged is shown as decided, and nothing is presented as implemented.
- The crow's-foot artifact of [`er-logical-model.md`](er-logical-model.md) is not opened for editing, modified, or reused as this output.

## Instructions for Claude Design

Input: only the Spanish brief `espanol/docs/briefs/er-conceptual-chen.md` (this file's mirror). Prompt: create a new Spanish canvas, separate from the logical crow's-foot artifact, with the eight artboards named above; draw each panel in classic Chen notation from its relationship table and from the entity and attribute tables of the brief, with home entities and all their listed attributes, context references with name only, every diamond with its Spanish verb phrase, number, both cardinality labels, and the participation line on each side; draw the seven weak entities and their identifying relationships only as listed; mark composite, multivalued, derived, identifier, and partial-key attributes with the specified notation; add the annotations and the proposal and open-question tags; build the index with the panel map, the context reference map, the legend, the totals, and the transformations; do not draw tables, column lists, key markers, or crow's-foot symbols; add, remove, or rename nothing; record any inconsistency found as a note on the canvas. The draw.io XML source `espanol/diagramas/er-conceptual-chen-es.xml` may be consulted as editable support for layout; where it differs from this brief, the brief and the canonical tables prevail.

## Acceptance checklist

- [ ] Eight artboards (or the recorded `-a`/`-b` splits) with the exact names, created from the Spanish brief, entirely in Spanish apart from small canonical references.
- [ ] Chen notation used consistently on every panel; no entity is drawn as a database table, and no column list, PK/FK/UK tag, crow's-foot symbol, or foreign-key name appears.
- [ ] Every diamond has its Spanish verb phrase; 155 relationships in total, each exactly once.
- [ ] Every relationship shows a cardinality label and a participation line on both sides, matching the panel tables.
- [ ] Identifier, partial-key, composite, multivalued, and derived attributes use the specified notation; Edad is derived and the prescription's age is not.
- [ ] Exactly seven weak entities and seven identifying relationships, those listed.
- [ ] Proposal and open-question tags as listed; confirmed elements untagged.
- [ ] Every entity, attribute, and relationship traces to `../07-data-model.md` through the tables of this brief.
- [ ] Context references visibly marked as references to the same entity, with their home panel.
- [ ] Legibility rules met at 100 %; each panel readable on one page of the Spanish submission PDF (checked when the PDF exists).
- [ ] The crow's-foot artifact `er-logical-model-es` is unchanged.
- [ ] Reviewed visually and semantically by the team (pending; an artifact is a review candidate until then), including U-1 to U-16 and the open I-2.

## Result

2026-10-21, review candidate: Claude Design artifact "Modelo entidad-relación conceptual (notación de Chen)", https://claude.ai/artifact/DbKEPy3FzTgd9cSeXivh2M (version id 1792609234-6fea), created from the Claude Code session with the Artifact tool's Design type and only the Spanish brief as input. In this session "Claude Design" is the Design artifact type, laid out by Claude from the brief. Language: Spanish; canonical table names and the numbers R01–R109 appear only as small secondary references; no English artifact exists. It is a new canvas, separate from the crow's-foot artifact of [`er-logical-model.md`](er-logical-model.md), whose canvas index was read for naming conventions and was not modified (live version 1792522596-166e when read).

Boards (17): the index `er-conceptual-chen-es` (file `Main`), the legend component `Simbologia`, imported into every panel, and 15 panel boards. Every panel except panel 3 exceeded the legibility rules at 2800 × 1900, so it was split: `er-chen-scheduling-es-a` (R01–R13) and `-b` (R14–R19); `er-chen-online-payments-es-a` (R20–R24, R33, R34) and `-b` (R25–R32); `er-chen-people-access-es` (R35–R42); `er-chen-clinical-es-a` (R43–R50) and `-b` (R51–R55); `er-chen-catalogs-audit-es-a` (R56), `-b` (R57–R68), and `-c` (R69–R70); `er-chen-service-fulfillment-es-a` (R72, R74–R81), `-b` (R71, R73, R82, R83), and `-c` (R84–R89); `er-chen-orders-sales-es-a` (R90–R96) and `-b` (R97–R109). Board sizes range from 2000 × 1400 to 2800 × 1900 px. Deviations from the Format section: panels 5 and 6 needed a third board (`-c`), which the split rule did not foresee; after the split, R73 is drawn with Orden de servicio (6b) and R99 with Venta (7b), following the home-panel rule; five long relationship labels (R40, R57, R58, R59, R75) use 13 px instead of 14 px; canonical references and R numbers use 12 px.

Checked by text comparison of the board sources with this brief: the 42 entities are each drawn once with their attributes on their home board; the 109 relationships are each drawn once with the brief's Spanish label (no mismatch); exactly five double rectangles and five double diamonds; every context reference names its correct home board. Checked geometrically from the sources with a scratchpad script, without rendering: no shape overlaps another shape or the legend, and no line crosses a shape other than its two endpoints. Not inspected visually in a browser.

Drawing choices within the notation: lines run center to center beneath the shapes; cardinality labels sit on each line just outside the entity; the recursive R52 uses two separate lines with the role names "corrige" and "es corregida por"; derived attributes that the logical model stores carry "se guarda congelado" ("se guarda" for the state of Línea de captura, "se guarda (caché)" for Existencia); the age on Receta is marked "guardada, no derivada".

Inconsistencies: I-1 to I-4 above; drawing found no new ones. Status: review candidate, not accepted; the team's visual and semantic review is pending, including U-1 to U-10 and I-1 to I-4; readability inside the submission PDF has not been checked; no export imported. The artifact is private until it is shared from its Share menu.

2026-10-21, later the same day, out of date (not re-commissioned): after the artifact above was produced, the text of this brief was updated for D-32–D-41: 10 new entity types (52 in total, 7 weak), relationships R110–R148 (148 in total, 7 identifying), R36 and R81 changed, Acceso temporal del tutor renamed and retagged, the composite and derived attributes extended, and I-1, I-3, and I-4 resolved. The artifact https://claude.ai/artifact/DbKEPy3FzTgd9cSeXivh2M (version 1792609234-6fea) predates these changes and no longer matches this brief. Re-commissioning from the updated Spanish brief is pending and was not done in this update; no artifact was created or edited. Status: out of date; not accepted; no export imported.

2026-10-22, updated in place, review candidate: the Claude Design canvas https://claude.ai/artifact/DbKEPy3FzTgd9cSeXivh2M was updated in place with the Design artifact type, without creating another canvas or changing capabilities or contract, from the Spanish brief v0.4, including the 2026-10-22 corrections to Padecimientos previos (no origen component) and to Contacto ("exactamente una presente"). Final version id: 1792719594-3ce1. Earlier in the same session 1792719282-7370 (full restructuring), 1792719343-ec21, and 1792719370-e24f (note adjustments) were published, on top of the live version 1792719245-036e, whose project files were identical to those of 1792609234-6fea. Boards: the 15 earlier panel boards were replaced by 30, plus the index and the legend: `er-chen-scheduling-es-a` to `-d`, `er-chen-online-payments-es-a` to `-d`, `er-chen-people-access-es-a` to `-d` (the single board `er-chen-people-access-es` was removed), `er-chen-clinical-es-a` to `-d`, `er-chen-catalogs-audit-es-a` to `-e`, `er-chen-service-fulfillment-es-a` to `-e`, and `er-chen-orders-sales-es-a` to `-d`; the index's panel map gives each board's relationships and home entities. The index `er-conceptual-chen-es` (file `Main`) is now 2800 × 1900 px and shows the totals, the map of the 30 boards, the context-reference map, T1–T12, the list of proposals and open questions, and the note on U-1 to U-16 and I-2; in the legend only two texts changed (seven weak entities; R01–R155). Drawn counts: 53 entity types (46 regular and 7 weak), 155 relationships (7 identifying), 3 multivalued, 21 composite, and 15 derived attributes; 433 entity-attribute ellipses and 4 relationship-attribute ellipses (R56, R149, and R151); 132 context references; 310 cardinality labels; 110 notes.

Checked without rendering, with a scratchpad script that compares the final version's 33 project files, read back after publishing (16 from 1792719594-3ce1 and the 17 unchanged ones from 1792719370-e24f) and identical to the published copies, with this brief's tables: each of the 53 entities is drawn with attributes exactly once, with its identifier or partial key, its attributes, the composites with their components, the multivalued and derived attributes, and the labels as in the brief, and nothing extra; each relationship R01–R155 appears exactly once, with the brief's phrase, its two participants, its two cardinalities, its participation (double line for total), the roles of R52 and R149, and its relationship attributes; there are exactly seven double rectangles and seven double diamonds; every context reference names the board where the entity has its attributes. Checked geometrically from the board sources: no shape or text overlaps another, no line crosses a shape or text other than its endpoints, everything stays inside the board, and the texts fit their shapes by Source Sans 3 and IBM Plex Mono metrics, with a margin; two visible line crossings remain, which the notation allows. No visual inspection: the Claude in Chrome extension was still not connected on 2026-10-22, so the actual text fit in a browser is unverified. Drawing choices: the 2026-10-21 construction is kept; cardinality and role labels sit beside their line; context references repeat within a board to keep lines short; derived attributes carry "se guarda", "se guarda congelado", "se guarda (caché)", or "no se guarda" by their logical representation; annotations cover the exclusive-or rules, filtered uniqueness, frozen copies, the T3 author notes, and the Contacto note. Deviations from the Format section: 30 panel boards (suffixes up to `-e`) and a 2800 × 1900 px index; R numbers and table names use 12 px.

Editable XML source: `espanol/diagramas/er-conceptual-chen-es.xml`, maintained separately; this update neither used nor edited it. Finding in the brief: the R56 note still says "see inconsistency I-3", although I-3 has been resolved since 2026-10-21; the canvas does not show that reference. Status: updated in place; team visual and semantic review pending; not accepted; no export imported; not in any submitted PDF. The artifact is private until it is shared from its Share menu.
