# Brief: diagrama entidad-relación lógico

Estado: borrador v0.9, 2026-10-31; se quitó de `user_account` en el panel 2 el instante redundante de emisión del identificador (ver Resultado); se agregaron `line_number` y su índice único compuesto a `patient_allergy` y `patient_condition` (41 índices únicos compuestos o filtrados; ver Resultado); la v0.8 del 2026-10-27 corrigió las marcas de llave para que `UK` marque solo una restricción de unicidad incondicional de una sola columna, con los 39 índices únicos compuestos o filtrados listados a nivel de tabla (ver Resultado); la v0.7 del 2026-10-22 cubrió las tablas y columnas de D-42–D-49; la v0.6 del 2026-10-21 cubrió las tablas y columnas de D-32–D-41, para las columnas propuestas de medicamento y de línea de venta de la nota de investigación `12-prescription-medicines-mexico.md`, y para la aplicación corregida de la decisión G-1 a `cancellation_request.appointment_id`; actualizaciones anteriores cubrieron D-30/D-31 y G-1. Productor: Claude Design (tipo de artefacto Design), único productor; el repositorio no genera ningún diagrama. Entrada para Claude Design: este brief en español; la versión en inglés nunca se usa como entrada. Resultado: ver la última sección.

## Propósito

Entregable de la primera evaluación "diagrama entidad-relación con PK, FK, cardinalidad, atributos multivaluados y compuestos" (S2, 30%). Lectores: la profesora y el equipo. El entregable académico se produce intencionalmente solo en español, para el PDF de entrega junto con la correspondencia de atributos y el libro del diccionario; no se crea ningún artefacto en inglés.

Fuentes y decisiones: `../07-data-model.md` (el diccionario es canónico para entidades, atributos y llaves; las tablas de relaciones entre los marcadores `er-relationships`, generadas y verificadas por `scripts/er_relationships.py`, son canónicas para relaciones, extremos de pata de gallo y asignación a paneles; la sección 4 relaciona los atributos compuestos y multivaluados). El modelo refleja D-24 a D-49 de `../00-context.md` (D-28 modificada por D-35, D-31 modificada por D-40, D-35 modificada por D-47); la clasificación de medicamentos sigue D-49, y las propuestas a nivel de tabla y de columna, incluidas las columnas de evidencia de receta tomadas de `12-prescription-medicines-mexico.md` (P-08; IQ-12), siguen rotuladas en el diccionario. Existen fuentes XML editables de draw.io de este diagrama en `espanol/diagramas/` (`er-logical-model-es.xml`) como apoyo para ediciones posteriores; no son una entrada que pueda contradecir nada, y este brief y las tablas canónicas de `../07-data-model.md` prevalecen sobre ellas. Si este brief y `../07-data-model.md` llegaran a diferir, prevalece el documento y el brief se corrige antes de encargar.

## Contenido

58 entidades y 166 relaciones en cinco paneles. Cada relación aparece exactamente en un panel, aquel cuyas tablas propias incluyen a la hija; las tablas propias se dibujan con todos sus atributos y las tablas padre de otros paneles se repiten como cajas de contexto solo con su nombre. Un sexto tablero es un índice: el mapa de paneles (qué entidades muestra cada panel), la simbología y la correspondencia de atributos compuestos y multivaluados de abajo. Cada caja de entidad muestra como título la etiqueta en español y debajo el identificador canónico en inglés; las etiquetas de atributos y relaciones conservan los nombres canónicos de columna. Las marcas de llave son `PK`, `FK` y `UK`, donde `UK` marca solo una columna con restricción de unicidad incondicional de una sola columna (30 en el diccionario). Los otros 39 índices únicos, compuestos (9), filtrados (24, de los cuales 19 solo a valores no nulos) o ambas cosas (6), se listan bajo su tabla con su nombre, sus columnas en orden y su cláusula `WHERE`, y no dan marca `UK` a ninguna de sus columnas; una llave foránea que es única solo en un índice así conserva su extremo de hija cero o más (G-1).

### Entidades y sus etiquetas en español

| Identificador | Etiqueta en español | Panel propio |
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

### Panel 1: agenda y pagos en línea (`er-logical-scheduling-payments-es`)

Tablas propias, dibujadas con todos sus atributos (tipo base; marcas PK y FK como en el diccionario, UK solo para una restricción de unicidad incondicional de una sola columna), cada una seguida de sus índices únicos a nivel de tabla:

- `schedule_block` (Bloque de horario): `schedule_block_id` int PK; `doctor_id` int FK; `weekday` tinyint; `start_local` time; `end_local` time; `consultation_room_id` smallint FK; `effective_from` date; `effective_to` date; `created_by_account_id` int FK; `created_at` datetime2.
- `doctor_unavailability` (Ausencia del doctor): `doctor_unavailability_id` int PK; `doctor_id` int FK; `start_at` datetime2; `end_at` datetime2; `reason` nvarchar; `created_by_account_id` int FK; `created_at` datetime2.
- `appointment_status` (Estado de cita): `appointment_status_id` tinyint PK; `name_es` nvarchar UK; `is_terminal` bit.
- `cancellation_policy` (Política de cancelación): `cancellation_policy_id` smallint PK; `name` nvarchar UK; `applies_to` varchar; `full_refund_min_hours` smallint; `half_refund_min_hours` smallint; `full_refund_percent` decimal; `half_refund_percent` decimal; `late_refund_percent` decimal; `effective_from` date; `effective_to` date.
  - Índice único `uq_cancellation_policy_current` (`applies_to`) `WHERE effective_to IS NULL`: filtrado.
- `appointment` (Cita): `appointment_id` int PK; `folio` varchar UK; `patient_id` int FK; `doctor_id` int FK; `specialty_id` smallint FK; `consultation_room_id` smallint FK; `hospital_shift_id` tinyint FK; `cancellation_policy_id` smallint FK; `appointment_status_id` tinyint FK; `start_at` datetime2; `end_at` datetime2; `price` decimal; `payment_deadline_at` datetime2; `booked_by_account_id` int FK; `canceled_at` datetime2; `canceled_by_account_id` int FK; `cancellation_reason` nvarchar; `cancellation_evidence` nvarchar; `refund_entitlement` decimal; `created_at` datetime2.
  - Índice único `uq_appointment_patient_doctor_active` (`patient_id`, `doctor_id`) `WHERE appointment_status_id IN (1, 2)`: compuesto y filtrado; RN-03; pendiente = estados 1 y 2 según PRN-08 (propuesto).
  - Índice único `uq_appointment_patient_start_active` (`patient_id`, `start_at`) `WHERE appointment_status_id IN (1, 2)`: compuesto y filtrado; PRN-13 (propuesto).
  - Índice único `uq_appointment_doctor_start_active` (`doctor_id`, `start_at`) `WHERE appointment_status_id IN (1, 2)`: compuesto y filtrado; RN-02; solo inicios idénticos.
  - Índice único `uq_appointment_room_start_active` (`consultation_room_id`, `start_at`) `WHERE appointment_status_id IN (1, 2)`: compuesto y filtrado; PRN-01 (propuesto).
  - Estos índices rechazan solo inicios activos idénticos y una segunda cita pendiente con el mismo doctor; no impiden todo traslape de intervalos. Una cita dura dos horas (cuatro espacios, D-32), así que dos citas con distinto `start_at` aún pueden traslaparse: el futuro procedimiento de reserva debe rechazar además los intervalos que se intersecan bajo el bloqueo del recurso, para el doctor como exige RN-02 y para el paciente y el consultorio como proponen PRN-13 y PRN-01. Nada de esto está implementado.
- `cancellation_request` (Solicitud de cancelación): `cancellation_request_id` int PK; `appointment_id` int FK; `requested_by_doctor_id` int FK; `reason` nvarchar; `requested_at` datetime2; `state` varchar; `decided_by_account_id` int FK; `decided_at` datetime2; `decision_note` nvarchar.
  - Índice único `uq_cancellation_request_pending` (`appointment_id`) `WHERE state = 'pending'`: filtrado.
- `service_booking` (Reserva de servicios): `service_booking_id` int PK; `folio` varchar UK; `booking_channel` varchar; `patient_id` int FK; `walk_in_customer_id` int FK; `booked_by_account_id` int FK; `cancellation_policy_id` smallint FK; `state` varchar; `payment_deadline_at` datetime2; `canceled_at` datetime2; `canceled_by_account_id` int FK; `cancel_reason` nvarchar; `created_at` datetime2.
- `payment_reference` (Línea de captura): `payment_reference_id` int PK; `appointment_id` int FK; `service_booking_id` int FK; `reference_code` varchar UK; `amount` decimal; `currency` char; `issued_at` datetime2; `expires_at` datetime2; `state` varchar; `provider_reference` varchar.
  - Índice único `uq_payment_reference_appointment` (`appointment_id`) `WHERE appointment_id IS NOT NULL`: filtrado a valores no nulos.
  - Índice único `uq_payment_reference_booking` (`service_booking_id`) `WHERE service_booking_id IS NOT NULL`: filtrado a valores no nulos.
- `payment_reference_item` (Concepto de línea de captura): `payment_reference_item_id` int PK; `payment_reference_id` int FK; `line_number` smallint; `item_kind` varchar; `appointment_id` int FK; `service_request_id` int FK; `description_snapshot` nvarchar; `amount` decimal.
  - Índice único `uq_payment_reference_item_line` (`payment_reference_id`, `line_number`): compuesto.
  - Índice único `uq_payment_reference_item_appointment` (`appointment_id`) `WHERE appointment_id IS NOT NULL`: filtrado a valores no nulos.
  - Índice único `uq_payment_reference_item_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtrado a valores no nulos.
- `payment_provider_event` (Evento del proveedor de pago): `payment_provider_event_id` bigint PK; `payment_reference_id` int FK; `dedup_key` varchar UK; `provider_transaction_id` varchar; `reference_code` varchar; `amount` decimal; `currency` char; `provider_paid_at` datetime2; `received_at` datetime2; `verified_at` datetime2; `raw_payload` nvarchar; `match_result` varchar; `resolved_by_kind` varchar; `resolved_by_account_id` int FK; `resolved_at` datetime2; `resolution_outcome` varchar.
- `online_payment` (Pago en línea): `online_payment_id` int PK; `payment_reference_id` int FK, UK; `payment_provider_event_id` bigint FK, UK; `provider_transaction_id` varchar UK; `amount` decimal; `currency` char; `provider_paid_at` datetime2; `verified_at` datetime2; `created_at` datetime2.
- `refund_request` (Solicitud de reembolso): `refund_request_id` int PK; `appointment_id` int FK; `service_booking_id` int FK; `consultation_follow_up_case_id` int FK; `online_payment_id` int FK; `operation_key` uniqueidentifier UK; `amount` decimal; `origin` varchar; `state` varchar; `requested_at` datetime2; `executed_at` datetime2; `provider_refund_id` varchar; `evidence_reference` nvarchar; `failure_reason` nvarchar; `created_by_kind` varchar; `created_by_account_id` int FK.
  - Índice único `uq_refund_request_follow_up_case` (`consultation_follow_up_case_id`) `WHERE consultation_follow_up_case_id IS NOT NULL`: filtrado a valores no nulos.
- `guardian_access_grant` (Acceso temporal del tutor): `guardian_access_grant_id` int PK; `appointment_id` int FK; `patient_id` int FK; `guardian_id` int FK; `guardian_contact` nvarchar; `contact_verified_at` datetime2; `token_hash` varchar UK; `issued_at` datetime2; `expires_at` datetime2; `revoked_at` datetime2; `issued_by_account_id` int FK.
- `consultation_follow_up_case` (Caso de seguimiento de consulta): `consultation_follow_up_case_id` int PK; `appointment_id` int FK, UK; `consultation_id` int FK; `opened_by_account_id` int FK; `opened_at` datetime2; `reason` nvarchar; `care_provided` varchar; `patient_choice` varchar; `patient_choice_at` datetime2; `patient_choice_by_account_id` int FK; `case_state` varchar; `refund_decision` varchar; `decided_by_account_id` int FK; `decided_at` datetime2; `decision_reason` nvarchar.
- `appointment_replacement` (Cita de reposición o seguimiento): `appointment_replacement_id` int PK, FK; `replaces_appointment_id` int FK; `replacement_reason` varchar; `consultation_follow_up_case_id` int FK.

Tablas de contexto, dibujadas solo con su nombre: `doctor` (Doctor), `consultation_room` (Consultorio), `user_account` (Cuenta de usuario), `patient` (Paciente), `specialty` (Especialidad), `hospital_shift` (Turno hospitalario), `consultation` (Consulta), `service_request` (Solicitud de servicio), `guardian` (Tutor), `walk_in_customer` (Cliente sin cuenta).

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `doctor` | `schedule_block` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `consultation_room` | `schedule_block` | `consultation_room_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `user_account` | `schedule_block` | `created_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 4 | `doctor` | `doctor_unavailability` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 5 | `user_account` | `doctor_unavailability` | `created_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `patient` | `appointment` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `doctor` | `appointment` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 8 | `specialty` | `appointment` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 9 | `consultation_room` | `appointment` | `consultation_room_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 10 | `hospital_shift` | `appointment` | `hospital_shift_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `cancellation_policy` | `appointment` | `cancellation_policy_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `appointment_status` | `appointment` | `appointment_status_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `user_account` | `appointment` | `booked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 14 | `user_account` | `appointment` | `canceled_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 15 | `appointment` | `cancellation_request` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `doctor` | `cancellation_request` | `requested_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 17 | `user_account` | `cancellation_request` | `decided_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `appointment` | `consultation_follow_up_case` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 19 | `consultation` | `consultation_follow_up_case` | `consultation_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 20 | `user_account` | `consultation_follow_up_case` | `opened_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 21 | `user_account` | `consultation_follow_up_case` | `patient_choice_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 22 | `user_account` | `consultation_follow_up_case` | `decided_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 23 | `appointment` | `appointment_replacement` | `appointment_replacement_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 24 | `appointment` | `appointment_replacement` | `replaces_appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 25 | `consultation_follow_up_case` | `appointment_replacement` | `consultation_follow_up_case_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 26 | `appointment` | `payment_reference` | `appointment_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 27 | `service_booking` | `payment_reference` | `service_booking_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 28 | `payment_reference` | `payment_reference_item` | `payment_reference_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 29 | `appointment` | `payment_reference_item` | `appointment_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 30 | `service_request` | `payment_reference_item` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 31 | `payment_reference` | `payment_provider_event` | `payment_reference_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 32 | `user_account` | `payment_provider_event` | `resolved_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 33 | `payment_reference` | `online_payment` | `payment_reference_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 34 | `payment_provider_event` | `online_payment` | `payment_provider_event_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 35 | `appointment` | `refund_request` | `appointment_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 36 | `service_booking` | `refund_request` | `service_booking_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 37 | `consultation_follow_up_case` | `refund_request` | `consultation_follow_up_case_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 38 | `online_payment` | `refund_request` | `online_payment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 39 | `user_account` | `refund_request` | `created_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 40 | `appointment` | `guardian_access_grant` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 41 | `patient` | `guardian_access_grant` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 42 | `guardian` | `guardian_access_grant` | `guardian_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 43 | `user_account` | `guardian_access_grant` | `issued_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 44 | `patient` | `service_booking` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 45 | `walk_in_customer` | `service_booking` | `walk_in_customer_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 46 | `user_account` | `service_booking` | `booked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 47 | `cancellation_policy` | `service_booking` | `cancellation_policy_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 48 | `user_account` | `service_booking` | `canceled_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 2: personas y registros clínicos (`er-logical-people-clinical-es`)

Tablas propias, dibujadas con todos sus atributos (tipo base; marcas PK y FK como en el diccionario, UK solo para una restricción de unicidad incondicional de una sola columna), cada una seguida de sus índices únicos a nivel de tabla:

- `role` (Rol): `role_id` tinyint PK; `code` varchar UK; `name_es` nvarchar; `login_prefix` char.
  - Índice único `uq_role_login_prefix` (`login_prefix`) `WHERE login_prefix IS NOT NULL`: filtrado a valores no nulos.
- `user_account` (Cuenta de usuario): `user_account_id` int PK; `role_id` tinyint FK; `login_email` nvarchar; `institutional_login_id` varchar; `password_hash` varchar; `is_active` bit; `created_at` datetime2; `deactivated_at` datetime2; `reactivated_at` datetime2.
  - Índice único `uq_user_account_login_email` (`login_email`) `WHERE login_email IS NOT NULL`: filtrado a valores no nulos.
  - Índice único `uq_user_account_institutional_login_id` (`institutional_login_id`) `WHERE institutional_login_id IS NOT NULL`: filtrado a valores no nulos.
- `employee` (Empleado): `employee_id` int PK; `user_account_id` int FK; `employee_number` varchar UK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `curp` char UK; `hire_date` date; `contact_email` nvarchar; `phone` varchar; `registered_by_account_id` int FK; `is_active` bit; `created_at` datetime2.
  - Índice único `uq_employee_user_account` (`user_account_id`) `WHERE user_account_id IS NOT NULL`: filtrado a valores no nulos.
- `doctor` (Doctor): `doctor_id` int PK, FK; `professional_license` varchar UK; `specialty_id` smallint FK; `identifier_specialty_id` smallint FK; `is_active` bit; `created_at` datetime2.
- `patient` (Paciente): `patient_id` int PK; `user_account_id` int FK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `birth_date` date; `gender` varchar; `curp` char; `contact_email` nvarchar; `phone` varchar; `registered_by_account_id` int FK; `account_linked_at` datetime2; `is_active` bit; `created_at` datetime2.
  - Índice único `uq_patient_user_account` (`user_account_id`) `WHERE user_account_id IS NOT NULL`: filtrado a valores no nulos.
  - Índice único `uq_patient_curp` (`curp`) `WHERE curp IS NOT NULL`: filtrado a valores no nulos.
- `self_reported_health_entry` (Medida reportada por el paciente): `self_reported_health_entry_id` bigint PK; `patient_id` int FK; `height_cm` decimal; `weight_kg` decimal; `entry_context` varchar; `reported_by_account_id` int FK; `reported_at` datetime2.
- `medical_record` (Expediente clínico): `medical_record_id` int PK; `patient_id` int FK, UK; `blood_type` varchar; `allergy_status` varchar; `created_at` datetime2.
- `patient_allergy` (Alergia del paciente): `patient_allergy_id` int PK; `medical_record_id` int FK; `line_number` smallint; `description` nvarchar; `source` varchar; `recorded_by_doctor_id` int FK; `reported_by_account_id` int FK; `recorded_at` datetime2; `is_active` bit; `inactivated_at` datetime2; `inactivation_reason` nvarchar; `supersedes_patient_allergy_id` int FK.
  - Índice único `uq_patient_allergy_line` (`medical_record_id`, `line_number`): compuesto.
- `patient_condition` (Padecimiento previo): `patient_condition_id` int PK; `medical_record_id` int FK; `line_number` smallint; `description` nvarchar; `recorded_by_doctor_id` int FK; `recorded_at` datetime2; `is_active` bit; `inactivated_at` datetime2; `inactivation_reason` nvarchar; `supersedes_patient_condition_id` int FK.
  - Índice único `uq_patient_condition_line` (`medical_record_id`, `line_number`): compuesto.
- `consultation` (Consulta): `consultation_id` int PK; `appointment_id` int FK, UK; `doctor_id` int FK; `medical_record_id` int FK; `started_at` datetime2; `identity_verified_at` datetime2; `last_saved_at` datetime2; `consultation_row_version` rowversion; `closed_at` datetime2; `weight_kg` decimal; `height_cm` decimal; `findings` nvarchar; `diagnosis` nvarchar; `treatment` nvarchar; `observations` nvarchar; `outcome` nvarchar.
- `consultation_addendum` (Adenda de consulta): `consultation_addendum_id` int PK; `consultation_id` int FK; `doctor_id` int FK; `addendum_text` nvarchar; `reason` nvarchar; `created_at` datetime2.
- `consultation_prescription_entry` (Entrada de receta en consulta): `consultation_prescription_entry_id` int PK; `consultation_id` int FK; `line_number` smallint; `medication_id` int FK; `medication_text` nvarchar; `instructions` nvarchar; `updated_at` datetime2.
  - Índice único `uq_consultation_prescription_entry_line` (`consultation_id`, `line_number`): compuesto.
- `prescription` (Receta): `prescription_id` int PK; `folio` varchar UK; `consultation_id` int FK; `issued_at` datetime2; `doctor_name_snapshot` nvarchar; `doctor_license_snapshot` varchar; `patient_name_snapshot` nvarchar; `patient_age_years` tinyint; `diagnosis` nvarchar; `treatment` nvarchar; `observations` nvarchar; `supersedes_prescription_id` int FK; `is_superseded` bit.
  - Índice único `uq_prescription_original_consultation` (`consultation_id`) `WHERE supersedes_prescription_id IS NULL`: filtrado; a lo sumo una receta original por consulta; una corrección vinculada (PRN-14, propuesto) puede referir la misma consulta.
- `prescription_item` (Partida de receta): `prescription_item_id` int PK; `prescription_id` int FK; `line_number` smallint; `medication_id` int FK; `medication_text` nvarchar; `instructions` nvarchar.
  - Índice único `uq_prescription_item_line` (`prescription_id`, `line_number`): compuesto.
- `prescription_email_delivery` (Entrega de receta por correo): `prescription_email_delivery_id` bigint PK; `prescription_id` int FK, UK; `recipient_email_snapshot` nvarchar; `idempotency_key` uniqueidentifier UK; `state` varchar; `attempt_count` smallint; `queued_at` datetime2; `first_attempt_at` datetime2; `next_attempt_at` datetime2; `sent_at` datetime2; `failed_at` datetime2.
- `prescription_email_attempt` (Intento de envío de receta): `prescription_email_attempt_id` bigint PK; `prescription_email_delivery_id` bigint FK; `attempt_number` tinyint; `scheduled_for` datetime2; `attempted_at` datetime2; `outcome` varchar; `provider_message_id` nvarchar; `error_code` nvarchar.
  - Índice único `uq_prescription_email_attempt_number` (`prescription_email_delivery_id`, `attempt_number`): compuesto.
  - Índice único `uq_prescription_email_attempt_provider_message` (`provider_message_id`) `WHERE provider_message_id IS NOT NULL`: filtrado a valores no nulos.
- `technician` (Técnico): `technician_id` int PK, FK; `qualification_note` nvarchar; `created_at` datetime2.
- `technician_qualification` (Habilitación de técnico): `technician_qualification_id` int PK; `technician_id` int FK; `service_id` smallint FK; `specialty_id` smallint FK; `is_active` bit; `granted_by_account_id` int FK; `granted_at` datetime2; `revoked_by_account_id` int FK; `revoked_at` datetime2.
  - Índice único `uq_technician_qualification_active` (`technician_id`, `service_id`, `specialty_id`) `WHERE is_active = 1`: compuesto y filtrado.
- `guardian` (Tutor): `guardian_id` int PK; `user_account_id` int FK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `birth_date` date; `gender` varchar; `contact_email` nvarchar; `phone` varchar; `registered_by_account_id` int FK; `created_at` datetime2.
  - Índice único `uq_guardian_user_account` (`user_account_id`) `WHERE user_account_id IS NOT NULL`: filtrado a valores no nulos.
- `patient_guardian` (Vínculo de tutela): `patient_guardian_id` int PK; `patient_id` int FK; `guardian_id` int FK; `relationship` nvarchar; `is_active` bit; `linked_at` datetime2; `linked_by_account_id` int FK; `unlinked_at` datetime2; `unlinked_by_account_id` int FK; `end_reason` varchar.
  - Índice único `uq_patient_guardian_active` (`patient_id`, `guardian_id`) `WHERE is_active = 1`: compuesto y filtrado.

Tablas de contexto, dibujadas solo con su nombre: `specialty` (Especialidad), `service` (Servicio), `appointment` (Cita), `medication` (Medicamento).

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `role` | `user_account` | `role_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `user_account` | `employee` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 3 | `user_account` | `employee` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 4 | `employee` | `doctor` | `doctor_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 5 | `specialty` | `doctor` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `specialty` | `doctor` | `identifier_specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `employee` | `technician` | `technician_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 8 | `technician` | `technician_qualification` | `technician_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 9 | `service` | `technician_qualification` | `service_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `specialty` | `technician_qualification` | `specialty_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 11 | `user_account` | `technician_qualification` | `granted_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `user_account` | `technician_qualification` | `revoked_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 13 | `user_account` | `patient` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 14 | `user_account` | `patient` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 15 | `patient` | `self_reported_health_entry` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `user_account` | `self_reported_health_entry` | `reported_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 17 | `user_account` | `guardian` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 18 | `user_account` | `guardian` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 19 | `patient` | `patient_guardian` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 20 | `guardian` | `patient_guardian` | `guardian_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 21 | `user_account` | `patient_guardian` | `linked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 22 | `user_account` | `patient_guardian` | `unlinked_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 23 | `patient` | `medical_record` | `patient_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 24 | `medical_record` | `patient_allergy` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 25 | `doctor` | `patient_allergy` | `recorded_by_doctor_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 26 | `user_account` | `patient_allergy` | `reported_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 27 | `patient_allergy` | `patient_allergy` | `supersedes_patient_allergy_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 28 | `medical_record` | `patient_condition` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 29 | `doctor` | `patient_condition` | `recorded_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 30 | `patient_condition` | `patient_condition` | `supersedes_patient_condition_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 31 | `appointment` | `consultation` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 32 | `doctor` | `consultation` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 33 | `medical_record` | `consultation` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 34 | `consultation` | `consultation_addendum` | `consultation_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 35 | `doctor` | `consultation_addendum` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 36 | `consultation` | `consultation_prescription_entry` | `consultation_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 37 | `medication` | `consultation_prescription_entry` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 38 | `consultation` | `prescription` | `consultation_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 39 | `prescription` | `prescription` | `supersedes_prescription_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 40 | `prescription` | `prescription_item` | `prescription_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 41 | `medication` | `prescription_item` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 42 | `prescription` | `prescription_email_delivery` | `prescription_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 43 | `prescription_email_delivery` | `prescription_email_attempt` | `prescription_email_delivery_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |

### Panel 3: catálogos y bitácoras (`er-logical-catalogs-audit-es`)

Tablas propias, dibujadas con todos sus atributos (tipo base; marcas PK y FK como en el diccionario, UK solo para una restricción de unicidad incondicional de una sola columna), cada una seguida de sus índices únicos a nivel de tabla:

- `hospital_shift` (Turno hospitalario): `hospital_shift_id` tinyint PK; `code` varchar UK; `name_es` nvarchar; `start_local` time; `end_local` time; `crosses_midnight` bit; `allows_consultations` bit; `allows_services` bit; `cash_desk_sells_services` bit.
- `specialty` (Especialidad): `specialty_id` smallint PK; `name` nvarchar UK; `institutional_code` char UK; `consultation_price` decimal; `is_active` bit.
- `consultation_room` (Consultorio): `consultation_room_id` smallint PK; `code` varchar UK; `name` nvarchar; `floor` smallint; `is_active` bit.
- `service` (Servicio): `service_id` smallint PK; `name` nvarchar UK; `price` decimal; `scope` varchar; `description` nvarchar; `is_online_bookable` bit; `requires_scheduling` bit; `payment_before_fulfillment` bit; `requires_prescription` bit; `is_custom` bit; `is_active` bit.
  - Índice único `uq_service_custom` (`is_custom`) `WHERE is_custom = 1`: filtrado.
- `specialty_service` (Servicio por especialidad): `specialty_service_id` int PK; `specialty_id` smallint FK; `service_id` smallint FK; `is_active` bit; `created_at` datetime2.
  - Índice único `uq_specialty_service` (`specialty_id`, `service_id`): compuesto.
- `medication` (Medicamento): `medication_id` int PK; `name` nvarchar; `presentation` nvarchar; `sellable_unit` nvarchar; `unit_price` decimal; `stock_quantity` int; `dispensing_class` varchar; `requires_prescription` bit; `is_antibiotic` bit; `is_active` bit.
  - Índice único `uq_medication_name_presentation` (`name`, `presentation`): compuesto.
- `appointment_status_log` (Bitácora de estados de cita): `appointment_status_log_id` bigint PK; `appointment_id` int FK; `appointment_folio` varchar; `logged_at` datetime2; `old_status_id` tinyint FK; `new_status_id` tinyint FK; `appointment_start_at` datetime2; `specialty_id` smallint FK; `price` decimal; `cancellation_policy_id` smallint FK; `refunded_amount` decimal; `actor_kind` varchar; `actor_account_id` int FK; `reason` nvarchar.
- `consultation_history_log` (Bitácora de historial de consultas): `consultation_history_log_id` bigint PK; `actor_kind` varchar; `actor_account_id` int FK; `client_ip` varchar; `appointment_id` int FK; `appointment_folio` varchar; `appointment_date` date; `appointment_time` time; `patient_id` int FK; `prescription_folio` varchar; `doctor_id` int FK; `consultation_outcome` varchar; `specialty_id` smallint FK; `consultation_room_id` smallint FK; `logged_at` datetime2.
- `account_event_log` (Bitácora de eventos de cuenta): `account_event_log_id` bigint PK; `user_account_id` int FK; `employee_id` int FK; `patient_id` int FK; `event_type` varchar; `attempted_login` nvarchar; `old_value` nvarchar; `new_value` nvarchar; `actor_kind` varchar; `actor_account_id` int FK; `client_ip` varchar; `reason` nvarchar; `logged_at` datetime2.

Tablas de contexto, dibujadas solo con su nombre: `appointment` (Cita), `appointment_status` (Estado de cita), `cancellation_policy` (Política de cancelación), `user_account` (Cuenta de usuario), `patient` (Paciente), `doctor` (Doctor), `employee` (Empleado).

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `specialty` | `specialty_service` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `service` | `specialty_service` | `service_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `appointment` | `appointment_status_log` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 4 | `appointment_status` | `appointment_status_log` | `old_status_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 5 | `appointment_status` | `appointment_status_log` | `new_status_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `specialty` | `appointment_status_log` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `cancellation_policy` | `appointment_status_log` | `cancellation_policy_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 8 | `user_account` | `appointment_status_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 9 | `user_account` | `consultation_history_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `appointment` | `consultation_history_log` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `patient` | `consultation_history_log` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `doctor` | `consultation_history_log` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `specialty` | `consultation_history_log` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 14 | `consultation_room` | `consultation_history_log` | `consultation_room_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 15 | `user_account` | `account_event_log` | `user_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 16 | `employee` | `account_event_log` | `employee_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `patient` | `account_event_log` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `user_account` | `account_event_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 4: solicitudes de servicios y realización (`er-logical-service-fulfillment-es`)

Tablas propias, dibujadas con todos sus atributos (tipo base; marcas PK y FK como en el diccionario, UK solo para una restricción de unicidad incondicional de una sola columna), cada una seguida de sus índices únicos a nivel de tabla:

- `service_order` (Orden de servicio): `service_order_id` int PK; `consultation_id` int FK, UK; `state` varchar; `issued_at` datetime2; `clinical_note` nvarchar; `created_at` datetime2.
- `service_request` (Solicitud de servicio): `service_request_id` int PK; `service_id` smallint FK; `service_name_snapshot` nvarchar; `origin` varchar; `service_order_id` int FK; `consultation_id` int FK; `appointment_id` int FK; `service_booking_id` int FK; `patient_id` int FK; `walk_in_customer_id` int FK; `quantity` smallint; `unit_price` decimal; `custom_description` nvarchar; `custom_reason` nvarchar; `clinical_indication` nvarchar; `payment_timing` varchar; `payment_state` varchar; `payment_channel` varchar; `paid_at` datetime2; `requested_by_kind` varchar; `requested_by_account_id` int FK; `requested_at` datetime2; `scheduled_at` datetime2; `scheduled_end_at` datetime2; `scheduled_shift_id` tinyint FK; `scheduled_room_id` smallint FK; `fulfillment_state` varchar; `performed_by_kind` varchar; `performed_by_doctor_id` int FK; `performed_by_technician_id` int FK; `technician_assigned_at` datetime2; `technician_assigned_by_account_id` int FK; `started_at` datetime2; `completed_at` datetime2; `location` nvarchar; `outcome_reason` nvarchar; `created_at` datetime2.
- `service_request_log` (Historial de solicitud de servicio): `service_request_log_id` bigint PK; `service_request_id` int FK; `aspect` varchar; `old_value` nvarchar; `new_value` nvarchar; `detail` nvarchar; `actor_kind` varchar; `actor_account_id` int FK; `reason` nvarchar; `logged_at` datetime2.
- `service_payment_incident` (Incidencia de pago de servicio): `service_payment_incident_id` int PK; `service_request_id` int FK, UK; `payment_order_id` int FK; `patient_id` int FK; `walk_in_customer_id` int FK; `amount_due` decimal; `recorded_by_kind` varchar; `recorded_by_account_id` int FK; `recorded_at` datetime2; `reason` nvarchar; `state` varchar; `review_state` varchar; `reviewed_by_account_id` int FK; `reviewed_at` datetime2; `review_outcome` nvarchar; `settled_sale_id` int FK.
- `check_in` (Registro de llegada): `check_in_id` int PK; `appointment_id` int FK; `service_request_id` int FK; `checked_in_by_account_id` int FK; `checked_in_at` datetime2; `guardian_id` int FK; `notes` nvarchar.
  - Índice único `uq_check_in_appointment` (`appointment_id`) `WHERE appointment_id IS NOT NULL`: filtrado a valores no nulos.
  - Índice único `uq_check_in_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtrado a valores no nulos.
- `service_result` (Resultado de servicio): `service_result_id` int PK; `service_request_id` int FK; `version_number` smallint; `template_code` varchar; `result_summary` nvarchar; `report_document_ref` nvarchar; `graph_data` nvarchar; `is_simulated` bit; `generated_by_kind` varchar; `generated_by_account_id` int FK; `generated_at` datetime2.
  - Índice único `uq_service_result_version` (`service_request_id`, `version_number`): compuesto.
- `walk_in_customer` (Cliente sin cuenta): `walk_in_customer_id` int PK; `first_name` nvarchar; `last_name_paternal` nvarchar; `last_name_maternal` nvarchar; `gender` varchar; `birth_date` date; `phone` varchar; `contact_email` nvarchar; `guardian_id` int FK; `guardian_relationship` nvarchar; `registered_by_account_id` int FK; `created_at` datetime2.

Tablas de contexto, dibujadas solo con su nombre: `guardian` (Tutor), `user_account` (Cuenta de usuario), `consultation` (Consulta), `service` (Servicio), `appointment` (Cita), `service_booking` (Reserva de servicios), `patient` (Paciente), `hospital_shift` (Turno hospitalario), `consultation_room` (Consultorio), `doctor` (Doctor), `technician` (Técnico), `payment_order` (Orden de pago), `sale` (Venta).

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `guardian` | `walk_in_customer` | `guardian_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 2 | `user_account` | `walk_in_customer` | `registered_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `consultation` | `service_order` | `consultation_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 4 | `service` | `service_request` | `service_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 5 | `service_order` | `service_request` | `service_order_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 6 | `consultation` | `service_request` | `consultation_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 7 | `appointment` | `service_request` | `appointment_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 8 | `service_booking` | `service_request` | `service_booking_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 9 | `patient` | `service_request` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `walk_in_customer` | `service_request` | `walk_in_customer_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 11 | `user_account` | `service_request` | `requested_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 12 | `hospital_shift` | `service_request` | `scheduled_shift_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 13 | `consultation_room` | `service_request` | `scheduled_room_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 14 | `doctor` | `service_request` | `performed_by_doctor_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 15 | `technician` | `service_request` | `performed_by_technician_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 16 | `user_account` | `service_request` | `technician_assigned_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `appointment` | `check_in` | `appointment_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 18 | `service_request` | `check_in` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 19 | `user_account` | `check_in` | `checked_in_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 20 | `guardian` | `check_in` | `guardian_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 21 | `service_request` | `service_result` | `service_request_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 22 | `user_account` | `service_result` | `generated_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 23 | `service_request` | `service_request_log` | `service_request_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 24 | `user_account` | `service_request_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 25 | `service_request` | `service_payment_incident` | `service_request_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 26 | `payment_order` | `service_payment_incident` | `payment_order_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 27 | `patient` | `service_payment_incident` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 28 | `walk_in_customer` | `service_payment_incident` | `walk_in_customer_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 29 | `user_account` | `service_payment_incident` | `recorded_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 30 | `user_account` | `service_payment_incident` | `reviewed_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 31 | `sale` | `service_payment_incident` | `settled_sale_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 5: órdenes de pago y ventas (`er-logical-orders-sales-es`)

Tablas propias, dibujadas con todos sus atributos (tipo base; marcas PK y FK como en el diccionario, UK solo para una restricción de unicidad incondicional de una sola columna), cada una seguida de sus índices únicos a nivel de tabla:

- `payment_order` (Orden de pago): `payment_order_id` int PK; `folio` varchar UK; `consultation_id` int FK, UK; `patient_id` int FK; `patient_name_snapshot` nvarchar; `state` varchar; `total_amount` decimal; `issued_at` datetime2; `expires_at` datetime2; `closed_at` datetime2; `close_reason` nvarchar.
- `payment_order_item` (Partida de orden de pago): `payment_order_item_id` int PK; `payment_order_id` int FK; `line_number` smallint; `service_id` smallint FK; `medication_id` int FK; `service_request_id` int FK; `prescription_item_id` int FK; `description_snapshot` nvarchar; `sellable_unit_snapshot` nvarchar; `quantity` int; `unit_price` decimal; `is_optional` bit.
  - Índice único `uq_payment_order_item_line` (`payment_order_id`, `line_number`): compuesto.
  - Índice único `uq_payment_order_item_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtrado a valores no nulos.
- `sale` (Venta): `sale_id` int PK; `receipt_folio` varchar; `cashier_account_id` int FK; `patient_id` int FK; `walk_in_customer_id` int FK; `customer_name` nvarchar; `payment_order_id` int FK; `state` varchar; `total_amount` decimal; `finalized_at` datetime2; `created_at` datetime2.
  - Índice único `uq_sale_receipt_folio` (`receipt_folio`) `WHERE receipt_folio IS NOT NULL`: filtrado a valores no nulos.
  - Índice único `uq_sale_payment_order` (`payment_order_id`) `WHERE payment_order_id IS NOT NULL`: filtrado a valores no nulos.
- `sale_line` (Línea de venta): `sale_line_id` int PK; `sale_id` int FK; `line_number` smallint; `medication_id` int FK; `service_id` smallint FK; `service_request_id` int FK; `quantity` int; `unit_price` decimal; `prescription_source` varchar; `prescription_id` int FK; `prescriber_name` nvarchar; `prescriber_license` varchar; `prescribed_on` date; `document_action` varchar; `prescription_verified_by_account_id` int FK; `prescription_verified_at` datetime2.
  - Índice único `uq_sale_line_number` (`sale_id`, `line_number`): compuesto.
  - Índice único `uq_sale_line_service_request` (`service_request_id`) `WHERE service_request_id IS NOT NULL`: filtrado a valores no nulos.
- `stock_movement` (Movimiento de inventario): `stock_movement_id` bigint PK; `medication_id` int FK; `movement_type` varchar; `quantity` int; `sale_line_id` int FK; `reason` nvarchar; `created_by_kind` varchar; `created_by_account_id` int FK; `created_at` datetime2.
- `sale_incident` (Incidencia de venta): `sale_incident_id` int PK; `sale_id` int FK; `reported_by_account_id` int FK; `reported_at` datetime2; `description` nvarchar; `review_state` varchar; `reviewed_by_account_id` int FK; `reviewed_at` datetime2; `review_outcome` nvarchar.
- `sale_void_request` (Solicitud de anulación de venta): `sale_void_request_id` int PK; `sale_id` int FK; `requested_by_account_id` int FK; `requested_at` datetime2; `reason` nvarchar; `evidence_reference` nvarchar; `state` varchar; `decided_by_account_id` int FK; `decided_at` datetime2; `decision_note` nvarchar.
  - Índice único `uq_sale_void_request_pending` (`sale_id`) `WHERE state = 'pending'`: filtrado.

Tablas de contexto, dibujadas solo con su nombre: `consultation` (Consulta), `patient` (Paciente), `service` (Servicio), `medication` (Medicamento), `service_request` (Solicitud de servicio), `prescription_item` (Partida de receta), `user_account` (Cuenta de usuario), `walk_in_customer` (Cliente sin cuenta), `prescription` (Receta).

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `consultation` | `payment_order` | `consultation_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 2 | `patient` | `payment_order` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `payment_order` | `payment_order_item` | `payment_order_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 4 | `service` | `payment_order_item` | `service_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 5 | `medication` | `payment_order_item` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 6 | `service_request` | `payment_order_item` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 7 | `prescription_item` | `payment_order_item` | `prescription_item_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 8 | `user_account` | `sale` | `cashier_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 9 | `patient` | `sale` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `walk_in_customer` | `sale` | `walk_in_customer_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 11 | `payment_order` | `sale` | `payment_order_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 12 | `sale` | `sale_line` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `medication` | `sale_line` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 14 | `service` | `sale_line` | `service_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 15 | `service_request` | `sale_line` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 16 | `prescription` | `sale_line` | `prescription_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `user_account` | `sale_line` | `prescription_verified_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `medication` | `stock_movement` | `medication_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 19 | `sale_line` | `stock_movement` | `sale_line_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 20 | `user_account` | `stock_movement` | `created_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 21 | `sale` | `sale_incident` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 22 | `user_account` | `sale_incident` | `reported_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 23 | `user_account` | `sale_incident` | `reviewed_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 24 | `sale` | `sale_void_request` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 25 | `user_account` | `sale_void_request` | `requested_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 26 | `user_account` | `sale_void_request` | `decided_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Atributos compuestos y multivaluados (para el tablero índice)

| Atributo conceptual | Entidad | Representación en el modelo lógico | Motivo |
| --- | --- | --- | --- |
| Nombre completo (compuesto: nombres, apellido paterno, apellido materno) | Paciente, empleado, tutor, cliente sin cuenta | Columnas `first_name`, `last_name_paternal`, `last_name_maternal` | Valores atómicos (1FN); nomenclatura mexicana |
| Tutores (multivaluado; cada uno con nombre, fecha de nacimiento y parentesco con el menor) | Paciente (menor) | Entidad `guardian` con su nombre compuesto y tabla de vínculo `patient_guardian`, cuyo `relationship` pertenece al vínculo; un menor sin cuenta nombra a un tutor acompañante en `walk_in_customer`, con el parentesco ahí | D-34; D-45; la forma permite varios tutores por menor, lo que decide P-31 |
| Alergias (multivaluado) | Expediente clínico | Tabla hija `patient_allergy`, con `source` para separar las entradas clínicas de las reportadas por el paciente, que este captura en el alta o actualiza después | PRN-14; versiones vinculadas, nunca se borran (D-24); D-34; D-46; etiquetado P-32 |
| Padecimientos previos (multivaluado) | Expediente clínico | Tabla hija `patient_condition` | PRN-14; versiones vinculadas (D-24) |
| Medicamentos y tratamientos (multivaluado) | Receta | Tabla hija `prescription_item` | Campos de la receta en S1 |
| Edad del paciente (derivado) | Paciente, receta | No se guarda en `patient`; se calcula a partir de `birth_date` en la fecha pertinente; se congela como `patient_age_years` en la receta al emitirla | Los documentos históricos no deben cambiar con el paso del tiempo |
| Peso y estatura (por episodio de atención) | Consulta | Columnas `weight_kg`, `height_cm` en `consultation`; el historial muestra los últimos valores | Reubicación propuesta (IQ-04) |
| Peso y estatura (reportados por el paciente; multivaluado: valores sucesivos) | Paciente | Tabla hija `self_reported_health_entry`, una fila de solo inserción por entrada, separada de los valores medidos; el valor vigente reportado por el paciente es la fila más reciente | D-34; D-46; qué valor se muestra junto a un valor clínico es P-32 |
| Medio de contacto (exactamente uno: teléfono o correo) | Cliente sin cuenta, tutor registrado en el servicio en persona de un menor | Columnas `phone` y `contact_email`, exactamente una presente | D-45 |
| Habilitaciones del técnico (multivaluado) | Técnico | Tabla hija `technician_qualification`, un servicio o una especialidad por fila | D-33; forma propuesta (P-21) |
| Resultados del servicio (multivaluado: versiones) | Solicitud de servicio | Tabla hija `service_result`, una fila por versión | D-33; correcciones y plantillas P-30 |
| Intentos de entrega (multivaluado, como máximo tres) | Entrega de receta por correo | Tabla hija `prescription_email_attempt` | D-40 |
| Servicios solicitados o realizados (multivaluado) | Consulta, reserva de cita, reserva de solo servicios | Filas de `service_request` con su origen; las filas de la consulta cuelgan del encabezado `service_order` | D-25; D-26; un registro por servicio sea cual sea su origen |
| Artículos por pagar (multivaluado) | Orden de pago pendiente | Tabla hija `payment_order_item`, cada línea apunta a la línea de receta o de orden de servicios de la que proviene | D-25; el cajero lee solo esta tabla y su encabezado (RN-31) |
| Partidas cobradas en línea (multivaluado) | Línea de captura | Tabla hija `payment_reference_item` (costo de la consulta y servicios) | D-26; un servicio se cobra a lo sumo en una referencia (RN-33) |

Decisión G-1 (2026-10-19): una llave foránea que es única solo junto con otras columnas, o solo para algunas filas, tiene extremo de hija cero o más. Esto cambió nueve relaciones de cero o uno a cero o más: `appointment.patient_id`, `appointment.doctor_id`, `appointment.consultation_room_id`, `payment_reference_item.payment_reference_id`, `consultation_prescription_entry.consultation_id`, `prescription_item.prescription_id`, `specialty_service.specialty_id`, `payment_order_item.payment_order_id`, `sale_line.sale_id`.

Corrección de la aplicación de G-1 (2026-10-21): `scripts/er_relationships.py` ahora da extremo de hija cero o más a una restricción de unicidad de una sola columna cuya cláusula where sea cualquier cosa distinta de un filtro simple de no nulo. Por ello `cancellation_request.appointment_id`, única solo mientras la solicitud está pendiente, cambia de cero o uno a cero o más (panel 1, relación 15), y `sale_void_request.sale_id` sigue la misma regla; el artefacto del 2026-10-19 todavía muestra el extremo anterior para `cancellation_request`.

Cambios del 2026-10-22 (D-42–D-49), para la actualización del artefacto: tres tablas nuevas, `appointment_replacement` (panel 1; extensión uno a uno de una cita de reposición o de seguimiento sin costo, con cero o más reposiciones por cita original porque P-34 deja abierto el número), `self_reported_health_entry` (panel 2) y `walk_in_customer` (panel 4); columnas nuevas `service_booking.booking_channel` y `service_booking.walk_in_customer_id`, `sale.walk_in_customer_id`, `guardian.gender`, `guardian.contact_email` y `guardian.phone`; `service_request.customer_name` y `service_payment_incident.customer_name` sustituidas por `walk_in_customer_id`; `patient.sex` renombrada `patient.gender`, y `patient.self_reported_height_cm` y `patient.self_reported_weight_kg` trasladadas a `self_reported_health_entry`; en `consultation_follow_up_case`, `review_outcome`, `reviewed_by_account_id`, `reviewed_at` y `review_note` renombradas `refund_decision`, `decided_by_account_id`, `decided_at` y `decision_reason`, y `follow_up_appointment_id` y `follow_up_note` eliminadas (la cita de seguimiento ahora referencia su caso desde `appointment_replacement`); `appointment.payment_deadline_at`, `service_booking.payment_deadline_at` y `service_booking.patient_id` pasaron a admitir nulos. Los números de relación de cada panel se regeneran en el orden del diccionario, así que los números posteriores a una relación nueva se recorren.

## Estilo y notación

- Notación pata de gallo en cada línea de relación: en cada extremo el símbolo de la tabla de arriba (`||` dos barras, exactamente uno; `|o` u `o|` un círculo y una barra, cero o uno; `o{` un círculo y una pata de gallo, cero o más). El extremo del padre va sobre la caja del padre y el de la hija sobre la caja de la hija.
- Caja de entidad: franja de título con la etiqueta en español en negritas y debajo el identificador en inglés en tipografía monoespaciada; en las tablas propias, un atributo por línea como `columna tipo` con las marcas `PK`, `FK` o `UK` a la derecha (`UK` solo para una restricción de unicidad incondicional de una sola columna); las cajas de contexto muestran solo la franja de título y llevan contorno punteado.
- Índices únicos a nivel de tabla: cada panel tiene una sección «Índices únicos compuestos y filtrados» debajo de sus tablas, agrupada por tabla propia (etiqueta en español e identificador), con una entrada por índice: su nombre y sus columnas en orden en tipografía monoespaciada, la cláusula `WHERE` en la línea siguiente, y su tipo y notas en cursivas; el grupo de `appointment` lleva además la nota sobre traslapes de intervalos. No se usan marcas agrupadas por columna como `UQ1`.
- Etiqueta de relación: la columna de llave foránea, junto a su línea.
- Una tabla de contexto puede repetirse dentro de un panel, como caja punteada junto a cada tabla propia que la referencia, para que cada línea de relación sea recta; cada tabla propia aparece una sola vez por panel.
- Una simbología en cada panel explica en español los símbolos de pata de gallo y las marcas PK, FK y UK, con UK definida como restricción de unicidad incondicional de una sola columna, y la del índice agrega que los índices únicos compuestos o filtrados están en la sección al pie de cada panel; el índice agrega el mapa de paneles y la correspondencia de atributos compuestos y multivaluados.
- Monocromático o con un solo acento neutro; sin íconos, degradados ni sombras.

## Formato

- Artefacto: un lienzo de Claude Design con seis tableros llamados exactamente `er-logical-model-es` (índice), `er-logical-scheduling-payments-es`, `er-logical-people-clinical-es`, `er-logical-catalogs-audit-es`, `er-logical-service-fulfillment-es` y `er-logical-orders-sales-es`.
- Idioma: español en títulos, etiquetas de entidades, simbología, notas y anotaciones; los identificadores canónicos de tablas y columnas se quedan en inglés y siempre van acompañados de la etiqueta en español de la entidad.
- Tamaños de lienzo (px CSS al 100 %): cada panel de hasta unos 3600 × 2800 (doble carta horizontal al imprimir); el índice de unos 2000 × 1400 (carta horizontal). Los paneles 1, 2 y 4 tienen ahora 48, 43 y 31 relaciones; si un panel no puede cumplir las reglas de legibilidad con ese tamaño, se divide en tableros con los sufijos `-a` y `-b` (y `-c` si hace falta), cada relación queda en exactamente un tablero, y el Resultado registra la división.
- Legibilidad al 100 %: texto de atributos de al menos 12 px, títulos de entidad de al menos 15 px, etiquetas de relación de al menos 12 px, títulos de panel de al menos 28 px; ninguna etiqueta se superpone a una línea, una caja u otra etiqueta; nada recortado.
- Exportaciones: ninguna se importa al repositorio salvo que el equipo acepte un artefacto; una exportación aceptada va a `design/er-logical-model/`.

## Restricciones

- No agregar, quitar, renombrar, fusionar ni reinterpretar ninguna entidad, atributo, marca de llave, relación, cardinalidad o etiqueta; dibujar las cardinalidades exactamente como dicen las tablas, incluida toda relación cuya llave foránea es única solo junto con otras columnas o solo para algunas filas, que es cero o más (G-1 y su corrección del 2026-10-21).
- No marcar una columna como `UK` cuando su unicidad depende de otras columnas o de un filtro, incluido un filtro a valores no nulos, ni sugerir que los índices sobre `start_at` de `appointment` impiden todo traslape de intervalos.
- Cada una de las 166 relaciones se dibuja exactamente una vez en los cinco paneles.
- Sistema ficticio; nada se presenta como implementado.

## Instrucciones para Claude Design

Entrada: solo este brief en español. Prompt: crea un lienzo en español con los seis tableros nombrados arriba; dibuja cada panel a partir de sus tablas en este brief en notación pata de gallo, las tablas propias con todos sus atributos y marcas de llave y, en la sección al pie del panel, sus índices únicos a nivel de tabla, las tablas de contexto solo con su nombre, cada relación listada con su etiqueta de llave foránea y los extremos exactos; arma el índice con el mapa de paneles, la simbología y la correspondencia de atributos compuestos y multivaluados; no agregues, no quites, no renombres nada; registra cualquier inconsistencia encontrada como una nota en el lienzo. La fuente XML de draw.io `espanol/diagramas/er-logical-model-es.xml` puede consultarse como apoyo editable para el acomodo; donde difiera de este brief, prevalecen el brief y las tablas canónicas.

## Lista de aceptación

- [ ] Existen seis tableros con los nombres exactos, creados a partir del brief en español y totalmente en español salvo los identificadores canónicos.
- [ ] Cada entidad, atributo, marca de llave y relación de cada tabla de panel aparece exactamente una vez con sus extremos y etiqueta; 166 relaciones en total.
- [ ] `UK` aparece solo en las 30 columnas con restricción de unicidad incondicional de una sola columna; cada uno de los 41 índices únicos compuestos o filtrados aparece una vez a nivel de tabla con su nombre, sus columnas en orden y su cláusula `WHERE`.
- [ ] Símbolos de pata de gallo como se especifican; simbología en cada panel.
- [ ] Correspondencia de atributos compuestos y multivaluados presente en el índice.
- [ ] Reglas de legibilidad cumplidas al 100 %; sin superposiciones ni recortes.
- [ ] Revisado visual y semánticamente por el equipo (pendiente; un artefacto es candidato a revisión hasta entonces), incluidas las relaciones dibujadas como cero o más según G-1 y la corrección de `cancellation_request` del 2026-10-21.
- [ ] Legible dentro del PDF de entrega en español (se comprueba cuando exista el PDF).

## Resultado

2026-10-18, sustituido: el retirado `scripts/export_diagrams.py` generó referencias PNG con Mermaid a partir de paneles generados por el retirado `scripts/er_panels.py`, y se eliminaron el mismo día cuando el repositorio dejó de generar diagramas (las versionadas se recuperan del historial de Git). Su contenido de relaciones se conserva, idéntico, en las tablas de relaciones de `../07-data-model.md`.

2026-10-18, candidato actual a revisión: artefacto de Claude Design "Modelo entidad-relación lógico (pata de gallo)", https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv, creado desde la sesión de Claude Code con el tipo Design de la herramienta Artifact y solo este brief en español como entrada (45 entidades, 116 relaciones, después de D-30/D-31). Idioma: español; los identificadores canónicos se conservan en inglés junto a las etiquetas en español; no existe artefacto en inglés. Tableros: `er-logical-model-es` (índice: mapa de paneles, simbología, correspondencia de atributos compuestos y multivaluados, y las nueve relaciones para revisión), `er-logical-scheduling-payments-es` (34 relaciones), `er-logical-people-clinical-es` (27), `er-logical-catalogs-audit-es` (16), `er-logical-service-fulfillment-es` (19) y `er-logical-orders-sales-es` (20). Una comparación de texto contra este brief coincidió en los atributos y marcas de llave de cada tabla propia, cada etiqueta de llave foránea y cada par de extremos de pata de gallo; qué extremo queda en qué caja sigue la disposición y forma parte de la revisión visual. En esta sesión "Claude Design" es el tipo de artefacto Design, que Claude organizó a partir del brief. Estado: no aceptado; revisión visual y semántica del equipo pendiente, incluidas las nueve relaciones listadas para revisión; ninguna exportación importada al repositorio. El artefacto es privado hasta que se comparta desde su menú Share.

2026-10-18, actualización del mismo artefacto (identificador de versión 1792388179-b81b): el tablero `er-logical-people-clinical-es` todavía mostraba la relación 23 (`consultation` → `prescription`) con extremo de hija cero o uno y `prescription.consultation_id` como UK. Ahora muestra cero o más, `consultation_id` solo como FK y una nota de que un índice único filtrado permite una receta original por consulta con correcciones vinculadas, como en el brief. La comparación de texto contra el brief en español ahora coincide en atributos, etiquetas de FK y símbolos de extremo en los cinco paneles (34, 27, 16, 19, 20). El cambio no se inspeccionó visualmente. Estado sin cambios: no aceptado; revisión del equipo pendiente; ninguna exportación importada.

2026-10-19, actualización del mismo artefacto (identificador de versión 1792391170-d859) por la decisión G-1: los extremos de hija de las nueve relaciones cuya llave foránea es única solo junto con otras columnas o solo para algunas filas se redibujaron como cero o más (cuatro en `er-logical-scheduling-payments-es`, dos en `er-logical-people-clinical-es`, una en `er-logical-catalogs-audit-es`, dos en `er-logical-orders-sales-es`), y la nota del índice ahora enuncia la regla G-1 en lugar de una solicitud de revisión. La comparación de texto contra el brief en español coincide en atributos, etiquetas de FK y símbolos de extremo en los cinco paneles (34, 27, 16, 19, 20). El cambio no se inspeccionó visualmente. Estado sin cambios: no aceptado; pendiente de la revisión visual del propietario del proyecto; ninguna exportación importada.

2026-10-19, verificación sin cambios (versión en vivo 1792391170-d859): ninguna decisión registrada desde la última actualización cambia el contenido de este diagrama, así que no se editó ninguna mesa de trabajo. Se comprobó: los archivos en vivo son iguales a las fuentes publicadas; atributos, etiquetas de FK y pares de extremos de pata de gallo coinciden con el brief en los cinco paneles (34, 27, 16, 19, 20), el brief coincide con el diccionario columna por columna (45 tablas, 461 columnas), `consultation_prescription_entry` es una tabla de trabajo separada y solo `prescription`/`prescription_item` contienen el contenido definitivo. Legibilidad, comprobada geométricamente a partir de las fuentes de las mesas porque la extensión del navegador no estaba conectada: ningún texto se superpone a otra etiqueta o caja, ninguna línea de etiqueta parece desbordar su caja y la fuente más pequeña es de 11 px (la nota del índice filtrado) y 12 px en el resto. Limitación conocida: las mesas miden hasta 3608 × 2460 px por panel; colocadas en una sola página vertical, su texto se reduciría a unos 2–4 pt, así que el informe necesita una disposición horizontal o de varias páginas, o recortes exportados. No se inspeccionó visualmente. Estado: actualizado, pendiente de la revisión visual del propietario del proyecto; no aceptado; ninguna exportación importada.

2026-10-21, desactualizado (no se volvió a encargar): el diccionario creció a 55 tablas, 579 columnas y 156 relaciones (45, 41, 18, 27 y 25 por panel) con las tablas y columnas de D-32–D-41 y las columnas propuestas de `12-prescription-medicines-mexico.md`, y la corrección de G-1 cambió `cancellation_request.appointment_id` a cero o más. El artefacto https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv (versión 1792391170-d859) es anterior a D-32–D-41 y ya no coincide con este brief. Volver a encargarlo a partir del brief en español actualizado está pendiente y no se hizo en esta actualización; no se creó ni se editó ningún artefacto. Estado: desactualizado; no aceptado; ninguna exportación importada.

2026-10-22, actualizado en el mismo artefacto (etapa 2): el artefacto existente de Claude Design https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv se actualizó en el mismo lugar, sin crear un lienzo nuevo, a la versión 1792694229-32ac (versión 19; la versión viva leída antes de actualizar era 1792693478-a601). Los seis tableros se reconstruyeron con un script del área temporal a partir de este brief en español y de las tablas de relaciones generadas de `espanol/docs/07-data-model.md`: `er-logical-model-es` (índice: 58 entidades y 166 relaciones, el mapa de paneles con 48, 43, 18, 31 y 26 relaciones, la simbología, la correspondencia de atributos compuestos y multivaluados de 15 filas y las notas sobre G-1, su corrección del 2026-10-21 y los cambios del 2026-10-22) y los cinco paneles (`er-logical-scheduling-payments-es` 15 tablas propias y 48 relaciones, `er-logical-people-clinical-es` 20 y 43, `er-logical-catalogs-audit-es` 9 y 18, `er-logical-service-fulfillment-es` 7 y 31, `er-logical-orders-sales-es` 7 y 26), incluidas `appointment_replacement`, `self_reported_health_entry`, `walk_in_customer` y las columnas cambiadas. Acomodo: tablas propias en columnas; cada tabla de contexto se repite como caja punteada junto a cada tabla propia que la referencia y se une a ella con líneas rectas; las relaciones entre dos tablas propias son líneas ortogonales que pasan por canales junto a las columnas y por una franja en la parte superior del tablero; cada etiqueta de llave foránea va junto al extremo de la tabla hija. Tamaños de los tableros: 2000 × 2540 (índice), 4145 × 2340, 4393 × 2946, 1914 × 1990, 2610 × 1935 y 2490 × 1872; los paneles 1 y 2 rebasan la pauta de unos 3600 × 2800 y no se dividieron en tableros `-a`/`-b`, una desviación de la sección Formato para que cada panel siga siendo un solo tablero. Comprobaciones, por script sobre los archivos vueltos a leer de la versión viva, idénticos byte a byte a los publicados: las tablas propias de cada panel, con sus atributos y marcas PK, FK y UK, coinciden con este brief; el conjunto de tablas de contexto coincide con el brief; las cajas de los extremos, los dos extremos de pata de gallo y la etiqueta de llave foránea de cada línea, obtenidos geométricamente, coinciden con las 166 filas de relaciones, sin faltantes ni sobrantes (la comprobación detectó una etiqueta y un extremo alterados a propósito en una copia de prueba); ninguna caja se superpone a otra; ninguna etiqueta o texto se superpone a una caja, a otro texto, a una línea o a un símbolo de extremo; ninguna línea atraviesa una caja; ningún par de líneas comparte un segmento; todo queda dentro de su tablero; el `$preview` de cada tablero coincide con su marco, y los marcos no se superponen. El ajuste del texto se comprobó con anchos de carácter estimados (IBM Plex Mono 12 px, IBM Plex Sans 15 px), no renderizando; los tamaños son 12 px en atributos y etiquetas de llave foránea, 15 px en títulos de entidad y 30 px en títulos de panel. No fue posible la inspección visual: la extensión Claude in Chrome reportó que no estaba conectada. Fuente XML editable de draw.io: `espanol/diagramas/er-logical-model-es.xml`, mantenida por separado y no usada como entrada. Estado: actualizado en el mismo artefacto; la revisión visual y semántica del equipo está pendiente; no aceptado; ninguna exportación importada; no está en ningún PDF entregado.

2026-10-27, corrección de marcas de llave, actualizado en el mismo artefacto: causa raíz: el brief ponía la marca `UK` en toda columna cuya celda de Restricciones del diccionario contenía cualquier `UQ`, así que 37 columnas que son únicas solo junto con otras columnas o solo para algunas filas se leían como únicas por sí solas; leídas literalmente, `appointment.patient_id`, `appointment.doctor_id` y `appointment.consultation_room_id` habrían permitido cada una una sola cita en toda la base de datos, en contra de las relaciones canónicas de uno a cero o más. Era solo un defecto de representación: los extremos de relación generados ya seguían G-1 y no existe esquema SQL. En `../07-data-model.md`, los diez índices únicos que no tenían nombre recibieron uno (`uq_appointment_patient_doctor_active`, `uq_appointment_patient_start_active`, `uq_appointment_doctor_start_active`, `uq_appointment_room_start_active`, `uq_cancellation_request_pending`, `uq_service_custom`, `uq_payment_reference_item_appointment`, `uq_payment_reference_item_service_request`, `uq_payment_order_item_service_request`, `uq_sale_line_service_request`), los predicados de la cita usan `appointment_status_id` en lugar de la abreviatura `status`, `ux_prescription_original_consultation` pasó a `uq_prescription_original_consultation` con su columna listada, y `scripts/er_relationships.py` ahora interpreta la tupla y la cláusula where de cada índice único en lugar de deducirlas de su redacción y rechaza uno sin nombre; ningún extremo de relación cambió. Este brief, las fuentes de draw.io y el artefacto conservan ahora `UK` solo en las 30 restricciones incondicionales de una sola columna y listan a nivel de tabla los 39 índices únicos compuestos o filtrados. La versión viva leída antes de actualizar era 1793150732-de02, más reciente que la 1792694229-32ac registrada el 2026-10-22 (su origen no está registrado aquí; sus tamaños de tablero son los registrados y el conjunto de atributos de cada tabla propia es igual al diccionario). Se actualizó en el mismo lugar a la versión 22, identificador 1793150866-4dc9, con un script del área temporal que trabajó sobre los archivos leídos de esa versión: cambiaron 37 marcas de atributo en los cinco paneles (por ejemplo, `FK, UK` a `FK`); la simbología de cada panel define ahora UK como restricción incondicional de una sola columna; cada panel ganó la sección «Índices únicos compuestos y filtrados» debajo de su simbología, con un grupo por tabla (6, 11, 3, 2 y 4 grupos) y la nota sobre traslapes de intervalos en el grupo de `appointment`; la simbología del tablero índice cambió igual y ganó una nota fechada de la corrección. Las alturas de los tableros crecieron para que quepa (2740, 2944, 3530, 2504, 2259 y 2366 px; anchos sin cambio) y las filas del lienzo bajaron en consecuencia; no se tocaron líneas, extremos ni etiquetas de relación. Comprobaciones por script: los archivos releídos de la versión viva son idénticos byte a byte a los publicados; `UK` aparece 30 veces; cada uno de los 39 nombres de índice aparece exactamente una vez; el marcado está balanceado. El ajuste del texto de las secciones nuevas se estimó con anchos de carácter, sin renderizar, y el lienzo no se inspeccionó visualmente. Las fuentes de draw.io (`espanol/diagramas/er-logical-model-es.xml` y sus seis páginas separadas) recibieron los mismos cambios de marcas, simbología y sección de índices, en una franja debajo del acomodo existente y sin mover ningún elemento existente, y una comprobación por script encontró cada marca igual al diccionario, cada índice una vez y los 166 extremos de línea iguales a las tablas generadas. Estado: actualizado en el mismo artefacto; la revisión visual y semántica del equipo está pendiente; no aceptado; ninguna exportación importada; no está en ningún PDF entregado.

2026-10-31, desactualizado (no se volvió a encargar): `patient_allergy` y `patient_condition` recibieron `line_number` smallint y los índices únicos compuestos `uq_patient_allergy_line` y `uq_patient_condition_line` (`medical_record_id`, `line_number`), para que el modelo conceptual de Chen pueda dibujar Alergia y Padecimiento previo como entidades débiles (U-1 de `er-conceptual-chen.md`); el diccionario tiene ahora 58 tablas, 606 columnas y 166 relaciones, y no cambió ninguna relación ni cardinalidad. Las fuentes draw.io `espanol/diagramas/er-logical-model-es.xml` y `espanol/diagramas/er-logical-model-es/02-er-logical-people-clinical-es.xml` se editaron a mano para coincidir; el artefacto de Claude Design https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv no muestra la columna ni los índices nuevos, y volver a encargarlo a partir del brief en español está pendiente. Estado: desactualizado; no aceptado; ninguna exportación importada.

2026-10-31, solo brief y fuentes draw.io; artefacto no actualizado: con la autorización explícita del propietario del proyecto, se quitó de `user_account` en `../07-data-model.md` la columna redundante del instante de emisión del identificador, porque la cuenta y su identificador institucional se crean en una sola transacción, `created_at` registra la creación y el evento `identifier_issued` de `account_event_log` registra la emisión; D-27 y RN-40–RN-44 no cambian. En el panel 2 (`er-logical-people-clinical-es`), `user_account` lista ahora nueve atributos en lugar de diez; no cambió ninguna relación, marca de llave ni índice único (166 relaciones, 30 `UK`, 39 índices únicos compuestos o filtrados). Las fuentes draw.io `espanol/diagramas/er-logical-model-es.xml` y `espanol/diagramas/er-logical-model-es/02-er-logical-people-clinical-es.xml` perdieron esa fila de atributo; las filas de abajo subieron una fila y la caja de la tabla conservó su altura para que no se moviera ninguna línea ni extremo de relación, lo que deja una fila vacía al pie de la caja. Verificado con `xmllint` y por script contra el diccionario; no se renderizó ni se inspeccionó visualmente. El artefacto de Claude Design https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv no se editó ni se volvió a encargar y todavía muestra el atributo quitado en `user_account`; su actualización en el mismo artefacto queda pendiente. Estado: artefacto desactualizado en ese atributo; no aceptado; ninguna exportación importada.

2026-10-31, más tarde el mismo día, actualizado en el mismo artefacto: el artefacto de Claude Design https://claude.ai/artifact/5RejpdgwYbsSZd6YwT3UEv se actualizó en el mismo artefacto a la versión 26, id 1793509130-f49d; la versión en línea leída antes de actualizar era 1793509062-cf06, más nueva que la 1793150866-4dc9 registrada el 2026-10-27 (su origen no se registra aquí). Solo cambió el tablero `er-logical-people-clinical-es`: se borró la línea del atributo quitado de la caja de `user_account`, que conserva su tamaño para que no se moviera ninguna línea, extremo ni etiqueta de relación; el espacio de una línea queda vacío al pie. En las fuentes draw.io la caja de `user_account` se redujo después de 280 a 258 px, lo que cierra la fila vacía que dejó la entrada anterior: cuatro anclajes laterales se reexpresaron para conservar su posición absoluta; el quinto, `guardian.user_account_id`, salía de la caja a 260 px, debajo del nuevo borde inferior, y ahora sale a 240 px con su primer punto de paso movido para coincidir; los seis anclajes inferiores subieron 22 px; y la posición relativa de cada etiqueta se recalculó para conservar su posición absoluta. Un script comparó el resultado con la geometría anterior: todas las etiquetas y extremos lejanos sin cambio, todas las líneas ortogonales y el tramo movido sin cruzar ninguna línea, caja ni etiqueta. No se renderizó ni se inspeccionó visualmente. Estado: actualizado en el mismo artefacto; revisión visual y semántica del equipo pendiente; no aceptado; ninguna exportación importada.

2026-10-31, integración de los dos cambios del día: se integraron la eliminación del instante de emisión del identificador y el cambio de `line_number`, así que el diccionario tiene 58 tablas, 605 columnas y 166 relaciones, y el panel 2 muestra `user_account` con nueve atributos y `patient_allergy` y `patient_condition` con `line_number` (41 índices únicos compuestos o filtrados en total). Las fuentes draw.io integradas combinan ambas ediciones; un script las volvió a comprobar (las líneas, extremos y etiquetas de `user_account` como se describe arriba) y `xmllint` las encontró bien formadas; sin renderizar. El artefacto de Claude Design (1793509130-f49d) incluye la eliminación del atributo de emisión del identificador, pero no el cambio de `line_number`, cuya actualización queda pendiente. Estado: desactualizado en el cambio de `line_number`; no aceptado; ninguna exportación importada.
