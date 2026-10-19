# Modelo de datos y diccionario de datos

Estado: borrador v0.4, 2026-10-18. Fuente canónica del diccionario de datos (el libro de Excel se genera a partir de la sección "Diccionario de datos" con `../scripts/data_dictionary_xlsx.py`), del modelo lógico entidad-relación y de las notas de normalización. Las entidades provienen de S1 (`06-source-requirements.md`); las formas marcadas "(propuesto)" provienen de `../plans/2026-10-16-project-plan.md` a través de PRN-07–PRN-14 y no están aprobadas; las cláusulas marcadas "(D-24)" siguen las correcciones de revisión registradas en `00-context.md`; las cláusulas marcadas "(D-27)" y "(D-28)" siguen las decisiones sobre identificadores de inicio de sesión y cuentas de cajero del 2026-10-18; las tablas y cláusulas marcadas "(D-25)" siguen el flujo de consulta decidido el 2026-10-17 (orden de servicios y orden de pago pendiente); las marcadas "(D-26)" siguen las decisiones sobre servicios adicionales de la misma fecha (medicamentos recetados opcionales, pago antes o después de la realización, selección de servicios en línea, reserva de solo servicios, historial de realización, catálogo); D-30 y D-31 definen el autoguardado de consulta, la creación de la receta definitiva y su entrega por correo después de confirmar la transacción. Nada de lo descrito aquí está implementado; el esquema SQL se derivará de este documento en un hito posterior.

## 1. Estado y convenciones

- Nombres: `snake_case` en inglés; nombres de tabla en singular; llave sustituta `<table>_id`; `created_at` para el instante de inserción; columnas de actor `actor_account_id` (nulable) con `actor_kind`, cuyos valores incluyen `system` para procesos e integraciones (propuesto).
- Tipos: los instantes son `datetime2(3)` en UTC con `SYSUTCDATETIME()` como reloj; las fechas de calendario son `date`; las horas locales recurrentes son `time(0)`; el dinero es `decimal(12,2)` en MXN; el texto libre es `nvarchar`; los códigos son `varchar` (propuesto).
- Catálogos fijos: los siete estados de cita conservan la numeración de la fuente (RN-09); los cinco roles siguen D-01.
- Identificadores de inicio de sesión (D-27): los pacientes inician sesión con `user_account.login_email`; el personal inicia sesión con `user_account.institutional_login_id`, construido por el sistema a partir del prefijo del rol en `role.login_prefix`, el código de especialidad del doctor al emitirlo en `specialty.institutional_code` y una secuencia de SQL Server por rol (sección 7). Las llaves internas nunca cambian y son los únicos valores usados en relaciones y registros de bitácora.
- Dinero: los derechos de devolución se redondean a dos decimales con empates alejándose de cero; cada medicamento tiene una unidad vendible explícita compartida por existencias y ventas (D-24). Los precios de catálogo (consulta, servicio, medicamento) son estrictamente positivos, de modo que toda línea de captura tiene un monto por pagar y no existen conceptos gratuitos en esta versión (propuesto); los totales, derechos y reembolsos pueden ser cero.
- Hora del pago: la hora de pago verificada por el proveedor y las horas de recepción y verificación del sistema son columnas separadas; la verificación del plazo es inclusiva (D-24).
- Congelación: una cita guarda la especialidad, el consultorio, el precio, la política, el inicio y el fin que aplicaban al agendarla (PRN-05); una receta emitida guarda los datos del doctor y del paciente tal como se imprimieron (PRN-14).
- Formato del diccionario: un encabezado `### table_name` por tabla, un párrafo con su propósito y después una tabla con exactamente las columnas Columna, Tipo, Nulo, Predeterminado, Clave, Restricciones y Descripción. `Nulo` es `sí` o `no`; `Clave` es `PK`, `FK → tabla.columna` o vacío. El exportador rechaza cualquier desviación.

## 2. Inventario de entidades

Leyenda de la base: S1 = entidad exigida por la fuente; S1\* = entidad de la fuente cuya forma sigue una propuesta; P = tabla que existe solo por una propuesta. El conteo es de 45 tablas; es un punto de partida, no un compromiso.

| Grupo | Tabla | Propósito | Base |
| --- | --- | --- | --- |
| Acceso | `role` | Cinco roles fijos con el prefijo de inicio de sesión de los roles de personal | D-01; D-27; exención de conteo de filas (IQ-06) |
| Acceso | `user_account` | Identidad de inicio de sesión con un rol: correo registrado para pacientes, identificador institucional generado por el sistema para el personal, hash de contraseña, estado activo con instantes de desactivación y reactivación | Módulo de login de S1; D-27; un rol por cuenta propuesto (P-02) |
| Personas | `employee` | Número de empleado, fecha de ingreso, nombre estructurado, CURP, contacto, cuenta que lo registró, bandera de activo | S1 |
| Personas | `doctor` | Extensión uno a uno de employee: cédula profesional, especialidad actual y la especialidad congelada al emitir el identificador institucional | S1; RN-12/RN-13; D-27 |
| Personas | `patient` | Nombre estructurado, fecha de nacimiento, sexo, CURP, datos de contacto, cuenta opcional, adulto responsable para menores | S1\*; PRN-12 (P-09) |
| Catálogo | `specialty` | Nombre, código institucional de tres letras, precio de consulta vigente, bandera de activo | S1; RN-18/RN-19; D-27 |
| Catálogo | `consultation_room` | Código, nombre y piso del consultorio | S1 |
| Catálogo | `service` | Servicios adicionales con descripción, precio, alcance (general o de especialidad), disponibilidad en línea, banderas de programación y de pago previo, requisito de receta y el marcador del servicio simple personalizado | S1; RN-18; D-25; D-26; RN-37/RN-38 |
| Catálogo | `specialty_service` | Enlace candidato entre una especialidad y los servicios que sus doctores pueden indicar en una consulta | P; D-25; PRN-15 (P-20) |
| Catálogo | `medication` | Nombre, presentación, unidad vendible explícita, precio unitario, saldo de existencias en caché | S1\*; unidad vendible D-24; saldo de existencias propuesto (P-08) |
| Agenda | `schedule_block` | Bloque semanal de jornada: doctor, día, inicio y fin locales, consultorio, fechas de vigencia | Jornada de S1\*; PRN-07 (P-03) |
| Agenda | `doctor_unavailability` | Intervalos con fechas en que un doctor no está disponible | P; PRN-07 |
| Agenda | `appointment_status` | Siete estados fijos | S1; RN-09; exención (IQ-06) |
| Agenda | `cancellation_policy` | Umbrales y porcentajes de devolución versionados y congelados en las citas | PRN-05; exención (IQ-06) |
| Agenda | `appointment` | Folio, paciente, doctor, especialidad/consultorio/precio/política congelados, inicio y fin en UTC, estado, plazo de pago, datos de cancelación | S1\*; RN-01–RN-09; PRN-07/PRN-13 |
| Agenda | `cancellation_request` | Solicitud de cancelación del doctor con la decisión de recepción | S1\*; RN-08 |
| Agendamiento | `service_booking` | Reserva de solo servicios en línea: folio, paciente, estado, plazo de pago cuando P-22 lo decida | D-26; RF-21 (P-22) |
| Pagos | `payment_reference` | Línea de captura por cita, con o sin servicios agregados, o por reserva de solo servicios: referencia, suma de sus partidas, instantes de emisión y vencimiento, estado | Pago de S1\*; D-04; D-26; PRN-09 (P-01) |
| Pagos | `payment_reference_item` | Partidas de una referencia: el costo de la consulta y cada servicio cobrado en línea, con montos congelados; un servicio aparece a lo sumo en una referencia | D-26; RN-33/RN-35 |
| Pagos | `payment_provider_event` | Notificaciones crudas del proveedor con clave de deduplicación, hora de pago del proveedor, horas de recepción y verificación del sistema, resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero | P; D-24; PRN-04/PRN-09 (P-01/P-05) |
| Pagos | `online_payment` | Pago en línea verificado de una referencia: monto, identificador de transacción del proveedor, horas del proveedor y de verificación; marca la cita o la reserva como pagada y sus servicios como prepagados | S1\*; D-26; PRN-04 |
| Pagos | `refund_request` | Monto del derecho, clave de operación, estado de procesamiento, evidencia, para una cita o una reserva de solo servicios | P; RN-07/RN-08 (P-07); reservas de servicios P-22 |
| Pagos | `guardian_access_grant` | Acceso con límite de tiempo para un adulto responsable verificado a la línea de captura y al estado de pago/reembolso de una cita, con vencimiento y reemisión tras verificar el contacto | D-24, solo si se adopta PRN-12 (P-09) |
| Clínico | `medical_record` | Uno por paciente: tipo de sangre y marcador de estado de alergias | S1\* |
| Clínico | `patient_allergy` | Alergias multivaluadas como versiones vinculadas con autor, instante, estado inactivo, motivo y la versión que corrigen | S1\*; D-24; PRN-14 |
| Clínico | `patient_condition` | Padecimientos previos multivaluados, mismo patrón versionado | S1\*; D-24; PRN-14 |
| Clínico | `consultation` | Consulta en progreso con autoguardado por cita, con verificación de identidad, hora de guardado y token de concurrencia; encuentro clínico congelado tras el cierre | S1\*; D-30; RF-11/RF-16 (IQ-04) |
| Clínico | `consultation_addendum` | Correcciones razonadas y vinculadas después del cierre | D-24; PRN-14 (P-12) |
| Clínico | `consultation_prescription_entry` | Entradas de medicamento e indicaciones autoguardadas en la consulta en progreso; copiadas a la receta definitiva al cerrar | D-30; RF-11/RF-12 |
| Clínico | `prescription` | Documento definitivo creado al cerrar explícitamente con folio, instante de emisión y textos congelados de doctor, paciente y clínica; enlace a la receta sustituida | S1\*; D-30; RF-12; PRN-14 |
| Clínico | `prescription_item` | Medicamentos multivaluados: texto congelado, referencia opcional al catálogo, indicaciones | S1\* |
| Clínico | `prescription_email_delivery` | Entrega posterior a la transacción de un PDF de la receta definitiva al correo registrado del paciente, con destinatario congelado y estado pendiente/enviada/fallida | D-31; RF-12/RN-46 |
| Clínico | `service_order` | Encabezado de los servicios solicitados o realizados durante una consulta; borrador hasta el cierre, después emitida; sus líneas son filas de `service_request` | D-25; D-26; RN-29 |
| Servicios | `service_request` | Un servicio solicitado o realizado de cualquier origen: consulta, cita o reserva de servicios relacionada, nombre y precio congelados, momento del pago, canal y estado, programación, estado de realización, quien lo realizó, horas reales, ubicación, descripción del servicio personalizado | D-26; RN-32/RN-33/RN-36/RN-37/RN-39; PRN-17/PRN-18 (P-21/P-24) |
| Servicios | `service_request_log` | Historial de solo inserción de eventos de solicitud, pago, realización y corrección con actor, motivo y hora | D-26; RN-17/RN-39 |
| Servicios | `service_payment_incident` | Servicio realizado sin pagar: monto adeudado, quién lo registró y por qué, revisión del administrador, venta que lo liquida | D-26; RN-32 |
| Ventas | `payment_order` | Orden de pago pendiente emitida al cierre de la consulta para caja: folio, paciente, estado, total congelado, vigencia; sin contenido clínico | D-25; RN-30/RN-31; PRN-16 (P-18/P-19) |
| Ventas | `payment_order_item` | Exactamente un servicio o un medicamento por línea con cantidad, precio congelado, bandera de obligatoria u opcional y la solicitud de servicio o renglón de receta del que proviene | D-25; D-26; RN-32/RN-34 |
| Ventas | `sale` | Cajero, paciente registrado o cliente ocasional con nombre, orden de pago pendiente opcional que cobra, estado borrador o finalizada, instante, folio del ticket | S1; RN-16/RN-22; estado borrador D-24; enlace a la orden D-25 |
| Ventas | `sale_line` | Exactamente un medicamento o un servicio, cantidad, precio unitario congelado y la solicitud de servicio que paga cuando es un servicio | S1; D-26; RN-33 |
| Ventas | `stock_movement` | Entradas, descuentos y ajustes inmutables en la unidad vendible, que concilian el saldo en caché | P; D-24; PRN-03 (P-08) |
| Ventas | `sale_incident` | Error registrado sobre una venta finalizada con motivo, cajero y resultado de la revisión del administrador; sin cambio de dinero ni existencias | D-24; flujo de reversión P-07 |
| Bitácoras | `appointment_status_log` | Campos de la fuente más estado anterior y nuevo, actor, motivo | S1; RN-17 |
| Bitácoras | `consultation_history_log` | Campos de la fuente, incluida la IP opcional y la referencia opaca de la receta | S1; RN-17; RN-14 |
| Bitácoras | `account_event_log` | Eventos de cuenta de solo inserción: creación, emisión del identificador, desactivación, reactivación, cambios de rol y de especialidad, ediciones rechazadas del identificador, intentos de inicio de sesión, con la llave interna de la cuenta | D-27; RN-17/RN-44 |

## 3. Modelo lógico entidad-relación

<!-- er-relationships:start -->
Generado por `../scripts/er_relationships.py` a partir del diccionario de abajo; editar el diccionario, no estas tablas. Es el contenido semántico del diagrama entidad-relación en pata de gallo, que se encarga a Claude Design a partir del brief en español y que el repositorio no dibuja. Extremos de pata de gallo: `||` exactamente uno, `|o`/`o|` cero o uno, `o{` cero o más. El extremo del padre es opcional (`|o`) cuando la llave foránea acepta nulos; el extremo de la hija es cero o uno cuando la columna de llave foránea es la llave primaria o tiene una restricción de unicidad de una sola columna que aplica a todas las filas; una columna que es única solo junto con otras columnas, o solo para algunas filas (filtrada), da cero o más, igual que cualquier otra llave foránea (decisión G-1, 2026-10-19). Cada relación aparece una sola vez, en el panel cuyas tablas propias incluyen a la hija; las tablas propias muestran sus atributos (columnas, PK, FK y UK como en el diccionario) y las tablas de contexto se repiten sin atributos. Los atributos compuestos y multivaluados aparecen como columnas y tablas hijas; ver la correspondencia en la sección 4.

### Panel 1: agenda y pagos en línea

Tablas propias (con atributos): `schedule_block`, `doctor_unavailability`, `appointment_status`, `cancellation_policy`, `appointment`, `cancellation_request`, `service_booking`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request`, `guardian_access_grant`.

Tablas de contexto (sin atributos): `doctor`, `consultation_room`, `user_account`, `patient`, `specialty`, `service_request`.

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
| 10 | `cancellation_policy` | `appointment` | `cancellation_policy_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `appointment_status` | `appointment` | `appointment_status_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `user_account` | `appointment` | `booked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `user_account` | `appointment` | `canceled_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 14 | `appointment` | `cancellation_request` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 15 | `doctor` | `cancellation_request` | `requested_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `user_account` | `cancellation_request` | `decided_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `appointment` | `payment_reference` | `appointment_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 18 | `service_booking` | `payment_reference` | `service_booking_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 19 | `payment_reference` | `payment_reference_item` | `payment_reference_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 20 | `appointment` | `payment_reference_item` | `appointment_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 21 | `service_request` | `payment_reference_item` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 22 | `payment_reference` | `payment_provider_event` | `payment_reference_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 23 | `user_account` | `payment_provider_event` | `resolved_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 24 | `payment_reference` | `online_payment` | `payment_reference_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 25 | `payment_provider_event` | `online_payment` | `payment_provider_event_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 26 | `appointment` | `refund_request` | `appointment_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 27 | `service_booking` | `refund_request` | `service_booking_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 28 | `online_payment` | `refund_request` | `online_payment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 29 | `user_account` | `refund_request` | `created_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 30 | `appointment` | `guardian_access_grant` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 31 | `patient` | `guardian_access_grant` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 32 | `user_account` | `guardian_access_grant` | `issued_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 33 | `patient` | `service_booking` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 34 | `user_account` | `service_booking` | `booked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |

### Panel 2: personas y registros clínicos

Tablas propias (con atributos): `role`, `user_account`, `employee`, `doctor`, `patient`, `medical_record`, `patient_allergy`, `patient_condition`, `consultation`, `consultation_addendum`, `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`.

Tablas de contexto (sin atributos): `specialty`, `appointment`, `medication`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `role` | `user_account` | `role_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `user_account` | `employee` | `user_account_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 3 | `user_account` | `employee` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 4 | `employee` | `doctor` | `doctor_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 5 | `specialty` | `doctor` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `specialty` | `doctor` | `identifier_specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `user_account` | `patient` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 8 | `user_account` | `patient` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 9 | `patient` | `medical_record` | `patient_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 10 | `medical_record` | `patient_allergy` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `doctor` | `patient_allergy` | `recorded_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `patient_allergy` | `patient_allergy` | `supersedes_patient_allergy_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 13 | `medical_record` | `patient_condition` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 14 | `doctor` | `patient_condition` | `recorded_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 15 | `patient_condition` | `patient_condition` | `supersedes_patient_condition_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 16 | `appointment` | `consultation` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 17 | `doctor` | `consultation` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 18 | `medical_record` | `consultation` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 19 | `consultation` | `consultation_addendum` | `consultation_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 20 | `doctor` | `consultation_addendum` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 21 | `consultation` | `consultation_prescription_entry` | `consultation_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 22 | `medication` | `consultation_prescription_entry` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 23 | `consultation` | `prescription` | `consultation_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 24 | `prescription` | `prescription` | `supersedes_prescription_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 25 | `prescription` | `prescription_item` | `prescription_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 26 | `medication` | `prescription_item` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 27 | `prescription` | `prescription_email_delivery` | `prescription_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |

### Panel 3: catálogos y bitácoras

Tablas propias (con atributos): `specialty`, `consultation_room`, `service`, `specialty_service`, `medication`, `appointment_status_log`, `consultation_history_log`, `account_event_log`.

Tablas de contexto (sin atributos): `appointment`, `appointment_status`, `cancellation_policy`, `user_account`, `patient`, `doctor`.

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
| 16 | `user_account` | `account_event_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 4: solicitudes de servicios y realización

Tablas propias (con atributos): `service_order`, `service_request`, `service_request_log`, `service_payment_incident`.

Tablas de contexto (sin atributos): `consultation`, `service`, `appointment`, `service_booking`, `patient`, `user_account`, `consultation_room`, `doctor`, `employee`, `payment_order`, `sale`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `consultation` | `service_order` | `consultation_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 2 | `service` | `service_request` | `service_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `service_order` | `service_request` | `service_order_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 4 | `consultation` | `service_request` | `consultation_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 5 | `appointment` | `service_request` | `appointment_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 6 | `service_booking` | `service_request` | `service_booking_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 7 | `patient` | `service_request` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 8 | `user_account` | `service_request` | `requested_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 9 | `consultation_room` | `service_request` | `scheduled_room_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `doctor` | `service_request` | `performed_by_doctor_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 11 | `employee` | `service_request` | `performed_by_employee_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 12 | `service_request` | `service_request_log` | `service_request_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `user_account` | `service_request_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 14 | `service_request` | `service_payment_incident` | `service_request_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 15 | `payment_order` | `service_payment_incident` | `payment_order_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 16 | `patient` | `service_payment_incident` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `user_account` | `service_payment_incident` | `recorded_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `user_account` | `service_payment_incident` | `reviewed_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 19 | `sale` | `service_payment_incident` | `settled_sale_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 5: órdenes de pago y ventas

Tablas propias (con atributos): `payment_order`, `payment_order_item`, `sale`, `sale_line`, `stock_movement`, `sale_incident`.

Tablas de contexto (sin atributos): `consultation`, `patient`, `service`, `medication`, `service_request`, `prescription_item`, `user_account`.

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
| 10 | `payment_order` | `sale` | `payment_order_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 11 | `sale` | `sale_line` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `medication` | `sale_line` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 13 | `service` | `sale_line` | `service_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 14 | `service_request` | `sale_line` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 15 | `medication` | `stock_movement` | `medication_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `sale_line` | `stock_movement` | `sale_line_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `user_account` | `stock_movement` | `created_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `sale` | `sale_incident` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 19 | `user_account` | `sale_incident` | `reported_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 20 | `user_account` | `sale_incident` | `reviewed_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

Cobertura: 116 llaves foráneas en el diccionario, 116 relaciones listadas en los cinco paneles (34 en er-logical-scheduling-payments, 27 en er-logical-people-clinical, 16 en er-logical-catalogs-audit, 19 en er-logical-service-fulfillment, 20 en er-logical-orders-sales).
<!-- er-relationships:end -->

## 4. Atributos compuestos y multivaluados

El modelo lógico muestra los atributos compuestos como columnas separadas y los multivaluados como tablas hijas, como exige la notación pata de gallo. Esta tabla mantiene visibles los atributos conceptuales para la rúbrica.

| Atributo conceptual | Entidad | Representación en el modelo lógico | Motivo |
| --- | --- | --- | --- |
| Nombre completo (compuesto: nombres, apellido paterno, apellido materno) | Paciente, empleado | Columnas `first_name`, `last_name_paternal`, `last_name_maternal` | Valores atómicos (1FN); nomenclatura mexicana |
| Adulto responsable (compuesto: nombre, parentesco, teléfono) | Paciente | Columnas `guardian_name`, `guardian_relationship`, `guardian_phone` | PRN-12 (P-09) |
| Alergias (multivaluado) | Historial médico | Tabla hija `patient_allergy` | PRN-14; versiones vinculadas, nunca se borran (D-24) |
| Padecimientos previos (multivaluado) | Historial médico | Tabla hija `patient_condition` | PRN-14; versiones vinculadas (D-24) |
| Medicamentos y tratamientos (multivaluado) | Receta | Tabla hija `prescription_item` | Campos de la receta en S1 |
| Edad del paciente (derivado) | Paciente, receta | No se guarda en `patient`; se calcula a partir de `birth_date` en la fecha pertinente; se congela como `patient_age_years` en la receta al emitirla | Los documentos históricos no deben cambiar con el paso del tiempo |
| Peso y estatura (por episodio de atención) | Consulta | Columnas `weight_kg`, `height_cm` en `consultation`; el historial muestra los últimos valores | Reubicación propuesta (IQ-04) |
| Servicios solicitados o realizados (multivaluado) | Consulta, reserva de cita, reserva de solo servicios | Filas de `service_request` con su origen; las filas de la consulta cuelgan del encabezado `service_order` | D-25; D-26; un registro por servicio sea cual sea su origen |
| Artículos por pagar (multivaluado) | Orden de pago pendiente | Tabla hija `payment_order_item`, cada línea apunta a la línea de receta o de orden de servicios de la que proviene | D-25; el cajero lee solo esta tabla y su encabezado (RN-31) |
| Partidas cobradas en línea (multivaluado) | Línea de captura | Tabla hija `payment_reference_item` (costo de la consulta y servicios) | D-26; un servicio se cobra a lo sumo en una referencia (RN-33) |

## 5. Notas de normalización

Toda tabla tiene una llave sustituta de una sola columna, salvo la unicidad compuesta de las tablas de líneas, así que las dependencias parciales (2FN) solo pueden aparecer en ellas; las notas siguientes se concentran en la atomicidad (1FN), las dependencias transitivas (3FN) y la diferencia entre un hecho histórico congelado y la duplicación no controlada.

| Entidad | Llave | Dependencias funcionales notables | 1FN | 2FN | 3FN | Instantánea frente a duplicación |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | paciente → partes del nombre, fecha de nacimiento, sexo, CURP, contacto, campos del adulto responsable | Nombre compuesto dividido en columnas atómicas; alergias y padecimientos movidos a tablas hijas | Llave de una columna | Los campos del adulto responsable dependen solo del paciente; la edad nunca se guarda | Un adulto responsable por menor en esta versión, así que es un grupo de atributos, no un grupo repetitivo |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; ids de las hijas | historial → tipo de sangre, estado de alergias; versión → descripción, autor, hora, estado, versión sustituida | Los grupos repetitivos se volvieron filas | Llaves de una columna | Una descripción no determina nada más | Las versiones vinculadas son historia clínica deliberada (D-24), no duplicación |
| `employee`, `doctor` | `employee_id`; `doctor_id` = `employee_id` | empleado → datos de la persona; doctor → cédula, especialidad | Atómico | Llaves de una columna | El nombre de la especialidad vive en `specialty`; `doctor` solo guarda el id | La extensión uno a uno evita columnas de cédula nulas para quienes no son doctores |
| `role`, `user_account`, `account_event_log` | `role_id`; `user_account_id`; id de bitácora; `login_prefix`, `login_email` e `institutional_login_id` únicos | rol → código, prefijo; cuenta → rol, identificador de inicio de sesión, hash, estado, instantes; evento → tipo, valores, actor, hora | Una columna de identificador por canal, cada una atómica; los eventos son filas | Llaves de una columna | El prefijo del identificador lo determina el rol y su código de especialidad la especialidad del doctor al emitirlo: ambos se copian al identificador al crearlo como hechos de emisión validados una vez, nunca recalculados (D-27) | `institutional_login_id` es una instantánea congelada e inmutable por regla (RN-43); `doctor.identifier_specialty_id` mantiene la especialidad de emisión separada de la `specialty_id` actual; la bitácora de eventos es historial de solo inserción (RN-17) |
| `specialty`, `consultation_room`, `service`, `medication` | ids propios | id → nombre, precio vigente, unidad, bandera de activo | Atómico | Llaves de una columna | Los precios dependen solo del id de catálogo | Valores vigentes; `appointment` y `sale_line` congelan el precio en vigor (PRN-05), un hecho con marca de tiempo y no una dependencia transitiva |
| `schedule_block`, `doctor_unavailability` | ids propios | bloque → doctor, día, horas locales, consultorio, fechas de vigencia | Los descansos son bloques separados, no una lista dentro de una fila | Llaves de una columna | Consultorio referenciado por id | Las fechas de vigencia versionan la jornada sin sobrescribir la historia |
| `appointment` | `appointment_id` | cita → paciente, doctor, espacio, estado, plazo, especialidad, consultorio, precio y política congelados, grupo de cancelación | Atómico; los datos de cancelación son un grupo opcional | Llave de una columna | `specialty_id`, `price` y `cancellation_policy_id` son copias de los hechos en vigor al agendar y dependen de la cita, no de la especialidad actual del doctor | Exigido por PRN-05 y por los campos de la bitácora; `end_at` se deriva de `start_at` y se conserva con un CHECK para indexar |
| `payment_reference`, `payment_reference_item`, `online_payment`, `payment_provider_event`, `service_booking` | ids propios; cita o reserva única en la referencia y referencia única en el pago; `dedup_key` única; `provider_transaction_id` único; (`payment_reference_id`, `line_number`) | referencia → cita o reserva, monto, vigencia, estado; partida → tipo, documento cobrado, monto; evento → carga cruda, tres instantes, resultado de conciliación, resolución | Las partidas son filas; la carga cruda es un solo atributo de texto | Los atributos de la partida dependen de la llave completa (referencia, línea) | El monto de la referencia es igual a la suma de sus partidas y se guarda como el valor impreso congelado; el resultado de conciliación y la resolución dependen del evento | `provider_paid_at`, `received_at` y `verified_at` son hechos distintos (D-24); `online_payment` copia monto y horas del evento verificado como la instantánea que marcó la cita, la reserva y los servicios como pagados (D-26) |
| `refund_request` | `refund_request_id`; `operation_key` única | solicitud → monto, origen, estado, evidencia | Atómico | Llave de una columna | El monto depende de la solicitud, no de la política vigente | El derecho es una instantánea calculada con la regla de redondeo de D-24 |
| `consultation`, `consultation_addendum` | `consultation_id`; `appointment_id` único | consulta → instantes, mediciones, textos | Atómico; las correcciones son filas de adenda | Llaves de una columna | `doctor_id` y `medical_record_id` quedan determinados por la cita y el paciente; se conservan como redundancia controlada protegida por un CHECK o trigger que exige coincidencia | Peso y estatura por consulta (IQ-04) |
| `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery` | id de entrada de trabajo; `prescription_id`; `folio` único; (`prescription_id`, `line_number`); id de entrega con receta única | entrada de consulta → texto del medicamento e indicaciones; receta → instantáneas y textos; renglón definitivo → texto del medicamento e indicaciones; entrega → destinatario y estado de entrega | Las entradas de medicamento y los renglones definitivos son filas; una entrega es una fila | Los atributos de línea dependen de toda su línea de trabajo o definitiva; los atributos de entrega dependen de una receta | Las referencias al catálogo son opcionales; el correo registrado solo se copia a la fila de entrega y no determina la receta | Las entradas de trabajo existen solo mientras la consulta está en progreso; las instantáneas de doctor y paciente son hechos de emisión; el destinatario se congela al cerrar (D-31); la inmutabilidad y la sustitución siguen en PRN-14 |
| `sale`, `sale_line`, `stock_movement`, `sale_incident` | `sale_id`; (`sale_id`, `line_number`); ids de movimiento e incidencia | venta → cajero, comprador, estado, total; línea → artículo, cantidad, precio unitario | Columnas excluyentes (paciente o nombre del cliente; medicamento o servicio) con CHECK | Los atributos de la línea dependen de toda la llave de línea | `total_amount` se deriva de las líneas; se guarda solo al finalizar como el valor congelado del ticket | `unit_price` se congela; `medication.stock_quantity` es un saldo derivado controlado que se concilia contra los movimientos |
| `service_order`, `service_request`, `service_request_log`, `service_payment_incident` | `service_order_id`; `service_request_id`; ids de bitácora e incidencia; `consultation_id` único en la orden; solicitud única en la incidencia | solicitud → servicio, origen, documento relacionado, nombre y precio congelados, momento del pago, tres estados, quien realiza, horas; entrada de bitácora → aspecto, valores, actor, hora | Una fila por unidad de servicio; los tres estados son columnas atómicas separadas (RN-39); el historial son filas, no una lista | Llaves de una columna | Los estados de pago y realización dependen solo de la solicitud; quien realiza lo determina el evento de realización, no el servicio | `service_name_snapshot` y `unit_price` son hechos del momento de la solicitud (RN-33); la bitácora es historial de solo inserción (RN-17); la incidencia congela el monto adeudado (RN-32) |
| `payment_order`, `payment_order_item` | `payment_order_id`; `folio` único; `consultation_id` único; (`payment_order_id`, `line_number`) | orden → paciente, estado, total, instantes; línea → artículo, cantidad, precio unitario, línea de origen | Columnas excluyentes (servicio o medicamento) con CHECK | Los atributos de la línea dependen de toda la llave de línea | `patient_name_snapshot` y `unit_price` son hechos de emisión que dependen de la orden, no de las filas actuales del paciente o del catálogo | Congelados para el documento del cajero (D-25); la venta vuelve a congelar sus propias líneas al cobrar, así que un cambio posterior del catálogo no altera ninguno |
| `appointment_status_log`, `consultation_history_log` | ids de bitácora | entrada → campos instantánea | Atómico | Llaves de una columna | Desnormalizadas deliberadamente según las listas de campos que exige la fuente | Instantáneas de solo inserción; recalcularlas desde las filas actuales cambiaría la historia |

### Vistas y funciones planeadas (nombres propuestos para la segunda evaluación)

Los nombres provienen del plan del proyecto y no están implementados; las definiciones pertenecen a M3. Vistas: `vw_doctor_schedule` (agenda de un doctor a partir de bloques, indisponibilidad y citas), `vw_patient_appointments` (citas de un paciente con estado y estado de pago), `vw_appointment_payment_status` (estado de pago y reembolso para el flujo en línea, nunca otorgada al cajero) y `vw_reception_follow_up_queue` (citas pagadas con fin vencido y sin resultado registrado, D-24). Funciones: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)`, `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)` y `fn_sale_total(sale_id)`; cada función recibe su instante de referencia explícitamente en lugar de leer el reloj.

## 6. Tablas diferidas

No modeladas en este hito porque dependen del stack o de decisiones posteriores: `user_session` (sesiones del servidor), `schema_migration` (registro de versiones aplicadas), `operation_request` (identificadores durables de operación para reintentos). La bitácora de eventos de cuenta que una versión anterior listaba como opcional se agregó el 2026-10-18 como `account_event_log` (D-27). No modeladas en absoluto en esta versión: una tabla de conciliación separada (cubierta por el resultado de conciliación en `payment_provider_event`), anulaciones de venta y lotes o caducidades de medicamentos (P-08), el equipo y las duraciones de los servicios programados (P-24) y la cuenta de aplicación de quienes realizan sin ser doctores (P-21); la referencia a quien realiza en `service_request` es una propuesta etiquetada (PRN-17).

## 7. Generación de identificadores institucionales (D-27)

Los identificadores de inicio de sesión del personal los construye el procedimiento de alta de cuentas (`usp_create_staff_account`, nombre propuesto) dentro de la misma transacción que inserta las filas de `user_account`, `employee` y, para doctores, `doctor`, y las entradas de `account_event_log` de creación y emisión. El diseño físico usa una secuencia de SQL Server por rol, que da números seguros ante concurrencia y nunca reutilizados sin una tabla de contadores:

| Secuencia | Se usa para | Definición (propuesta) |
| --- | --- | --- |
| `seq_login_doctor` | Todos los doctores, sea cual sea la especialidad | `AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE` |
| `seq_login_administrator` | Administradores | igual |
| `seq_login_receptionist` | Recepcionistas | igual |
| `seq_login_cashier` | Cajeros | igual |

Construcción: `prefix + '-' + [specialty code + '-'] + RIGHT('00000' + CAST(NEXT VALUE FOR <sequence> AS varchar(5)), 5)`, donde el prefijo proviene de `role.login_prefix` y el código de especialidad de `specialty.institutional_code` de la especialidad principal del doctor al emitir, guardada también en `doctor.identifier_specialty_id`. `NEXT VALUE FOR` nunca se revierte, así que un alta abortada deja un hueco y nunca un número reutilizado; los huecos se permiten, como con los folios. Llegar a `MAXVALUE` es una decisión operativa, no un reinicio automático. El procedimiento también verifica el rol de quien registra frente al rol que se crea: una recepcionista puede crear cuentas de doctor, recepcionista y cajero y nunca una cuenta de administrador (D-28), y la verificación se ejecuta antes de tomar cualquier valor de secuencia. La desactivación (`usp_deactivate_account`, nombre propuesto) acepta a un administrador para cualquier cuenta y a una recepcionista solo para una cuenta de cajero; la reactivación acepta solo a un administrador. Capas de validación: el `CHECK` sobre `institutional_login_id` impone las cuatro formas con patrones `LIKE`; el índice único filtrado impone la unicidad entre el personal; el procedimiento verifica que el prefijo coincida con el rol de la cuenta y que el código de especialidad exista y esté activo; el trigger `trg_user_account_login_identifier` (propuesto) rechaza cualquier `UPDATE` de la columna y escribe un evento `identifier_change_rejected`. El inicio de sesión compara la entrada normalizada a mayúsculas con el valor canónico guardado. Nada de esto está implementado; es el diseño físico que el diccionario asume.

## Diccionario de datos

### role

Catálogo fijo de los cinco roles (D-01). Las filas se cargan una sola vez; la aplicación nunca crea roles en tiempo de ejecución.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| role_id | tinyint | no | | PK | | Llave sustituta |
| code | varchar(20) | no | | | UQ uq_role_code; CK code in (patient, doctor, receptionist, cashier, administrator) | Código estable del rol usado por las verificaciones de autorización (RN-20) |
| name_es | nvarchar(40) | no | | | | Nombre mostrado en la interfaz en español |
| login_prefix | char(3) | sí | | | UQ uq_role_login_prefix filtered where not null; CK login_prefix in (DOC, ADM, REC, CAJ) | Prefijo del identificador institucional de inicio de sesión para los roles de personal; nulo para paciente, que inicia sesión con correo (D-27; RN-41) |

### user_account

Identidad de inicio de sesión de toda persona que ingresa. Cada cuenta tiene exactamente un rol (propuesto, P-02); los pacientes registrados por recepción pueden no tener cuenta. Los pacientes inician sesión con `login_email`; doctores, administradores, recepcionistas y cajeros inician sesión con `institutional_login_id`, generado por el sistema como describe la sección 7 (D-27). `user_account_id` es la llave interna usada por toda relación, registro de bitácora y evento de autenticación; el identificador con formato es solo un nombre de inicio de sesión (RN-44). Las cuentas nunca se borran: la desactivación y la reactivación se registran aquí y en `account_event_log`, y el identificador sobrevive a ambas (RN-43).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Llave sustituta |
| role_id | tinyint | no | | FK → role.role_id | | Rol de la cuenta; los cambios se auditan (propuesto) |
| login_email | nvarchar(254) | sí | | | UQ uq_user_account_login_email filtered where not null; CK exactly one of login_email, institutional_login_id is present | Identificador de inicio de sesión del paciente (D-27; RN-40): el correo registrado, guardado sin espacios y en minúsculas y comparado en esa forma; nulo para cuentas de personal, cuyo correo es dato de contacto en employee; distinto de patient.contact_email |
| institutional_login_id | varchar(20) | sí | | | UQ uq_user_account_institutional_login_id filtered where not null; CK institutional_login_id LIKE 'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'ADM-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'CAJ-[0-9][0-9][0-9][0-9][0-9]'; prefix = role.login_prefix and doctor code present in specialty.institutional_code, enforced by usp_create_staff_account; UPDATE rejected and logged by trg_user_account_login_identifier | Nombre de inicio de sesión del personal generado por el sistema al crear la cuenta desde la secuencia del rol (RN-42), por ejemplo DOC-CAR-00027, ADM-00003, REC-00018, CAJ-00007; forma canónica en mayúsculas, 13 caracteres hoy, longitud 20 para permitir la evolución del catálogo; único entre el personal, inmutable, nunca reutilizado, conservado tras la desactivación (RN-43); nulo para pacientes; un nombre de usuario, nunca una contraseña, token ni llave (D-27) |
| institutional_login_issued_at | datetime2(3) | sí | | | CK present when institutional_login_id is present | Instante de emisión en UTC, escrito una sola vez junto con el identificador |
| password_hash | varchar(255) | no | | | | Hash de contraseña producido por el algoritmo elegido en el diseño técnico; nunca texto plano (RNF-06) |
| is_active | bit | no | 1 | | | Activa o desactivada; las cuentas desactivadas no pueden iniciar sesión; las cuentas nunca se borran y conservan su identificador (RN-43) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación en UTC |
| deactivated_at | datetime2(3) | sí | | | CK deactivated_at is null or deactivated_at >= created_at | Instante de la última desactivación en UTC; la bitácora de eventos conserva todas las anteriores |
| reactivated_at | datetime2(3) | sí | | | CK reactivated_at is null or (deactivated_at is not null and reactivated_at >= deactivated_at) | Instante de la última reactivación en UTC; regresan la misma cuenta y el mismo identificador (RN-43) |

### employee

Integrante del personal del hospital (doctor, recepcionista, cajero o administrador) con los datos de empleado que enumera la fuente; todo empleado tiene exactamente una cuenta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK |  | Llave sustituta |
| user_account_id | int | no |  | FK → user_account.user_account_id | UQ uq_employee_user_account | Cuenta de inicio de sesión del empleado |
| employee_number | varchar(20) | no |  |  | UQ uq_employee_number | Número de empleado impreso en los registros del personal; el doctor no puede cambiarlo (RN-12) |
| first_name | nvarchar(60) | no |  |  |  | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no |  |  |  | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí |  |  |  | Apellido materno |
| curp | char(18) | no |  |  | UQ uq_employee_curp; CK format pattern | CURP; solo validación de formato |
| hire_date | date | no |  |  | CK hire_date <= cast(SYSUTCDATETIME() as date) | Fecha de ingreso |
| contact_email | nvarchar(254) | sí |  |  |  | Correo de contacto; nunca identificador de inicio de sesión, el personal inicia sesión con el identificador institucional (D-27) |
| phone | varchar(20) | sí |  |  |  | Teléfono de contacto |
| registered_by_account_id | int | sí |  | FK → user_account.user_account_id | CK registered_by_account_id is null or registered_by_account_id <> user_account_id | Cuenta de recepcionista o administrador que registró al empleado (RN-11; RN-15); una recepcionista registra doctores, recepcionistas y cajeros (D-28) y nunca administradores, lo que impone el procedimiento de alta de cuentas; nunca la cuenta del propio empleado; nulo solo para el administrador inicial sembrado por el despliegue (propuesto) |
| is_active | bit | no | 1 |  |  | Los empleados inactivos conservan su historial; los registros nunca se borran |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de alta en UTC |

### doctor

Extensión uno a uno de employee para doctores: cédula profesional y la única especialidad activa (RN-13). Los campos sensibles son de solo lectura para el doctor (RN-12; D-24).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_id | int | no |  | PK, FK → employee.employee_id |  | Mismo valor que la llave del empleado; una fila de doctor por empleado doctor |
| professional_license | varchar(20) | no |  |  | UQ uq_doctor_license | Número de cédula profesional impreso en las recetas |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad actual; exactamente una a la vez (RN-13); los cambios no deben invalidar citas futuras (PRN-05); un cambio conserva el identificador institucional y se audita (RN-43/RN-44) |
| identifier_specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad cuyo código institucional se colocó en el identificador de inicio de sesión del doctor al emitirlo; se escribe una vez y nunca se actualiza, así que el identificador nunca se analiza para recuperarla (D-27; RN-43) |
| is_active | bit | no | 1 |  |  | Los doctores inactivos no reciben citas nuevas |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### patient

Persona que recibe atención. Contiene el nombre compuesto, los datos de identidad, los datos de contacto, la cuenta de inicio de sesión opcional y el adulto responsable requerido para menores registrados por recepción (PRN-12).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Llave sustituta; también el identificador impreso en los documentos |
| user_account_id | int | sí | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Cuenta de inicio de sesión; nulo cuando recepción registró al paciente sin cuenta |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno; parte del nombre compuesto |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno; parte del nombre compuesto |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento; la edad se deriva en la fecha pertinente y nunca se guarda aquí |
| sex | char(1) | no | | | CK contra la lista de valores por fijar en P-09 | Sexo registrado en el alta |
| curp | char(18) | sí | | | UQ uq_patient_curp filtered where not null; CK format pattern | CURP; solo validación de formato, no verificación de identidad |
| contact_email | nvarchar(254) | sí | | | | Correo de contacto; distinto de user_account.login_email, que es el identificador de inicio de sesión del paciente (D-27) |
| phone | varchar(20) | sí | | | | Teléfono de contacto |
| guardian_name | nvarchar(150) | sí | | | CK las tres columnas de adulto responsable son todas nulas o todas presentes | Nombre completo del adulto responsable para menores (PRN-12) |
| guardian_relationship | nvarchar(40) | sí | | | | Parentesco del adulto responsable con el menor |
| guardian_phone | varchar(20) | sí | | | | Teléfono del adulto responsable |
| registered_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta de recepción que registró al paciente; nulo en el autorregistro |
| is_active | bit | no | 1 | | | Los pacientes inactivos no pueden agendar; los registros nunca se borran |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de alta en UTC |

### specialty

Especialidad médica con su precio de consulta vigente (RN-19); se requieren al menos diez filas (RN-18). El precio vigente al agendar una cita se congela en la cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(80) | no |  |  | UQ uq_specialty_name | Nombre de la especialidad mostrado en español |
| institutional_code | char(3) | no |  |  | UQ uq_specialty_institutional_code; CK institutional_code LIKE '[A-Z][A-Z][A-Z]' | Código de tres letras mayúsculas usado en los identificadores de inicio de sesión de doctores al emitirlos, por ejemplo MGE, CAR, DER, GIN, NEF, NUT, OFT, ONC, ORT, PED (D-27; RN-41); obligatorio para toda especialidad porque cualquiera puede asignarse a un doctor; la especialidad actual del doctor sigue viniendo de doctor.specialty_id |
| consultation_price | decimal(12,2) | no |  |  | CK consultation_price > 0 | Precio de consulta vigente en MXN; estrictamente positivo (propuesto, §1) |
| is_active | bit | no | 1 |  |  | Las especialidades inactivas se ocultan al agendar pero conservan su historial |

### consultation_room

Consultorio físico donde se realizan las consultas; se asigna mediante los bloques de jornada del doctor y se congela en cada cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_room_id | smallint | no | identity | PK |  | Llave sustituta |
| code | varchar(10) | no |  |  | UQ uq_consultation_room_code | Código corto del consultorio impreso en los documentos |
| name | nvarchar(60) | no |  |  |  | Nombre descriptivo del consultorio |
| floor | smallint | sí |  |  |  | Piso o nivel donde se ubica el consultorio; opcional, impreso junto con el consultorio en el comprobante (propuesto) |
| is_active | bit | no | 1 |  |  | Los consultorios inactivos no pueden programarse |

### service

Servicio adicional del hospital vendido por caja, distinto de consultas y medicamentos; se requieren al menos tres (RN-18). Los servicios generales aparecen en el catálogo de toda consulta; los de especialidad aparecen mediante `specialty_service` (D-25; D-26). El administrador mantiene todas las columnas (RN-38); el catálogo adoptado por D-26 está en `03-business-rules.md`.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(80) | no |  |  | UQ uq_service_name | Nombre del servicio mostrado en español |
| price | decimal(12,2) | no |  |  | CK price > 0 | Precio vigente en MXN, estrictamente positivo (propuesto, §1); se congela en cada línea de orden de pago y de venta |
| scope | varchar(10) | no | general |  | CK scope in (general, specialty) | general: se ofrece en toda consulta y a clientes ocasionales; specialty: se ofrece mediante las especialidades vinculadas en specialty_service (D-25; PRN-15); la venta a clientes ocasionales de servicios de especialidad es P-19 |
| description | nvarchar(300) | sí |  |  |  | Descripción mostrada en el catálogo y en los documentos (RN-38) |
| is_online_bookable | bit | no | 0 |  | CK is_online_bookable = 0 when is_custom = 1 | 1 cuando un paciente puede agregarlo a una reserva o reservarlo solo en línea (RN-35); nunca para el servicio personalizado (RN-37) |
| requires_scheduling | bit | no | 0 |  |  | 1 cuando el servicio necesita fecha, hora y recurso antes de la realización (P-24) |
| payment_before_fulfillment | bit | no | 1 |  |  | 1 cuando el pago precede a la realización; 0 cuando puede realizarse en el consultorio y cobrarse después (D-26) |
| requires_prescription | bit | no | 0 |  |  | 1 cuando el servicio administra o suministra un medicamento que requiere receta; se verifica una receta válida antes de la realización (RN-36) |
| is_custom | bit | no | 0 |  | UQ filtered where is_custom = 1 | 1 solo para la fila mostrada como Servicio personalizado; exactamente una fila así; su precio es el precio fijo central (RN-37; P-23) |
| is_active | bit | no | 1 |  |  | Los servicios inactivos no pueden solicitarse, reservarse ni venderse |

### specialty_service

Enlace candidato entre una especialidad y los servicios de alcance de especialidad que sus doctores pueden indicar durante una consulta (D-25). Las filas son propuestas hasta que el equipo apruebe el catálogo (PRN-15; P-20); los servicios generales no necesitan fila.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK |  | Llave sustituta |
| specialty_id | smallint | no |  | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Especialidad cuyos doctores pueden indicar el servicio |
| service_id | smallint | no |  | FK → service.service_id | Cross-table rule: service.scope = specialty, enforced by the maintenance procedure | Servicio de alcance de especialidad ofrecido |
| is_active | bit | no | 1 |  |  | Los enlaces inactivos ocultan el servicio del catálogo de consulta de esa especialidad |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del enlace en UTC |

### medication

Artículo del catálogo de farmacia con su unidad vendible explícita (D-24) y un saldo de existencias en caché conciliado contra `stock_movement` (propuesto, P-08). Los lotes y las fechas de caducidad quedan fuera del alcance en esta versión.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| medication_id | int | no | identity | PK |  | Llave sustituta |
| name | nvarchar(120) | no |  |  | UQ uq_medication_name_presentation (name, presentation) | Nombre comercial o genérico |
| presentation | nvarchar(80) | no |  |  |  | Presentación, por ejemplo caja de 10 tabletas de 500 mg |
| sellable_unit | nvarchar(30) | no |  |  |  | La única unidad en la que se cuentan existencias y ventas, por ejemplo caja o tableta (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price > 0 | Precio vigente por unidad vendible en MXN, estrictamente positivo (propuesto, §1); se congela en cada línea de venta |
| stock_quantity | int | no | 0 |  | CK stock_quantity >= 0 | Saldo en caché en unidades vendibles; todo cambio es también un movimiento de existencias (PRN-03) |
| is_active | bit | no | 1 |  |  | Los medicamentos inactivos no pueden venderse |

### schedule_block

Bloque semanal de jornada de un doctor: día de la semana, inicio y fin locales en la rejilla de 30 minutos, consultorio y fechas de vigencia (PRN-07). Los descansos son simplemente huecos entre bloques; las citas deben caer dentro de un bloque (RN-04).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| schedule_block_id | int | no | identity | PK |  | Llave sustituta |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que trabaja el bloque |
| weekday | tinyint | no |  |  | CK weekday between 1 and 7 | Día de la semana, 1 = lunes … 7 = domingo |
| start_local | time(0) | no |  |  | CK start_local < end_local; CK minutes in (0, 30) | Inicio del bloque en hora local del hospital |
| end_local | time(0) | no |  |  | CK minutes in (0, 30) | Fin del bloque en hora local del hospital, exclusivo; los bloques no cruzan la medianoche |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id |  | Consultorio usado durante el bloque |
| effective_from | date | no |  |  |  | Primera fecha en que aplica el bloque |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from | Última fecha en que aplica el bloque; nulo mientras siga abierto |
| created_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista o administrador que creó el bloque (P-02) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### doctor_unavailability

Intervalo con fechas durante el cual un doctor no está disponible pese a los bloques semanales (propuesto, PRN-07). Las citas existentes dentro del intervalo deben resolverse primero mediante cancelación.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_unavailability_id | int | no | identity | PK |  | Llave sustituta |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor no disponible |
| start_at | datetime2(3) | no |  |  | CK start_at < end_at | Inicio del intervalo en UTC |
| end_at | datetime2(3) | no |  |  |  | Fin del intervalo en UTC, exclusivo |
| reason | nvarchar(200) | sí |  |  |  | Motivo opcional |
| created_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista o administrador que lo registró |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### appointment_status

Catálogo fijo de los siete estados de cita con la numeración de la fuente (RN-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_id | tinyint | no | | PK | CK appointment_status_id between 1 and 7 | Número del estado en la fuente |
| name_es | nvarchar(60) | no | | | UQ uq_appointment_status_name_es | Nombre del estado tal como aparece en la fuente |
| is_terminal | bit | no | | | | 1 para los estados 3 a 7, que no permiten más transiciones |

### cancellation_policy

Política de devolución versionada (RN-07): umbrales en horas antes del inicio congelado y los porcentajes que otorgan. La versión vigente se congela en cada cita (PRN-05); el conteo de filas está exento de los diez registros (IQ-06).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(60) | no |  |  | UQ uq_cancellation_policy_name | Nombre de la versión mostrado en el comprobante |
| full_refund_min_hours | smallint | no | 48 |  | CK full_refund_min_hours > half_refund_min_hours | Horas mínimas antes del inicio para el porcentaje completo |
| half_refund_min_hours | smallint | no | 24 |  | CK half_refund_min_hours > 0 | Horas mínimas antes del inicio para el porcentaje parcial |
| full_refund_percent | decimal(5,2) | no | 100.00 |  | CK between 0 and 100 | Porcentaje cuando se cumple el umbral completo |
| half_refund_percent | decimal(5,2) | no | 50.00 |  | CK between 0 and 100 | Porcentaje entre los dos umbrales |
| late_refund_percent | decimal(5,2) | no | 0.00 |  | CK between 0 and 100 | Porcentaje por debajo del umbral parcial, antes del inicio |
| effective_from | date | no |  |  |  | Primera fecha de agendamiento a la que aplica la versión |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from | Última fecha de agendamiento; nulo mientras sea la vigente |

### appointment

Cita con los datos congelados al agendar (PRN-05), su estado (RN-09), el plazo de pago inclusivo (D-24) y el registro de cancelación. Índices únicos filtrados sobre los estados activos 1 y 2 hacen cumplir RN-02, RN-03 con PRN-08, PRN-01 y la propuesta PRN-13.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_appointment_folio | Folio de la cita impreso en el comprobante; único, se permiten huecos |
| patient_id | int | no |  | FK → patient.patient_id | UQ filtered (patient_id, doctor_id) where status in (1, 2); UQ filtered (patient_id, start_at) where status in (1, 2), PRN-13 proposed | Paciente que asiste |
| doctor_id | int | no |  | FK → doctor.doctor_id | UQ filtered (doctor_id, start_at) where status in (1, 2) | Doctor que atiende; una cita activa por espacio (RN-02) |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad congelada al agendar |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id | UQ filtered (consultation_room_id, start_at) where status in (1, 2), PRN-01 | Consultorio congelado al agendar |
| cancellation_policy_id | smallint | no |  | FK → cancellation_policy.cancellation_policy_id |  | Versión de la política congelada al agendar |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id |  | Estado actual 1–7; las transiciones siguen la tabla de guardas de `03-business-rules.md` |
| start_at | datetime2(3) | no |  |  | CK minutes in (0, 30) and seconds = 0 | Inicio del espacio en UTC en la rejilla de 30 minutos (PRN-07) |
| end_at | datetime2(3) | no |  |  | CK end_at = dateadd(minute, 30, start_at) | Fin del espacio en UTC, exclusivo |
| price | decimal(12,2) | no |  |  | CK price >= 0 | Precio de consulta congelado al agendar (RN-19) |
| payment_deadline_at | datetime2(3) | no |  |  | CK payment_deadline_at = dateadd(hour, 8, created_at) | Plazo de pago; un pago verificado se acepta mientras now <= deadline (RN-06; D-24) |
| booked_by_account_id | int | no |  | FK → user_account.user_account_id |  | Cuenta que agendó: el paciente o el recepcionista que actuó en su nombre |
| canceled_at | datetime2(3) | sí |  |  | CK null unless status in (3, 4, 5) | Instante de cancelación en UTC |
| canceled_by_account_id | int | sí |  | FK → user_account.user_account_id |  | Cuenta que canceló; nulo en el vencimiento por el sistema (estado 3) |
| cancellation_reason | nvarchar(300) | sí |  |  |  | Motivo registrado al cancelar |
| cancellation_evidence | nvarchar(300) | sí |  |  | CK required when status = 5 and canceled_at >= start_at | Referencia de evidencia de la cancelación excepcional por doctor después del inicio (D-24) |
| refund_entitlement | decimal(12,2) | sí |  |  | CK refund_entitlement >= 0 | Derecho calculado al cancelar a partir del pago verificado, redondeado con empates alejándose de cero (D-24); el cero se guarda, no nulo |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de agendamiento en UTC; origen del plazo de pago |

### cancellation_request

Solicitud del doctor para cancelar una cita, decidida por recepción (RN-08). Es un trámite asociado a la cita, no un octavo estado; a lo sumo una solicitud está pendiente por cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ filtered (appointment_id) where state = pending | Cita que el doctor pide cancelar |
| requested_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que solicita; debe ser el doctor asignado |
| reason | nvarchar(300) | no |  |  |  | Motivo dado por el doctor |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de la solicitud en UTC |
| state | varchar(10) | no | pending |  | CK state in (pending, approved, rejected) | Estado de la decisión |
| decided_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when state <> pending | Recepcionista que decidió |
| decided_at | datetime2(3) | sí |  |  | CK decided_at >= requested_at | Instante de la decisión en UTC; la aprobación antes del inicio cancela con estado 5 |
| decision_note | nvarchar(300) | sí |  |  |  | Nota registrada con la decisión; un rechazo deja la cita sin cambios |

### payment_reference

Línea de captura emitida al agendar para una cita, con o sin servicios agregados, o para una reserva de solo servicios (D-04; D-26): la referencia que el paciente paga en línea, la suma de sus partidas y su ventana de validez. Para una cita la ventana es igual al plazo de pago; para una reserva de servicios está abierta (P-22). Una referencia por cita o reserva; el proveedor emisor está abierto en P-01.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | sí |  | FK → appointment.appointment_id | UQ uq_payment_reference_appointment filtered where not null; CK exactly one of appointment_id, service_booking_id is present | Cita que paga la referencia, cuando aplica |
| service_booking_id | int | sí |  | FK → service_booking.service_booking_id | UQ uq_payment_reference_booking filtered where not null | Reserva de solo servicios que paga la referencia (D-26) |
| reference_code | varchar(30) | no |  |  | UQ uq_payment_reference_code | Línea de captura impresa en el comprobante; nunca una credencial |
| amount | decimal(12,2) | no |  |  | CK amount > 0 | Monto a pagar: la suma de las partidas de la referencia (costo de la consulta más servicios agregados, o los servicios reservados), congelado al emitir (RN-33) |
| currency | char(3) | no | MXN |  | CK currency = MXN | Moneda; un solo pago completo en MXN (propuesto) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC |
| expires_at | datetime2(3) | no |  |  | CK expires_at > issued_at | Fin de la validez: el plazo de pago de la cita (D-24), o el plazo de la reserva de servicios cuando P-22 lo decida |
| state | varchar(12) | no | issued |  | CK state in (issued, paid, expired, canceled) | Estado de la referencia; derivado de la cita pero guardado para la conciliación con el proveedor |
| provider_reference | varchar(60) | sí |  |  |  | Identificador asignado por el proveedor, si el proveedor elegido emite uno (P-01) |

### payment_reference_item

Partidas cubiertas por una línea de captura (D-26): el costo de la consulta de la cita y cada servicio agregado a la reserva, o los servicios de una reserva de solo servicios. Los montos se congelan al emitir (RN-33); una solicitud de servicio aparece a lo sumo en una referencia, lo que impide un segundo cobro en línea, y un servicio prepagado nunca se vuelve a vender en caja.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_item_id | int | no | identity | PK |  | Llave sustituta |
| payment_reference_id | int | no |  | FK → payment_reference.payment_reference_id | UQ uq_payment_reference_item_line (payment_reference_id, line_number) | Referencia a la que pertenece la partida |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el documento |
| item_kind | varchar(12) | no |  |  | CK item_kind in (consultation, service) | Costo de consulta o servicio adicional |
| appointment_id | int | sí |  | FK → appointment.appointment_id | CK present when item_kind = consultation; UQ filtered where not null | Cita cuyo costo se cobra; una partida de costo por cita |
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when item_kind = service; UQ filtered where not null | Servicio cobrado en línea; a lo sumo una referencia por solicitud (RN-33) |
| description_snapshot | nvarchar(120) | no |  |  |  | Nombre de la partida tal como se imprimió en la referencia |
| amount | decimal(12,2) | no |  |  | CK amount >= 0 | Monto congelado en MXN |

### payment_provider_event

Toda notificación recibida del servicio de pago en línea (o del simulador etiquetado), guardada en crudo antes de cualquier decisión, con clave de deduplicación, la hora de pago del proveedor separada de las horas de recepción y verificación del sistema, el resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero (D-24; PRN-04/PRN-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK |  | Llave sustituta |
| payment_reference_id | int | sí |  | FK → payment_reference.payment_reference_id |  | Referencia con la que se concilió el evento; nulo mientras no tenga correspondencia |
| dedup_key | varchar(100) | no |  |  | UQ uq_payment_provider_event_dedup | Identificador del evento del proveedor o clave de idempotencia; una clave repetida es un duplicado, nunca un segundo pago |
| provider_transaction_id | varchar(60) | sí |  |  |  | Identificador de transacción reportado por el proveedor |
| reference_code | varchar(30) | sí |  |  |  | Línea de captura según la reporta el proveedor |
| amount | decimal(12,2) | sí |  |  | CK amount is null or amount > 0 | Monto reportado por el proveedor |
| currency | char(3) | sí |  |  |  | Moneda reportada por el proveedor |
| provider_paid_at | datetime2(3) | sí |  |  |  | Hora de pago afirmada por el proveedor; nulo cuando falta o no es confiable, nunca se inventa (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante en que el sistema recibió la notificación, en UTC |
| verified_at | datetime2(3) | sí |  |  | CK verified_at is null or verified_at >= received_at | Instante en que la evidencia se verificó en el servidor; se compara con el plazo (D-24) |
| raw_payload | nvarchar(max) | no |  |  |  | Notificación tal como se recibió, para auditoría y conciliación |
| match_result | varchar(12) | no | pending |  | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Resultado de conciliar el evento contra referencias y plazos |
| resolved_by_kind | varchar(10) | sí |  |  | CK resolved_by_kind in (system, account) | Si el sistema o una persona resolvió el evento |
| resolved_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Persona que resolvió un evento apartado (responsable de excepciones, P-07) |
| resolved_at | datetime2(3) | sí |  |  |  | Instante de resolución en UTC |
| resolution_outcome | varchar(20) | sí |  |  | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Resultado financiero de la resolución (D-24) |

### online_payment

Pago en línea verificado de una línea de captura (D-26 generaliza el pago de consulta de D-04): marca la cita como pagada (estado 2) o la reserva de servicios como pagada, y todas las partidas de servicio de la referencia como prepagadas (RN-33). Exactamente uno por referencia y uno por transacción del proveedor (PRN-04); el monto y las horas se copian del evento verificado.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| online_payment_id | int | no | identity | PK |  | Llave sustituta |
| payment_reference_id | int | no |  | FK → payment_reference.payment_reference_id | UQ uq_online_payment_reference | Referencia que se pagó; la cita o la reserva de servicios se alcanza a través de ella |
| payment_provider_event_id | bigint | no |  | FK → payment_provider_event.payment_provider_event_id | UQ uq_online_payment_event | Evento verificado que evidenció el pago |
| provider_transaction_id | varchar(60) | no |  |  | UQ uq_online_payment_transaction | Identificador de transacción del proveedor; un identificador repetido nunca es un segundo pago (PRN-04) |
| amount | decimal(12,2) | no |  |  | CK amount > 0 | Monto verificado en MXN; igual al monto de la referencia |
| currency | char(3) | no | MXN |  |  | Moneda |
| provider_paid_at | datetime2(3) | no |  |  |  | Hora de pago del proveedor (D-24) |
| verified_at | datetime2(3) | no |  |  |  | Instante de verificación; para una cita debe ser en el plazo o antes para el estado 2 (D-24) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación de la fila en UTC |

### refund_request

Derecho a reembolso en línea creado por una cancelación o por un pago verificado no aplicado, con una clave de operación durable y el estado financiero de procesamiento. La ejecución mediante el mecanismo en línea elegido, los plazos y el responsable de excepciones siguen en P-07; ni caja ni recepción ejecutan reembolsos (RN-22).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | sí |  | FK → appointment.appointment_id | CK exactly one of appointment_id, service_booking_id is present | Cita a la que pertenece el reembolso, cuando aplica |
| service_booking_id | int | sí |  | FK → service_booking.service_booking_id |  | Reserva de solo servicios a la que pertenece el reembolso; su política está abierta (P-22) |
| online_payment_id | int | no |  | FK → online_payment.online_payment_id |  | Pago en línea verificado que se reembolsa |
| operation_key | uniqueidentifier | no | newid() |  | UQ uq_refund_request_operation_key | Identificador durable de operación; un reintento con la misma clave devuelve la misma solicitud (PRN-04) |
| amount | decimal(12,2) | no |  |  | CK amount >= 0 | Derecho en MXN, redondeado a dos decimales con empates alejándose de cero (D-24) |
| origin | varchar(28) | no |  |  | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment, service_booking_cancellation) | Por qué procede el reembolso; las devoluciones de reservas de servicios siguen P-22 |
| state | varchar(12) | no | pending |  | CK state in (pending, processing, failed, completed) | Estado financiero de procesamiento; no es un estado de cita |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |
| executed_at | datetime2(3) | sí |  |  | CK present when state = completed | Instante en que el proveedor confirmó la ejecución |
| provider_refund_id | varchar(60) | sí |  |  |  | Identificador de reembolso del proveedor, la evidencia de ejecución |
| evidence_reference | nvarchar(200) | sí |  |  |  | Referencia a la evidencia conservada |
| failure_reason | nvarchar(300) | sí |  |  | CK present when state = failed | Motivo reportado en caso de falla |
| created_by_kind | varchar(10) | no | system |  | CK created_by_kind in (system, account) | Si el sistema o una persona creó la solicitud |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Recepcionista que aprobó una cancelación por doctor, cuando aplica |

### guardian_access_grant

Acceso con límite de tiempo para el adulto responsable verificado de un menor a la línea de captura y al estado de pago o reembolso de una cita, sin datos clínicos (D-24). Existe solo si se adopta PRN-12 (P-09); la línea de captura nunca es una credencial.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_access_grant_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | La única cita que cubre el acceso |
| patient_id | int | no |  | FK → patient.patient_id |  | Paciente menor; el adulto responsable proviene de las columnas de adulto responsable del paciente |
| guardian_contact | nvarchar(254) | no |  |  |  | Contacto verificado (correo o teléfono) al que se entregó el acceso |
| contact_verified_at | datetime2(3) | no |  |  |  | Instante en que recepción verificó el contacto |
| token_hash | varchar(255) | no |  |  | UQ uq_guardian_access_grant_token | Hash del token de acceso; el token nunca se guarda en claro |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC |
| expires_at | datetime2(3) | no |  |  | CK expires_at <= dateadd(hour, 24, issued_at) | Vencimiento dentro de 24 horas; la reemisión requiere un nuevo acceso tras verificar el contacto |
| revoked_at | datetime2(3) | sí |  |  |  | Instante de revocación, si se revocó antes del vencimiento |
| issued_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista que emitió el acceso |

### service_booking

Reserva de solo servicios en línea (D-26; RF-21): el encabezado que agrupa los servicios que un paciente reserva sin consulta y paga mediante una línea de captura. Nunca es una consulta. Las reglas de plazo, cancelación, devolución y vencimiento están abiertas (P-22), así que la columna del plazo es nulable y aquí no se congela ninguna política.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_booking_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_service_booking_folio | Folio de la reserva mostrado al paciente; distinto de los folios de cita |
| patient_id | int | no |  | FK → patient.patient_id |  | Paciente que reserva |
| booked_by_account_id | int | no |  | FK → user_account.user_account_id |  | Cuenta que reservó: el paciente o una recepcionista en su nombre |
| state | varchar(16) | no | awaiting_payment |  | CK state in (awaiting_payment, paid, canceled, expired) | Estado de la reserva; cada servicio conserva sus propios estados en service_request |
| payment_deadline_at | datetime2(3) | sí |  |  | CK payment_deadline_at is null or payment_deadline_at > created_at | Plazo de pago cuando P-22 decida uno; nulo hasta entonces |
| canceled_at | datetime2(3) | sí |  |  | CK present when state = canceled | Instante de cancelación en UTC |
| cancel_reason | nvarchar(300) | sí |  |  | CK present when state = canceled | Motivo; reglas de devolución P-22 |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de la reserva en UTC |

### medical_record

Un historial médico por paciente (S1): tipo de sangre y un marcador explícito de estado de alergias que distingue desconocido de sin alergias conocidas. Las alergias y los padecimientos previos son tablas hijas; el peso y la estatura se registran por consulta (IQ-04).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| medical_record_id | int | no | identity | PK |  | Identificador del historial médico impreso en los documentos clínicos |
| patient_id | int | no |  | FK → patient.patient_id | UQ uq_medical_record_patient | Paciente al que pertenece el historial |
| blood_type | varchar(3) | sí |  |  | CK blood_type in (A+, A-, B+, B-, AB+, AB-, O+, O-) | Tipo de sangre; nulo mientras no se registre |
| allergy_status | varchar(12) | no | unknown |  | CK allergy_status in (unknown, none_known, recorded) | Desconocido, sin alergias conocidas o alergias registradas en `patient_allergy` |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### patient_allergy

Alergias multivaluadas de un historial médico como versiones vinculadas: una corrección crea una fila nueva que referencia a la que sustituye y conserva los valores originales, autor, hora y motivo; las filas se desactivan, nunca se borran (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id |  | Historial al que pertenece la alergia |
| description | nvarchar(200) | no |  |  |  | Alergia tal como se registró |
| recorded_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que registró esta versión |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_allergy_id | int | sí |  | FK → patient_allergy.patient_allergy_id |  | Versión que esta fila corrige; nulo en la primera versión |

### patient_condition

Padecimientos previos multivaluados de un historial médico, con el mismo patrón de versiones vinculadas que `patient_allergy` (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id |  | Historial al que pertenece el padecimiento |
| description | nvarchar(200) | no |  |  |  | Padecimiento previo tal como se registró |
| recorded_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que registró esta versión |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_condition_id | int | sí |  | FK → patient_condition.patient_condition_id |  | Versión que esta fila corrige; nulo en la primera versión |

### consultation

Encuentro clínico de una cita pagada (RF-11) y su estado autoritativo en el servidor mientras está en progreso (D-30): verificación de identidad, metadatos de guardado, mediciones, hallazgos, diagnóstico, tratamiento y observaciones; las entradas para la receta y los servicios seleccionados se guardan como filas de trabajo relacionadas. Cerrar la consulta pasa la cita al estado 6 (RF-16); la escritura se permite desde el inicio programado hasta que termina la ventana de acceso (D-24), y el contenido cerrado nunca se reabre para edición.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ uq_consultation_appointment | Cita pagada que se atiende; una consulta por cita |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que atiende; debe ser el doctor de la cita |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id |  | Historial del paciente atendido |
| started_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de inicio en UTC; no antes del inicio programado (D-24) |
| identity_verified_at | datetime2(3) | no | SYSUTCDATETIME() |  | CK identity_verified_at >= started_at | Instante en que el doctor asignado confirmó la identidad del paciente antes de la captura clínica (D-25/D-30) |
| last_saved_at | datetime2(3) | no | SYSUTCDATETIME() |  | CK last_saved_at >= identity_verified_at | Guardado más reciente de la consulta en progreso confirmado por el servidor; se actualiza solo tras un guardado correcto (D-30) |
| consultation_row_version | rowversion | no |  |  |  | Token de concurrencia devuelto con la consulta y exigido en el guardado siguiente; un token obsoleto se rechaza (D-30) |
| closed_at | datetime2(3) | sí |  |  | CK closed_at is null or closed_at >= started_at | Instante de cierre; nulo mientras esté abierta |
| weight_kg | decimal(5,2) | sí |  |  | CK weight_kg is null or weight_kg > 0 | Peso medido en esta consulta (IQ-04) |
| height_cm | decimal(5,1) | sí |  |  | CK height_cm is null or height_cm > 0 | Estatura medida en esta consulta (IQ-04) |
| findings | nvarchar(max) | sí |  |  |  | Hallazgos clínicos de la visita (D-25) |
| diagnosis | nvarchar(max) | sí |  |  | CK required when closed_at is not null | Texto del diagnóstico |
| treatment | nvarchar(max) | sí |  |  | CK required when closed_at is not null | Texto del tratamiento |
| observations | nvarchar(max) | sí |  |  |  | Observaciones |
| outcome | nvarchar(300) | sí |  |  | CK required when closed_at is not null | Resultado de la consulta registrado al cierre, por ejemplo seguimiento, referencia o alta (D-26) |

### consultation_addendum

Corrección razonada que el doctor tratante agrega después de cerrar la consulta; el texto original nunca se modifica y la adenda no otorga acceso más amplio al historial (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_addendum_id | int | no | identity | PK |  | Llave sustituta |
| consultation_id | int | no |  | FK → consultation.consultation_id |  | Consulta cerrada que se corrige |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Autor; debe ser el doctor de la consulta |
| addendum_text | nvarchar(max) | no |  |  |  | Texto de la corrección |
| reason | nvarchar(300) | no |  |  |  | Motivo de la corrección |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### consultation_prescription_entry

Entradas de medicamento e indicaciones capturadas y autoguardadas como parte de la consulta en progreso (D-30; RF-11/RF-12). Son datos clínicos de trabajo, nunca un documento de receta. El cierre explícito las copia a filas de `prescription_item` y elimina las entradas de trabajo en la misma transacción; una consulta interrumpida puede reanudarlas desde el último guardado confirmado.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_prescription_entry_id | int | no | identity | PK |  | Llave sustituta |
| consultation_id | int | no |  | FK → consultation.consultation_id | UQ uq_consultation_prescription_entry_line (consultation_id, line_number) | Consulta abierta propietaria de la entrada de trabajo |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden de visualización y copia |
| medication_id | int | sí |  | FK → medication.medication_id |  | Referencia opcional al catálogo |
| medication_text | nvarchar(200) | no |  |  |  | Texto del medicamento capturado por el doctor |
| instructions | nvarchar(300) | no |  |  |  | Dosis e indicaciones médicas capturadas por el doctor |
| updated_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante en UTC del guardado correcto más reciente |

### prescription

Receta definitiva creada únicamente mediante el cierre explícito de la consulta (D-30; RF-12). Los datos del doctor y del paciente y el texto clínico se congelan al crearla para que ediciones posteriores del perfil no alteren el documento; la inmutabilidad y la sustitución por una receta corregida son propuestas (PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_prescription_folio | Folio asignado al cerrar; el único valor que recepción puede ver, como referencia opaca (RN-14) |
| consultation_id | int | no |  | FK → consultation.consultation_id | UX ux_prescription_original_consultation filtered where supersedes_prescription_id is null | Consulta cerrada que creó la receta definitiva; máximo una receta original por consulta, mientras una corrección puede referir la misma consulta |
| issued_at | datetime2(3) | no |  |  |  | Instante de emisión en UTC, asignado por el cierre explícito |
| doctor_name_snapshot | nvarchar(180) | no |  |  |  | Nombre del doctor tal como se imprime, congelado al emitir |
| doctor_license_snapshot | varchar(20) | no |  |  |  | Cédula profesional tal como se imprime, congelada al emitir |
| patient_name_snapshot | nvarchar(180) | no |  |  |  | Nombre del paciente tal como se imprime, congelado al emitir |
| patient_age_years | tinyint | no |  |  | CK patient_age_years between 0 and 130 | Edad al emitir, congelada; nunca se recalcula |
| diagnosis | nvarchar(max) | no |  |  |  | Diagnóstico copiado de la consulta cerrada y mostrado en la receta |
| treatment | nvarchar(max) | no |  |  |  | Tratamiento copiado de la consulta cerrada y mostrado en la receta |
| observations | nvarchar(max) | sí |  |  |  | Observaciones tal como se imprimieron |
| supersedes_prescription_id | int | sí |  | FK → prescription.prescription_id |  | Receta que esta corrige (propuesto, PRN-14) |
| is_superseded | bit | no | 0 |  |  | 1 cuando una receta posterior corrige esta; el contenido permanece intacto |

### prescription_item

Medicamentos multivaluados de una receta definitiva: texto congelado, enlace opcional al catálogo e indicaciones copiados de las entradas de consulta al cerrar. Una edición del catálogo nunca cambia una receta emitida.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_item_id | int | no | identity | PK |  | Llave sustituta |
| prescription_id | int | no |  | FK → prescription.prescription_id | UQ uq_prescription_item_line (prescription_id, line_number) | Receta a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden de la línea en el documento |
| medication_id | int | sí |  | FK → medication.medication_id |  | Referencia opcional al catálogo |
| medication_text | nvarchar(200) | no |  |  |  | Medicamento tal como se imprimió, independiente del catálogo |
| instructions | nvarchar(300) | no |  |  |  | Dosis e indicaciones tal como se imprimieron |

### prescription_email_delivery

Registro operativo de la entrega automática, después de confirmar la transacción, de un PDF de la receta definitiva al correo registrado del paciente (D-31; RN-46). La transacción de cierre inserta como máximo una fila pendiente con el destinatario congelado; el proceso de entrega actualiza el estado de forma idempotente. El cuerpo del correo no contiene texto clínico y un envío fallido nunca cambia la receta ni la consulta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_email_delivery_id | bigint | no | identity | PK |  | Llave sustituta |
| prescription_id | int | no |  | FK → prescription.prescription_id | UQ uq_prescription_email_delivery_prescription | Receta definitiva; máximo un registro de entrega automática |
| recipient_email_snapshot | nvarchar(254) | no |  |  |  | Correo registrado del paciente vigente al cierre, sin espacios y en minúsculas |
| state | varchar(10) | no | pending |  | CK state in (pending, sent, failed) | Estado actual de entrega; enviada solo tras confirmación del proveedor |
| attempt_count | smallint | no | 0 |  | CK attempt_count >= 0 | Número de intentos ante el proveedor |
| queued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante en que la transacción de cierre puso la entrega en cola |
| last_attempt_at | datetime2(3) | sí |  |  | CK last_attempt_at is null or last_attempt_at >= queued_at | Intento más reciente ante el proveedor |
| sent_at | datetime2(3) | sí |  |  | CK present only when state = sent and sent_at >= queued_at | Instante confirmado de envío |
| provider_message_id | nvarchar(200) | sí |  |  | UQ uq_prescription_email_delivery_provider_message filtered where provider_message_id is not null | Identificador de idempotencia o mensaje del proveedor; el proveedor sigue en P-25 |
| last_error_code | nvarchar(80) | sí |  |  |  | Código de error no clínico del último intento fallido; sin contenido de la receta |

### service_order

Encabezado de los servicios adicionales solicitados o realizados por el doctor asignado durante una consulta (D-25; D-26; RN-29). Una orden por consulta; sus líneas son las filas de `service_request` con origen consultation. Mientras la consulta está en progreso la orden permanece sin emitir y conserva los servicios seleccionados autoguardados (D-30); nunca se muestra como orden emitida hasta que el cierre explícito la emite. Es un registro clínico separado de la receta y el cajero nunca lo lee (RN-31).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_order_id | int | no | identity | PK |  | Llave sustituta |
| consultation_id | int | no |  | FK → consultation.consultation_id | UQ uq_service_order_consultation | Consulta en la que se indicaron los servicios; una orden por consulta |
| state | varchar(10) | no | draft |  | CK state in (draft, issued, canceled) | Estado de trabajo sin emitir mientras la consulta está en progreso (D-30); emitida en el cierre explícito; cancelada solo antes de la emisión (propuesto, PRN-16; P-19) |
| issued_at | datetime2(3) | sí |  |  | CK present when state = issued | Instante de emisión en UTC, igual al cierre de la consulta |
| clinical_note | nvarchar(500) | sí |  |  |  | Nota del doctor sobre los servicios indicados; nunca se muestra al cajero (RN-31) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### service_request

Un servicio adicional solicitado o realizado, sea cual sea su origen (D-26; RF-22): el registro autoritativo de qué se pidió, cuánto cuesta, cómo se paga y cómo se realizó. Las líneas de la orden de servicios de una consulta, los servicios agregados a una reserva, los servicios de una reserva de solo servicios y las ventas a clientes ocasionales crean filas aquí. Los estados de solicitud, pago y realización son columnas separadas (RN-39); cada cambio se escribe en `service_request_log`. La referencia a `employee` como quien realiza es una propuesta hasta que se decida P-21 (PRN-17); las columnas de programación siguen PRN-18 (P-24).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_id | int | no | identity | PK |  | Llave sustituta |
| service_id | smallint | no |  | FK → service.service_id |  | Servicio del catálogo solicitado |
| service_name_snapshot | nvarchar(80) | no |  |  |  | Nombre del servicio tal como se imprimió; congelado al solicitar |
| origin | varchar(20) | no |  |  | CK origin in (consultation, appointment_booking, service_booking, walk_in_sale) | De dónde proviene la solicitud |
| service_order_id | int | sí |  | FK → service_order.service_order_id | CK present when origin = consultation | Orden de servicios de la consulta a la que pertenece la línea |
| consultation_id | int | sí |  | FK → consultation.consultation_id | CK present when origin = consultation | Consulta en la que se solicitó o realizó |
| appointment_id | int | sí |  | FK → appointment.appointment_id | CK present when origin = appointment_booking | Cita a la que se agregó el servicio al agendar |
| service_booking_id | int | sí |  | FK → service_booking.service_booking_id | CK present when origin = service_booking | Encabezado de la reserva de solo servicios |
| patient_id | int | sí |  | FK → patient.patient_id | CK exactly one of patient_id, customer_name is present | Paciente registrado, cuando aplica |
| customer_name | nvarchar(150) | sí |  |  |  | Cliente ocasional con nombre sin registro de paciente (RN-36) |
| quantity | smallint | no | 1 |  | CK quantity > 0 | Número de veces que se solicita el servicio |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio de catálogo congelado al solicitar (RN-33) |
| custom_description | nvarchar(300) | sí |  |  | CK present when the service row has is_custom = 1, enforced by the request procedure | Descripción en lenguaje llano de un Servicio personalizado (RN-37) |
| custom_reason | nvarchar(300) | sí |  |  | CK present when the service row has is_custom = 1 | Por qué el catálogo no tenía el servicio (RN-37) |
| clinical_indication | nvarchar(300) | sí |  |  |  | Indicación del doctor; nunca se muestra al cajero ni se copia a los datos de venta (RN-31) |
| payment_timing | varchar(10) | no |  |  | CK payment_timing in (before, after) | Si el pago precede a la realización; de la bandera del catálogo, forzado a after cuando se registra como ya realizado |
| payment_state | varchar(24) | no | awaiting_payment |  | CK payment_state in (awaiting_payment, paid, unpaid_after_performance) | Estado de pago (RN-32; RN-39) |
| payment_channel | varchar(10) | sí |  |  | CK payment_channel in (online, cashier); CK present when payment_state = paid | Cómo se pagó: una partida de referencia en línea o una línea de venta en caja, nunca ambas |
| paid_at | datetime2(3) | sí |  |  | CK present when payment_state = paid | Instante del pago verificado o de la finalización de la venta en UTC |
| requested_by_kind | varchar(12) | no |  |  | CK requested_by_kind in (patient, doctor, receptionist, cashier, system) | Quién lo solicitó |
| requested_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when requested_by_kind <> system | Cuenta de quien solicita |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de la solicitud en UTC |
| scheduled_at | datetime2(3) | sí |  |  | CK scheduled_at is null or (minutes in (0, 30) and seconds = 0) | Inicio programado en UTC cuando el servicio requiere programación (retícula propuesta, PRN-18; P-24) |
| scheduled_room_id | smallint | sí |  | FK → consultation_room.consultation_room_id |  | Consultorio reservado para el servicio, cuando aplica (propuesto, PRN-18; P-24) |
| fulfillment_state | varchar(12) | no | not_started |  | CK fulfillment_state in (not_started, ready, in_progress, performed, canceled, failed) | Estado de realización (RN-39) |
| performed_by_kind | varchar(10) | sí |  |  | CK performed_by_kind in (doctor, employee); CK present when fulfillment_state in (in_progress, performed, failed) | Doctor que lo realizó u otro empleado (propuesto, PRN-17; P-21) |
| performed_by_doctor_id | int | sí |  | FK → doctor.doctor_id | CK present when performed_by_kind = doctor | Doctor que realiza |
| performed_by_employee_id | int | sí |  | FK → employee.employee_id | CK present when performed_by_kind = employee | Quien realiza sin ser doctor; propuesto hasta que P-21 decida el rol y la cuenta (PRN-17) |
| started_at | datetime2(3) | sí |  |  | CK present when fulfillment_state in (in_progress, performed, failed) | Inicio real en UTC |
| completed_at | datetime2(3) | sí |  |  | CK present when fulfillment_state in (performed, failed); CK completed_at >= started_at | Instante real de término o falla en UTC |
| location | nvarchar(80) | sí |  |  |  | Lugar físico de la realización cuando no es el consultorio programado |
| outcome_reason | nvarchar(300) | sí |  |  | CK present when fulfillment_state in (canceled, failed) | Motivo de cancelación, rechazo, falla o no realización |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación de la fila en UTC |

### service_request_log

Historial de solo inserción de cada solicitud de servicio (RN-17; RN-39): cambios de estado de solicitud, pago y realización y correcciones posteriores a la realización, cada uno con actor, motivo y hora. Ningún rol de la aplicación actualiza ni borra filas; la fila original de la solicitud nunca se reescribe por una corrección.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_log_id | bigint | no | identity | PK |  | Llave sustituta |
| service_request_id | int | no |  | FK → service_request.service_request_id |  | Solicitud en cuestión |
| aspect | varchar(12) | no |  |  | CK aspect in (request, payment, fulfillment, correction) | Qué estado cambió, o una corrección posterior a la realización |
| old_value | nvarchar(100) | sí |  |  |  | Valor o estado anterior |
| new_value | nvarchar(100) | sí |  |  |  | Valor o estado nuevo |
| detail | nvarchar(500) | sí |  |  |  | Texto libre: qué se corrigió, referencia de evidencia, ubicación |
| actor_kind | varchar(14) | no |  |  | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, employee, system) | Quién actuó; employee es propuesto (PRN-17; P-21) |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind not in (system, employee) | Cuenta del actor cuando existe |
| reason | nvarchar(300) | sí |  |  | CK present when aspect = correction or new_value in (canceled, failed) | Motivo registrado con correcciones y resultados negativos |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |

### service_payment_incident

Servicio realizado que quedó sin pagar cuando el paciente se retiró (D-26; RN-32): saldo pendiente conservado para revisión del administrador, con el monto, quién lo registró y por qué, la revisión y la venta posterior que lo liquidó, si la hay. Registrar una incidencia no cambia existencias ni condona nada; quien realizó y las marcas de tiempo están en la solicitud de servicio.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_payment_incident_id | int | no | identity | PK |  | Llave sustituta |
| service_request_id | int | no |  | FK → service_request.service_request_id | UQ uq_service_payment_incident_request | Servicio realizado y sin pagar |
| payment_order_id | int | sí |  | FK → payment_order.payment_order_id |  | Orden en el hospital que no se cobró, cuando el servicio provino de una consulta |
| patient_id | int | sí |  | FK → patient.patient_id | CK exactly one of patient_id, customer_name is present | Paciente registrado que adeuda el monto |
| customer_name | nvarchar(150) | sí |  |  |  | Cliente ocasional con nombre que adeuda el monto |
| amount_due | decimal(12,2) | no |  |  | CK amount_due > 0 | Precio congelado por cantidad |
| recorded_by_kind | varchar(10) | no | system |  | CK recorded_by_kind in (system, account) | El sistema al fin de la visita, o el cajero que cerró la visita |
| recorded_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when recorded_by_kind = account | Cuenta del cajero cuando se registra manualmente |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |
| reason | nvarchar(300) | no |  |  |  | Por qué no se pagó el servicio, según se sabía al registrar |
| state | varchar(12) | no | open |  | CK state in (open, settled, closed) | open hasta que se pague o el administrador la cierre con un resultado |
| review_state | varchar(12) | no | open |  | CK review_state in (open, reviewed, closed) | Estado de la revisión del administrador |
| reviewed_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when review_state <> open | Administrador que la revisó |
| reviewed_at | datetime2(3) | sí |  |  |  | Instante de la revisión en UTC |
| review_outcome | nvarchar(500) | sí |  |  |  | Resultado registrado por el administrador |
| settled_sale_id | int | sí |  | FK → sale.sale_id | CK present when state = settled | Venta posterior que cobró el monto |

### payment_order

Orden de pago pendiente en el hospital preparada por el sistema al cierre de la consulta para caja (D-25; D-26; RN-30), pagadera durante la misma visita: los servicios solicitados o realizados y cada medicamento recetado como línea opcional, con los datos que la venta necesita y sin contenido clínico (RN-31). El costo de la consulta y los servicios prepagados en línea nunca se incluyen (RN-22; RN-33). Una orden con una línea de servicio realizado no puede cancelarse ni vencer (RN-32); los demás valores del ciclo de vida son propuestas (PRN-16; P-19).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_payment_order_folio | Referencia de la orden impresa para el paciente y capturada por el cajero |
| consultation_id | int | no |  | FK → consultation.consultation_id | UQ uq_payment_order_consultation | Consulta que produjo la orden; la vista del cajero nunca une la fila de la consulta |
| patient_id | int | no |  | FK → patient.patient_id |  | Paciente que pagará; el cajero ve solo nombre e identificador |
| patient_name_snapshot | nvarchar(180) | no |  |  |  | Nombre del paciente tal como se imprimió en la orden |
| state | varchar(24) | no | pending |  | CK state in (pending, paid, canceled, expired, unpaid_after_performance) | pending hasta que se finaliza la venta que la cobra; una orden con una línea de servicio realizado solo puede pasar a paid o unpaid_after_performance (RN-32); cancelada por recepción con motivo o vencida solo cuando ninguna línea se realizó (propuesto, PRN-16; P-19) |
| total_amount | decimal(12,2) | no |  |  | CK total_amount >= 0 | Suma de las líneas al emitir; referencia congelada para el cajero |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC, al cierre de la consulta |
| expires_at | datetime2(3) | sí |  |  | CK expires_at is null or expires_at > issued_at | Límite de vigencia, 30 días propuestos (PRN-16; P-19) |
| closed_at | datetime2(3) | sí |  |  | CK present when state <> pending | Instante en que la orden dejó el estado pendiente |
| close_reason | nvarchar(300) | sí |  |  | CK present when state = canceled | Motivo registrado por recepción para una cancelación |

### payment_order_item

Líneas de una orden de pago pendiente en el hospital: exactamente un servicio, proveniente de una solicitud de servicio de la consulta, o un medicamento, proveniente de la receta, con cantidad y el precio de catálogo congelado al emitir (RN-33). Las líneas de servicio son obligatorias una vez realizado el servicio (RN-32); las líneas de medicamentos son compras opcionales (RN-34).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_order_item_id | int | no | identity | PK |  | Llave sustituta |
| payment_order_id | int | no |  | FK → payment_order.payment_order_id | UQ uq_payment_order_item_line (payment_order_id, line_number) | Orden a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el documento |
| service_id | smallint | sí |  | FK → service.service_id | CK exactly one of service_id, medication_id is present | Servicio por pagar, cuando aplica |
| medication_id | int | sí |  | FK → medication.medication_id |  | Medicamento por comprar, cuando aplica |
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when service_id is present; UQ filtered where not null | Solicitud de servicio que cobra la línea; una línea de orden por solicitud, y nunca una ya prepagada en línea |
| prescription_item_id | int | sí |  | FK → prescription_item.prescription_item_id | CK present when medication_id is present | Renglón de la receta que originó la línea; el cajero ve medicamento y cantidad, nunca las indicaciones |
| description_snapshot | nvarchar(200) | no |  |  |  | Nombre del artículo tal como se imprimió: nombre del servicio, o nombre y presentación del medicamento; sin dosis ni indicación clínica (RN-31) |
| sellable_unit_snapshot | nvarchar(30) | sí |  |  | CK present when medication_id is present | Unidad vendible del medicamento tal como se imprimió (RN-31) |
| quantity | int | no |  |  | CK quantity > 0 | Número de servicios, o cantidad del medicamento en su unidad vendible (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio de catálogo congelado al emitir; un cambio de precio posterior conserva este valor (RN-33) |
| is_optional | bit | no | 0 |  | CK is_optional = 1 when medication_id is present | 1 para líneas de medicamentos, que el paciente puede rechazar (RN-34); 0 para líneas de servicios, obligatorias una vez realizado (RN-32) |

### sale

Venta de caja de medicamentos y servicios adicionales a un paciente registrado o a un cliente ocasional con nombre (RN-16; RN-22). Una venta es borrador hasta el cobro; una venta finalizada nunca se edita y los errores se vuelven incidencias (D-24). Una venta puede cobrar una orden de pago pendiente (D-25) o ser independiente para un cliente ocasional.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK |  | Llave sustituta |
| receipt_folio | varchar(20) | sí |  |  | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized | Folio del ticket de venta, asignado al finalizar |
| cashier_account_id | int | no |  | FK → user_account.user_account_id |  | Cajero que registra la venta |
| patient_id | int | sí |  | FK → patient.patient_id | CK exactly one of patient_id, customer_name is present | Paciente registrado que compra, cuando aplica |
| customer_name | nvarchar(150) | sí |  |  |  | Nombre del cliente ocasional cuando no hay registro de paciente |
| payment_order_id | int | sí |  | FK → payment_order.payment_order_id | UQ uq_sale_payment_order filtered where not null | Orden de pago pendiente que esta venta cobra, cuando parte de una; finalizar la venta marca la orden como pagada; las ventas a clientes ocasionales no tienen ninguna (RN-16; D-25) |
| state | varchar(10) | no | draft |  | CK state in (draft, finalized) | Borrador hasta que se cobra el pago (D-24) |
| total_amount | decimal(12,2) | sí |  |  | CK present when state = finalized; CK total_amount >= 0 | Total congelado al finalizar; es igual a la suma de las líneas |
| finalized_at | datetime2(3) | sí |  |  | CK present when state = finalized | Instante de cobro en UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del borrador en UTC |

### sale_line

Línea de una venta: exactamente un medicamento o un servicio, la cantidad en la unidad vendible y el precio unitario congelado al momento de la venta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK |  | Llave sustituta |
| sale_id | int | no |  | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Venta a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el ticket |
| medication_id | int | sí |  | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medicamento vendido, cuando aplica |
| service_id | smallint | sí |  | FK → service.service_id |  | Servicio vendido, cuando aplica |
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when service_id is present; UQ filtered where not null | Solicitud de servicio que esta línea paga por el canal de caja; una venta de servicio a cliente ocasional crea la solicitud; una solicitud prepagada en línea nunca se vuelve a vender (RN-33) |
| quantity | int | no |  |  | CK quantity > 0 | Cantidad en la unidad vendible del medicamento, o número de servicios (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio por unidad congelado al momento de la venta |

### stock_movement

Registro inmutable de todo cambio en las existencias de un medicamento, en su unidad vendible: entradas y ajustes del administrador, y descuentos producidos por ventas finalizadas. El saldo en caché de `medication` se concilia contra estas filas (propuesto, PRN-03).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| stock_movement_id | bigint | no | identity | PK |  | Llave sustituta |
| medication_id | int | no |  | FK → medication.medication_id |  | Medicamento movido |
| movement_type | varchar(12) | no |  |  | CK movement_type in (entry, sale, adjustment) | Tipo de movimiento |
| quantity | int | no |  |  | CK quantity <> 0; CK quantity > 0 when movement_type = entry; CK quantity < 0 when movement_type = sale | Cantidad con signo en unidades vendibles |
| sale_line_id | int | sí |  | FK → sale_line.sale_line_id | CK present when movement_type = sale | Línea de venta que consumió existencias |
| reason | nvarchar(300) | sí |  |  | CK present when movement_type = adjustment | Motivo explícito de los ajustes |
| created_by_kind | varchar(10) | no |  |  | CK created_by_kind in (system, account) | Sistema para los descuentos por venta; cuenta para entradas y ajustes |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Administrador que registró la entrada o el ajuste |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del movimiento en UTC |

### sale_incident

Error reportado sobre una venta finalizada para revisión del administrador (D-24). Registrar una incidencia no cambia dinero ni existencias; el flujo de reversión financiera sigue abierto en P-07.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_incident_id | int | no | identity | PK |  | Llave sustituta |
| sale_id | int | no |  | FK → sale.sale_id |  | Venta finalizada a la que se refiere la incidencia |
| reported_by_account_id | int | no |  | FK → user_account.user_account_id |  | Cajero que la reportó |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del reporte en UTC |
| description | nvarchar(500) | no |  |  |  | Qué salió mal |
| review_state | varchar(12) | no | open |  | CK review_state in (open, reviewed, closed) | Estado de la revisión |
| reviewed_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when review_state <> open | Administrador que la revisó |
| reviewed_at | datetime2(3) | sí |  |  |  | Instante de la revisión en UTC |
| review_outcome | nvarchar(500) | sí |  |  |  | Resultado registrado por el administrador |

### appointment_status_log

Bitácora de estados de cita con los campos que exige la fuente (S1 p. 4) más estado anterior y nuevo, actor y motivo. Solo inserción y consulta; ningún rol puede actualizar ni borrar filas (RN-17).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_log_id | bigint | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | Cita cuyo estado cambió |
| appointment_folio | varchar(20) | no |  |  |  | Folio de la cita, instantánea |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Fecha y hora del movimiento en UTC |
| old_status_id | tinyint | sí |  | FK → appointment_status.appointment_status_id |  | Estado anterior; nulo al crear |
| new_status_id | tinyint | no |  | FK → appointment_status.appointment_status_id |  | Estado de cita resultante |
| appointment_start_at | datetime2(3) | no |  |  |  | Fecha y hora de la cita, instantánea |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Identificador de especialidad, instantánea |
| price | decimal(12,2) | no |  |  | CK price >= 0 | Costo de la cita, instantánea |
| cancellation_policy_id | smallint | no |  | FK → cancellation_policy.cancellation_policy_id |  | Política de cancelación aplicada, instantánea |
| refunded_amount | decimal(12,2) | no | 0 |  | CK refunded_amount >= 0 | Derecho a devolución registrado con el cambio; el cero se guarda explícitamente |
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Quién realizó el cambio; sistema para la verificación de pago y el vencimiento |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta que realizó el cambio |
| reason | nvarchar(300) | sí |  |  |  | Motivo registrado con cancelaciones y resoluciones |

### consultation_history_log

Bitácora de historial de consulta doctor–paciente con los campos que exige la fuente (S1 p. 4), escrita en los resultados de consulta y en las decisiones sobre solicitudes de cancelación. La referencia de la receta es un valor opaco para recepción (RN-14). Solo inserción y consulta (RN-17).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_history_log_id | bigint | no | identity | PK |  | Identificador del historial |
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Usuario que realiza la acción |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta del actor |
| client_ip | varchar(45) | sí |  |  |  | Máquina o dirección IP, opcional en la fuente |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | Cita involucrada |
| appointment_folio | varchar(20) | no |  |  |  | Folio de la cita, instantánea |
| appointment_date | date | no |  |  |  | Fecha de la cita en hora local del hospital, instantánea |
| appointment_time | time(0) | no |  |  |  | Hora de la cita en hora local del hospital, instantánea |
| patient_id | int | no |  | FK → patient.patient_id |  | Identificador del paciente |
| prescription_folio | varchar(20) | sí |  |  |  | Folio de la receta, opaco para recepción |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Identificador del doctor |
| consultation_outcome | varchar(20) | no |  |  | CK consultation_outcome in (completed, no_show, canceled_by_doctor, request_rejected) | Estado de la consulta; la fuente nombra atendida y no acudió, los otros dos registran el trámite de cancelación |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad, instantánea |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id |  | Consultorio, instantánea |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |

### account_event_log

Bitácora de solo inserción de eventos de cuenta (D-27; RN-44), con la llave interna de la cuenta y nunca con el identificador de inicio de sesión con formato: creación de cuentas de personal, emisión del identificador institucional, desactivación, reactivación, cambios de rol, cambios de especialidad del doctor, intentos rechazados de modificar un identificador e intentos de inicio de sesión. Una recepcionista aparece como actor del alta y la desactivación de cuentas de cajero (D-28); la reactivación y los cambios de rol siempre tienen como actor a un administrador o al sistema. Solo inserción y consulta (RN-17); ningún rol de la aplicación actualiza ni borra filas.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| account_event_log_id | bigint | no | identity | PK |  | Llave sustituta |
| user_account_id | int | sí |  | FK → user_account.user_account_id | CK present unless event_type = login_failed | Cuenta en cuestión, por llave interna; nulo solo para un inicio de sesión fallido que no coincidió con ninguna cuenta |
| event_type | varchar(32) | no |  |  | CK event_type in (account_created, identifier_issued, deactivated, reactivated, role_changed, specialty_changed, identifier_change_rejected, login_succeeded, login_failed) | Qué ocurrió |
| attempted_login | nvarchar(254) | sí |  |  | CK present when event_type = login_failed and user_account_id is null | Valor de inicio de sesión capturado en un intento fallido que no coincidió con ninguna cuenta, normalizado; nunca una contraseña |
| old_value | nvarchar(100) | sí |  |  |  | Valor anterior en cambios de rol y especialidad, o el identificador que una edición intentó cambiar |
| new_value | nvarchar(100) | sí |  |  |  | Valor nuevo en cambios de rol y especialidad, el identificador emitido o el reemplazo rechazado |
| actor_kind | varchar(14) | no |  |  | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Quién actuó; system para eventos automáticos |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Llave interna del actor |
| client_ip | varchar(45) | sí |  |  |  | Dirección del cliente cuando se conoce |
| reason | nvarchar(300) | sí |  |  | CK present when event_type in (deactivated, identifier_change_rejected) | Motivo registrado en desactivaciones y ediciones rechazadas |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |
