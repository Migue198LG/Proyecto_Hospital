# Brief: diagrama entidad-relación conceptual en notación de Chen

Estado: borrador v0.3, 2026-10-21; texto actualizado para D-32–D-41 después de producir el artefacto de Claude Design; el artefacto está desactualizado y volver a encargarlo está pendiente. Productor: Claude Design (tipo de artefacto Design), único productor; el repositorio no genera ningún diagrama. Entrada para Claude Design: este brief en español; la versión en inglés nunca se usa como entrada. Resultado: ver la última sección.

## Propósito

Un segundo diagrama entidad-relación, independiente, para el entregable de la primera evaluación "diagrama entidad-relación con PK, FK, cardinalidad, atributos multivaluados y compuestos" (S2, 30%): el mismo dominio hospitalario como modelo conceptual en notación clásica de Chen, donde los atributos compuestos, multivaluados y derivados y la participación total se ven como notación y no como una tabla de correspondencia. Lectores: la profesora y el equipo. Complementa, sin reemplazarlo, el modelo lógico en pata de gallo de [`er-logical-model.md`](er-logical-model.md) y su artefacto, que no cambian. El artefacto académico se produce solo en español; no se crea ningún artefacto en inglés.

Fuentes: `../07-data-model.md` (el diccionario es canónico para entidades, atributos, llaves y restricciones; las tablas de relaciones generadas entre los marcadores `er-relationships` son canónicas para las 156 relaciones lógicas; la sección 4 relaciona los atributos compuestos y multivaluados; la sección 5 registra los valores derivados y congelados) y [`er-logical-model.md`](er-logical-model.md) (etiquetas en español, agrupación en paneles y decisión G-1). El modelo refleja D-24 a D-41 de `../00-context.md` (D-28 modificada por D-35, D-31 modificada por D-40); las propuestas de medicamento y de línea de venta siguen `12-prescription-medicines-mexico.md` (P-08; IQ-12). Este brief no define ningún identificador, no agrega reglas de negocio y no resuelve ninguna pregunta abierta. Si llegara a diferir de `../07-data-model.md`, prevalece el documento y el brief se corrige antes de encargar.

## Contenido

52 tipos de entidad (45 regulares y 7 débiles), 148 relaciones (7 identificadoras), 2 atributos multivaluados, 18 atributos compuestos y 15 atributos derivados, en siete paneles más un tablero índice. Cada relación aparece exactamente en un panel; cada entidad se dibuja con sus atributos exactamente en un panel, su panel propio, y en los demás aparece solo como referencia de contexto. Los números de relación `R01`–`R148` (R110–R148 agregados el 2026-10-21; los números nunca se reutilizan) son locales a este brief y se muestran pequeños junto a cada rombo para la trazabilidad; no son identificadores del proyecto.

### Transformaciones conceptuales a partir del modelo lógico

| # | Construcción lógica | Representación conceptual | Efecto en el conteo |
| --- | --- | --- | --- |
| T1 | Columna de llave foránea | Una relación (rombo) entre las dos entidades, nombrada con una frase verbal en español; la columna no se dibuja y su nombre nunca es una etiqueta | 156 llaves foráneas se vuelven relaciones, menos T3 y T4 |
| T2 | Llave primaria sustituta | El identificador de la entidad, un atributo subrayado con nombre en español ("id de cita"); en las entidades débiles el número de línea es una clave parcial (subrayado punteado) y la identidad completa es dueña más línea | Sin cambio |
| T3 | `patient_allergy`, `patient_condition` (filas hijas de `medical_record`) | Atributos multivaluados compuestos "Alergias" y "Padecimientos previos" de Expediente clínico; cada valor conserva su autor y el valor que corrige en las filas lógicas (D-24; PRN-14), mostrado como anotación | Se absorben 2 tablas y sus 7 relaciones (expediente, doctor autor y vínculo de corrección de cada una, más la cuenta que capturó una alergia autorreportada) |
| T4 | `specialty_service` (tabla de unión con unicidad sobre el par) | Relación muchos a muchos "ofrece" entre Especialidad y Servicio con los atributos de relación "activo" y "dado de alta en"; su llave sustituta no se dibuja | 1 tabla y 2 llaves foráneas se vuelven 1 relación |
| T5 | Tablas cuya unicidad en el diccionario es (dueña, número de secuencia): `payment_reference_item`, `consultation_prescription_entry`, `prescription_item`, `payment_order_item`, `sale_line` (`line_number`), `prescription_email_attempt` (`attempt_number`), `service_result` (`version_number`) | Entidades débiles identificadas por su dueña mediante una relación identificadora (rombo doble), con el número de secuencia como clave parcial | 7 entidades débiles, 7 relaciones identificadoras |
| T6 | `doctor` y `technician` como extensiones uno a uno de `employee` que comparten su llave | Entidades regulares Doctor y Técnico vinculadas con Empleado por las relaciones uno a uno "funge como" y "funge como técnico"; Chen clásico no tiene símbolo de especialización | Sin cambio |
| T7 | Grupos de columnas que describen una misma propiedad | Atributos compuestos: Nombre completo, Vigencia, Cancelación, Resolución, Servicio personalizado, Pago, Cumplimiento, Revisión, Término, Elección del paciente, Decisión, Verificación de receta | Solo presentación; cada componente es una columna del diccionario |
| T8 | Columnas cuyo valor, según el diccionario o la sección 5, se calcula a partir de otros hechos guardados | Atributos derivados (elipse punteada), anotados cuando el modelo lógico guarda una copia congelada; la edad del paciente es derivada y no se guarda, mientras que la edad impresa en una receta es un hecho histórico guardado | 15 atributos derivados |
| T9 | Columnas técnicas | No se dibujan; permanecen en el diccionario: `user_account.password_hash`, `guardian_access_grant.token_hash`, `consultation.consultation_row_version`, `payment_provider_event.raw_payload` y los instantes de inserción indicados por entidad abajo | Ninguno |
| T10 | Restricciones CHECK de o exclusivo y de unicidad filtrada | Anotaciones breves junto a los rombos o entidades afectados; Chen no tiene símbolo para ellas y no cambian la cardinalidad | Ninguno |
| T11 | Bitácoras de auditoría e historial | Entidades regulares con identidad propia; sus llaves foráneas de copia son relaciones | Sin cambio |

Resultado de las transformaciones: 55 tablas − 2 (T3) − 1 (T4) = 52 tipos de entidad; 156 relaciones − 7 (T3) − 2 + 1 (T4) = 148 relaciones.

### Entidades, identificadores y atributos esenciales

Cada fila da la etiqueta en español (título del rectángulo), la tabla lógica (referencia secundaria pequeña bajo el título), el tipo, el identificador y los atributos que se dibujan como elipses con la columna de la que provienen. "Compuesto", "multivaluado", "derivado" y "clave parcial" se dibujan como indica la sección de notación. Las columnas de llave foránea nunca son atributos (T1). "No se dibuja" lista las columnas técnicas omitidas (T9).

| Etiqueta en español | Tabla lógica | Tipo | Identificador | Atributos a dibujar (etiqueta en español `columna`) | No se dibuja | Panel propio | Fundamento |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Rol | `role` | Regular | id de rol `role_id` | código `code`; nombre `name_es`; prefijo de acceso `login_prefix` | | 3 | D-01; D-27; IQ-06 |
| Cuenta de usuario | `user_account` | Regular | id de cuenta `user_account_id` | correo de acceso `login_email`; identificador institucional `institutional_login_id`; identificador emitido en `institutional_login_issued_at`; activa `is_active`; creada en `created_at`; desactivada en `deactivated_at`; reactivada en `reactivated_at` | `password_hash` | 3 | D-27; un rol por cuenta propuesto (P-02) |
| Empleado | `employee` | Regular | id de empleado `employee_id` | número de empleado `employee_number`; Nombre completo (compuesto); CURP `curp`; fecha de ingreso `hire_date`; correo de contacto `contact_email`; teléfono `phone`; activo `is_active` | `created_at` | 3 | S1 |
| Doctor | `doctor` | Regular | id de doctor `doctor_id` | cédula profesional `professional_license`; activo `is_active` | `created_at` | 3 | S1; RN-12/RN-13; D-27 |
| Técnico | `technician` | Regular | id de técnico `technician_id` | nota de habilitación `qualification_note` (P-21) | `created_at` | 3 | D-33; D-35 |
| Habilitación de técnico | `technician_qualification` | Regular | id de habilitación `technician_qualification_id` | activa `is_active`; otorgada en `granted_at`; retirada en `revoked_at` | | 3 | D-33; forma propuesta (P-21) |
| Paciente | `patient` | Regular | id de paciente `patient_id` | Nombre completo (compuesto); fecha de nacimiento `birth_date`; Edad (derivado); sexo `sex` (opcional; lista de valores P-09); CURP `curp`; correo de contacto `contact_email`; teléfono `phone`; estatura autorreportada `self_reported_height_cm` (P-32); peso autorreportado `self_reported_weight_kg` (P-32); cuenta vinculada en `account_linked_at`; activo `is_active` | `created_at` | 3 | S1\*; D-34 (P-09/P-31/P-32) |
| Tutor | `guardian` | Regular | id de tutor `guardian_id` | Nombre completo (compuesto); fecha de nacimiento `birth_date` | `created_at` | 3 | D-34 (P-31) |
| Vínculo de tutela | `patient_guardian` | Regular | id de vínculo `patient_guardian_id` | parentesco `relationship`; activo `is_active`; vinculado en `linked_at`; Término (compuesto) | | 3 | D-34 (P-31) |
| Especialidad | `specialty` | Regular | id de especialidad `specialty_id` | nombre `name`; código institucional `institutional_code`; precio de consulta `consultation_price`; activa `is_active` | | 5 | S1; RN-18/RN-19; D-27 |
| Consultorio | `consultation_room` | Regular | id de consultorio `consultation_room_id` | código `code`; nombre `name`; piso `floor` (propuesto); activo `is_active` | | 5 | S1 |
| Servicio | `service` | Regular | id de servicio `service_id` | nombre `name`; precio `price`; alcance `scope`; descripción `description`; reservable en línea `is_online_bookable`; requiere programación `requires_scheduling` (P-24); pago antes de realizarse `payment_before_fulfillment`; requiere receta `requires_prescription`; personalizado `is_custom`; activo `is_active` | | 5 | S1; RN-18; D-25; D-26; RN-37/RN-38 |
| Medicamento | `medication` | Regular | id de medicamento `medication_id` | nombre `name`; presentación `presentation`; unidad de venta `sellable_unit`; precio unitario `unit_price`; Existencia (derivado); clase de dispensación `dispensing_class` (propuesto); Requiere receta (derivado); antibiótico `is_antibiotic` (propuesto); activo `is_active` | | 5 | S1\*; D-24; D-38; clases docs/12 (P-08; IQ-12); saldo de existencias P-08 |
| Turno hospitalario | `hospital_shift` | Regular | id de turno `hospital_shift_id` | código `code`; nombre `name_es`; hora de inicio `start_local`; hora de fin `end_local`; Cruza medianoche (derivado); admite consultas `allows_consultations`; admite servicios `allows_services`; caja vende servicios `cash_desk_sells_services` | | 5 | D-32; IQ-06 |
| Bloque de horario | `schedule_block` | Regular | id de bloque `schedule_block_id` | día de la semana `weekday`; hora de inicio `start_local`; hora de fin `end_local`; Vigencia (compuesto) | `created_at` | 1 | PRN-07 (P-03) |
| Ausencia del doctor | `doctor_unavailability` | Regular | id de ausencia `doctor_unavailability_id` | inicio `start_at`; fin `end_at`; motivo `reason` | `created_at` | 1 | PRN-07 (propuesto) |
| Estado de cita | `appointment_status` | Regular | número de estado `appointment_status_id` | nombre `name_es`; terminal `is_terminal` | | 1 | S1; RN-09; IQ-06 |
| Política de cancelación | `cancellation_policy` | Regular | id de política `cancellation_policy_id` | nombre `name`; aplica a `applies_to`; horas para reembolso total `full_refund_min_hours`; horas para reembolso parcial `half_refund_min_hours`; porcentaje total `full_refund_percent`; porcentaje parcial `half_refund_percent`; porcentaje tardío `late_refund_percent`; Vigencia (compuesto) | | 1 | RN-07; D-37; PRN-05; IQ-06 |
| Cita | `appointment` | Regular | id de cita `appointment_id` | folio `folio`; inicio `start_at`; Fin (derivado); precio `price`; reservada en `created_at`; Fecha límite de pago (derivado); Cancelación (compuesto) | | 1 | S1\*; RN-01–RN-09; PRN-05; PRN-07; D-24 |
| Solicitud de cancelación | `cancellation_request` | Regular | id de solicitud `cancellation_request_id` | motivo `reason`; solicitada en `requested_at`; estado `state`; decidida en `decided_at`; nota de decisión `decision_note` | | 1 | S1\*; RN-08 |
| Acceso temporal del tutor | `guardian_access_grant` | Regular | id de acceso `guardian_access_grant_id` | contacto verificado `guardian_contact`; contacto verificado en `contact_verified_at`; emitido en `issued_at`; vence en `expires_at`; revocado en `revoked_at` | `token_hash` | 1 | D-24; se conserva pendiente de P-31 (D-34 sustituyó a PRN-12) |
| Caso de seguimiento de consulta | `consultation_follow_up_case` | Regular | id de caso `consultation_follow_up_case_id` | abierto en `opened_at`; motivo `reason`; atención brindada `care_provided`; Elección del paciente (compuesto); estado del caso `case_state` (P-28); Revisión (compuesto); nota de seguimiento `follow_up_note` | | 1 | D-36; lista de estados propuesta (P-28) |
| Reserva de servicios | `service_booking` | Regular | id de reserva `service_booking_id` | folio `folio`; estado `state`; reservada en `created_at`; Fecha límite de pago (derivado); Cancelación (compuesto) | | 2 | D-26; D-37; RF-21 (P-22) |
| Línea de captura | `payment_reference` | Regular | id de línea de captura `payment_reference_id` | referencia `reference_code`; Monto (derivado); moneda `currency`; emitida en `issued_at`; vence en `expires_at`; Estado (derivado); referencia del proveedor `provider_reference` (P-01) | | 2 | S1\*; D-04; D-26; PRN-09 (P-01) |
| Concepto de línea de captura | `payment_reference_item` | Débil; dueña Línea de captura | clave parcial: número de línea `line_number` | tipo de concepto `item_kind`; descripción impresa `description_snapshot`; monto `amount` | | 2 | D-26; RN-33/RN-35 |
| Evento del proveedor de pago | `payment_provider_event` | Regular | id de evento `payment_provider_event_id` | clave de deduplicación `dedup_key`; transacción del proveedor `provider_transaction_id`; referencia reportada `reference_code`; monto reportado `amount`; moneda `currency`; pagado según el proveedor `provider_paid_at`; recibido en `received_at`; verificado en `verified_at`; resultado de conciliación `match_result`; Resolución (compuesto) | `raw_payload` | 2 | D-24; PRN-04/PRN-09 (P-01/P-05) |
| Pago en línea | `online_payment` | Regular | id de pago `online_payment_id` | transacción del proveedor `provider_transaction_id`; monto `amount`; moneda `currency`; pagado según el proveedor `provider_paid_at`; verificado en `verified_at` | `created_at` | 2 | S1\*; D-04; D-26; PRN-04 |
| Solicitud de reembolso | `refund_request` | Regular | id de reembolso `refund_request_id` | clave de operación `operation_key`; monto `amount`; origen `origin`; estado `state`; solicitada en `requested_at`; ejecutada en `executed_at`; reembolso del proveedor `provider_refund_id`; evidencia `evidence_reference`; motivo de falla `failure_reason`; creada por `created_by_kind` | | 2 | RN-07/RN-08 (P-07); reservas de servicios P-22 |
| Expediente clínico | `medical_record` | Regular | número de expediente `medical_record_id` | tipo de sangre `blood_type`; estado de alergias `allergy_status`; Alergias (multivaluado compuesto); Padecimientos previos (multivaluado compuesto) | `created_at` | 4 | S1\*; D-24; PRN-14 |
| Consulta | `consultation` | Regular | id de consulta `consultation_id` | iniciada en `started_at`; identidad verificada en `identity_verified_at`; último guardado `last_saved_at`; cerrada en `closed_at`; peso `weight_kg` (IQ-04); estatura `height_cm` (IQ-04); hallazgos `findings`; diagnóstico `diagnosis`; tratamiento `treatment`; observaciones `observations`; resultado `outcome` | `consultation_row_version` | 4 | S1\*; D-25; D-30; RF-11/RF-16 |
| Adenda de consulta | `consultation_addendum` | Regular | id de adenda `consultation_addendum_id` | texto `addendum_text`; motivo `reason`; creada en `created_at` | | 4 | D-24; PRN-14 (P-12) |
| Entrada de receta en consulta | `consultation_prescription_entry` | Débil; dueña Consulta | clave parcial: número de línea `line_number` | texto del medicamento `medication_text`; indicaciones `instructions`; guardada en `updated_at` | | 4 | D-30; RF-11/RF-12 |
| Receta | `prescription` | Regular | id de receta `prescription_id` | folio `folio`; emitida en `issued_at`; nombre del doctor impreso `doctor_name_snapshot`; cédula impresa `doctor_license_snapshot`; nombre del paciente impreso `patient_name_snapshot`; edad del paciente al emitir `patient_age_years` (guardada, no derivada); diagnóstico `diagnosis`; tratamiento `treatment`; observaciones `observations`; sustituida `is_superseded` | | 4 | S1\*; D-30; RF-12; PRN-14 |
| Partida de receta | `prescription_item` | Débil; dueña Receta | clave parcial: número de línea `line_number` | texto del medicamento `medication_text`; indicaciones `instructions` | | 4 | S1\* |
| Entrega de receta por correo | `prescription_email_delivery` | Regular | id de entrega `prescription_email_delivery_id` | correo del destinatario `recipient_email_snapshot`; clave de idempotencia `idempotency_key`; estado `state`; Intentos (derivado); en cola desde `queued_at`; primer intento `first_attempt_at`; siguiente intento `next_attempt_at`; enviada en `sent_at`; fallida en `failed_at` | | 4 | D-31; D-40; RN-46 |
| Intento de envío de receta | `prescription_email_attempt` | Débil; dueña Entrega de receta por correo | clave parcial: número de intento `attempt_number` | planeado para `scheduled_for`; intentado en `attempted_at`; resultado `outcome`; mensaje del proveedor `provider_message_id` (P-25); código de error `error_code` | | 4 | D-40 |
| Bitácora de estados de cita | `appointment_status_log` | Regular | id de registro `appointment_status_log_id` | folio de la cita `appointment_folio`; registrado en `logged_at`; inicio de la cita `appointment_start_at`; precio `price`; monto reembolsado `refunded_amount`; tipo de actor `actor_kind`; motivo `reason` | | 5 | S1; RN-17 |
| Bitácora de historial de consultas | `consultation_history_log` | Regular | id de historial `consultation_history_log_id` | tipo de actor `actor_kind`; IP del cliente `client_ip`; folio de la cita `appointment_folio`; fecha de la cita `appointment_date`; hora de la cita `appointment_time`; folio de la receta `prescription_folio`; resultado de la consulta `consultation_outcome`; registrado en `logged_at` | | 5 | S1; RN-14; RN-17 |
| Bitácora de eventos de cuenta | `account_event_log` | Regular | id de evento de cuenta `account_event_log_id` | tipo de evento `event_type`; acceso intentado `attempted_login`; valor anterior `old_value`; valor nuevo `new_value`; tipo de actor `actor_kind`; IP del cliente `client_ip`; motivo `reason`; registrado en `logged_at` | | 5 | D-27; RN-17/RN-44 |
| Orden de servicio | `service_order` | Regular | id de orden de servicio `service_order_id` | estado `state`; emitida en `issued_at`; nota clínica `clinical_note` | `created_at` | 6 | D-25; D-26; D-30; RN-29 |
| Solicitud de servicio | `service_request` | Regular | id de solicitud de servicio `service_request_id` | nombre del servicio `service_name_snapshot`; origen `origin`; nombre del cliente `customer_name`; cantidad `quantity`; precio unitario `unit_price`; Servicio personalizado (compuesto); indicación clínica `clinical_indication`; solicitada por `requested_by_kind`; solicitada en `requested_at`; programada para `scheduled_at` (P-24); Fin programado (derivado); técnico asignado en `technician_assigned_at`; Pago (compuesto); Cumplimiento (compuesto) | `created_at` | 6 | D-26; D-32; D-33; RN-32/RN-33/RN-36/RN-37/RN-39; PRN-18 (P-21/P-24) |
| Registro de llegada | `check_in` | Regular | id de registro `check_in_id` | registrada en `checked_in_at`; notas `notes` | | 6 | D-33; RN-51; detalles P-33 |
| Resultado de servicio | `service_result` | Débil; dueña Solicitud de servicio | clave parcial: número de versión `version_number` | plantilla `template_code` (P-30); resumen `result_summary`; reporte PDF `report_document_ref`; datos de gráficas `graph_data`; simulado `is_simulated`; generado por `generated_by_kind`; generado en `generated_at` | | 6 | D-33; RN-53 (P-30) |
| Historial de solicitud de servicio | `service_request_log` | Regular | id de historial de solicitud `service_request_log_id` | aspecto `aspect`; valor anterior `old_value`; valor nuevo `new_value`; detalle `detail`; tipo de actor `actor_kind`; motivo `reason`; registrado en `logged_at` | | 6 | D-26; RN-17/RN-39 |
| Incidencia de pago de servicio | `service_payment_incident` | Regular | id de incidencia de pago `service_payment_incident_id` | nombre del cliente `customer_name`; Monto adeudado (derivado); registrada por `recorded_by_kind`; registrada en `recorded_at`; motivo `reason`; estado `state`; Revisión (compuesto) | | 6 | D-26; RN-32 |
| Orden de pago | `payment_order` | Regular | id de orden de pago `payment_order_id` | folio `folio`; nombre del paciente impreso `patient_name_snapshot`; estado `state`; Monto total (derivado); emitida en `issued_at`; vence en `expires_at` (PRN-16; P-19); cerrada en `closed_at`; motivo de cierre `close_reason` | | 7 | D-25; RN-30/RN-31; PRN-16 (P-19) |
| Partida de orden de pago | `payment_order_item` | Débil; dueña Orden de pago | clave parcial: número de línea `line_number` | descripción impresa `description_snapshot`; unidad de venta impresa `sellable_unit_snapshot`; cantidad `quantity`; precio unitario `unit_price`; opcional `is_optional` | | 7 | D-25; D-26; RN-32/RN-34 |
| Venta | `sale` | Regular | id de venta `sale_id` | folio de recibo `receipt_folio`; nombre del cliente `customer_name`; estado `state`; Monto total (derivado); finalizada en `finalized_at` | `created_at` | 7 | S1; RN-16/RN-22; D-24; D-25 |
| Línea de venta | `sale_line` | Débil; dueña Venta | clave parcial: número de línea `line_number` | cantidad `quantity`; precio unitario `unit_price`; Verificación de receta (compuesto, propuesto) | | 7 | S1; D-26; RN-33; D-38 (docs/12; P-08; IQ-12) |
| Movimiento de inventario | `stock_movement` | Regular | id de movimiento `stock_movement_id` | tipo de movimiento `movement_type`; cantidad `quantity`; motivo `reason`; creado por `created_by_kind`; fecha del movimiento `created_at` | | 7 | D-24; PRN-03 (P-08) |
| Incidencia de venta | `sale_incident` | Regular | id de incidencia de venta `sale_incident_id` | reportada en `reported_at`; descripción `description`; Revisión (compuesto) | | 7 | D-24; flujo de reversión P-07 |
| Solicitud de anulación de venta | `sale_void_request` | Regular | id de solicitud de anulación `sale_void_request_id` | solicitada en `requested_at`; motivo `reason`; evidencia `evidence_reference`; Decisión (compuesto) | | 7 | D-38; RN-62; efecto P-07 |

### Atributos compuestos, multivaluados y derivados

| Atributo | Entidad | Notación | Componentes o derivación | Representación lógica | Fundamento |
| --- | --- | --- | --- | --- | --- |
| Nombre completo | Paciente; Empleado; Tutor | Compuesto | nombres `first_name`; apellido paterno `last_name_paternal`; apellido materno `last_name_maternal` | Tres columnas atómicas (1FN) | S1; nomenclatura mexicana |
| Vigencia | Bloque de horario; Política de cancelación | Compuesto | desde `effective_from`; hasta `effective_to` | Dos columnas de fecha | PRN-07; PRN-05 |
| Cancelación | Cita | Compuesto | cancelada en `canceled_at`; motivo `cancellation_reason`; evidencia `cancellation_evidence`; Derecho de reembolso (componente derivado) | Grupo opcional de columnas (notas de normalización) | RN-07/RN-08; D-24 |
| Cancelación | Reserva de servicios | Compuesto | cancelada en `canceled_at`; motivo `cancel_reason` | Dos columnas | D-26 (P-22) |
| Resolución | Evento del proveedor de pago | Compuesto | tipo de resolutor `resolved_by_kind`; resuelto en `resolved_at`; resultado financiero `resolution_outcome` | Tres columnas; la cuenta que resuelve es la relación R26 | D-24 |
| Servicio personalizado | Solicitud de servicio | Compuesto | descripción `custom_description`; motivo `custom_reason` | Dos columnas obligatorias para el servicio personalizado | RN-37 |
| Pago | Solicitud de servicio | Compuesto | momento `payment_timing`; estado `payment_state`; canal `payment_channel`; pagado en `paid_at` | Columnas separadas del estado de pago | RN-32/RN-33/RN-39 |
| Cumplimiento | Solicitud de servicio | Compuesto | estado `fulfillment_state`; tipo de ejecutor `performed_by_kind` (D-33); iniciado en `started_at`; completado en `completed_at`; ubicación `location`; motivo del resultado `outcome_reason` | Columnas separadas del cumplimiento; el ejecutor es la relación R80 o R81 | RN-39; D-33 |
| Revisión | Incidencia de pago de servicio; Incidencia de venta | Compuesto | estado de revisión `review_state`; revisada en `reviewed_at`; resultado `review_outcome` | Tres columnas; quien revisa es la relación R88 o R109 | D-24; RN-32 |
| Término | Vínculo de tutela | Compuesto | desvinculado en `unlinked_at`; motivo de término `end_reason` | Dos columnas; la cuenta que terminó el vínculo es la relación R132 | D-34 |
| Elección del paciente | Caso de seguimiento de consulta | Compuesto | elección `patient_choice`; elegida en `patient_choice_at` | Dos columnas; quien la registró es la relación R114 | D-36 |
| Revisión | Caso de seguimiento de consulta | Compuesto | resultado `review_outcome`; revisada en `reviewed_at`; nota `review_note` | Tres columnas; el administrador es la relación R115 | D-36 |
| Decisión | Solicitud de anulación de venta | Compuesto | estado `state`; decidida en `decided_at`; nota `decision_note` | Tres columnas; el administrador es la relación R148 | D-38 |
| Verificación de receta | Línea de venta | Compuesto, con etiqueta de propuesta | origen `prescription_source`; nombre de quien prescribe `prescriber_name`; cédula `prescriber_license`; fecha de la receta `prescribed_on`; acción sobre la receta `document_action`; verificada en `prescription_verified_at` | Columnas de `sale_line`; la receta del hospital es la relación R144 y el cajero la R145 | D-38; docs/12 (P-08; IQ-12) |
| Alergias | Expediente clínico | Multivaluado compuesto (elipse doble con componentes) | descripción `description`; origen `source` (P-32); registrada en `recorded_at`; vigente `is_active`; inactivada en `inactivated_at`; motivo de inactivación `inactivation_reason` | Tabla hija `patient_allergy`; cada valor conserva además su autor (`recorded_by_doctor_id`, o `reported_by_account_id` para una entrada autorreportada) y el valor que corrige (`supersedes_patient_allergy_id`): anotación, no relaciones (T3) | PRN-14; versiones vinculadas, nunca se borran (D-24) |
| Padecimientos previos | Expediente clínico | Multivaluado compuesto | mismos componentes que Alergias, de `patient_condition` | Tabla hija `patient_condition`, misma anotación | PRN-14; D-24 |
| Edad | Paciente | Derivado | Se calcula a partir de la fecha de nacimiento en la fecha pertinente | No se guarda en `patient` (función propuesta `fn_patient_age`) | Sección 4 del modelo de datos |
| edad del paciente al emitir | Receta | Atributo guardado simple, nunca derivado | Congelada al emitir y nunca se recalcula | `prescription.patient_age_years` | Los documentos históricos no cambian |
| Fin | Cita | Derivado | inicio + 120 minutos (cuatro espacios) | Se guarda `end_at` con un CHECK, para indexar | D-32 |
| Fecha límite de pago | Cita | Derivado | reservada en + 8 horas | Se guarda `payment_deadline_at` con un CHECK | RN-06; D-24 |
| Fecha límite de pago | Reserva de servicios | Derivado | reservada en + 8 horas | Se guarda `payment_deadline_at` con un CHECK | D-37; RN-06 |
| Fin programado | Solicitud de servicio | Derivado | programada para + 60 minutos (dos espacios) | Se guarda `scheduled_end_at` con un CHECK | D-32 |
| Derecho de reembolso | Cita (componente de Cancelación) | Derivado | Se calcula al cancelar a partir del pago verificado y de la política congelada, redondeado a la mitad alejándose de cero | Se guarda `refund_entitlement` | RN-07; D-24 |
| Monto | Línea de captura | Derivado | Suma de sus Conceptos, congelada al emitir | Se guarda `amount` | RN-33 |
| Estado | Línea de captura | Derivado | A partir del estado de la cita o reserva pagada | Se guarda `state` para la conciliación con el proveedor | D-04; D-26 |
| Existencia | Medicamento | Derivado | Saldo de sus Movimientos de inventario | Caché `stock_quantity` | PRN-03 (P-08) |
| Requiere receta | Medicamento | Derivado | Verdadero exactamente cuando la clase de dispensación es I, II, III o IV | Se guarda `requires_prescription` con un CHECK (propuesto) | D-38; docs/12 (P-08; IQ-12) |
| Intentos | Entrega de receta por correo | Derivado | Conteo de sus Intentos de envío de receta, como máximo tres | Se guarda `attempt_count` (conteo controlado) | D-40 |
| Cruza medianoche | Turno hospitalario | Derivado | hora de fin ≤ hora de inicio | Se guarda `crosses_midnight` con un CHECK | D-32 |
| Monto adeudado | Incidencia de pago de servicio | Derivado | Precio unitario congelado × cantidad de la solicitud de servicio | Se guarda `amount_due` | RN-32 |
| Monto total | Orden de pago | Derivado | Suma de sus Partidas al emitir | Se guarda `total_amount` | D-25 |
| Monto total | Venta | Derivado | Suma de sus Líneas, congelada al finalizar | Se guarda `total_amount` | RN-16 |

Atributos de relación: solo R56 "ofrece" los tiene: activo `specialty_service.is_active` y dado de alta en `specialty_service.created_at`.

### Entidades débiles y relaciones identificadoras

Una entidad se dibuja como débil solo cuando se cumplen las tres condiciones: no puede existir sin su dueña (llave foránea no nula, participación total), el diccionario no le da identidad propia más allá de su posición en la dueña (unicidad declarada sobre la dueña más un número de secuencia: `line_number`, `attempt_number` o `version_number`) y, por lo tanto, ese número funciona como clave parcial. Una llave foránea por sí sola, aunque sea obligatoria, nunca vuelve débil a una entidad.

| Entidad débil | Dueña | Relación identificadora | Clave parcial | Evidencia en el diccionario |
| --- | --- | --- | --- | --- |
| Concepto de línea de captura | Línea de captura | R22 "incluye" | número de línea | `uq_payment_reference_item_line (payment_reference_id, line_number)` |
| Entrada de receta en consulta | Consulta | R49 "captura" | número de línea | `uq_consultation_prescription_entry_line (consultation_id, line_number)` |
| Partida de receta | Receta | R53 "contiene" | número de línea | `uq_prescription_item_line (prescription_id, line_number)` |
| Partida de orden de pago | Orden de pago | R92 "desglosa" | número de línea | `uq_payment_order_item_line (payment_order_id, line_number)` |
| Línea de venta | Venta | R100 "se compone de" | número de línea | `uq_sale_line_number (sale_id, line_number)` |
| Intento de envío de receta | Entrega de receta por correo | R133 "intenta" | número de intento | `uq_prescription_email_attempt_number (prescription_email_delivery_id, attempt_number)` |
| Resultado de servicio | Solicitud de servicio | R142 "produce" | número de versión | `uq_service_result_version (service_request_id, version_number)` |

Entidades con dependencia de existencia que se dibujan como regulares con participación total, porque tienen identidad o ciclo de vida propios y ninguna clave parcial: Solicitud de cancelación, Acceso temporal del tutor, Pago en línea, Adenda de consulta, Entrega de receta por correo, Orden de servicio, Orden de pago, Historial de solicitud de servicio, Incidencia de pago de servicio, Incidencia de venta, Movimiento de inventario, Habilitación de técnico, Vínculo de tutela, Caso de seguimiento de consulta, Registro de llegada, Solicitud de anulación de venta y las tres bitácoras de auditoría. Doctor y Técnico comparten la llave de Empleado en el modelo lógico, pero se dibujan como entidades regulares en relaciones uno a uno (T6).

Conceptos asociativos: Solicitud de servicio es la relación repetible "se solicita o se realiza un servicio" con su ciclo de vida registrado (D-26; RN-39); como tiene estados propios y participa en otras once relaciones, es una entidad y se dibuja como rectángulo regular. Concepto de línea de captura, Partida de orden de pago y Línea de venta son las partidas cobradas de sus documentos, cada una con atributos propios, y se dibujan como entidades débiles. "ofrece" es la única tabla de unión que queda como relación; Vínculo de tutela y Habilitación de técnico vinculan dos entidades, pero siguen siendo entidades porque las cuentas que las crean y las terminan son relaciones propias (R125, R126, R131, R132).

### Relaciones por panel

Columnas: la etiqueta del rombo (frase verbal en español), cómo se lee y, para cada lado, su etiqueta de cardinalidad (`1`, `N` o `M`, escrita sobre la línea de ese lado) y su participación (total = línea doble: toda instancia de esa entidad participa; parcial = línea sencilla). El origen es la columna de llave foránea lógica. Salvo que una nota diga otra cosa, la cardinalidad sigue las tablas generadas de `../07-data-model.md`: una llave foránea que admite nulos da participación parcial del lado hijo; un lado dueño que el modelo lógico dibuja como cero o más es parcial.

#### Panel 1: agenda y citas (`er-chen-scheduling-es`)

Entidades propias: Bloque de horario, Ausencia del doctor, Estado de cita, Política de cancelación, Cita, Solicitud de cancelación, Acceso temporal del tutor, Caso de seguimiento de consulta. Referencias de contexto: Doctor (panel 3), Consultorio (5), Cuenta de usuario (3), Paciente (3), Especialidad (5), Turno hospitalario (5), Consulta (4), Tutor (3).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R01 | trabaja en | Doctor trabaja en Bloque de horario | Doctor | 1 | parcial | Bloque de horario | N | total | `schedule_block.doctor_id` | PRN-07 |
| R02 | ocupa | Bloque de horario ocupa Consultorio | Consultorio | 1 | parcial | Bloque de horario | N | total | `schedule_block.consultation_room_id` | |
| R03 | crea | Cuenta de usuario crea Bloque de horario | Cuenta de usuario | 1 | parcial | Bloque de horario | N | total | `schedule_block.created_by_account_id` | P-02 |
| R04 | se ausenta en | Doctor se ausenta en Ausencia del doctor | Doctor | 1 | parcial | Ausencia del doctor | N | total | `doctor_unavailability.doctor_id` | PRN-07 |
| R05 | registra | Cuenta de usuario registra Ausencia del doctor | Cuenta de usuario | 1 | parcial | Ausencia del doctor | N | total | `doctor_unavailability.created_by_account_id` | |
| R06 | acude a | Paciente acude a Cita | Paciente | 1 | parcial | Cita | N | total | `appointment.patient_id` | Una cita activa por paciente y doctor, y por paciente e inicio (PRN-13): anotación |
| R07 | atiende | Doctor atiende Cita | Doctor | 1 | parcial | Cita | N | total | `appointment.doctor_id` | Una cita activa por doctor y horario (RN-02): anotación |
| R08 | corresponde a | Cita corresponde a Especialidad | Especialidad | 1 | parcial | Cita | N | total | `appointment.specialty_id` | Congelada al reservar (PRN-05) |
| R09 | aloja | Consultorio aloja Cita | Consultorio | 1 | parcial | Cita | N | total | `appointment.consultation_room_id` | Congelado al reservar; sin traslape de consultorio (PRN-01) |
| R10 | rige | Política de cancelación rige Cita | Política de cancelación | 1 | parcial | Cita | N | total | `appointment.cancellation_policy_id` | Congelada al reservar (PRN-05) |
| R11 | se encuentra en | Cita se encuentra en Estado de cita | Estado de cita | 1 | parcial | Cita | N | total | `appointment.appointment_status_id` | RN-09 |
| R12 | reserva | Cuenta de usuario reserva Cita | Cuenta de usuario | 1 | parcial | Cita | N | total | `appointment.booked_by_account_id` | |
| R13 | cancela | Cuenta de usuario cancela Cita | Cuenta de usuario | 1 | parcial | Cita | N | parcial | `appointment.canceled_by_account_id` | Nulo en la expiración por el sistema |
| R14 | afecta a | Solicitud de cancelación afecta a Cita | Cita | 1 | parcial | Solicitud de cancelación | N | total | `cancellation_request.appointment_id` | A lo sumo una solicitud pendiente por cita: anotación; la tabla generada ahora también da cero o más (I-1 resuelta el 2026-10-21) |
| R15 | formula | Doctor formula Solicitud de cancelación | Doctor | 1 | parcial | Solicitud de cancelación | N | total | `cancellation_request.requested_by_doctor_id` | RN-08 |
| R16 | decide | Cuenta de usuario decide Solicitud de cancelación | Cuenta de usuario | 1 | parcial | Solicitud de cancelación | N | parcial | `cancellation_request.decided_by_account_id` | Decide recepción (RN-08) |
| R17 | cubre | Acceso temporal del tutor cubre Cita | Cita | 1 | parcial | Acceso temporal del tutor | N | total | `guardian_access_grant.appointment_id` | Etiqueta de pendiente P-31 |
| R18 | concierne a | Acceso temporal del tutor concierne a Paciente | Paciente | 1 | parcial | Acceso temporal del tutor | N | total | `guardian_access_grant.patient_id` | Etiqueta de pendiente P-31 |
| R19 | otorga | Cuenta de usuario otorga Acceso temporal del tutor | Cuenta de usuario | 1 | parcial | Acceso temporal del tutor | N | total | `guardian_access_grant.issued_by_account_id` | Etiqueta de pendiente P-31 |
| R110 | se programa en | Cita se programa en Turno hospitalario | Turno hospitalario | 1 | parcial | Cita | N | total | `appointment.hospital_shift_id` | Hecho congelado validado (propuesto; D-32) |
| R111 | abre | Cita abre Caso de seguimiento de consulta | Cita | 1 | parcial | Caso de seguimiento de consulta | 1 | total | `consultation_follow_up_case.appointment_id` | D-36; etiqueta de pendiente P-28 |
| R112 | queda incompleta en | Consulta queda incompleta en Caso de seguimiento de consulta | Consulta | 1 | parcial | Caso de seguimiento de consulta | N | parcial | `consultation_follow_up_case.consultation_id` | Nula cuando no hubo atención |
| R113 | documenta | Cuenta de usuario documenta Caso de seguimiento de consulta | Cuenta de usuario | 1 | parcial | Caso de seguimiento de consulta | N | parcial | `consultation_follow_up_case.opened_by_account_id` | Actor que lo declara pendiente (P-28) |
| R114 | elige en | Cuenta de usuario elige en Caso de seguimiento de consulta | Cuenta de usuario | 1 | parcial | Caso de seguimiento de consulta | N | parcial | `consultation_follow_up_case.patient_choice_by_account_id` | Paciente o tutor (D-36) |
| R115 | valida | Cuenta de usuario valida Caso de seguimiento de consulta | Cuenta de usuario | 1 | parcial | Caso de seguimiento de consulta | N | parcial | `consultation_follow_up_case.reviewed_by_account_id` | Administrador (D-36) |
| R116 | continúa en | Caso de seguimiento de consulta continúa en Cita | Cita | 1 | parcial | Caso de seguimiento de consulta | N | parcial | `consultation_follow_up_case.follow_up_appointment_id` | Etiqueta de propuesta P-28 |
| R117 | se otorga a | Acceso temporal del tutor se otorga a Tutor | Tutor | 1 | parcial | Acceso temporal del tutor | N | total | `guardian_access_grant.guardian_id` | Etiqueta de pendiente P-31 |

#### Panel 2: pagos en línea (`er-chen-online-payments-es`)

Entidades propias: Reserva de servicios, Línea de captura, Concepto de línea de captura (débil), Evento del proveedor de pago, Pago en línea, Solicitud de reembolso. Referencias de contexto: Cita (panel 1), Paciente (3), Cuenta de usuario (3), Solicitud de servicio (6), Política de cancelación (1), Caso de seguimiento de consulta (1).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R20 | se paga mediante | Cita se paga mediante Línea de captura | Cita | 1 | parcial | Línea de captura | 1 | parcial | `payment_reference.appointment_id` | Cada Línea de captura paga exactamente una Cita (R20) o una Reserva de servicios (R21): anotación |
| R21 | se liquida mediante | Reserva de servicios se liquida mediante Línea de captura | Reserva de servicios | 1 | parcial | Línea de captura | 1 | parcial | `payment_reference.service_booking_id` | Misma anotación de o exclusivo |
| R22 | incluye (identificadora) | Línea de captura incluye Concepto de línea de captura | Línea de captura | 1 | parcial | Concepto de línea de captura | N | total | `payment_reference_item.payment_reference_id` | Rombo doble; clave parcial número de línea |
| R23 | se cobra en | Cita se cobra en Concepto de línea de captura | Cita | 1 | parcial | Concepto de línea de captura | 1 | parcial | `payment_reference_item.appointment_id` | Un concepto de costo por cita; cada Concepto cobra exactamente una Cita (R23) o una Solicitud de servicio (R24), según el tipo de concepto: anotación |
| R24 | se prepaga en | Solicitud de servicio se prepaga en Concepto de línea de captura | Solicitud de servicio | 1 | parcial | Concepto de línea de captura | 1 | parcial | `payment_reference_item.service_request_id` | Un servicio se cobra a lo sumo en una referencia (RN-33) |
| R25 | se concilia con | Evento del proveedor de pago se concilia con Línea de captura | Línea de captura | 1 | parcial | Evento del proveedor de pago | N | parcial | `payment_provider_event.payment_reference_id` | Nulo mientras no se concilia |
| R26 | resuelve | Cuenta de usuario resuelve Evento del proveedor de pago | Cuenta de usuario | 1 | parcial | Evento del proveedor de pago | N | parcial | `payment_provider_event.resolved_by_account_id` | Responsable de excepciones P-07 |
| R27 | salda | Pago en línea salda Línea de captura | Línea de captura | 1 | parcial | Pago en línea | 1 | total | `online_payment.payment_reference_id` | PRN-04 |
| R28 | evidencia | Evento del proveedor de pago evidencia Pago en línea | Evento del proveedor de pago | 1 | parcial | Pago en línea | 1 | total | `online_payment.payment_provider_event_id` | |
| R29 | genera | Cita genera Solicitud de reembolso | Cita | 1 | parcial | Solicitud de reembolso | N | parcial | `refund_request.appointment_id` | Cada Solicitud de reembolso pertenece exactamente a una Cita (R29) o a una Reserva de servicios (R30): anotación |
| R30 | da lugar a | Reserva de servicios da lugar a Solicitud de reembolso | Reserva de servicios | 1 | parcial | Solicitud de reembolso | N | parcial | `refund_request.service_booking_id` | Etiqueta de pendiente P-22 |
| R31 | devuelve | Solicitud de reembolso devuelve Pago en línea | Pago en línea | 1 | parcial | Solicitud de reembolso | N | total | `refund_request.online_payment_id` | P-07 |
| R32 | tramita | Cuenta de usuario tramita Solicitud de reembolso | Cuenta de usuario | 1 | parcial | Solicitud de reembolso | N | parcial | `refund_request.created_by_account_id` | Nulo cuando la crea el sistema |
| R33 | contrata | Paciente contrata Reserva de servicios | Paciente | 1 | parcial | Reserva de servicios | N | total | `service_booking.patient_id` | D-26 |
| R34 | agenda | Cuenta de usuario agenda Reserva de servicios | Cuenta de usuario | 1 | parcial | Reserva de servicios | N | total | `service_booking.booked_by_account_id` | |
| R118 | rige la reserva | Política de cancelación rige la reserva Reserva de servicios | Política de cancelación | 1 | parcial | Reserva de servicios | N | total | `service_booking.cancellation_policy_id` | Política de servicios congelada al reservar (D-37) |
| R119 | cancela la reserva | Cuenta de usuario cancela la reserva Reserva de servicios | Cuenta de usuario | 1 | parcial | Reserva de servicios | N | parcial | `service_booking.canceled_by_account_id` | Solo antes de que inicie el servicio (D-37) |
| R120 | se reembolsa mediante | Caso de seguimiento de consulta se reembolsa mediante Solicitud de reembolso | Caso de seguimiento de consulta | 1 | parcial | Solicitud de reembolso | 1 | parcial | `refund_request.consultation_follow_up_case_id` | 100 % aprobado (D-36); prevalece sobre las bandas |

#### Panel 3: personas y acceso (`er-chen-people-access-es`)

Entidades propias: Rol, Cuenta de usuario, Empleado, Doctor, Técnico, Habilitación de técnico, Paciente, Tutor, Vínculo de tutela. Referencias de contexto: Especialidad (panel 5), Servicio (5).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R35 | desempeña | Cuenta de usuario desempeña Rol | Rol | 1 | parcial | Cuenta de usuario | N | total | `user_account.role_id` | Un rol por cuenta propuesto (P-02) |
| R36 | pertenece a | Cuenta de usuario pertenece a Empleado | Cuenta de usuario | 1 | parcial | Empleado | 1 | parcial | `employee.user_account_id` | Nula solo para técnicos, que no tienen cuenta (D-33) |
| R37 | da de alta | Cuenta de usuario da de alta Empleado | Cuenta de usuario | 1 | parcial | Empleado | N | parcial | `employee.registered_by_account_id` | Recepción nunca registra administradores (D-28); nulo solo para el administrador inicial (propuesto) |
| R38 | funge como | Empleado funge como Doctor | Empleado | 1 | parcial | Doctor | 1 | total | `doctor.doctor_id` | Extensión uno a uno que comparte la llave (T6) |
| R39 | ejerce | Doctor ejerce Especialidad | Especialidad | 1 | parcial | Doctor | N | total | `doctor.specialty_id` | Una especialidad vigente (RN-13) |
| R40 | codifica el identificador de | Especialidad codifica el identificador de Doctor | Especialidad | 1 | parcial | Doctor | N | total | `doctor.identifier_specialty_id` | Se escribe una vez al emitir (D-27) |
| R41 | da acceso a | Cuenta de usuario da acceso a Paciente | Cuenta de usuario | 1 | parcial | Paciente | 1 | parcial | `patient.user_account_id` | Un paciente registrado por recepción puede no tener cuenta |
| R42 | inscribe | Cuenta de usuario inscribe Paciente | Cuenta de usuario | 1 | parcial | Paciente | N | parcial | `patient.registered_by_account_id` | Nulo en el autorregistro |
| R121 | funge como técnico | Empleado funge como técnico Técnico | Empleado | 1 | parcial | Técnico | 1 | total | `technician.technician_id` | Extensión uno a uno que comparte la llave (T6); sin cuenta (D-33) |
| R122 | se habilita en | Técnico se habilita en Habilitación de técnico | Técnico | 1 | parcial | Habilitación de técnico | N | total | `technician_qualification.technician_id` | Etiqueta de pendiente P-21 |
| R123 | habilita para | Habilitación de técnico habilita para Servicio | Servicio | 1 | parcial | Habilitación de técnico | N | parcial | `technician_qualification.service_id` | Cada Habilitación nombra exactamente uno de Servicio (R123) o Especialidad (R124): anotación |
| R124 | abarca | Habilitación de técnico abarca Especialidad | Especialidad | 1 | parcial | Habilitación de técnico | N | parcial | `technician_qualification.specialty_id` | Misma anotación de o exclusivo |
| R125 | concede | Cuenta de usuario concede Habilitación de técnico | Cuenta de usuario | 1 | parcial | Habilitación de técnico | N | total | `technician_qualification.granted_by_account_id` | Recepción en esta propuesta (P-21) |
| R126 | retira | Cuenta de usuario retira Habilitación de técnico | Cuenta de usuario | 1 | parcial | Habilitación de técnico | N | parcial | `technician_qualification.revoked_by_account_id` |  |
| R127 | identifica a | Cuenta de usuario identifica a Tutor | Cuenta de usuario | 1 | parcial | Tutor | 1 | parcial | `guardian.user_account_id` | Tutor con cuenta, rol de paciente (D-34) |
| R128 | registra a | Cuenta de usuario registra a Tutor | Cuenta de usuario | 1 | parcial | Tutor | N | parcial | `guardian.registered_by_account_id` | Quién puede hacerlo está pendiente (P-31) |
| R129 | está bajo | Paciente está bajo Vínculo de tutela | Paciente | 1 | parcial | Vínculo de tutela | N | total | `patient_guardian.patient_id` | Menor; varios tutores pendiente (P-31) |
| R130 | asume | Tutor asume Vínculo de tutela | Tutor | 1 | parcial | Vínculo de tutela | N | total | `patient_guardian.guardian_id` | D-34 |
| R131 | vincula | Cuenta de usuario vincula Vínculo de tutela | Cuenta de usuario | 1 | parcial | Vínculo de tutela | N | total | `patient_guardian.linked_by_account_id` | Quién puede vincular está pendiente (P-31) |
| R132 | desvincula | Cuenta de usuario desvincula Vínculo de tutela | Cuenta de usuario | 1 | parcial | Vínculo de tutela | N | parcial | `patient_guardian.unlinked_by_account_id` | Nula cuando la cuenta adulta terminó el vínculo (D-34) |

#### Panel 4: expediente, consulta y receta (`er-chen-clinical-es`)

Entidades propias: Expediente clínico (con los atributos multivaluados Alergias y Padecimientos previos), Consulta, Adenda de consulta, Entrada de receta en consulta (débil), Receta, Partida de receta (débil), Entrega de receta por correo, Intento de envío de receta (débil). Referencias de contexto: Paciente (panel 3), Cita (1), Doctor (3), Medicamento (5).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R43 | posee | Paciente posee Expediente clínico | Paciente | 1 | parcial | Expediente clínico | 1 | total | `medical_record.patient_id` | |
| R44 | se atiende en | Cita se atiende en Consulta | Cita | 1 | parcial | Consulta | 1 | total | `consultation.appointment_id` | RF-11 |
| R45 | conduce | Doctor conduce Consulta | Doctor | 1 | parcial | Consulta | N | total | `consultation.doctor_id` | Debe ser el doctor de la cita: anotación |
| R46 | se registra en | Consulta se registra en Expediente clínico | Expediente clínico | 1 | parcial | Consulta | N | total | `consultation.medical_record_id` | |
| R47 | se corrige con | Consulta se corrige con Adenda de consulta | Consulta | 1 | parcial | Adenda de consulta | N | total | `consultation_addendum.consultation_id` | PRN-14 (P-12) |
| R48 | redacta | Doctor redacta Adenda de consulta | Doctor | 1 | parcial | Adenda de consulta | N | total | `consultation_addendum.doctor_id` | |
| R49 | captura (identificadora) | Consulta captura Entrada de receta en consulta | Consulta | 1 | parcial | Entrada de receta en consulta | N | total | `consultation_prescription_entry.consultation_id` | Rombo doble; entradas de trabajo, nunca una receta (D-30) |
| R50 | menciona | Entrada de receta en consulta menciona Medicamento | Medicamento | 1 | parcial | Entrada de receta en consulta | N | parcial | `consultation_prescription_entry.medication_id` | Referencia opcional al catálogo |
| R51 | emite | Consulta emite Receta | Consulta | 1 | parcial | Receta | N | total | `prescription.consultation_id` | A lo sumo una receta original por consulta; las correcciones pueden referir a la misma: anotación |
| R52 | corrige (recursiva) | Receta corrige Receta | Receta en el papel "corrige" | 1 | parcial | Receta en el papel "es corregida por" | 1 | parcial | `prescription.supersedes_prescription_id` | Etiqueta de propuesta PRN-14; ver inconsistencia I-2 |
| R53 | contiene (identificadora) | Receta contiene Partida de receta | Receta | 1 | parcial | Partida de receta | N | total | `prescription_item.prescription_id` | Rombo doble; clave parcial número de línea |
| R54 | se prescribe en | Medicamento se prescribe en Partida de receta | Medicamento | 1 | parcial | Partida de receta | N | parcial | `prescription_item.medication_id` | Referencia opcional al catálogo |
| R55 | se envía por | Receta se envía por Entrega de receta por correo | Receta | 1 | parcial | Entrega de receta por correo | 1 | total | `prescription_email_delivery.prescription_id` | Solo con correo registrado (D-31) |
| R133 | intenta (identificadora) | Entrega de receta por correo intenta Intento de envío de receta | Entrega de receta por correo | 1 | parcial | Intento de envío de receta | N | total | `prescription_email_attempt.prescription_email_delivery_id` | Rombo doble; clave parcial número de intento; como máximo tres (D-40) |

#### Panel 5: catálogos y bitácoras (`er-chen-catalogs-audit-es`)

Entidades propias: Especialidad, Consultorio, Servicio, Medicamento, Turno hospitalario, Bitácora de estados de cita, Bitácora de historial de consultas, Bitácora de eventos de cuenta. Referencias de contexto: Cita (panel 1), Estado de cita (1), Política de cancelación (1), Cuenta de usuario (3), Paciente (3), Doctor (3), Empleado (3).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R56 | ofrece | Especialidad ofrece Servicio | Especialidad | M | parcial | Servicio | N | parcial | `specialty_service.specialty_id`; `specialty_service.service_id` | Atributos de relación activo y dado de alta en; solo servicios con alcance = especialidad (anotación); ver inconsistencia I-3 |
| R57 | cambia de estado en | Cita cambia de estado en Bitácora de estados de cita | Cita | 1 | parcial | Bitácora de estados de cita | N | total | `appointment_status_log.appointment_id` | Solo inserción (RN-17) |
| R58 | es estado anterior en | Estado de cita es estado anterior en Bitácora de estados de cita | Estado de cita | 1 | parcial | Bitácora de estados de cita | N | parcial | `appointment_status_log.old_status_id` | Nulo en la creación |
| R59 | es estado nuevo en | Estado de cita es estado nuevo en Bitácora de estados de cita | Estado de cita | 1 | parcial | Bitácora de estados de cita | N | total | `appointment_status_log.new_status_id` | |
| R60 | se anota en | Especialidad se anota en Bitácora de estados de cita | Especialidad | 1 | parcial | Bitácora de estados de cita | N | total | `appointment_status_log.specialty_id` | Copia |
| R61 | se aplica en | Política de cancelación se aplica en Bitácora de estados de cita | Política de cancelación | 1 | parcial | Bitácora de estados de cita | N | total | `appointment_status_log.cancellation_policy_id` | Copia |
| R62 | efectúa | Cuenta de usuario efectúa Bitácora de estados de cita | Cuenta de usuario | 1 | parcial | Bitácora de estados de cita | N | parcial | `appointment_status_log.actor_account_id` | Nulo cuando el actor es el sistema |
| R63 | actúa en | Cuenta de usuario actúa en Bitácora de historial de consultas | Cuenta de usuario | 1 | parcial | Bitácora de historial de consultas | N | parcial | `consultation_history_log.actor_account_id` | Nulo cuando el actor es el sistema |
| R64 | se resume en | Cita se resume en Bitácora de historial de consultas | Cita | 1 | parcial | Bitácora de historial de consultas | N | total | `consultation_history_log.appointment_id` | |
| R65 | figura en | Paciente figura en Bitácora de historial de consultas | Paciente | 1 | parcial | Bitácora de historial de consultas | N | total | `consultation_history_log.patient_id` | |
| R66 | aparece en | Doctor aparece en Bitácora de historial de consultas | Doctor | 1 | parcial | Bitácora de historial de consultas | N | total | `consultation_history_log.doctor_id` | |
| R67 | se consigna en | Especialidad se consigna en Bitácora de historial de consultas | Especialidad | 1 | parcial | Bitácora de historial de consultas | N | total | `consultation_history_log.specialty_id` | Copia |
| R68 | se reporta en | Consultorio se reporta en Bitácora de historial de consultas | Consultorio | 1 | parcial | Bitácora de historial de consultas | N | total | `consultation_history_log.consultation_room_id` | Copia |
| R69 | es sujeto de | Cuenta de usuario es sujeto de Bitácora de eventos de cuenta | Cuenta de usuario | 1 | parcial | Bitácora de eventos de cuenta | N | parcial | `account_event_log.user_account_id` | Nulo solo en un inicio de sesión fallido sin cuenta coincidente |
| R70 | provoca | Cuenta de usuario provoca Bitácora de eventos de cuenta | Cuenta de usuario | 1 | parcial | Bitácora de eventos de cuenta | N | parcial | `account_event_log.actor_account_id` | Nulo cuando el actor es el sistema |
| R134 | figura como registro en | Empleado figura como registro en Bitácora de eventos de cuenta | Empleado | 1 | parcial | Bitácora de eventos de cuenta | N | parcial | `account_event_log.employee_id` | Registros de técnicos sin cuenta (D-33; D-35) |
| R135 | consta en | Paciente consta en Bitácora de eventos de cuenta | Paciente | 1 | parcial | Bitácora de eventos de cuenta | N | parcial | `account_event_log.patient_id` | Registros sin cuenta y vinculación de la cuenta adulta (D-34; D-35) |

#### Panel 6: solicitudes de servicio y su cumplimiento (`er-chen-service-fulfillment-es`)

Entidades propias: Orden de servicio, Solicitud de servicio, Historial de solicitud de servicio, Incidencia de pago de servicio, Registro de llegada, Resultado de servicio (débil). Referencias de contexto: Consulta (panel 4), Servicio (5), Cita (1), Reserva de servicios (2), Paciente (3), Cuenta de usuario (3), Consultorio (5), Doctor (3), Técnico (3), Orden de pago (7), Venta (7), Turno hospitalario (5), Tutor (3).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R71 | origina | Consulta origina Orden de servicio | Consulta | 1 | parcial | Orden de servicio | 1 | total | `service_order.consultation_id` | D-25 |
| R72 | se refiere a | Solicitud de servicio se refiere a Servicio | Servicio | 1 | parcial | Solicitud de servicio | N | total | `service_request.service_id` | |
| R73 | agrupa | Orden de servicio agrupa Solicitud de servicio | Orden de servicio | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.service_order_id` | Presente cuando origen = consulta: anotación |
| R74 | requiere | Consulta requiere Solicitud de servicio | Consulta | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.consultation_id` | Presente cuando origen = consulta |
| R75 | se complementa con | Cita se complementa con Solicitud de servicio | Cita | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.appointment_id` | Presente cuando origen = reserva de cita |
| R76 | comprende | Reserva de servicios comprende Solicitud de servicio | Reserva de servicios | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.service_booking_id` | Presente cuando origen = reserva de servicios |
| R77 | recibe | Paciente recibe Solicitud de servicio | Paciente | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.patient_id` | Exactamente uno de Paciente (R77) o nombre del cliente: anotación |
| R78 | pide | Cuenta de usuario pide Solicitud de servicio | Cuenta de usuario | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.requested_by_account_id` | Nulo cuando solicita el sistema |
| R79 | se programa en | Solicitud de servicio se programa en Consultorio | Consultorio | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.scheduled_room_id` | Etiqueta de propuesta PRN-18 (P-24) |
| R80 | realiza | Doctor realiza Solicitud de servicio | Doctor | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.performed_by_doctor_id` | Exactamente un ejecutor una vez en curso, R80 o R81: anotación |
| R81 | ejecuta | Técnico ejecuta Solicitud de servicio | Técnico | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.performed_by_technician_id` | Asignado por recepción; queda registrado como quien realiza (D-33) |
| R82 | deja rastro en | Solicitud de servicio deja rastro en Historial de solicitud de servicio | Solicitud de servicio | 1 | parcial | Historial de solicitud de servicio | N | total | `service_request_log.service_request_id` | Solo inserción (RN-17) |
| R83 | anota | Cuenta de usuario anota Historial de solicitud de servicio | Cuenta de usuario | 1 | parcial | Historial de solicitud de servicio | N | parcial | `service_request_log.actor_account_id` | |
| R84 | queda sin pago en | Solicitud de servicio queda sin pago en Incidencia de pago de servicio | Solicitud de servicio | 1 | parcial | Incidencia de pago de servicio | 1 | total | `service_payment_incident.service_request_id` | RN-32 |
| R85 | deja pendiente | Orden de pago deja pendiente Incidencia de pago de servicio | Orden de pago | 1 | parcial | Incidencia de pago de servicio | N | parcial | `service_payment_incident.payment_order_id` | |
| R86 | adeuda | Paciente adeuda Incidencia de pago de servicio | Paciente | 1 | parcial | Incidencia de pago de servicio | N | parcial | `service_payment_incident.patient_id` | Exactamente uno de Paciente o nombre del cliente |
| R87 | levanta | Cuenta de usuario levanta Incidencia de pago de servicio | Cuenta de usuario | 1 | parcial | Incidencia de pago de servicio | N | parcial | `service_payment_incident.recorded_by_account_id` | |
| R88 | revisa | Cuenta de usuario revisa Incidencia de pago de servicio | Cuenta de usuario | 1 | parcial | Incidencia de pago de servicio | N | parcial | `service_payment_incident.reviewed_by_account_id` | |
| R89 | liquida | Venta liquida Incidencia de pago de servicio | Venta | 1 | parcial | Incidencia de pago de servicio | N | parcial | `service_payment_incident.settled_sale_id` | |
| R136 | asigna técnico en | Cuenta de usuario asigna técnico en Solicitud de servicio | Cuenta de usuario | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.technician_assigned_by_account_id` | Recepción (D-33) |
| R137 | se agenda en | Solicitud de servicio se agenda en Turno hospitalario | Turno hospitalario | 1 | parcial | Solicitud de servicio | N | parcial | `service_request.scheduled_shift_id` | Etiqueta de propuesta; abarcar dos turnos pendiente (P-24) |
| R138 | registra la llegada de | Registro de llegada registra la llegada de Cita | Cita | 1 | parcial | Registro de llegada | 1 | parcial | `check_in.appointment_id` | Cada Registro de llegada es de exactamente uno de Cita (R138) o Solicitud de servicio (R139): anotación; detalles P-33 |
| R139 | registra la llegada a | Registro de llegada registra la llegada a Solicitud de servicio | Solicitud de servicio | 1 | parcial | Registro de llegada | 1 | parcial | `check_in.service_request_id` | Misma anotación de o exclusivo |
| R140 | recibe | Cuenta de usuario recibe Registro de llegada | Cuenta de usuario | 1 | parcial | Registro de llegada | N | total | `check_in.checked_in_by_account_id` | Recepcionista en persona (D-33) |
| R141 | acompaña en | Tutor acompaña en Registro de llegada | Tutor | 1 | parcial | Registro de llegada | N | parcial | `check_in.guardian_id` | Etiqueta de pendiente P-33 |
| R142 | produce (identificadora) | Solicitud de servicio produce Resultado de servicio | Solicitud de servicio | 1 | parcial | Resultado de servicio | N | total | `service_result.service_request_id` | Rombo doble; clave parcial número de versión; simulado; plantillas P-30 |
| R143 | genera | Cuenta de usuario genera Resultado de servicio | Cuenta de usuario | 1 | parcial | Resultado de servicio | N | parcial | `service_result.generated_by_account_id` | Nula cuando lo genera el sistema (P-30) |

#### Panel 7: órdenes de pago y ventas (`er-chen-orders-sales-es`)

Entidades propias: Orden de pago, Partida de orden de pago (débil), Venta, Línea de venta (débil), Movimiento de inventario, Incidencia de venta, Solicitud de anulación de venta. Referencias de contexto: Consulta (panel 4), Paciente (3), Servicio (5), Medicamento (5), Solicitud de servicio (6), Partida de receta (4, débil), Cuenta de usuario (3), Receta (4).

| # | Rombo | Lectura | Lado A | Card. A | Partic. A | Lado B | Card. B | Partic. B | Origen | Notas |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| R90 | produce | Consulta produce Orden de pago | Consulta | 1 | parcial | Orden de pago | 1 | total | `payment_order.consultation_id` | D-25; ningún contenido clínico llega al cajero (RN-31) |
| R91 | es titular de | Paciente es titular de Orden de pago | Paciente | 1 | parcial | Orden de pago | N | total | `payment_order.patient_id` | |
| R92 | desglosa (identificadora) | Orden de pago desglosa Partida de orden de pago | Orden de pago | 1 | parcial | Partida de orden de pago | N | total | `payment_order_item.payment_order_id` | Rombo doble; clave parcial número de línea |
| R93 | se cobra como | Servicio se cobra como Partida de orden de pago | Servicio | 1 | parcial | Partida de orden de pago | N | parcial | `payment_order_item.service_id` | Cada Partida es exactamente un Servicio (R93) o un Medicamento (R94): anotación |
| R94 | se ofrece en | Medicamento se ofrece en Partida de orden de pago | Medicamento | 1 | parcial | Partida de orden de pago | N | parcial | `payment_order_item.medication_id` | Compra opcional (RN-34) |
| R95 | se carga en | Solicitud de servicio se carga en Partida de orden de pago | Solicitud de servicio | 1 | parcial | Partida de orden de pago | 1 | parcial | `payment_order_item.service_request_id` | Nunca una ya prepagada en línea (RN-33) |
| R96 | se traslada a | Partida de receta se traslada a Partida de orden de pago | Partida de receta | 1 | parcial | Partida de orden de pago | N | parcial | `payment_order_item.prescription_item_id` | D-26 |
| R97 | cobra | Cuenta de usuario cobra Venta | Cuenta de usuario | 1 | parcial | Venta | N | total | `sale.cashier_account_id` | |
| R98 | adquiere mediante | Paciente adquiere mediante Venta | Paciente | 1 | parcial | Venta | N | parcial | `sale.patient_id` | Exactamente uno de Paciente o nombre del cliente |
| R99 | se cobra mediante | Orden de pago se cobra mediante Venta | Orden de pago | 1 | parcial | Venta | 1 | parcial | `sale.payment_order_id` | D-25 |
| R100 | se compone de (identificadora) | Venta se compone de Línea de venta | Venta | 1 | parcial | Línea de venta | N | total | `sale_line.sale_id` | Rombo doble; clave parcial número de línea |
| R101 | se vende en | Medicamento se vende en Línea de venta | Medicamento | 1 | parcial | Línea de venta | N | parcial | `sale_line.medication_id` | Cada Línea es exactamente un Medicamento (R101) o un Servicio (R102): anotación |
| R102 | se paga en | Servicio se paga en Línea de venta | Servicio | 1 | parcial | Línea de venta | N | parcial | `sale_line.service_id` | |
| R103 | se cubre en | Solicitud de servicio se cubre en Línea de venta | Solicitud de servicio | 1 | parcial | Línea de venta | 1 | parcial | `sale_line.service_request_id` | RN-33 |
| R104 | se mueve en | Medicamento se mueve en Movimiento de inventario | Medicamento | 1 | parcial | Movimiento de inventario | N | total | `stock_movement.medication_id` | PRN-03 (P-08) |
| R105 | descuenta | Línea de venta descuenta Movimiento de inventario | Línea de venta | 1 | parcial | Movimiento de inventario | N | parcial | `stock_movement.sale_line_id` | Presente cuando tipo de movimiento = venta |
| R106 | asienta | Cuenta de usuario asienta Movimiento de inventario | Cuenta de usuario | 1 | parcial | Movimiento de inventario | N | parcial | `stock_movement.created_by_account_id` | |
| R107 | presenta | Venta presenta Incidencia de venta | Venta | 1 | parcial | Incidencia de venta | N | total | `sale_incident.sale_id` | Sin cambio de dinero ni de existencias (D-24) |
| R108 | reporta | Cuenta de usuario reporta Incidencia de venta | Cuenta de usuario | 1 | parcial | Incidencia de venta | N | total | `sale_incident.reported_by_account_id` | |
| R109 | dictamina | Cuenta de usuario dictamina Incidencia de venta | Cuenta de usuario | 1 | parcial | Incidencia de venta | N | parcial | `sale_incident.reviewed_by_account_id` | |
| R144 | se presenta en | Receta se presenta en Línea de venta | Receta | 1 | parcial | Línea de venta | N | parcial | `sale_line.prescription_id` | Etiqueta de propuesta docs/12 (P-08; IQ-12); el cajero ve solo el folio (RN-31) |
| R145 | verifica la receta en | Cuenta de usuario verifica la receta en Línea de venta | Cuenta de usuario | 1 | parcial | Línea de venta | N | parcial | `sale_line.prescription_verified_by_account_id` | Cajero, antes de registrar la venta (D-38) |
| R146 | se pide anular en | Venta se pide anular en Solicitud de anulación de venta | Venta | 1 | parcial | Solicitud de anulación de venta | N | total | `sale_void_request.sale_id` | A lo sumo una solicitud pendiente por venta: anotación |
| R147 | solicita | Cuenta de usuario solicita Solicitud de anulación de venta | Cuenta de usuario | 1 | parcial | Solicitud de anulación de venta | N | total | `sale_void_request.requested_by_account_id` | Cajero (D-38) |
| R148 | decide sobre | Cuenta de usuario decide sobre Solicitud de anulación de venta | Cuenta de usuario | 1 | parcial | Solicitud de anulación de venta | N | parcial | `sale_void_request.decided_by_account_id` | Administrador; efecto pendiente (P-07) |

### Tablero índice (`er-conceptual-chen-es`)

- Mapa de paneles: los siete paneles, sus entidades propias y el rango de relaciones de cada uno (R01–R19 y R110–R117, R20–R34 y R118–R120, R35–R42 y R121–R132, R43–R55 y R133, R56–R70 y R134–R135, R71–R89 y R136–R143, R90–R109 y R144–R148).
- Mapa de referencias de contexto: para cada entidad que aparece fuera de su panel propio, su panel propio y los paneles donde se repite como referencia (por ejemplo, Cuenta de usuario: panel propio 3, referida en 1, 2, 5, 6, 7).
- Simbología (también en cada panel), los totales (52 tipos de entidad, 7 débiles, 148 relaciones, 7 identificadoras), las transformaciones T1–T11 en una línea cada una y la lista de elementos que dependen de propuestas o preguntas abiertas de abajo.
- Una nota de que este diagrama conceptual no reemplaza el modelo lógico en pata de gallo `er-logical-model-es`, que contiene llaves, llaves foráneas y todas las columnas.

### Elementos que dependen de propuestas o preguntas abiertas

Todo lo que no aparece aquí sigue la fuente (S1) o una decisión confirmada y no lleva etiqueta. Las etiquetas son texto pequeño, nunca un cambio de forma ni de estilo de línea.

| Elemento | Depende de | Etiqueta en el diagrama |
| --- | --- | --- |
| Acceso temporal del tutor y R17–R19, R117 | Se conserva pendiente de P-31, pues D-34 sustituyó a PRN-12 | pendiente · P-31 |
| Lista de valores de sexo (Paciente) | P-09 | pendiente · P-09 |
| Forma de Bloque de horario; Ausencia del doctor y R04 | PRN-07; P-03 | propuesta · PRN-07 (P-03) |
| Congelamiento de especialidad, consultorio, política y precio en Cita (R08–R10) | PRN-05 | propuesta · PRN-05 |
| Cuenta de usuario con exactamente un Rol (R35) | P-02 | pendiente · P-02 |
| piso de Consultorio | Propuesto en el diccionario | propuesta |
| Evento del proveedor de pago; referencia del proveedor (Línea de captura) | PRN-04/PRN-09; P-01, P-05 | propuesta · PRN-09 (P-01) |
| Solicitud de reembolso (ejecución y responsable de excepciones) | P-07 | pendiente · P-07 |
| Cancelación de Reserva de servicios (bandas por servicio o por reserva, cancelación parcial); R30 | P-22 | pendiente · P-22 |
| Existencia (Medicamento); Movimiento de inventario y R104–R106 | PRN-03; P-08 | propuesta · PRN-03 (P-08) |
| Alergias y Padecimientos previos como versiones vinculadas | D-24 (confirmado) con PRN-14 | propuesta · PRN-14 solo en la anotación de corrección |
| Adenda de consulta y R47–R48 | PRN-14; P-12 | propuesta · PRN-14 (P-12) |
| Corrección de Receta (R52) y sustituida | PRN-14 | propuesta · PRN-14 |
| peso y estatura en Consulta | IQ-04 | pendiente · IQ-04 |
| mensaje del proveedor (Intento de envío de receta) | P-25 | pendiente · P-25 |
| Habilitación de técnico y R122–R126; cómo se registran el inicio y el fin del técnico | P-21 | pendiente · P-21 |
| Consultorio programado (R79) | PRN-18; P-24 | propuesta · PRN-18 (P-24) |
| requiere programación (Servicio) | P-24 | pendiente · P-24 |
| vence en, cancelación y expiración de Orden de pago; cancelación de Orden de servicio | PRN-16; P-19 | propuesta · PRN-16 (P-19) |
| Reversión de Incidencia de venta | P-07 | pendiente · P-07 |
| Turno en Cita y en Solicitud de servicio (R110, R137) | Propuesta de modelado; un servicio diurno que abarque dos turnos es P-24 | propuesta |
| estado del caso, Caso de seguimiento de consulta, R113 y R116 | P-28 | pendiente · P-28 |
| Tutor, Vínculo de tutela, R127–R132 y R141 | P-31 | pendiente · P-31 |
| estatura y peso autorreportados (Paciente); origen de Alergias | P-32 | pendiente · P-32 |
| Registro de llegada y R138–R141 | P-33 | pendiente · P-33 |
| Resultado de servicio (plantilla, versiones) y R142–R143 | P-30 | pendiente · P-30 |
| clase de dispensación, Requiere receta y antibiótico (Medicamento); Verificación de receta, R144 y R145 | docs/12; P-08; IQ-12 | propuesta · docs/12 (P-08) |
| Efecto de una Solicitud de anulación de venta aprobada | P-07 | pendiente · P-07 |

### Inconsistencias encontradas al preparar este brief

Se registran aquí para el equipo; no se cambió nada en los documentos propietarios, en las tablas generadas ni en el artefacto en pata de gallo.

| # | Hallazgo | Efecto en este brief | Quién lo resuelve |
| --- | --- | --- | --- |
| I-1 | `cancellation_request.appointment_id` es único solo donde `state = pending` (una unicidad filtrada), así que según la decisión G-1 su extremo de hija debería ser cero o más; `scripts/er_relationships.py` trata ese filtro como unicidad de una sola columna, y la tabla generada, el brief lógico y el artefacto en pata de gallo muestran cero o uno | R14 se dibuja 1:N, conforme al texto del diccionario "a lo sumo una solicitud pendiente por cita" | `../07-data-model.md` y el script, por el equipo |
| I-2 | `prescription.supersedes_prescription_id` no tiene restricción de unicidad, pero la tabla generada da extremos cero o uno a toda autorreferencia | R52 se dibuja 1:1 como en el modelo lógico, con la nota | Equipo, junto con PRN-14 |
| I-3 | El diccionario todavía describe las filas de `specialty_service` como propuestas "hasta que el equipo apruebe el catálogo (PRN-15; P-20)", mientras que PRN-15 está sustituida y D-26 resolvió P-20 al adoptar el catálogo | R56 no lleva etiqueta de propuesta; su fundamento es D-25/D-26 | `../07-data-model.md` |
| I-4 | El brief lógico en español rotula `medical_record` como "Expediente clínico" en su lista de entidades y como "Historial médico" en su correspondencia de atributos | Este brief usa "Expediente clínico" en todo | Espejo en español del brief lógico |

Estado al 2026-10-21: I-1 queda resuelta por la regla G-1 corregida en `scripts/er_relationships.py`, así que la tabla generada, el brief lógico y este brief coinciden en que `cancellation_request.appointment_id` es cero o más; I-3 queda resuelta en `../07-data-model.md`, que ahora cita D-26 para `specialty_service`; I-4 queda resuelta en el brief lógico en español, que ahora usa "Expediente clínico" en todo; I-2 sigue abierta junto con PRN-14.

### Decisiones de modelado que requieren confirmación del equipo o de la profesora

| # | Decisión tomada en este brief | Alternativa |
| --- | --- | --- |
| U-1 | Las alergias y los padecimientos previos son atributos multivaluados compuestos; su doctor autor y su vínculo de corrección permanecen en las filas lógicas y aparecen como anotación (T3) | Entidades débiles o regulares "Alergia" y "Padecimiento previo", que conservarían como rombos las relaciones con el doctor y de corrección, pero no mostrarían ningún atributo multivaluado |
| U-2 | Doctor y Técnico son entidades regulares en relaciones uno a uno con Empleado (T6) | Especialización (EER, fuera de Chen clásico) o entidades débiles sin clave parcial |
| U-3 | El lado dueño de cada entidad débil, y Línea de captura en R22, tiene participación parcial, como en el modelo lógico, aunque un monto positivo implica al menos una partida | Participación total del lado dueño, que sería un mínimo nuevo no establecido en el diccionario |
| U-4 | R14 es uno a muchos (I-1, resuelta el 2026-10-21: la tabla generada coincide) | Ninguna desde la corrección |
| U-5 | R52 es uno a uno (I-2) | Uno a muchos, si se permiten varias correcciones de una misma receta |
| U-6 | Los catálogos fijos (Rol, Estado de cita, Política de cancelación) siguen siendo entidades | Atributos simples de Cuenta de usuario y de Cita, con lo que las bitácoras perderían sus vínculos con el estado anterior y el nuevo |
| U-7 | Las agrupaciones compuestas además de Nombre completo (Vigencia, Cancelación, Resolución, Servicio personalizado, Pago, Cumplimiento, Revisión, Término, Elección del paciente, Decisión, Verificación de receta) son agrupaciones de presentación de columnas existentes | Atributos simples |
| U-8 | Los totales guardados y los instantes calculados son atributos derivados (T8) | Atributos guardados simples, como documentos congelados |
| U-9 | Las reglas de o exclusivo y la unicidad filtrada son anotaciones (T10) | No mostrarlas |
| U-10 | Cada llave foránea de actor y de copia hacia Cuenta de usuario y hacia los catálogos sigue siendo una relación separada (R03, R05, R12, …) | Agruparlas en menos relaciones genéricas, lo que rompería la trazabilidad |
| U-11 | Intento de envío de receta y Resultado de servicio son entidades débiles cuyo número de secuencia (`attempt_number`, `version_number`) es la clave parcial (T5) | Entidades regulares con identificador propio |
| U-12 | Vínculo de tutela y Habilitación de técnico son entidades asociativas, no relaciones muchos a muchos, porque las cuentas que las crean y las terminan son relaciones propias | Rombos muchos a muchos con atributos, que perderían R125, R126, R131 y R132 |

## Estilo y notación

- Solo notación clásica de Chen. Entidad: rectángulo con la etiqueta en español en negritas y, debajo, el nombre canónico de la tabla en tamaño pequeño y tipografía monoespaciada. Entidad débil: rectángulo doble. Relación: rombo con la frase verbal en español y, debajo, su número (`R01`) en tamaño pequeño. Relación identificadora: rombo doble.
- Atributo: elipse unida a su entidad o relación con una línea simple. Identificador: texto subrayado. Clave parcial de una entidad débil: subrayado punteado. Atributo compuesto: elipse unida a las elipses de sus componentes. Atributo multivaluado: elipse doble (con las elipses de sus componentes cuando es compuesto). Atributo derivado: elipse punteada; cuando el modelo lógico guarda una copia congelada, una nota pequeña "se guarda congelado".
- Participación: línea doble entre un rombo y una entidad cuya participación es total; línea sencilla cuando es parcial. Cardinalidad: `1`, `N` o `M` escrita junto a cada línea, en el extremo de la entidad; cada línea de cada rombo lleva etiqueta. Relación recursiva: las dos líneas llevan sus nombres de papel ("corrige", "es corregida por").
- Anotaciones (reglas de o exclusivo, unicidad filtrada, copias congeladas, la nota del autor de las alergias): texto gris breve junto al elemento al que se refieren, nunca dentro de una figura.
- Etiquetas de propuesta y de pregunta abierta: texto pequeño "propuesta · PRN-xx (P-xx)" o "pendiente · P-xx" junto al elemento; los elementos confirmados y de la fuente no llevan etiqueta.
- Referencia de contexto: rectángulo con relleno gris claro, solo el nombre de la entidad, sin atributos, y una insignia pequeña "ref. panel N"; una entidad débil referida como contexto sigue siendo un rectángulo doble. Una referencia puede repetirse dentro de un panel para que las líneas sean cortas; cada entidad propia aparece una sola vez por panel.
- Prohibido: tablas de base de datos, cajas con forma de tabla, listas de columnas, marcas PK/FK/UK, pata de gallo u otros símbolos en los extremos de línea, flechas y nombres de columnas de llave foránea como etiquetas.
- Simbología en cada panel, en español: rectángulo, rectángulo doble, rombo, rombo doble, elipse, subrayado, subrayado punteado, compuesto, elipse doble, elipse punteada, línea doble, línea sencilla, `1`/`N`/`M`, referencia de contexto, etiquetas de propuesta y de pendiente.
- Monocromático o con un solo acento neutro; sin íconos, degradados ni sombras.

## Formato

- Artefacto: un lienzo de Claude Design con ocho tableros llamados exactamente `er-conceptual-chen-es` (índice), `er-chen-scheduling-es`, `er-chen-online-payments-es`, `er-chen-people-access-es`, `er-chen-clinical-es`, `er-chen-catalogs-audit-es`, `er-chen-service-fulfillment-es` y `er-chen-orders-sales-es`. Los títulos visibles de los tableros están en español: "Índice del modelo conceptual (notación de Chen)", "Panel 1. Agenda y citas", "Panel 2. Pagos en línea", "Panel 3. Personas y acceso", "Panel 4. Expediente, consulta y receta", "Panel 5. Catálogos y bitácoras", "Panel 6. Solicitudes de servicio y su cumplimiento", "Panel 7. Órdenes de pago y ventas".
- Idioma: español en cada título, entidad, atributo, relación, simbología, nota y etiqueta; los nombres canónicos de tablas, los números de relación y los identificadores del proyecto aparecen solo como referencias secundarias pequeñas.
- Tamaño: cada panel de a lo sumo unos 2800 × 1900 px CSS al 100 % (una página doble carta horizontal al imprimir); el índice de unos 2400 × 1600. Si un panel no puede cumplir las reglas de legibilidad con ese tamaño, se divide en dos tableros con los sufijos `-a` y `-b`, y el Resultado registra la división. Se permiten más tableros (`-c`, `-d`) para las relaciones agregadas el 2026-10-21 (R110–R148); cada relación queda en exactamente un tablero.
- Legibilidad al 100 %: texto de atributos y anotaciones de al menos 13 px, etiquetas de relación de al menos 14 px, títulos de entidad de al menos 16 px, títulos de panel de al menos 28 px; ningún texto se superpone a una línea, figura u otro texto; ninguna línea atraviesa una figura; nada recortado.
- Exportaciones: ninguna se importa al repositorio salvo que el equipo acepte el artefacto; una exportación aceptada va a `design/er-conceptual-chen/`.

## Restricciones

- Dibujar exactamente las entidades, atributos, relaciones, cardinalidades, participaciones, anotaciones y etiquetas de este brief; no agregar, quitar, renombrar, fusionar ni reinterpretar nada.
- Cada una de las 148 relaciones se dibuja exactamente una vez en los siete paneles, con sus dos etiquetas de cardinalidad y sus dos líneas de participación; cada una de las 52 entidades se dibuja con atributos exactamente una vez, en su panel propio.
- Entidades débiles y relaciones identificadoras solo donde este brief lo indica (siete de cada una).
- Las propuestas y las preguntas abiertas conservan sus etiquetas; nada etiquetado se muestra como decidido y nada se presenta como implementado.
- El artefacto en pata de gallo de [`er-logical-model.md`](er-logical-model.md) no se abre para edición, no se modifica ni se reutiliza como esta salida.

## Instrucciones para Claude Design

Entrada: solo este brief en español. Prompt: crea un lienzo nuevo en español, independiente del artefacto lógico en pata de gallo, con los ocho tableros nombrados arriba; dibuja cada panel en notación clásica de Chen a partir de su tabla de relaciones y de las tablas de entidades y atributos de este brief, con las entidades propias y todos sus atributos listados, las referencias de contexto solo con su nombre, cada rombo con su frase verbal en español, su número, sus dos etiquetas de cardinalidad y la línea de participación de cada lado; dibuja las siete entidades débiles y sus relaciones identificadoras solo como se listan; marca los atributos compuestos, multivaluados, derivados, identificadores y de clave parcial con la notación especificada; agrega las anotaciones y las etiquetas de propuesta y de pendiente; arma el índice con el mapa de paneles, el mapa de referencias de contexto, la simbología, los totales y las transformaciones; no dibujes tablas, listas de columnas, marcas de llave ni símbolos de pata de gallo; no agregues, no quites ni renombres nada; registra cualquier inconsistencia encontrada como una nota en el lienzo.

## Lista de aceptación

- [ ] Ocho tableros (o las divisiones `-a`/`-b` registradas) con los nombres exactos, creados a partir del brief en español y totalmente en español salvo las referencias canónicas pequeñas.
- [ ] Notación de Chen usada de forma consistente en todos los paneles; ninguna entidad se dibuja como tabla de base de datos y no aparece ninguna lista de columnas, marca PK/FK/UK, símbolo de pata de gallo ni nombre de llave foránea.
- [ ] Cada rombo tiene su frase verbal en español; 148 relaciones en total, cada una exactamente una vez.
- [ ] Cada relación muestra una etiqueta de cardinalidad y una línea de participación en ambos lados, conforme a las tablas de panel.
- [ ] Los atributos identificador, de clave parcial, compuestos, multivaluados y derivados usan la notación especificada; Edad es derivada y la edad de la receta no lo es.
- [ ] Exactamente siete entidades débiles y siete relaciones identificadoras, las listadas.
- [ ] Etiquetas de propuesta y de pendiente como se listan; los elementos confirmados sin etiqueta.
- [ ] Cada entidad, atributo y relación se rastrea hasta `../07-data-model.md` mediante las tablas de este brief.
- [ ] Referencias de contexto marcadas visiblemente como referencias a la misma entidad, con su panel propio.
- [ ] Reglas de legibilidad cumplidas al 100 %; cada panel legible en una página del PDF de entrega en español (se comprueba cuando exista el PDF).
- [ ] El artefacto en pata de gallo `er-logical-model-es` no cambió.
- [ ] Revisado visual y semánticamente por el equipo (pendiente; un artefacto es candidato a revisión hasta entonces), incluidas U-1 a U-12 y la I-2 abierta.

## Resultado

2026-10-21, candidato a revisión: artefacto de Claude Design "Modelo entidad-relación conceptual (notación de Chen)", https://claude.ai/artifact/DbKEPy3FzTgd9cSeXivh2M (identificador de versión 1792609234-6fea), creado desde la sesión de Claude Code con el tipo Design de la herramienta Artifact y solo este brief en español como entrada. En esta sesión "Claude Design" es el tipo de artefacto Design, que Claude organizó a partir del brief. Idioma: español; los nombres canónicos de tablas y los números R01–R109 aparecen solo como referencias secundarias pequeñas; no existe artefacto en inglés. Es un lienzo nuevo, independiente del artefacto en pata de gallo de [`er-logical-model.md`](er-logical-model.md), cuyo índice del lienzo se leyó para seguir sus convenciones de nombres y no se modificó (versión en vivo 1792522596-166e al leerlo).

Tableros (17): el índice `er-conceptual-chen-es` (archivo `Main`), el componente de simbología `Simbologia`, importado en cada panel, y 15 tableros de panel. Todos los paneles salvo el 3 rebasaban las reglas de legibilidad en 2800 × 1900, así que se dividieron: `er-chen-scheduling-es-a` (R01–R13) y `-b` (R14–R19); `er-chen-online-payments-es-a` (R20–R24, R33, R34) y `-b` (R25–R32); `er-chen-people-access-es` (R35–R42); `er-chen-clinical-es-a` (R43–R50) y `-b` (R51–R55); `er-chen-catalogs-audit-es-a` (R56), `-b` (R57–R68) y `-c` (R69–R70); `er-chen-service-fulfillment-es-a` (R72, R74–R81), `-b` (R71, R73, R82, R83) y `-c` (R84–R89); `er-chen-orders-sales-es-a` (R90–R96) y `-b` (R97–R109). Los tamaños de tablero van de 2000 × 1400 a 2800 × 1900 px. Desviaciones respecto de la sección Formato: los paneles 5 y 6 necesitaron un tercer tablero (`-c`), que la regla de división no preveía; tras la división, R73 se dibuja con Orden de servicio (6b) y R99 con Venta (7b), según la regla del panel propio; cinco etiquetas de relación largas (R40, R57, R58, R59, R75) usan 13 px en lugar de 14 px; las referencias canónicas y los números R usan 12 px.

Comprobado por comparación de texto de las fuentes de los tableros con este brief: cada una de las 42 entidades se dibuja una vez con sus atributos en su tablero propio; cada una de las 109 relaciones se dibuja una vez con la etiqueta en español del brief (sin discrepancias); exactamente cinco rectángulos dobles y cinco rombos dobles; cada referencia de contexto nombra su tablero propio correcto. Comprobado geométricamente a partir de las fuentes con un script en el área temporal, sin renderizar: ninguna figura se superpone a otra ni a la simbología, y ninguna línea atraviesa una figura distinta de sus dos extremos. No se inspeccionó visualmente en un navegador.

Decisiones de dibujo dentro de la notación: las líneas van de centro a centro por debajo de las figuras; las etiquetas de cardinalidad se colocan sobre cada línea justo fuera de la entidad; la relación recursiva R52 usa dos líneas separadas con los nombres de papel "corrige" y "es corregida por"; los atributos derivados que el modelo lógico guarda llevan "se guarda congelado" ("se guarda" para el estado de la Línea de captura, "se guarda (caché)" para Existencia); la edad en la Receta se marca "guardada, no derivada".

Inconsistencias: I-1 a I-4 de arriba; el dibujo no encontró otras nuevas. Estado: candidato a revisión, no aceptado; la revisión visual y semántica del equipo está pendiente, incluidas U-1 a U-10 e I-1 a I-4; la legibilidad dentro del PDF de entrega no se ha comprobado; ninguna exportación importada. El artefacto es privado hasta que se comparta desde su menú Share.

2026-10-21, más tarde el mismo día, desactualizado (no se volvió a encargar): después de producir el artefacto anterior, el texto de este brief se actualizó para D-32–D-41: 10 tipos de entidad nuevos (52 en total, 7 débiles), relaciones R110–R148 (148 en total, 7 identificadoras), cambios en R36 y R81, Acceso temporal del tutor renombrado y reetiquetado, atributos compuestos y derivados ampliados, e I-1, I-3 e I-4 resueltas. El artefacto https://claude.ai/artifact/DbKEPy3FzTgd9cSeXivh2M (versión 1792609234-6fea) es anterior a estos cambios y ya no coincide con este brief. Volver a encargarlo a partir del brief en español actualizado está pendiente y no se hizo en esta actualización; no se creó ni se editó ningún artefacto. Estado: desactualizado; no aceptado; ninguna exportación importada.
