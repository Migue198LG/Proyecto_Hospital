# Modelo de datos y diccionario de datos

Estado: borrador v0.19, 2026-12-07 (integración de la rama `avance-tercera-entrega`, cuyas decisiones prevalecen: sus entradas del 2026-11-30, marcadas «rama», se suman a las v0.14 a v0.18 de main; la base que construye `espanol/DB/` todavía no sigue D-120, D-123 ni D-132, así que conserva `prescription_addendum`, las columnas del servicio personalizado y `doctor_unavailability` hasta que se alinee su código); v0.18, 2026-12-07 (D-150: `user_account.must_change_password` marca una cuenta cuya contraseña fijó otra persona, y el titular debe cambiarla antes de usar el sistema; el número de tablas no cambia); v0.17, 2026-12-07 (corrección del hallazgo F14 del escaneo de seguridad de main: `prescription.doctor_name_snapshot` y `prescription.patient_name_snapshot` pasan de nvarchar(180) a nvarchar(200), porque un nombre de paciente de tres partes de 60 caracteres con dos espacios mide 182 y el de un doctor con su título hasta 189 (con el título «Dr(a).»), así que la consulta de ese paciente nunca podía cerrarse; el número de tablas no cambia); v0.16, 2026-12-06 (actualización por ADM-28, PROVISIONAL: se agrega `catalog_change_log` al grupo Bitácoras, una bitácora de solo inserción de los cambios del catálogo de servicios; 52 tablas); v0.15, 2026-12-02 (actualización por SPEC-009: se agrega `user_session` al grupo Acceso y sale de las tablas diferidas, `user_account.password_hash` registra Argon2id (D-88), `user_account.login_email` gana el CHECK de minúsculas y `account_event_log` gana el evento `contact_changed`; 51 tablas); v0.14, 2026-12-01 (actualización por SPEC-015: la verificación de receta del cajero pasa de `sale_line` a la nueva `sale_prescription_verification`, una fila por venta, por lo que `sale_line` pierde sus ocho columnas de verificación, `sale` gana `collection_token` para el cobro idempotente y un CHECK del formato del folio del ticket, y las ventas, líneas, verificaciones y movimientos de inventario son de solo inserción; 50 tablas); rama v0.17, 2026-11-30 (actualización por D-132 y D-133: no se modelan las ausencias de los doctores, así que se elimina `doctor_unavailability` con sus relaciones con `doctor` y con `user_account`, la disponibilidad de un doctor es su jornada menos las citas ya reservadas, y `vw_doctor_schedule` lee solo bloques y citas; solo el tutor desvincula a un menor, así que `patient_guardian.unlinked_by_account_id` es la cuenta propia del tutor; 47 tablas); rama v0.16, 2026-11-30 (actualización por D-131: el sistema pone en No acudió una consulta sin registro de llegada una vez que pasa el inicio + 15 minutos, así que las entradas 2 → 7 de `appointment_status_log` y `consultation_history_log` llevan actor_kind `system`, el trabajo propuesto `usp_mark_consultation_no_shows` las registra como la inasistencia de servicios de D-83, y `vw_reception_follow_up_queue` ya no lista consultas en espera de un No acudió; no cambia ninguna tabla ni columna, siguen 48 tablas); rama v0.15, 2026-11-30 (actualización por D-123–D-130: no existe `Servicio personalizado`, así que `service` pierde `is_custom` con su índice único `uq_service_custom` y la verificación sobre `is_online_bookable`, y `service_request` pierde `custom_description` y `custom_reason`; los procedimientos de desactivación revisan las guardas para pacientes, doctores y técnicos; `schedule_block` no tiene descansos y `doctor_unavailability` registra la ausencia de un doctor, ambos mantenidos por recepción; un `check_in` registrado exige una identificación oficial y es definitivo; un cliente sin cuenta recibe el resultado impreso en papel, y el registro nunca se vincula a una cuenta de paciente y se conserva indefinidamente; recepción lee la bitácora de estados de cita en el detalle de cada cita; siguen siendo 48 tablas); rama v0.14, 2026-11-30 (actualización por D-120–D-122: una receta emitida es definitiva, así que se elimina `prescription_addendum`; un resultado de servicio se genera una sola vez con una plantilla genérica, nunca se corrige y se conserva indefinidamente, así que `service_result` pierde `version_number`, `template_code`, `graph_data`, `generated_by_kind` y `generated_by_account_id` y conserva una fila por servicio realizado; `account_event_log` gana `contact_data_changed` y `doctor_data_corrected`; `schedule_block` y `doctor_unavailability` los mantiene recepción; `cancellation_request` registra que la solicitud y su decisión ocurren antes del inicio; 48 tablas); v0.13, 2026-11-29 (actualización por D-84: cada técnico pertenece a exactamente un laboratorio, que recepción registra en el registro de personal y que es la habilitación del técnico, así que se retira `technician_qualification`, `technician` gana `specialty_id` (nulo para el Laboratorio de Servicios generales) y `account_event_log` gana el evento `technician_laboratory_changed`; 49 tablas); v0.12, 2026-11-29 (actualización por D-83: comprar un servicio funciona como comprar un medicamento, así que una reserva de servicios se crea ya pagada, en línea con su pago simulado verificado o en el hospital cuando caja cobra la compra que registró recepción, sin línea de captura, plazo ni vencimiento; se eliminan `service_payment_incident` y `payment_reference_item`; `payment_reference` cubre solo citas, `online_payment` también paga una reserva de servicios y `refund_request` pierde `service_booking_id`; `service_booking` pierde `state` y `payment_deadline_at`, y sus canales pasan a ser en línea y caja; `service_request` conserva solo sus estados de realización (por realizar, llegada registrada, realizado, no acudió) y registra el laboratorio donde se realiza, y pierde sus columnas de origen, persona, pago, solicitante, consultorio y horas reales; `service` pierde `requires_scheduling` y `payment_before_fulfillment`, y `hospital_shift` pierde `cash_desk_sells_services`; 50 tablas); v0.11, 2026-11-29 (actualización por D-79–D-81: el reembolso de una consulta incompleta no requiere validación del administrador, así que `consultation_follow_up_case` pierde `refund_decision`, `decided_by_account_id`, `decided_at` y `decision_reason`, y su `case_state` conserva solo awaiting_choice y closed; el paciente reserva un seguimiento o una reposición sin costo por cita original dentro de 48 horas, así que `appointment_replacement` gana índices únicos sobre la cita original y sobre el caso, y el plazo se deriva de `opened_at` o del registro del No acudió; y `appointment_status` gana el estado 8 Atención incompleta; siguen 52 tablas); v0.10, 2026-11-29 (actualización por D-78: los servicios no son cancelables, así que `cancellation_policy` conserva solo versiones de consultas y pierde `applies_to`, `service_booking` pierde `cancellation_policy_id`, el estado `canceled`, `canceled_at`, `canceled_by_account_id` y `cancel_reason`, y `refund_request` pierde el origen `service_booking_cancellation`; siguen siendo 52 tablas); v0.9, 2026-11-28 (actualización por D-77: se elimina la orden de servicio opcional, así que `service_order` deja su lugar a `prescription_service_item`, las líneas de servicios que el doctor escribe en la receta, y `service_request` pierde el vínculo con la orden y su origen; siguen siendo 52 tablas); v0.8, 2026-11-28 (actualización por D-76: el sistema no envía ningún correo, así que se eliminan `prescription_email_delivery` y `prescription_email_attempt`; 52 tablas); v0.7, 2026-11-07 (actualización por D-54–D-57: agendas separadas de citas y servicios, la consulta registrada en la receta, sin orden de pago en el hospital y consultas incompletas; 54 tablas; la v0.6 del 2026-10-22 cubrió D-42–D-49 y la v0.5 del 2026-10-21 cubrió D-32–D-41). Fuente canónica del diccionario de datos (el libro de Excel se genera a partir de la sección "Diccionario de datos" con `../scripts/data_dictionary_xlsx.py`), del modelo lógico entidad-relación y de las notas de normalización. Las entidades provienen de S1 (`06-source-requirements.md`); las formas marcadas "(propuesto)" provienen de `../plans/2026-10-16-project-plan.md` a través de PRN-07–PRN-14 y no están aprobadas; las cláusulas marcadas "(D-24)" siguen las correcciones de revisión registradas en `00-context.md`; las cláusulas marcadas "(D-27)" y "(D-28)" siguen las decisiones sobre identificadores de inicio de sesión y cuentas de cajero del 2026-10-18; las tablas y cláusulas marcadas "(D-25)" siguen el flujo de consulta decidido el 2026-10-17 (orden de servicios y orden de pago pendiente); las marcadas "(D-26)" siguen las decisiones sobre servicios adicionales de la misma fecha (medicamentos recetados opcionales, pago antes o después de la realización, selección de servicios en línea, reserva de solo servicios, historial de realización, catálogo); D-30 y D-31 definen el autoguardado de consulta, la creación de la receta definitiva y su entrega por correo después de confirmar la transacción, que D-76 eliminó; las cláusulas marcadas "(D-32)" a "(D-41)" siguen las decisiones del responsable del proyecto del 2026-10-21 (turnos y rejilla, registro de llegada y técnicos, menores y tutores, permisos de cuentas, consultas incompletas, cancelación de servicios, ventas y anulaciones, precio del servicio personalizado, intentos automáticos de correo y acceso desde la red del hospital); las cláusulas marcadas "(D-42)" a "(D-49)" siguen las decisiones del responsable del proyecto del 2026-10-22 (seguimiento de consultas incompletas y validación de reembolsos, ventana de registro de llegada de consultas con No acudió y citas de reposición sin costo, servicios nocturnos y del mismo día, menores, tutores, cuentas adultas y registros de clientes sin cuenta, datos de salud reportados por el paciente, reactivación de recepcionistas y alcance de la revisión del administrador, generación de resultados de servicios y clasificación académica de recetas). La clasificación de medicamentos sigue D-49, que adopta para el modelo académico la clasificación investigada en `12-prescription-medicines-mexico.md`, y las columnas que siguen marcadas "(propuesto; docs/12; P-08; IQ-12)" siguen esa nota, pendiente de validación. Las tablas y cláusulas marcadas "(D-54)" a "(D-57)" siguen la revisión de la profesora del 2026-11-07, que retiró la orden de pago pendiente de D-25, los servicios agregados a la reserva de una consulta o realizados en la consulta y la tabla separada de consulta; las cláusulas marcadas "(D-77)" siguen la instrucción del responsable del proyecto del 2026-11-28, que eliminó la orden de servicio opcional de D-54; las cláusulas marcadas "(D-79)" a "(D-81)" siguen las instrucciones del propietario del proyecto del 2026-11-29 (el reembolso de una consulta incompleta sin validación del administrador, el seguimiento y la reposición sin costo reservados por el paciente dentro de 48 horas y el estado de cita 8 Atención incompleta); las cláusulas marcadas "(D-83)" siguen la instrucción del propietario del proyecto de la misma fecha de que un servicio se compra como un medicamento (se paga antes de realizarse, se reserva desde el siguiente espacio de 30 minutos hasta tres meses después en cualquier turno, se realiza en el laboratorio de su especialidad o en el Laboratorio de Servicios generales, y el sistema lo marca como realizado o no acudió); las cláusulas marcadas "(D-84)" siguen la instrucción del propietario del proyecto de la misma fecha de que recepción coloca a cada técnico en el laboratorio de la especialidad a la que pertenece, o en el Laboratorio de Servicios generales; las cláusulas marcadas "(D-120)" a "(D-130)" siguen las instrucciones del propietario del proyecto del 2026-11-30 (la receta definitiva, el perfil y las vistas del doctor, sin servicio personalizado, el registro de adultos por recepción, las guardas de desactivación, las jornadas sin descansos, la identidad y el carácter definitivo del registro de llegada, los resultados de los clientes sin cuenta y las vistas de historial y detalle de recepción). Nada de lo descrito aquí está implementado; el esquema SQL se derivará de este documento en un hito posterior.

## 1. Estado y convenciones

- Nombres: `snake_case` en inglés; nombres de tabla en singular; llave sustituta `<table>_id`; `created_at` para el instante de inserción; columnas de actor `actor_account_id` (nulable) con `actor_kind`, cuyos valores incluyen `system` para procesos e integraciones (propuesto).
- Tipos: los instantes son `datetime2(3)` en UTC con `SYSUTCDATETIME()` como reloj; las fechas de calendario son `date`; las horas locales recurrentes son `time(0)`; el dinero es `decimal(12,2)` en MXN; el texto libre es `nvarchar`; los códigos son `varchar` (propuesto).
- Catálogos fijos: los ocho estados de cita son los siete de la fuente con su numeración y el estado 8 Atención incompleta (RN-09; D-81); los cinco roles siguen D-01, y los técnicos son registros de personal, no un rol (D-33); los tres turnos del hospital siguen D-32 (`hospital_shift`).
- Agenda (D-32): rejilla de 30 minutos en `:00`/`:30` con intervalos que incluyen el inicio y excluyen el fin; una consulta ocupa cuatro espacios (dos horas) completos dentro del turno matutino o vespertino; un servicio ocupa dos espacios (una hora) en cualquier turno y puede cruzar la medianoche solo dentro de la ventana nocturna. Los índices únicos filtrados sobre instantes de inicio solo detectan inicios idénticos, así que los procedimientos de reserva también rechazan intervalos traslapados del mismo doctor, consultorio, paciente y técnico bajo el bloqueo del recurso (propuesto); una tabla de ocupación de espacios queda diferida (sección 6).
- Identificadores de inicio de sesión (D-27): los pacientes inician sesión con `user_account.login_email`; el personal inicia sesión con `user_account.institutional_login_id`, construido por el sistema a partir del prefijo del rol en `role.login_prefix`, el código de especialidad del doctor al emitirlo en `specialty.institutional_code` y una secuencia de SQL Server por rol (sección 7). Las llaves internas nunca cambian y son los únicos valores usados en relaciones y registros de bitácora. Los técnicos no tienen cuenta ni reciben identificador (D-33).
- Dinero: los derechos de devolución se redondean a dos decimales con empates alejándose de cero; cada medicamento tiene una unidad vendible explícita compartida por existencias y ventas (D-24). Los precios de catálogo (consulta, servicio, medicamento) son estrictamente positivos, de modo que toda línea de captura tiene un monto por pagar y no existen conceptos de catálogo gratuitos en esta versión (propuesto); el único documento con precio cero es una cita de reposición o de seguimiento sin costo, que congela 0.00 y nunca se cobra (D-42/D-43); los totales, derechos y reembolsos pueden ser cero.
- Hora del pago: la hora de pago verificada por el proveedor y las horas de recepción y verificación del sistema son columnas separadas; la verificación del plazo es inclusiva (D-24).
- Congelación: una cita guarda la especialidad, el consultorio, el precio, la política, el inicio y el fin que aplicaban al agendarla (PRN-05); una receta emitida guarda los datos del doctor y del paciente tal como se imprimieron (D-55).
- Datos de personas (D-45/D-46): `gender` es una sola columna con la misma lista de valores en `patient`, `guardian` y `walk_in_customer`; la lista sigue abierta (P-09), y S1 no nombra ningún campo de sexo ni de género. La estatura, el peso y las alergias reportados por el paciente se agregan como filas nuevas que nunca sobrescriben un valor anterior ni una entrada clínica.
- Formato del diccionario: un encabezado `### table_name` por tabla, un párrafo con su propósito y después una tabla con exactamente las columnas Columna, Tipo, Nulo, Predeterminado, Clave, Restricciones y Descripción. `Nulo` es `sí` o `no`; `Clave` es `PK`, `FK → tabla.columna` o vacío. El exportador rechaza cualquier desviación. Cada índice único se escribe `UQ uq_<nombre>` en la fila de su primera columna, seguido, cuando es compuesto o filtrado, de `filtered`, su tupla ordenada de columnas y su cláusula where; `scripts/er_relationships.py` rechaza un índice único sin nombre o cuya tupla omite la columna de la fila (convención de nombres propuesta).

## 2. Inventario de entidades

Leyenda de la base: S1 = entidad exigida por la fuente; S1\* = entidad de la fuente cuya forma sigue una propuesta; P = tabla que existe solo por una propuesta. El conteo es de 51 tablas (cuatro de ellas, `user_session`, `sale_prescription_verification`, `service_payment_incident` y `catalog_change_log`, vienen de la construcción provisional de la segunda entrega y se revisan cuando se reconstruya el modelo final); es un punto de partida, no un compromiso.

| Grupo | Tabla | Propósito | Base |
| --- | --- | --- | --- |
| Acceso | `role` | Cinco roles fijos con el prefijo de inicio de sesión de los roles de personal | D-01; D-27; exención de conteo de filas (IQ-06) |
| Acceso | `user_account` | Identidad de inicio de sesión con un rol: correo registrado para pacientes y tutores con cuenta, identificador institucional generado por el sistema para el personal, hash de contraseña, estado activo con instantes de desactivación y reactivación | Módulo de login de S1; D-27; D-34/D-35/D-47; un rol por cuenta D-71 |
| Acceso | `user_session` | Una fila por sesión del servidor: el hash SHA-256 del token opaco de sesión (el token nunca llega a la base de datos), su cuenta dueña, la última actividad, el vencimiento absoluto opcional y el instante y el motivo de revocación; se guarda y cambia solo con procedimientos almacenados | SPEC-009; D-51; D-65; pendiente del visto bueno del dueño de una tabla de sesiones frente a una columna de versión de sesión en la cuenta (puntos abiertos de P-10) |
| Personas | `employee` | Número de empleado, fecha de ingreso, nombre estructurado, CURP, contacto, cuenta que lo registró, bandera de activo; sin cuenta solo para técnicos | S1; D-33/D-35 |
| Personas | `doctor` | Extensión uno a uno de employee: cédula profesional, especialidad actual y la especialidad congelada al emitir el identificador institucional; recepción corrige los datos sensibles, y el doctor edita solo el correo y el teléfono de contacto del empleado (D-121) | S1; RN-12/RN-13; D-27; D-121 |
| Personas | `technician` | Extensión uno a uno de employee para técnicos: un registro de personal gestionado sin cuenta ni identificador, con el único laboratorio al que pertenece el técnico (el de una especialidad, o el Laboratorio de Servicios generales cuando es nulo), que es su habilitación | D-33; D-35; D-84 |
| Personas | `patient` | Nombre estructurado, fecha de nacimiento, género opcional, CURP y datos de contacto opcionales, cuenta opcional y el instante en que la cuenta adulta de quien dejó de ser menor se vinculó al registro | S1\*; D-34; D-45; D-67; D-68 (P-09/P-31) |
| Personas | `self_reported_health_entry` | Valores de estatura y peso de solo inserción que el paciente reporta en el alta o actualiza después, separados de las mediciones clínicas; los valores anteriores se conservan | D-34; D-46; D-61 |
| Personas | `guardian` | Tutor de menores: nombre estructurado, fecha de nacimiento, género, contacto, cuenta propia opcional; también el registro de un tutor presente en el servicio en persona de un menor | D-34; D-45; D-67 (P-09/P-31) |
| Personas | `patient_guardian` | Vínculo entre un menor y un tutor con el parentesco, actores e instantes de vinculación y desvinculación, motivo de término, incluido el término automático al vincularse la cuenta adulta de quien dejó de ser menor; un vínculo activo por menor; solo el tutor desvincula (D-133) | D-34; D-45; D-67; D-133 (P-31) |
| Personas | `walk_in_customer` | Cliente sin cuenta de un servicio en persona: nombre estructurado, género, fecha de nacimiento, un medio de contacto (teléfono o correo), o ninguno propio para un menor, que usa el del tutor que lo acompaña, recepcionista que lo registra y, para un menor, el tutor que lo acompaña, siempre presente, y el parentesco; nunca se vincula a una cuenta de paciente y se conserva indefinidamente | D-45; D-70; D-72; D-129 (P-09) |
| Catálogo | `specialty` | Nombre, código institucional de tres letras, precio de consulta vigente, bandera de activo | S1; RN-18/RN-19; D-27 |
| Catálogo | `consultation_room` | Código, nombre y piso del consultorio | S1 |
| Catálogo | `service` | Servicios adicionales con descripción, precio, alcance (general o de especialidad, que da el laboratorio donde se realiza), disponibilidad en línea y requisito de receta; no existe un servicio simple personalizado (D-123) | S1; RN-18; D-25; D-26; D-83; D-123; RN-38 |
| Catálogo | `specialty_service` | Enlace entre una especialidad y los servicios de alcance de especialidad de su catálogo, cargado con el catálogo adoptado; cada servicio de especialidad pertenece a una sola especialidad, cuyo laboratorio lo realiza (D-83); desde D-77 no limita los servicios que un doctor escribe en una receta | D-25; D-26 (resolvió P-20); D-77; D-83 |
| Catálogo | `medication` | Nombre, presentación, unidad vendible explícita, precio unitario, saldo de existencias en caché, clase de dispensación, requisito de receta derivado de la clase, indicador de antibiótico; sin fechas de caducidad | S1\*; unidad vendible D-24; D-38; clases D-49 (validación real P-08; IQ-12); saldo de existencias propuesto (P-08) |
| Catálogo | `hospital_shift` | Tres turnos fijos en hora local con las banderas de consulta y de servicio; la caja cobra servicios en todos los turnos (D-83) | D-32; D-83; exención (IQ-06) |
| Agenda | `schedule_block` | Bloque semanal de jornada: doctor, día, inicio y fin locales, un consultorio que nunca se asigna a dos doctores en horarios que se traslapen, fechas de vigencia; sin descansos, así que los bloques se llenan con consultas consecutivas de dos horas (D-127); lo mantiene recepción (D-121); no se modelan las ausencias de los doctores, así que la disponibilidad de un doctor son los bloques menos las citas reservadas (D-132) | Jornada de S1\*; D-73; D-121; D-127; D-132; PRN-07 |
| Agenda | `appointment_status` | Ocho estados fijos: los siete de S1 y el 8 Atención incompleta | S1; RN-09; D-81 (IQ-15); exención (IQ-06) |
| Agenda | `cancellation_policy` | Umbrales y porcentajes de devolución versionados para consultas, congelados en las citas; los servicios no son cancelables (D-78) | PRN-05; D-78; exención (IQ-06) |
| Agenda | `appointment` | Folio, paciente, doctor, especialidad/consultorio/turno/precio/política congelados, intervalo de dos horas en UTC, estado, plazo de pago, datos de cancelación; precio 0.00 para una cita de reposición o de seguimiento sin costo | S1\*; RN-01–RN-09; D-32; D-42/D-43; PRN-07/PRN-13 |
| Agenda | `cancellation_request` | Solicitud de cancelación del doctor con un motivo obligatorio y la decisión de recepción, ambas antes del inicio; estados pendiente, aprobada y rechazada (D-122) | S1\*; RN-08; D-36; D-122 |
| Agenda | `consultation_follow_up_case` | Consulta incompleta declarada por el doctor, recepción o el sistema: quién la declaró, motivo administrativo que se muestra al paciente, atención brindada y la receta incompleta, y la elección del paciente, que cierra el caso; sin decisión del administrador (D-79) y sin contenido clínico | D-36; D-42; D-57; D-79; D-80; D-81 |
| Agenda | `appointment_replacement` | Extensión uno a uno de una cita de consulta sin costo: la cita original que repone, una por cita original, el motivo (No acudió o consulta incompleta) y el caso de consulta incompleta al que da continuidad | D-42; D-43; D-80 |
| Agenda | `service_booking` | Reserva de servicios, en línea por el paciente o un tutor, o registrada por recepción y cobrada por caja: folio, paciente o cliente sin cuenta, canal, cuenta que reserva; se crea ya pagada, sin plazo ni vencimiento, y nunca se cancela ni se reembolsa (D-78; D-83) | D-26; D-44; D-78; D-83; RF-21 |
| Pagos | `payment_reference` | Línea de captura de una cita de consulta: referencia, costo de la consulta, instantes de emisión y vencimiento, estado; los servicios no tienen (D-83) | Pago de S1\*; D-04; D-54; D-83; PRN-09 (P-01) |
| Pagos | `payment_provider_event` | Notificaciones crudas del proveedor con clave de deduplicación, hora de pago del proveedor, horas de recepción y verificación del sistema, resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero; en la versión académica, los eventos del botón de pago simulado | P; D-24; D-38; D-50; PRN-04/PRN-09 (P-01/P-05) |
| Pagos | `online_payment` | Pago en línea verificado de la referencia de una cita, que marca la cita como pagada, o de una reserva de servicios, creada en la misma transacción: monto, identificador de transacción del proveedor, horas del proveedor y de verificación | S1\*; D-26; D-83; PRN-04 |
| Pagos | `refund_request` | Monto del derecho, clave de operación, estado de procesamiento, evidencia, para una cita (una cancelación o un pago no aplicado) o un caso de consulta incompleta cuyo paciente eligió el reembolso; los servicios no tienen reembolsos (D-78; D-83) | P; RN-07/RN-08; D-36/D-42/D-79; D-78; D-83; simulado D-38 (P-07) |
| Pagos | `guardian_access_grant` | Acceso con límite de tiempo para el tutor de un menor a la línea de captura y al estado de pago/reembolso de una cita, con vencimiento y reemisión tras verificar el contacto | D-24; conservado pendiente de P-31 desde que D-34 sustituyó a PRN-12 |
| Clínico | `medical_record` | Uno por paciente: tipo de sangre y marcador de estado de alergias | S1\* |
| Clínico | `patient_allergy` | Alergias multivaluadas como versiones vinculadas con origen (clínico o reportado por el paciente), autor, instante, estado inactivo, motivo y la versión que actualizan, una entrada clínica solo en una consulta posterior (D-120); una actualización del paciente agrega una versión reportada por el paciente y nunca edita una entrada clínica | S1\*; D-24; D-34; D-46; D-120; PRN-14; etiquetado y presentación D-61 |
| Clínico | `patient_condition` | Padecimientos previos multivaluados, mismo patrón versionado, que se actualizan solo en una consulta posterior | S1\*; D-24; D-120; PRN-14 |
| Clínico | `prescription` | Registro de la consulta y su receta: la inicia el doctor después del registro de llegada, se autoguarda mientras está en curso con hora de guardado y token de concurrencia, mediciones impresas en ella, hallazgos, diagnóstico, tratamiento, observaciones, resultado; se emite al cerrar explícitamente con folio, instante de emisión y datos congelados del doctor y del paciente; incompleta cuando la consulta no se puede completar; definitiva una vez emitida, sin adendas ni correcciones (D-120) | S1\*; D-30; D-55; D-57; D-120; RF-11/RF-12/RF-16 (IQ-04) |
| Clínico | `prescription_item` | Medicamentos multivaluados escritos por el doctor como texto con indicaciones, autoguardados mientras está en curso; sin vínculo con el catálogo | S1\*; D-56 |
| Clínico | `prescription_service_item` | Servicios multivaluados escritos por el doctor como texto con su indicación, autoguardados mientras está en curso; sin vínculo con el catálogo de servicios ni con ninguna reserva de servicios | D-77 |
| Servicios | `service_request` | Un servicio de una reserva de servicios: nombre y precio congelados, intervalo programado de una hora y turno, laboratorio donde se realiza, estado de realización (por realizar, llegada registrada, realizado, no acudió), técnico asignado en el registro de llegada con actor y hora de la asignación, e instante del resultado final; nunca se vincula a una consulta, una cita ni una receta | D-26; D-32; D-33; D-54; D-77; D-83; D-123; RN-33/RN-39; PRN-18 |
| Servicios | `check_in` | Registro de llegada en persona con recepción para una cita o una solicitud de servicio: recepcionista, instante, documento de identidad verificado, tutor presente, obligatorio para un menor; para una consulta o un servicio, desde 15 minutos antes hasta 15 minutos después del inicio; nunca se registra sin una identificación oficial, y es definitivo una vez registrado, sin corrección ni anulación, en todos los turnos | D-33; D-43; D-55; D-70; D-83; D-128; RN-51 |
| Servicios | `service_result` | Un resultado simulado por servicio realizado con la única plantilla genérica: valores de ejemplo y referencia al reporte PDF, sin gráficas; se genera cuando termina la hora del servicio con la llegada registrada; nunca se corrige y se conserva indefinidamente; un cliente sin cuenta lo recibe impreso en papel (D-129) | D-33; D-48; D-83; D-122; D-129; RN-53 |
| Servicios | `service_request_log` | Historial de solo inserción de eventos de solicitud, pago, realización y corrección con actor, motivo y hora | D-26; RN-17/RN-39 |
| Servicios | `service_payment_incident` | Incidencia «Servicio realizado sin pagar» que registra el sistema (D-105), con su monto, su estado (pendiente, pagada después, revisada) y la venta o la revisión que la cierra | D-94; D-105–D-107 |
| Ventas | `sale` | Cajero, paciente registrado, cliente sin cuenta de un servicio o comprador con nombre solo de medicamentos, estado borrador o finalizada, instante, folio del ticket, token de cobro | S1; RN-16/RN-22; estado borrador D-24; D-45; sin orden de pago D-56; SPEC-015 |
| Ventas | `sale_line` | Exactamente un medicamento o un servicio, cantidad, precio unitario congelado y la solicitud de servicio que paga cuando es un servicio | S1; D-26; RN-33; D-38; SPEC-015 |
| Ventas | `sale_prescription_verification` | La verificación de receta del cajero de una venta (una fila por venta): origen, la receta del hospital cuando es del hospital, quién verificó y cuándo, y para un antibiótico las dos comprobaciones y el destino del documento | D-38; D-49; RN-60; SPEC-015; forma de la evidencia propuesta (docs/12; P-08; IQ-12) |
| Ventas | `stock_movement` | Entradas, descuentos y ajustes inmutables en la unidad vendible, que concilian el saldo en caché | P; D-24; PRN-03 (P-08) |
| Ventas | `sale_incident` | **Retirada por D-119 (2026-12-01); se quitará del esquema.** Error registrado sobre una venta finalizada con motivo, cajero y resultado de la revisión del administrador; sin cambio de dinero ni existencias | D-24; flujo de reversión P-07 |
| Ventas | `sale_void_request` | **Retirada por D-119 (2026-12-01); se quitará del esquema.** Solicitud del cajero para anular una venta finalizada con motivo y evidencia, y la aprobación o el rechazo del administrador | D-38; RN-62; efecto abierto (P-07) |
| Bitácoras | `appointment_status_log` | Campos de la fuente más estado anterior y nuevo, actor, motivo | S1; RN-17 |
| Bitácoras | `consultation_history_log` | Campos de la fuente, incluida la IP opcional y la referencia opaca de la receta; resultado incomplete para una consulta incompleta | S1; RN-17; RN-14; D-57 |
| Bitácoras | `account_event_log` | Eventos de cuentas y registros de solo inserción: creación, emisión del identificador, desactivación, reactivación (de registros de pacientes, doctores, cajeros y técnicos por recepción, D-35, y de cuentas de recepcionista por el administrador, D-47), cambios de rol y de especialidad, ediciones rechazadas del identificador, intentos de inicio de sesión, eventos de registros de técnicos y pacientes sin cuenta, cambios del laboratorio de un técnico por recepción (D-84), correcciones de recepción a los datos de un doctor y cambios de datos de contacto del doctor (D-121) y vinculación automática de la cuenta adulta, con llaves internas | D-27; D-34; D-35; D-45; D-47; D-84; D-121; RN-17/RN-44 |
| Bitácoras | `catalog_change_log` | Bitácora de solo inserción de los cambios del catálogo de servicios: una fila por cada campo de un servicio que se crea o se cambia, con el valor anterior y el nuevo, el administrador que hizo el cambio y el instante. La escriben disparadores sobre `service` y `specialty_service`; se lee con un procedimiento paginado y filtrado | P; ADM-28; RN-17 |

Eliminadas por D-76 (2026-11-28): `prescription_email_delivery` y `prescription_email_attempt`, porque el sistema no envía ningún correo; la receta definitiva se consulta y descarga en un PDF generado a partir de los datos congelados en `prescription` (D-52).

Eliminada por D-77 (2026-11-28): `service_order`, junto con `service_request.service_order_id`, `service_request.clinical_indication` y el origen `consultation_order`, porque el doctor ya no genera una orden de servicio; los servicios indicados en una consulta son líneas de texto de la receta (`prescription_service_item`), y ninguna reserva ni solicitud de servicio se vincula a una consulta, una cita o una receta.

Eliminados por D-78 (2026-11-29): la versión de servicios y la columna `applies_to` de `cancellation_policy`; las columnas `cancellation_policy_id`, `canceled_at`, `canceled_by_account_id` y `cancel_reason` y el estado `canceled` de `service_booking`; y el origen `service_booking_cancellation` de `refund_request`, porque los servicios no son cancelables. `refund_request.service_booking_id` se conserva para un pago no aplicado de una reserva de servicios y para una cancelación por parte del hospital, que está pendiente (P-22).

Eliminados por D-79 (2026-11-29): `consultation_follow_up_case.refund_decision`, `decided_by_account_id`, `decided_at` y `decision_reason`, con sus verificaciones, la relación del administrador que decidía con `user_account` y los estados del caso `follow_up_pending`, `refund_review` y `refund_approved`, porque el reembolso de una consulta incompleta se crea cuando el paciente lo elige, sin validación, aprobación ni rechazo del administrador.

Eliminados por D-83 (2026-11-29): `service_payment_incident`, porque un servicio siempre se paga antes de realizarse, así que ya no existe un servicio realizado y sin pagar; `payment_reference_item`, porque los servicios no tienen línea de captura y la referencia de una cita cobra solo el costo de la consulta, que se guarda en `payment_reference.amount`; `payment_reference.service_booking_id` y `refund_request.service_booking_id`, porque una reserva de servicios no tiene referencia ni reembolso; `service_booking.state` y `service_booking.payment_deadline_at`, porque una reserva se crea ya pagada; las columnas `origin`, `patient_id`, `walk_in_customer_id`, `payment_timing`, `payment_state`, `payment_channel`, `paid_at`, `requested_by_kind`, `requested_by_account_id`, `requested_at`, `scheduled_room_id`, `started_at`, `completed_at`, `location` y `outcome_reason` de `service_request`, cuya persona, canal y pago se alcanzan por su reserva, cuyo lugar es su laboratorio (`laboratory_name_snapshot`) y cuyo instante final es `outcome_at`, junto con los estados de realización `canceled` y `failed`; `service.requires_scheduling` y `service.payment_before_fulfillment`, porque todo servicio tiene fecha y hora y se paga primero; y `hospital_shift.cash_desk_sells_services`, porque la caja cobra servicios en todos los turnos. Restaurados por D-94 en `019_servicios.sql` (2026-12-06): `service_payment_incident` con columnas revisadas, `service.payment_before_fulfillment` y `hospital_shift.cash_desk_sells_services`.

Eliminada por D-84 (2026-11-29): `technician_qualification`, con sus relaciones con `technician`, `service`, `specialty` y las cuentas que otorgaban y retiraban la habilitación en `user_account`, porque cada técnico pertenece a exactamente un laboratorio, registrado en `technician.specialty_id` (nulo para el Laboratorio de Servicios generales), y esa pertenencia es la habilitación que se comprueba en el registro de llegada, así que no hay una lista aparte de habilitaciones por servicio ni por especialidad.

Eliminadas por D-120 y D-122 (2026-11-30): `prescription_addendum`, con sus relaciones con `prescription` y `doctor`, porque una receta emitida es definitiva, sin adendas, correcciones ni versiones vinculadas; y las columnas `version_number`, `template_code`, `graph_data`, `generated_by_kind` y `generated_by_account_id` de `service_result`, con la relación de la cuenta que corregía con `user_account`, porque un resultado sale de la única plantilla genérica, sin gráficas, y nunca se corrige, así que cada servicio realizado tiene exactamente una fila de resultado.

Eliminadas por D-123 (2026-11-30): `service.is_custom`, con su índice único `uq_service_custom` y la verificación que mantenía el servicio personalizado fuera de la reserva en línea, y `service_request.custom_description` y `service_request.custom_reason`, porque no existe `Servicio personalizado`: todo servicio que se reserva o se vende es una entrada del catálogo.

Eliminada por D-132 (2026-11-30): `doctor_unavailability`, con sus relaciones con `doctor` y con la cuenta que la registraba en `user_account`, porque no se modelan las ausencias de los doctores: la disponibilidad de un doctor es su jornada (`schedule_block`) menos las citas ya reservadas, un doctor que no asistirá solicita la cancelación de cada cita, que recepción aprueba (RN-08; D-36), y recepción cambia la jornada hacia adelante (D-121).

## 3. Modelo lógico entidad-relación

<!-- er-relationships:start -->
Generado por `../scripts/er_relationships.py` a partir del diccionario de abajo; editar el diccionario, no estas tablas. Es el contenido semántico del diagrama entidad-relación en pata de gallo, que se encarga a Claude Design a partir del brief en español y que el repositorio no dibuja. Extremos de pata de gallo: `||` exactamente uno, `|o`/`o|` cero o uno, `o{` cero o más. El extremo del padre es opcional (`|o`) cuando la llave foránea acepta nulos; el extremo de la hija es cero o uno cuando la columna de llave foránea es la llave primaria o tiene una restricción de unicidad de una sola columna que aplica a todas las filas; una columna que es única solo junto con otras columnas, o solo para algunas filas (filtrada), da cero o más, igual que cualquier otra llave foránea (decisión G-1, 2026-10-19). Cada relación aparece una sola vez, en el panel cuyas tablas propias incluyen a la hija; las tablas propias muestran sus atributos (columnas con marcas PK y FK, y marca UK solo en una columna con restricción de unicidad incondicional de una sola columna) y las tablas de contexto se repiten sin atributos. Cualquier otro índice único del diccionario, sea compuesto, filtrado a algunas filas o filtrado a valores no nulos, se muestra a nivel de tabla con su nombre, sus columnas en orden y su cláusula where, y no da marca UK a ninguna de sus columnas. Los atributos compuestos y multivaluados aparecen como columnas y tablas hijas; ver la correspondencia en la sección 4.

### Panel 1: agenda y pagos en línea

Tablas propias (con atributos): `schedule_block`, `appointment_status`, `cancellation_policy`, `appointment`, `cancellation_request`, `service_booking`, `payment_reference`, `payment_provider_event`, `online_payment`, `refund_request`, `guardian_access_grant`, `consultation_follow_up_case`, `appointment_replacement`.

Tablas de contexto (sin atributos): `doctor`, `consultation_room`, `user_account`, `patient`, `specialty`, `hospital_shift`, `prescription`, `guardian`, `walk_in_customer`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `doctor` | `schedule_block` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `consultation_room` | `schedule_block` | `consultation_room_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `user_account` | `schedule_block` | `created_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 4 | `patient` | `appointment` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 5 | `doctor` | `appointment` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `specialty` | `appointment` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `consultation_room` | `appointment` | `consultation_room_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 8 | `hospital_shift` | `appointment` | `hospital_shift_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 9 | `cancellation_policy` | `appointment` | `cancellation_policy_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 10 | `appointment_status` | `appointment` | `appointment_status_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `user_account` | `appointment` | `booked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `user_account` | `appointment` | `canceled_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 13 | `appointment` | `cancellation_request` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 14 | `doctor` | `cancellation_request` | `requested_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 15 | `user_account` | `cancellation_request` | `decided_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 16 | `appointment` | `consultation_follow_up_case` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 17 | `prescription` | `consultation_follow_up_case` | `prescription_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `user_account` | `consultation_follow_up_case` | `opened_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 19 | `user_account` | `consultation_follow_up_case` | `patient_choice_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 20 | `appointment` | `appointment_replacement` | `appointment_replacement_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 21 | `appointment` | `appointment_replacement` | `replaces_appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 22 | `consultation_follow_up_case` | `appointment_replacement` | `consultation_follow_up_case_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 23 | `appointment` | `payment_reference` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 24 | `payment_reference` | `payment_provider_event` | `payment_reference_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 25 | `user_account` | `payment_provider_event` | `resolved_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 26 | `payment_reference` | `online_payment` | `payment_reference_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 27 | `service_booking` | `online_payment` | `service_booking_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 28 | `payment_provider_event` | `online_payment` | `payment_provider_event_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 29 | `appointment` | `refund_request` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 30 | `consultation_follow_up_case` | `refund_request` | `consultation_follow_up_case_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 31 | `online_payment` | `refund_request` | `online_payment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 32 | `user_account` | `refund_request` | `created_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 33 | `appointment` | `guardian_access_grant` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 34 | `patient` | `guardian_access_grant` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 35 | `guardian` | `guardian_access_grant` | `guardian_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 36 | `user_account` | `guardian_access_grant` | `issued_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 37 | `patient` | `service_booking` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 38 | `walk_in_customer` | `service_booking` | `walk_in_customer_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 39 | `user_account` | `service_booking` | `booked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |

### Panel 2: personas y registros clínicos

Tablas propias (con atributos): `role`, `user_account`, `employee`, `doctor`, `patient`, `self_reported_health_entry`, `medical_record`, `patient_allergy`, `patient_condition`, `prescription`, `prescription_item`, `prescription_service_item`, `technician`, `guardian`, `patient_guardian`.

Tablas de contexto (sin atributos): `specialty`, `appointment`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `role` | `user_account` | `role_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `user_account` | `employee` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 3 | `user_account` | `employee` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 4 | `employee` | `doctor` | `doctor_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 5 | `specialty` | `doctor` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `specialty` | `doctor` | `identifier_specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `employee` | `technician` | `technician_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 8 | `specialty` | `technician` | `specialty_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 9 | `user_account` | `patient` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 10 | `user_account` | `patient` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 11 | `patient` | `self_reported_health_entry` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `user_account` | `self_reported_health_entry` | `reported_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `user_account` | `guardian` | `user_account_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 14 | `user_account` | `guardian` | `registered_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 15 | `patient` | `patient_guardian` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `guardian` | `patient_guardian` | `guardian_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 17 | `user_account` | `patient_guardian` | `linked_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 18 | `user_account` | `patient_guardian` | `unlinked_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 19 | `patient` | `medical_record` | `patient_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 20 | `medical_record` | `patient_allergy` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 21 | `doctor` | `patient_allergy` | `recorded_by_doctor_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 22 | `user_account` | `patient_allergy` | `reported_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 23 | `patient_allergy` | `patient_allergy` | `supersedes_patient_allergy_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 24 | `medical_record` | `patient_condition` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 25 | `doctor` | `patient_condition` | `recorded_by_doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 26 | `patient_condition` | `patient_condition` | `supersedes_patient_condition_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 27 | `appointment` | `prescription` | `appointment_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 28 | `doctor` | `prescription` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 29 | `medical_record` | `prescription` | `medical_record_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 30 | `prescription` | `prescription_item` | `prescription_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 31 | `prescription` | `prescription_service_item` | `prescription_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |

### Panel 3: catálogos y bitácoras

Tablas propias (con atributos): `hospital_shift`, `specialty`, `consultation_room`, `service`, `specialty_service`, `medication`, `appointment_status_log`, `consultation_history_log`, `account_event_log`, `catalog_change_log`, `user_session`.

Tablas de contexto (sin atributos): `user_account`, `appointment`, `appointment_status`, `cancellation_policy`, `patient`, `doctor`, `employee`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `user_account` | `user_session` | `user_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `specialty` | `specialty_service` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `service` | `specialty_service` | `service_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 4 | `appointment` | `appointment_status_log` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 5 | `appointment_status` | `appointment_status_log` | `old_status_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 6 | `appointment_status` | `appointment_status_log` | `new_status_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 7 | `specialty` | `appointment_status_log` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 8 | `cancellation_policy` | `appointment_status_log` | `cancellation_policy_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 9 | `user_account` | `appointment_status_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `user_account` | `consultation_history_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 11 | `appointment` | `consultation_history_log` | `appointment_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `patient` | `consultation_history_log` | `patient_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 13 | `doctor` | `consultation_history_log` | `doctor_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 14 | `specialty` | `consultation_history_log` | `specialty_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 15 | `consultation_room` | `consultation_history_log` | `consultation_room_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `user_account` | `account_event_log` | `user_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `employee` | `account_event_log` | `employee_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `patient` | `account_event_log` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 19 | `user_account` | `account_event_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 20 | `user_account` | `catalog_change_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 4: solicitudes de servicios y realización

Tablas propias (con atributos): `service_request`, `service_request_log`, `check_in`, `service_result`, `walk_in_customer`, `service_payment_incident`.

Tablas de contexto (sin atributos): `guardian`, `user_account`, `service`, `service_booking`, `hospital_shift`, `technician`, `appointment`, `sale`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `guardian` | `walk_in_customer` | `guardian_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 2 | `user_account` | `walk_in_customer` | `registered_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 3 | `service` | `service_request` | `service_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 4 | `service_booking` | `service_request` | `service_booking_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 5 | `hospital_shift` | `service_request` | `scheduled_shift_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 6 | `technician` | `service_request` | `performed_by_technician_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 7 | `user_account` | `service_request` | `technician_assigned_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 8 | `appointment` | `check_in` | `appointment_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 9 | `service_request` | `check_in` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 10 | `user_account` | `check_in` | `checked_in_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `guardian` | `check_in` | `guardian_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 12 | `service_request` | `service_result` | `service_request_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 13 | `service_request` | `service_request_log` | `service_request_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 14 | `user_account` | `service_request_log` | `actor_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 15 | `service_request` | `service_payment_incident` | `service_request_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 16 | `user_account` | `service_payment_incident` | `recorded_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `sale` | `service_payment_incident` | `paid_by_sale_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 18 | `user_account` | `service_payment_incident` | `reviewed_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

### Panel 5: ventas e inventario

Tablas propias (con atributos): `sale`, `sale_line`, `sale_prescription_verification`, `stock_movement`, `sale_incident`, `sale_void_request`.

Tablas de contexto (sin atributos): `user_account`, `patient`, `walk_in_customer`, `medication`, `service`, `service_request`, `prescription`.

| # | Padre | Hija | Columna de llave foránea | Extremo del padre | Extremo de la hija |
| --- | --- | --- | --- | --- | --- |
| 1 | `user_account` | `sale` | `cashier_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 2 | `patient` | `sale` | `patient_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 3 | `walk_in_customer` | `sale` | `walk_in_customer_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 4 | `sale` | `sale_line` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 5 | `medication` | `sale_line` | `medication_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 6 | `service` | `sale_line` | `service_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 7 | `service_request` | `sale_line` | `service_request_id` | cero o uno (`\|o`) | cero o uno (`o\|`) |
| 8 | `sale` | `sale_prescription_verification` | `sale_id` | exactamente uno (`\|\|`) | cero o uno (`o\|`) |
| 9 | `prescription` | `sale_prescription_verification` | `prescription_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 10 | `user_account` | `sale_prescription_verification` | `verified_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 11 | `medication` | `stock_movement` | `medication_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 12 | `sale_line` | `stock_movement` | `sale_line_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 13 | `user_account` | `stock_movement` | `created_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 14 | `sale` | `sale_incident` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 15 | `user_account` | `sale_incident` | `reported_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 16 | `user_account` | `sale_incident` | `reviewed_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |
| 17 | `sale` | `sale_void_request` | `sale_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 18 | `user_account` | `sale_void_request` | `requested_by_account_id` | exactamente uno (`\|\|`) | cero o más (`o{`) |
| 19 | `user_account` | `sale_void_request` | `decided_by_account_id` | cero o uno (`\|o`) | cero o más (`o{`) |

Cobertura: 127 llaves foráneas en el diccionario, 127 relaciones listadas en los cinco paneles (39 en er-logical-scheduling-payments, 31 en er-logical-people-clinical, 20 en er-logical-catalogs-audit, 18 en er-logical-service-fulfillment, 19 en er-logical-orders-sales).
<!-- er-relationships:end -->

## 4. Atributos compuestos y multivaluados

El modelo lógico muestra los atributos compuestos como columnas separadas y los multivaluados como tablas hijas, como exige la notación pata de gallo. Esta tabla mantiene visibles los atributos conceptuales para la rúbrica.

| Atributo conceptual | Entidad | Representación en el modelo lógico | Motivo |
| --- | --- | --- | --- |
| Nombre completo (compuesto: nombres, apellido paterno, apellido materno) | Paciente, empleado, tutor, cliente sin cuenta | Columnas `first_name`, `last_name_paternal`, `last_name_maternal` | Valores atómicos (1FN); nomenclatura mexicana |
| Tutores (multivaluado; cada uno con nombre, fecha de nacimiento y parentesco con el menor) | Paciente (menor) | Entidad `guardian` con su nombre compuesto y tabla de vínculo `patient_guardian`, cuyo `relationship` pertenece al vínculo; un menor sin cuenta nombra a un tutor acompañante en `walk_in_customer`, con el parentesco ahí | D-34; D-45; una llave única filtrada permite un vínculo activo por menor, y los vínculos terminados quedan como filas de historial (D-67) |
| Alergias (multivaluado) | Expediente clínico | Tabla hija `patient_allergy`, con `source` para separar las entradas clínicas de las reportadas por el paciente, que este captura en el alta o actualiza después | PRN-14; versiones vinculadas, nunca se borran (D-24); D-34; D-46; etiquetado D-61 |
| Padecimientos previos (multivaluado) | Expediente clínico | Tabla hija `patient_condition` | PRN-14; versiones vinculadas (D-24) |
| Medicamentos y tratamientos (multivaluado) | Receta | Tabla hija `prescription_item` | Campos de la receta en S1 |
| Servicios indicados (multivaluado) | Receta | Tabla hija `prescription_service_item`, líneas de texto con su indicación | D-77; sin vínculo con el catálogo, impresos en la receta |
| Edad del paciente (derivado) | Paciente, receta | No se guarda en `patient`; se calcula a partir de `birth_date` en la fecha pertinente; se congela como `patient_age_years` en la receta al emitirla | Los documentos históricos no deben cambiar con el paso del tiempo |
| Peso y estatura (por episodio de atención) | Receta | Columnas `weight_kg`, `height_cm` en `prescription`, impresas en ella; el historial muestra los últimos valores | Reubicación propuesta (IQ-04); impresos según D-55 |
| Peso y estatura (reportados por el paciente; multivaluado: valores sucesivos) | Paciente | Tabla hija `self_reported_health_entry`, una fila de solo inserción por entrada, separada de los valores medidos; el valor vigente reportado por el paciente es la fila más reciente | D-34; D-46; el valor más reciente se muestra como vigente (D-61) |
| Medio de contacto (exactamente uno: teléfono o correo) | Cliente sin cuenta, tutor registrado en el servicio en persona de un menor | Columnas `phone` y `contact_email`, exactamente una presente | D-45 |
| Laboratorio del técnico (monovaluado desde D-84) | Técnico | Columna `technician.specialty_id`, el único laboratorio al que pertenece el técnico, nula para el Laboratorio de Servicios generales; la antigua tabla hija `technician_qualification` se retira | D-33; D-84 |
| Resultado del servicio (univaluado desde D-122) | Solicitud de servicio | Tabla hija `service_result`, una fila por servicio realizado, generada una sola vez y nunca corregida | D-33; D-122 |
| Servicios solicitados (multivaluado) | Reserva de servicios | Filas de `service_request` de la reserva, en línea o cobrada por caja | D-26; D-54; D-77; D-83; un registro por servicio reservado |

## 5. Notas de normalización

Toda tabla tiene una llave sustituta de una sola columna, salvo la unicidad compuesta de las tablas de líneas, así que las dependencias parciales (2FN) solo pueden aparecer en ellas; las notas siguientes se concentran en la atomicidad (1FN), las dependencias transitivas (3FN) y la diferencia entre un hecho histórico congelado y la duplicación no controlada.

| Entidad | Llave | Dependencias funcionales notables | 1FN | 2FN | 3FN | Instantánea frente a duplicación |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | paciente → partes del nombre, fecha de nacimiento, género opcional, CURP, contacto, cuenta y su instante de vinculación | Nombre compuesto dividido en columnas atómicas; alergias, padecimientos y mediciones reportadas por el paciente movidos a tablas hijas; tutores movidos a su propia entidad | Llave de una columna | La edad y la minoría de edad nunca se guardan; los datos del tutor dependen del tutor y el parentesco del vínculo | La estatura y el peso reportados por el paciente son filas de solo inserción de `self_reported_health_entry`, separadas de las mediciones de cada consulta (D-46; IQ-04) |
| `self_reported_health_entry` | `self_reported_health_entry_id` | entrada → paciente, estatura, peso, contexto, cuenta que reporta, instante | Una entrada es una fila; estatura y peso son columnas atómicas separadas | Llave de una columna | El valor vigente reportado por el paciente de cada medida se deriva de la fila más reciente y nunca se guarda en `patient` | Solo inserción: una actualización agrega una fila y nunca sobrescribe un valor anterior ni una medición clínica (D-46) |
| `guardian`, `patient_guardian` | `guardian_id`; id del vínculo; único filtrado activo `patient_id`, así que un menor tiene un tutor activo (D-67) | tutor → partes del nombre, fecha de nacimiento, género, contacto, cuenta; vínculo → parentesco, estado, actores, instantes, motivo de término | Los vínculos de tutela de un menor son filas, no un grupo repetitivo | Llaves de una columna | El parentesco depende del par, así que vive en el vínculo, no en el tutor ni en el paciente | Un tutor que también tiene registro de paciente se registra de forma independiente; relacionar ambos es P-31; los vínculos terminados, incluidos los que termina la vinculación automática de la cuenta adulta (D-45), quedan como filas de historial |
| `walk_in_customer` | `walk_in_customer_id` | cliente → partes del nombre, género, fecha de nacimiento, contacto, cuenta que lo registra, tutor acompañante y parentesco | Nombre compuesto dividido en columnas atómicas; el medio de contacto son dos columnas atómicas, exactamente una presente, o ninguna para el registro de un menor, que usa el medio de contacto del tutor que lo acompaña (D-72) | Llave de una columna | El parentesco depende del registro del cliente, que nombra a lo sumo un tutor acompañante, así que vive en el registro; los datos propios del tutor viven en `guardian` | `service_booking` y `sale` referencian el registro por llave en lugar de copiar el nombre (D-45); un cliente que regresa reutiliza el registro (D-58); el registro nunca se vincula a un registro ni a una cuenta de paciente y se conserva indefinidamente (D-129) |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; ids de las hijas; (`medical_record_id`, `line_number`) en cada hija | historial → tipo de sangre, estado de alergias; versión → descripción, autor, hora, estado, versión sustituida | Los grupos repetitivos se volvieron filas | Llaves de una columna | Una descripción no determina nada más | Las versiones vinculadas son historia clínica deliberada (D-24), no duplicación |
| `employee`, `doctor`, `technician` | `employee_id`; `doctor_id` = `technician_id` = `employee_id` | empleado → datos de la persona; doctor → cédula, especialidad; técnico → laboratorio (`specialty_id`), nota de habilitación | Atómico; un técnico pertenece a un solo laboratorio, así que su laboratorio es una columna, no una lista (D-84) | Llaves de una columna | El nombre de la especialidad vive en `specialty`; `doctor` y `technician` solo guardan el id, y el nombre del laboratorio se deriva de él (D-83; D-84) | Las extensiones uno a uno evitan columnas de cédula o de laboratorio nulas para los demás empleados; la fila de empleado de un técnico no tiene cuenta (D-33) |
| `role`, `user_account`, `account_event_log` | `role_id`; `user_account_id`; id de bitácora; `login_prefix`, `login_email` e `institutional_login_id` únicos | rol → código, prefijo; cuenta → rol, identificador de inicio de sesión, hash, estado, instantes; evento → tipo, valores, actor, hora | Una columna de identificador por canal, cada una atómica; los eventos son filas | Llaves de una columna | El prefijo del identificador lo determina el rol y su código de especialidad la especialidad del doctor al emitirlo: ambos se copian al identificador al crearlo como hechos de emisión validados una vez, nunca recalculados (D-27) | `institutional_login_id` es una instantánea congelada e inmutable por regla (RN-43); `doctor.identifier_specialty_id` mantiene la especialidad de emisión separada de la `specialty_id` actual; la bitácora de eventos es historial de solo inserción (RN-17) |
| `specialty`, `consultation_room`, `service`, `medication`, `hospital_shift` | ids propios; código de turno único | id → nombre, precio vigente, unidad, bandera de activo; medicamento → clase de dispensación, requisito de receta, indicador de antibiótico; turno → horas locales y banderas | Atómico | Llaves de una columna | Los precios dependen solo del id de catálogo; `requires_prescription` lo determina `dispensing_class` (D-49) y `crosses_midnight` las horas del turno; ambos se conservan con un CHECK que los amarra (propuesto) | Valores vigentes; `appointment` y `sale_line` congelan el precio en vigor (PRN-05), un hecho con marca de tiempo y no una dependencia transitiva |
| `schedule_block` | `schedule_block_id` | bloque → doctor, día, horas locales, consultorio, fechas de vigencia | Sin descansos: un bloque se llena con consultas consecutivas de dos horas (D-127), y no se modelan las ausencias de los doctores (D-132) | Llaves de una columna | Consultorio referenciado por id | Las fechas de vigencia versionan la jornada sin sobrescribir la historia; un consultorio nunca se asigna a dos doctores en horarios que se traslapen (D-73) |
| `appointment` | `appointment_id` | cita → paciente, doctor, intervalo, turno, estado, plazo, especialidad, consultorio, precio y política congelados, grupo de cancelación | Atómico; los datos de cancelación son un grupo opcional | Llave de una columna | `specialty_id`, `price` y `cancellation_policy_id` son copias de los hechos en vigor al agendar y dependen de la cita, no de la especialidad actual del doctor; `hospital_shift_id` lo determinan el inicio y el catálogo de turnos y se conserva como hecho congelado validado (propuesto) | Exigido por PRN-05 y por los campos de la bitácora; `end_at` se deriva de `start_at` (dos horas, D-32) y se conserva con un CHECK para indexar; una cita de reposición sin costo congela el precio 0.00 (D-42/D-43) |
| `appointment_replacement` | `appointment_replacement_id` = `appointment_id` de la cita sin costo; `replaces_appointment_id` único; caso único cuando existe | reposición → cita original, motivo, caso | Atómico | Llave de una columna | El caso lo determina la cita original, cuyo caso es único; se conserva como referencia validada porque D-42 vincula la cita de seguimiento con su caso (regla entre tablas) | Extensión uno a uno, como `doctor`, para que las citas ordinarias no lleven columnas de reposición; a lo sumo una cita sin costo por cita original (D-80) |
| `consultation_follow_up_case` | `consultation_follow_up_case_id`; `appointment_id` único | caso → motivo administrativo, atención brindada, elección, estado | La elección es un grupo de columnas opcional | Llave de una columna | El estado lo determina la elección y se conserva con un CHECK que los liga (propuesto); el monto del reembolso y su ejecución viven en `refund_request`; las citas de seguimiento referencian el caso desde `appointment_replacement` | Un caso por cita; sin contenido clínico (D-42); la elección se escribe una sola vez; lo declara el doctor, recepción o el sistema (D-57); sin decisión del administrador (D-79) |
| `payment_reference`, `online_payment`, `payment_provider_event`, `service_booking` | ids propios; cita única en la referencia; referencia o reserva única en el pago; `dedup_key` única; `provider_transaction_id` único | referencia → cita, monto, vigencia, estado; evento → carga cruda, tres instantes, resultado de conciliación, resolución; pago → referencia o reserva, monto, horas; reserva → paciente o cliente sin cuenta, canal, cuenta que reserva | La carga cruda es un solo atributo de texto; una referencia no tiene partidas, porque cobra solo el costo de la consulta (D-83) | Llaves de una columna | El monto de la referencia es el precio congelado de la cita, guardado como el valor impreso; el resultado de conciliación y la resolución dependen del evento; una reserva de servicios no guarda plazo ni estado de pago, porque se crea ya pagada (D-83) | `provider_paid_at`, `received_at` y `verified_at` son hechos distintos (D-24); `online_payment` copia monto y horas del evento verificado como la instantánea que marcó la cita como pagada o evidenció el pago de la reserva creada con él (D-26; D-83) |
| `refund_request` | `refund_request_id`; `operation_key` única; caso de seguimiento único cuando existe | solicitud → monto, origen, estado, evidencia, caso | Atómico | Llave de una columna | El monto depende de la solicitud, no de la política vigente | El derecho es una instantánea calculada con la regla de redondeo de D-24; 100 % para un caso de consulta incompleta cuyo paciente eligió el reembolso (D-36; D-79) |
| `prescription` | `prescription_id`; `appointment_id` único; `folio` único al emitirse | receta → estado, instantes, mediciones, textos, instantáneas de emisión | Atómico; definitiva una vez emitida, sin adendas ni correcciones (D-120) | Llaves de una columna | `doctor_id` y `medical_record_id` quedan determinados por la cita y el paciente; se conservan como redundancia controlada protegida por un CHECK o trigger que exige coincidencia; la antigua tabla `consultation` duplicaba esta en una relación uno a uno obligatoria y se fusionó con ella (D-55) | Las instantáneas de doctor y paciente son hechos de emisión; peso y estatura por consulta (IQ-04) |
| `prescription_item` | (`prescription_id`, `line_number`) | línea → texto del medicamento e indicaciones | Las líneas de medicamento son filas | Los atributos de línea dependen de toda su llave | Las líneas no tienen referencia al catálogo (D-56) | Las líneas son datos de trabajo mientras la receta está en curso y se congelan al emitirla |
| `prescription_service_item` | (`prescription_id`, `line_number`) | línea → texto del servicio e indicación | Las líneas de servicio son filas | Los atributos de línea dependen de toda su llave | Las líneas no tienen referencia al catálogo ni vínculo con una reserva o solicitud de servicio (D-77) | Las líneas son datos de trabajo mientras la receta está en curso y se congelan al emitirla |
| `sale`, `sale_line`, `sale_prescription_verification`, `stock_movement`, `sale_incident`, `sale_void_request` | `sale_id`; (`sale_id`, `line_number`); `sale_id` en la verificación (una por venta); ids de movimiento, incidencia y solicitud de anulación; solicitud pendiente única filtrada por venta; `collection_token` único filtrado | venta → cajero, comprador, estado, total, token de cobro; línea → artículo, cantidad, precio unitario; verificación → origen, receta, quien verifica, instante, comprobaciones del antibiótico y destino del documento; solicitud de anulación → solicitante, motivo, evidencia, estado, quien decide | Columnas excluyentes (paciente, cliente sin cuenta o nombre del comprador; medicamento o servicio; receta del hospital presente exactamente cuando el origen es hospital) con CHECK | Los atributos de la línea dependen de toda la llave de línea; la verificación depende solo de la venta, así que es una tabla aparte en lugar de repetir la misma evidencia en cada línea | `total_amount` se deriva de las líneas; se guarda solo al finalizar como el valor congelado del ticket | `unit_price` se congela; `medication.stock_quantity` es un saldo derivado controlado que se concilia contra los movimientos; las ventas, líneas, verificaciones y movimientos son de solo inserción (D-38) y la decisión de anulación se escribe una sola vez |
| `service_request`, `service_request_log` | `service_request_id`; id de bitácora | solicitud → servicio, reserva, nombre y precio congelados, intervalo y turno, laboratorio, estado de realización, técnico y su asignación, instante del resultado final; entrada de bitácora → aspecto, valores, actor, hora | Una fila por servicio reservado; el estado de realización es una sola columna atómica (RN-39); el historial son filas, no una lista | Llaves de una columna | La persona, el canal y el pago dependen de la reserva, así que viven en `service_booking`, no en la solicitud (D-83); quien realiza lo determina la asignación del técnico en el registro de llegada, no el servicio (D-54); `scheduled_end_at` se deriva del inicio (una hora, D-32) y se conserva con un CHECK | `service_name_snapshot`, `unit_price` y `laboratory_name_snapshot` son hechos del momento de la reserva (RN-33; D-83); la bitácora es historial de solo inserción (RN-17) |
| `check_in`, `service_result` | ids; cita o solicitud única en el registro de llegada; solicitud única en el resultado | registro de llegada → destino, recepcionista, instante, tutor presente; resultado → valores de ejemplo, documento, generación | Columnas de destino excluyentes con CHECK | Llaves de una columna | Un registro de llegada no determina nada de la cita o la solicitud que registra; la ventana de D-43, que D-83 aplica también a los servicios, y el punto de generación de D-48 son reglas que se verifican contra el inicio o el fin congelados, no valores guardados | Registros de llegada de solo inserción, definitivos una vez registrados, sin corrección ni anulación (D-128); un resultado se genera una sola vez, nunca se corrige y se conserva indefinidamente (D-122) |
| `appointment_status_log`, `consultation_history_log` | ids de bitácora | entrada → campos instantánea | Atómico | Llaves de una columna | Desnormalizadas deliberadamente según las listas de campos que exige la fuente | Instantáneas de solo inserción; recalcularlas desde las filas actuales cambiaría la historia |

### Vistas y funciones planeadas (nombres propuestos para la segunda evaluación)

Los nombres provienen del plan del proyecto y no están implementados; las definiciones pertenecen a M3. Vistas: `vw_doctor_schedule` (agenda de un doctor a partir de los bloques de jornada y las citas de dos horas; no hay indisponibilidad, D-132), `vw_patient_appointments` (citas de un paciente con estado y estado de pago, y las de los menores vinculados para un tutor hasta que se vincule la cuenta adulta del menor, D-34/D-45), `vw_appointment_payment_status` (estado de pago y reembolso para el flujo en línea, nunca otorgada al cajero), `vw_reception_follow_up_queue` (citas pagadas con registro de llegada, fin vencido y sin resultado registrado, D-24; desde D-131 no lista ninguna consulta sin registro de llegada, porque el sistema la pone en No acudió al inicio + 15 minutos) `vw_reception_history` (el historial completo de consultas y servicios de recepción, pasados, de hoy y futuros, con su estado y su registro de llegada, para "Registro de llegada", sin contenido clínico, D-130) y `vw_administrator_review_queue` (solicitudes de anulación de venta e incidencias de ventas finalizadas, que son todo el alcance de revisión de D-47 desde que D-79 quitó de él los reembolsos por consulta incompleta, D-83 las incidencias de pago de servicio y D-123 las descripciones de servicios personalizados). Funciones: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)` (bandas de consulta, RN-07; los servicios no son cancelables, D-78), `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)` (inicios de cuatro espacios que caben en el turno matutino o vespertino, D-32) y `fn_sale_total(sale_id)`; cada función recibe su instante de referencia explícitamente en lugar de leer el reloj. Procedimientos programados: `usp_mark_consultation_no_shows(reference_at)` (nombre propuesto), que el sistema ejecuta periódicamente como el Realizado y el No acudió automáticos de los servicios (D-83), pone en el estado 7, bajo el bloqueo de la cita, cada cita de consulta pagada (estado 2) con `start_at + 15 minutos < reference_at`, sin fila en `check_in` y sin receta, e inserta en la misma transacción la entrada de `appointment_status_log` (actor_kind system, refunded_amount 0) y la de `consultation_history_log` (resultado no_show, actor_kind system); recepción no tiene ningún procedimiento para registrar el No acudió de una consulta (D-131).

## 6. Tablas diferidas

No modeladas en este hito porque dependen del stack o de decisiones posteriores: `user_session` (sesiones del servidor), `schema_migration` (registro de versiones aplicadas), `operation_request` (identificadores durables de operación para reintentos) y `slot_reservation` (una fila por cada espacio de 30 minutos ocupado, para que índices únicos filtrados rechacen consultas y servicios de varios espacios que se traslapen por doctor, consultorio, paciente y técnico; mientras tanto, los procedimientos de reserva rechazan intervalos traslapados bajo el bloqueo del recurso, propuesto, D-32). La nota de investigación `12-prescription-medicines-mexico.md` sugiere una tabla separada `prescription_check` (una fila por receta presentada en una venta, con un número de retención tomado de una secuencia); esta versión conserva la evidencia de verificación en `sale_line` y difiere esa tabla hasta que P-08 decida la forma de la evidencia. La bitácora de eventos de cuenta que una versión anterior listaba como opcional se agregó el 2026-10-18 como `account_event_log` (D-27). No modeladas en absoluto en esta versión: una tabla de conciliación separada (cubierta por el resultado de conciliación en `payment_provider_event`), los lotes de medicamentos (P-08; D-38 excluye las fechas de caducidad), el efecto en dinero y existencias de una anulación de venta aprobada (P-07), consultorios y equipo para los servicios, que D-83 vuelve innecesarios porque cada servicio se realiza en su laboratorio sin límites de capacidad, las jornadas de los técnicos, que D-127 deja fuera porque todo horario de servicio está disponible (D-83), las plantillas de resultados, que D-122 hace innecesarias porque todo resultado usa una sola plantilla genérica, y un aviso guardado para quien dejó de ser menor sin cuenta, que se deriva y se muestra al reservar un servicio o una consulta (D-34; D-45).

## 7. Generación de identificadores institucionales (D-27)

Los identificadores de inicio de sesión del personal los construye el procedimiento de alta de cuentas (`usp_create_staff_account`, nombre propuesto) dentro de la misma transacción que inserta las filas de `user_account`, `employee` y, para doctores, `doctor`, y las entradas de `account_event_log` de creación y emisión. El diseño físico usa una secuencia de SQL Server por rol, que da números seguros ante concurrencia y nunca reutilizados sin una tabla de contadores:

| Secuencia | Se usa para | Definición (propuesta) |
| --- | --- | --- |
| `seq_login_doctor` | Todos los doctores, sea cual sea la especialidad | `AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE` |
| `seq_login_administrator` | Administradores | igual |
| `seq_login_receptionist` | Recepcionistas | igual |
| `seq_login_cashier` | Cajeros | igual |

Construcción: `prefix + '-' + [specialty code + '-'] + RIGHT('00000' + CAST(NEXT VALUE FOR <sequence> AS varchar(5)), 5)`, donde el prefijo proviene de `role.login_prefix` y el código de especialidad de `specialty.institutional_code` de la especialidad principal del doctor al emitir, guardada también en `doctor.identifier_specialty_id`. `NEXT VALUE FOR` nunca se revierte, así que un alta abortada deja un hueco y nunca un número reutilizado; los huecos se permiten, como con los folios. Llegar a `MAXVALUE` es una decisión operativa, no un reinicio automático. El procedimiento también verifica el rol de quien registra frente al rol que se crea antes de tomar cualquier valor de secuencia (D-35): una recepcionista puede crear cuentas de doctor, recepcionista y cajero y nunca una cuenta de administrador; el administrador puede crear solo cuentas de recepcionista; ningún rol crea una cuenta de administrador: la primera cuenta de administrador se crea con el script de datos iniciales de la base de datos, las cuentas de administrador solo se crean así y nunca desde una pantalla, y el script toma sus identificadores `ADM-` de `seq_login_administrator` con la misma construcción (D-71). Recepción registra a los técnicos mediante `usp_register_technician` (nombre propuesto), que inserta las filas de `employee` y `technician` sin cuenta, no toma ningún valor de secuencia y no emite identificador institucional (D-33). La desactivación (`usp_deactivate_account`, nombre propuesto, y su contraparte para registros sin cuenta) acepta a una recepcionista para registros o cuentas de pacientes, doctores, cajeros y técnicos y al administrador solo para cuentas de recepcionista; la reactivación acepta a una recepcionista para registros o cuentas de pacientes, doctores, cajeros y técnicos y al administrador solo para cuentas de recepcionista (D-47), nunca al paciente para su propia cuenta (D-71). Antes de desactivar, el procedimiento revisa las guardas y rechaza la operación con un mensaje, sin cambiar nada: un paciente con una cita en estado 1 o 2, una solicitud de servicio en to_perform o arrival_registered, o un vínculo activo de `patient_guardian` como tutor de un menor (D-125); un doctor con una cita en estado 1 o 2, una consulta por cerrar (una receta en curso) o una `cancellation_request` pendiente (D-126); y un técnico asignado a una solicitud de servicio en arrival_registered cuyo `scheduled_end_at` no ha pasado (D-126). Las citas futuras de un doctor se despejan solo mediante las solicitudes de cancelación del doctor que recepción aprueba, que el paciente ve como "Cancelada por el doctor" con el reembolso del 100%, y la desactivación en sí nunca se muestra a los pacientes (D-126); la desactivación y la reactivación de cuentas de administrador siguen abiertas (P-02); ningún rol ni pantalla cambia un rol, y cada cuenta conserva su único rol (D-71). Cada uno de estos eventos se escribe en `account_event_log` (D-35; D-47). Capas de validación: el `CHECK` sobre `institutional_login_id` impone las cuatro formas con patrones `LIKE`; el índice único filtrado impone la unicidad entre el personal; el procedimiento verifica que el prefijo coincida con el rol de la cuenta y que el código de especialidad exista y esté activo; el trigger `trg_user_account_login_identifier` (propuesto) rechaza cualquier `UPDATE` de la columna y escribe un evento `identifier_change_rejected`. El inicio de sesión compara la entrada normalizada a mayúsculas con el valor canónico guardado. Nada de esto está implementado; es el diseño físico que el diccionario asume.

## Diccionario de datos

### role

Catálogo fijo de los cinco roles (D-01). Las filas se cargan una sola vez; la aplicación nunca crea roles en tiempo de ejecución. Los técnicos son registros de personal, no un rol (D-33).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| role_id | tinyint | no | | PK | | Llave sustituta |
| code | varchar(20) | no | | | UQ uq_role_code; CK code in (patient, doctor, receptionist, cashier, administrator) | Código estable del rol usado por las verificaciones de autorización (RN-20) |
| name_es | nvarchar(40) | no | | | | Nombre mostrado en la interfaz en español |
| login_prefix | char(3) | sí | | | UQ uq_role_login_prefix filtered where not null; CK login_prefix in (DOC, ADM, REC, CAJ) | Prefijo del identificador institucional de inicio de sesión para los roles de personal; nulo para paciente, que inicia sesión con correo (D-27; RN-41) |

### user_account

Identidad de inicio de sesión de toda persona que ingresa. Cada cuenta tiene exactamente un rol, y ninguna pantalla lo cambia (D-71); la primera cuenta de administrador se crea con el script de datos iniciales de la base de datos, y las cuentas de administrador solo se crean así, nunca desde una pantalla (D-71); los pacientes registrados por recepción, los menores y los tutores sin cuenta no tienen cuenta (D-34), y los técnicos y los clientes sin cuenta de servicios nunca la tienen (D-33; D-45). Los pacientes, y los tutores con cuenta, inician sesión con `login_email` con el rol de paciente; doctores, administradores, recepcionistas y cajeros inician sesión con `institutional_login_id`, generado por el sistema como describe la sección 7 (D-27). El identificador se emite en la misma transacción que crea la cuenta, por lo que la cuenta no guarda un instante de emisión aparte: `created_at` registra la creación y el evento `identifier_issued` de `account_event_log` registra la emisión con su `logged_at`. `user_account_id` es la llave interna usada por toda relación, registro de bitácora y evento de autenticación; el identificador con formato es solo un nombre de inicio de sesión (RN-44). Las cuentas nunca se borran: la desactivación y la reactivación se registran aquí y en `account_event_log` con los actores que permiten D-35 y D-47 (sección 7), y el identificador sobrevive a ambas (RN-43).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Llave sustituta |
| role_id | tinyint | no | | FK → role.role_id | | Único rol de la cuenta (D-71); ninguna pantalla ni rol lo cambia (D-71) |
| login_email | nvarchar(254) | sí | | | UQ uq_user_account_login_email filtered where not null; CK exactly one of login_email, institutional_login_id is present; CK login_email is stored trimmed and lowercase (binary comparison plus a length check, so a trailing space is rejected) | Identificador de inicio de sesión del paciente (D-27; RN-40): el correo registrado, guardado sin espacios y en minúsculas y comparado en esa forma; nulo para cuentas de personal, cuyo correo es dato de contacto en employee; distinto de patient.contact_email |
| institutional_login_id | varchar(20) | sí | | | UQ uq_user_account_institutional_login_id filtered where not null; CK institutional_login_id LIKE 'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'ADM-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'CAJ-[0-9][0-9][0-9][0-9][0-9]'; prefix = role.login_prefix and doctor code present in specialty.institutional_code, enforced by usp_create_staff_account; UPDATE rejected and logged by trg_user_account_login_identifier | Nombre de inicio de sesión del personal generado por el sistema al crear la cuenta desde la secuencia del rol (RN-42), por ejemplo DOC-CAR-00027, ADM-00003, REC-00018, CAJ-00007; forma canónica en mayúsculas, 13 caracteres hoy, longitud 20 para permitir la evolución del catálogo; único entre el personal, inmutable, nunca reutilizado, conservado tras la desactivación (RN-43); nulo para pacientes; un nombre de usuario, nunca una contraseña, token ni llave (D-27) |
| password_hash | varchar(255) | no | | | | Hash de contraseña Argon2id, codificado con su propia sal y sus parámetros, calculado y verificado por la aplicación (D-88); nunca texto plano (RNF-06) |
| is_active | bit | no | 1 | | | Activa o desactivada; las cuentas desactivadas no pueden iniciar sesión; las cuentas nunca se borran y conservan su identificador (RN-43) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación en UTC |
| deactivated_at | datetime2(3) | sí | | | CK deactivated_at is null or deactivated_at >= created_at | Instante de la última desactivación en UTC; la bitácora de eventos conserva todas las anteriores |
| reactivated_at | datetime2(3) | sí | | | CK reactivated_at is null or deactivated_at is not null (both hold the last event of each kind, so an account can be deactivated and reactivated several times; the event log keeps every cycle) | Instante de la última reactivación en UTC; regresan la misma cuenta y el mismo identificador (RN-43) |
| must_change_password | bit | no | 0 | | | 1 cuando la contraseña la fijó otra persona y no el titular: las cuentas de personal que crea recepción o el administrador y las de paciente que crea recepción (D-150); solo el cambio de contraseña propio del titular la regresa a 0; mientras vale 1 el servidor rechaza todo salvo leer la sesión, cerrarla y ese cambio |

### user_session

Sesión del lado del servidor de una cuenta que inició sesión (SPEC-009; D-51). El navegador guarda solo un token aleatorio opaco; esta tabla guarda el hash SHA-256 de ese token, de modo que leer la base de datos nunca produce un token utilizable. La sesión se crea al iniciar sesión, se refresca en cada petición validada y se revoca (nunca se borra) al cerrar sesión (D-65), al desactivar la cuenta (SPEC-004), al cambiar su contraseña o al vencer. Los tiempos de inactividad y de vida máxima y si una cuenta puede tener varias sesiones a la vez están abiertos (Q-2; P-10), así que las columnas de vencimiento admiten nulo y un nulo desactiva ese límite. Está pendiente el visto bueno del dueño de preferir esta tabla frente a una columna de versión de sesión en la cuenta (SPEC-009).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| user_session_id | bigint | no | identity | PK | | Llave sustituta |
| user_account_id | int | no | | FK → user_account.user_account_id | | Cuenta dueña de la sesión; solo la llave interna (RN-44) |
| token_hash | binary(32) | no | | | UQ uq_user_session_token_hash | SHA-256 del token opaco de 32 bytes; el token nunca llega a la base de datos |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de inicio de sesión en UTC |
| last_activity_at | datetime2(3) | no | | | CK last_activity_at >= created_at | Última petición validada en UTC; sirve para el vencimiento por inactividad cuando Q-2 fije un límite |
| expires_at | datetime2(3) | sí | | | CK expires_at is null or expires_at > created_at | Límite de vida absoluta en UTC; nulo significa sin límite absoluto hasta Q-2 |
| revoked_at | datetime2(3) | sí | | | CK revoked_at and revocation_reason are both null or both present, and revoked_at >= created_at | Instante en que la sesión dejó de valer; nunca se borra una vez puesto |
| revocation_reason | varchar(24) | sí | | | CK revocation_reason in (logout, account_deactivated, password_changed, idle_expired, absolute_expired) | Por qué se revocó la sesión |
| client_ip | varchar(45) | sí | | | | Dirección resuelta al iniciar sesión |

### employee

Integrante del personal del hospital (doctor, recepcionista, cajero, administrador o técnico) con los datos de empleado que enumera la fuente. Todo empleado tiene exactamente una cuenta, salvo los técnicos, que son registros de personal gestionados sin cuenta de aplicación (D-33); `technician` extiende la fila como lo hace `doctor`. Para un doctor, recepción corrige el número de empleado, el nombre y la CURP, y el doctor edita solo el correo y el teléfono de contacto (D-121).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK |  | Llave sustituta |
| user_account_id | int | sí |  | FK → user_account.user_account_id | UQ uq_employee_user_account filtered where user_account_id is not null; cross-table rule: null exactly when a technician row exists, enforced by usp_register_technician and usp_create_staff_account | Cuenta de inicio de sesión del empleado; nula solo para los técnicos, que no tienen cuenta (D-33) |
| employee_number | varchar(20) | no |  |  | UQ uq_employee_number | Número de empleado impreso en los registros del personal; el doctor no puede cambiarlo, y recepción lo corrige (RN-12; D-121) |
| first_name | nvarchar(60) | no |  |  |  | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no |  |  |  | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí |  |  |  | Apellido materno |
| curp | char(18) | no |  |  | UQ uq_employee_curp; CK format pattern | CURP; solo validación de formato |
| hire_date | date | no |  |  | CK hire_date <= cast(SYSUTCDATETIME() as date) | Fecha de ingreso |
| contact_email | nvarchar(254) | sí |  |  |  | Correo de contacto; nunca identificador de inicio de sesión, el personal inicia sesión con el identificador institucional (D-27); un doctor lo edita en "Mi perfil", registrado como `contact_data_changed` sin valores (D-121) |
| phone | varchar(20) | sí |  |  |  | Teléfono de contacto; un doctor lo edita en "Mi perfil" (D-121) |
| registered_by_account_id | int | sí |  | FK → user_account.user_account_id | CK registered_by_account_id is null or registered_by_account_id <> user_account_id | Cuenta que registró al empleado (RN-11; RN-15): una recepcionista para doctores, recepcionistas, técnicos y cajeros, o el administrador solo para recepcionistas (D-35), lo que imponen los procedimientos de alta; nunca la cuenta del propio empleado; nula solo para el administrador inicial que provee el despliegue (propuesto; cuentas de administrador P-02) |
| is_active | bit | no | 1 |  |  | Los empleados inactivos conservan su historial; los registros nunca se borran; para un técnico esta bandera es el estado del registro, que recepción desactiva y reactiva (D-35) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de alta en UTC |

### doctor

Extensión uno a uno de employee para doctores: cédula profesional, la única especialidad activa (RN-13) y el atributo "Atiende a menores" que permite a un doctor fuera de Pediatría atender a menores (D-69). Los campos sensibles son de solo lectura para el doctor, y recepción los corrige, cada corrección registrada como `doctor_data_corrected` o `specialty_changed` (RN-12; D-24; D-121).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| doctor_id | int | no |  | PK, FK → employee.employee_id |  | Mismo valor que la llave del empleado; una fila de doctor por empleado doctor |
| professional_license | varchar(20) | no |  |  | UQ uq_doctor_license | Número de cédula profesional impreso en las recetas |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad actual; exactamente una a la vez (RN-13); los cambios no deben invalidar citas futuras (PRN-05); un cambio conserva el identificador institucional y se audita (RN-43/RN-44) |
| identifier_specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad cuyo código institucional se colocó en el identificador de inicio de sesión del doctor al emitirlo; se escribe una vez y nunca se actualiza, así que el identificador nunca se analiza para recuperarla (D-27; RN-43) |
| attends_minors | bit | no | 0 |  |  | 1 cuando el doctor también se formó en pediatría dentro de su especialidad y puede atender a menores además de adultos (D-69); lo establece recepción, solo de 0 a 1 y nunca de regreso, y el intento de restablecerlo se rechaza y se registra; se ignora para Pediatría, cuyos doctores atienden solo a menores; el procedimiento de reserva lo usa con la edad del paciente en la fecha de la cita |
| is_active | bit | no | 1 |  |  | Los doctores inactivos no reciben citas nuevas |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### technician

Extensión uno a uno de employee para técnicos (D-33): un registro de personal gestionado que realiza servicios adicionales, nunca una cuenta de aplicación ni un sexto rol (D-01). La fila de empleado no tiene cuenta y el técnico no recibe identificador institucional de inicio de sesión (sección 7). Recepción registra, desactiva y reactiva el registro (D-35); asignar un técnico a un servicio lo registra como quien lo realiza (`service_request`). Desde D-84 el técnico pertenece a exactamente un laboratorio, que recepción registra al darlo de alta: el de la especialidad a la que pertenece para realizar servicios, o el Laboratorio de Servicios generales; esa pertenencia es la habilitación, sin una lista aparte por servicio ni por especialidad, y recepción la cambia en el registro de personal con una entrada en `account_event_log`.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| technician_id | int | no | | PK, FK → employee.employee_id | Cross-table rule: employee.user_account_id is null | Mismo valor que la llave del empleado; una fila de técnico por cada empleado técnico |
| specialty_id | smallint | sí | | FK → specialty.specialty_id | Set by usp_register_technician and changed only by reception through the laboratory-change procedure, which writes account_event_log (technician_laboratory_changed) in the same transaction | Laboratorio al que pertenece el técnico para realizar servicios (D-84): el laboratorio de esta especialidad, o el Laboratorio de Servicios generales cuando es nulo; exactamente un laboratorio por técnico, y esta pertenencia es la habilitación que se comprueba en el registro de llegada (D-83) |
| qualification_note | nvarchar(300) | sí | | | | Nota en texto libre sobre la formación o certificación que se muestra en el registro de personal; solo informativa, porque el laboratorio de specialty_id es la habilitación (D-84) (propuesto) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación en UTC |

### patient

Persona que recibe atención, adulta o menor (D-34). Contiene el nombre compuesto, la fecha de nacimiento, datos opcionales de género, identidad y contacto, y la cuenta de inicio de sesión opcional; la estatura y el peso reportados por el paciente son filas de `self_reported_health_entry` (D-46). El alta de un adulto exige nombre, fecha de nacimiento, CURP (D-60), correo y contraseña, los dos últimos en `user_account`; toda otra columna personal es opcional, y cualquier otro campo obligatorio sigue abierto en P-09. Un adulto nuevo que quiere una consulta se registra en el sitio web y agenda desde esa cuenta (D-45), o lo registra recepción (D-124). El registro de un menor no tiene cuenta ni correo y exige una CURP; el tutor lo agrega desde el portal o recepción lo da de alta, su único tutor activo se vincula mediante `patient_guardian`, y mientras no se vincule la cuenta adulta propia del menor el tutor ve lo que muestra el propio portal del paciente sobre el menor (D-45; D-67). La minoría de edad se deriva de `birth_date`, y el aviso persistente para quien dejó de ser menor y no tiene cuenta se deriva (18 años o más, sin cuenta, con un vínculo de tutela) en lugar de guardarse; se muestra al reservar un servicio o una consulta (D-45). Cuando esa persona crea su cuenta adulta mediante el flujo del menor vinculado, el sistema la vincula a este registro y su historial y termina todo vínculo de tutela activo y el acceso del tutor en la misma operación, sin paso de verificación del tutor (D-45). Ese flujo es "Active su cuenta": encuentra el registro por CURP, exige 18 años o más, ninguna cuenta y un vínculo de tutela anterior, y bloquea el nombre y la fecha de nacimiento; un registro ordinario cuya CURP pertenece a un registro así se envía a él (D-68). Los registros nunca se borran; recepción los desactiva y reactiva (D-35).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Llave sustituta; también el identificador impreso en los documentos |
| user_account_id | int | sí | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Cuenta de inicio de sesión (rol de paciente); nula para un menor, para una persona registrada por recepción sin cuenta y para quien dejó de ser menor hasta que se vincule su propia cuenta adulta (D-34; D-45) |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto que exige D-34 |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno; parte del nombre compuesto |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno; parte del nombre compuesto |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento, obligatoria (D-34); la edad y la minoría de edad se derivan en la fecha pertinente y nunca se guardan aquí |
| gender | varchar(20) | sí | | | CK gender is null or gender in ('female', 'male', 'other', 'undisclosed') | Género registrado, el mismo atributo que D-45 nombra para clientes sin cuenta y tutores; D-34 no lo exige; se muestra en español como Femenino, Masculino, Otro, Prefiero no decir (D-63); editable por el paciente (D-64); sustituye la columna sex propuesta antes, ya que S1 no nombra ninguno de los dos |
| curp | char(18) | sí | | | UQ uq_patient_curp filtered where not null; CK format pattern; CK ck_patient_curp_account: user_account_id is null or curp is not null | CURP, en mayúsculas; obligatoria y única para todo paciente con cuenta, para que cada paciente tenga una sola cuenta; el registro la verifica antes del correo (D-60); también es obligatoria en el registro de un menor (D-67), que quien dejó de ser menor usa para activar su cuenta (D-68); se admite null solo en el registro de un adulto dado de alta por recepción sin cuenta, cuya regla sigue abierta (P-31); solo validación de formato, no verificación de identidad |
| contact_email | nvarchar(254) | sí | | | | Correo de contacto; distinto de user_account.login_email, que es el identificador de inicio de sesión del paciente (D-27); el registro de un menor no tiene uno |
| phone | varchar(20) | sí | | | | Teléfono de contacto; opcional (D-34) |
| registered_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que registró el registro: una recepcionista, para un adulto (D-35; D-124) o un menor (D-67), o la cuenta del tutor que agregó a un menor desde el portal (D-67); nula en el autorregistro |
| account_linked_at | datetime2(3) | sí | | | CK account_linked_at is null or user_account_id is not null | Instante en que la cuenta adulta propia de quien dejó de ser menor se vinculó automáticamente a este registro existente y su historial, en la misma transacción que termina todo vínculo de tutela activo con end_reason adult_account_linked y escribe el evento adult_account_linked; sin paso de verificación del tutor (D-45); nulo para registros creados con su cuenta |
| is_active | bit | no | 1 | | | Los pacientes inactivos no pueden agendar; los registros nunca se borran; recepción los desactiva y reactiva (D-35), y un paciente nunca desactiva su propia cuenta (D-71); una desactivación se rechaza mientras el paciente tenga una cita o un servicio pendiente o sea el tutor activo de un menor (D-125) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de alta en UTC |

### self_reported_health_entry

Bitácora de solo inserción de la estatura y el peso que un paciente reporta sobre sí mismo (D-34; D-46): una fila por entrada hecha en el alta de adulto o en una actualización posterior de sus datos. Una entrada nueva nunca sobrescribe ni borra una anterior, y el valor vigente reportado por el paciente de cada medida es la fila más reciente que lo contiene, derivado y nunca guardado. Estos valores se mantienen distintos de las estaturas y los pesos que un doctor mide en una consulta (`consultation`, D-30), que una edición del paciente nunca cambia; las alergias reportadas por el paciente son versiones de `patient_allergy` con origen self_reported. Cada valor se muestra con su origen y su fecha, y el valor más reciente, reportado por el paciente o registrado por el clínico, se muestra como vigente (D-61). Solo inserción y consulta; ningún rol de la aplicación actualiza ni borra filas.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| self_reported_health_entry_id | bigint | no | identity | PK | | Llave sustituta |
| patient_id | int | no | | FK → patient.patient_id | | Paciente al que se refieren los valores |
| height_cm | decimal(5,1) | sí | | | CK height_cm is null or height_cm > 0; CK at least one of height_cm, weight_kg is present | Estatura que reportó el paciente, en centímetros; nula cuando la entrada reporta solo el peso |
| weight_kg | decimal(5,2) | sí | | | CK weight_kg is null or weight_kg > 0 | Peso que reportó el paciente, en kilogramos; nulo cuando la entrada reporta solo la estatura |
| entry_context | varchar(16) | no | | | CK entry_context in (registration, profile_update) | Si el valor se capturó en el alta de adulto (D-34) o en una actualización posterior de los datos del paciente (D-46) |
| reported_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que capturó el valor: la del propio paciente (D-46) o, para un menor vinculado, la de un tutor mientras dure su acceso (D-61); la etiqueta "reportado por el tutor" se deriva de ella |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de la entrada en UTC |

### guardian

Tutor de uno o más menores (D-34): nombre y fecha de nacimiento tal como se registran para el menor, y la cuenta propia del tutor cuando la tiene. Un tutor con cuenta inicia sesión con el rol de paciente, administra a los menores vinculados y agenda por ellos; mientras no se vincule la cuenta adulta propia de un menor vinculado, el tutor puede ver toda la información de ese menor, y después ninguna (D-45). Un tutor sin cuenta participa solo en persona. Cuando un tutor está presente en el servicio en persona de un menor, recepción registra su nombre, género, fecha de nacimiento, parentesco con el menor y un medio de contacto, como registro y nunca como cuenta (D-45); el parentesco se guarda en `walk_in_customer` o en el vínculo `patient_guardian`. Un menor nunca asiste a una consulta, recibe un servicio ni compra medicamentos sin el tutor presente (D-70), y el registro sin cuenta de un menor usa el medio de contacto de este tutor en lugar de uno propio (D-72). No se define ninguna verificación de identidad ni de parentesco para la simulación académica (IQ-02). Un tutor con cuenta agrega menores desde el portal, recepción también puede dar de alta a un menor y cada menor tiene exactamente un tutor activo (D-67); cómo se relaciona un tutor con su propio registro de paciente sigue abierto (P-31); la lista de valores de género sigue abierta (P-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_id | int | no | identity | PK | | Llave sustituta |
| user_account_id | int | sí | | FK → user_account.user_account_id | UQ uq_guardian_user_account filtered where not null | Cuenta propia del tutor (rol de paciente), cuando la tiene (D-34); nula para un tutor sin cuenta |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento del tutor (D-34) |
| gender | varchar(20) | sí | | | CK gender is null or gender in ('female', 'male', 'other', 'undisclosed'); cross-table rule: present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45) | Género del tutor tal como se registró (D-45); valores según D-63 |
| contact_email | nvarchar(254) | sí | | | Cross-table rule: exactly one of phone, contact_email is present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45); it is also the contact method of the minor's walk-in record (D-72) | Correo de contacto; solo dato de contacto, nunca un identificador de inicio de sesión; un tutor con cuenta inicia sesión con user_account.login_email |
| phone | varchar(20) | sí | | | | Teléfono de contacto (D-45) |
| registered_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que registró al tutor: una recepcionista para un tutor presente en el servicio en persona de un menor (D-45) o cuando recepción da de alta a un menor (D-67), o la cuenta propia del tutor cuando agrega a un menor desde el portal (D-67) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro en UTC |

### patient_guardian

Vínculo entre el registro de paciente de un menor y un tutor, con el parentesco del tutor con el menor (D-34). Un tutor con cuenta administra a los menores vinculados aquí y agenda por ellos mientras el vínculo está activo, y ve lo que muestra el propio portal del paciente sobre ellos (D-45; D-67). Desvincular solo termina el vínculo: el registro del paciente y su historial médico nunca se borran. Cuando quien dejó de ser menor crea su propia cuenta adulta mediante el flujo del menor vinculado, el sistema la vincula al registro y su historial y termina todo vínculo activo en la misma operación, con end_reason adult_account_linked y sin cuenta que desvincule; el acceso del tutor se detiene y no se pide la aprobación del tutor (D-45). Cada vínculo nuevo es una fila nueva, así que los vínculos terminados quedan como historial. Un menor tiene como máximo un vínculo activo: el tutor lo crea desde el portal con la CURP del menor, o recepción cuando da de alta al menor, y solo el tutor de un vínculo anterior puede volver a vincular al mismo menor (D-67); desde que el menor cumple 18 años, el tutor todavía puede consultar o desvincular, pero no reserva nada (D-67). Solo el tutor termina un vínculo al desvincular, desde "Mis menores"; recepción nunca desvincula a un menor (D-133), y el sistema lo termina solo mediante la vinculación de la cuenta adulta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_guardian_id | int | no | identity | PK | | Llave sustituta |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_patient_guardian_active filtered (patient_id) where is_active = 1 | Registro de paciente del menor; un tutor activo por menor (D-67) |
| guardian_id | int | no | | FK → guardian.guardian_id | | Tutor vinculado |
| relationship | nvarchar(40) | no | | | | Parentesco del tutor con el menor tal como se registró (D-34) |
| is_active | bit | no | 1 | | | 1 mientras el tutor puede actuar por el menor |
| linked_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del vínculo en UTC |
| linked_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que creó el vínculo: la propia del tutor desde el portal, o una recepcionista (D-67); una nueva vinculación por CURP solo se permite al tutor de un vínculo anterior del mismo menor |
| unlinked_at | datetime2(3) | sí | | | CK present when is_active = 0; CK unlinked_at >= linked_at | Instante en que terminó el vínculo |
| unlinked_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que terminó el vínculo: siempre la propia del tutor, porque solo el tutor desvincula y recepción nunca lo hace (D-133); nula cuando el sistema lo terminó porque se vinculó la cuenta adulta propia de quien dejó de ser menor (D-45) |
| end_reason | varchar(24) | sí | | | CK end_reason in (unlinked, adult_account_linked); CK present when is_active = 0 | Por qué terminó el vínculo: una desvinculación, o la vinculación automática de la cuenta adulta propia de quien dejó de ser menor (D-34; D-45) |

### walk_in_customer

Registro básico de un cliente de un servicio en persona que no tiene cuenta de paciente (D-45): nombre, género, fecha de nacimiento y exactamente un medio de contacto, teléfono o correo, registrado por recepción; no se crea ninguna cuenta y el registro no otorga ningún acceso. A un menor solo se le atiende con el tutor presente (D-70), así que el registro de un menor nombra al tutor, cuyos datos propios viven en `guardian`, y su parentesco con el menor; el registro del menor no necesita un medio de contacto propio, porque usa el medio de contacto del registro del tutor, que conserva el que exige D-45 (D-72). Las reservas de servicios que registra recepción y las ventas que las pagan (D-83) referencian este registro por llave en lugar de copiar el nombre del cliente. No se define ninguna verificación de identidad ni de parentesco para la simulación académica (IQ-02). Un cliente que regresa reutiliza su registro, que recepción encuentra con los campos de búsqueda de nombre, teléfono y correo del formulario (D-58). Un registro de cliente sin cuenta nunca se vincula después a un registro ni a una cuenta de paciente y se conserva indefinidamente; el cliente no tiene acceso al portal y recibe cada resultado impreso en papel cuando se realiza el servicio (D-129). La lista de valores de género sigue abierta (P-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| walk_in_customer_id | int | no | identity | PK | | Llave sustituta |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto (D-45) |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno |
| gender | varchar(20) | no | | | CK gender in ('female', 'male', 'other', 'undisclosed') | Género tal como se registró (D-45); valores según D-63 |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento (D-45); la minoría de edad se deriva de ella en la fecha del servicio |
| phone | varchar(20) | sí | | | CK exactly one of phone, contact_email is present when guardian_id is null; at most one is present when guardian_id is not null (D-72) | Teléfono de contacto, cuando es el medio de contacto proporcionado (D-45); el registro de un menor puede omitirlo y usa el medio de contacto del tutor (D-72) |
| contact_email | nvarchar(254) | sí | | | | Correo de contacto, cuando es el medio de contacto proporcionado (D-45); nunca un identificador de inicio de sesión |
| guardian_id | int | sí | | FK → guardian.guardian_id | CK guardian_id and guardian_relationship are both present or both null; cross-table rule: present when the customer is a minor on the service date, enforced by the walk-in record and service procedures (D-70) | Tutor presente con un cliente menor, registrado por recepción (D-45); a un menor nunca se le atiende sin él (D-70), y el medio de contacto del tutor sirve al registro del menor (D-72) |
| guardian_relationship | nvarchar(40) | sí | | | | Parentesco del tutor con el menor tal como se registró (D-45) |
| registered_by_account_id | int | no | | FK → user_account.user_account_id | Cross-table rule: a receptionist account, enforced by the walk-in record procedure | Recepcionista que registró al cliente en persona (D-45) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro en UTC |

### specialty

Especialidad médica con su precio de consulta vigente (RN-19); se requieren al menos diez filas (RN-18). El precio vigente al agendar una cita se congela en la cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(80) | no |  |  | UQ uq_specialty_name | Nombre de la especialidad mostrado en español |
| institutional_code | char(3) | no |  |  | UQ uq_specialty_institutional_code; CK institutional_code LIKE '[A-Z][A-Z][A-Z]' | Código de tres letras mayúsculas usado en los identificadores de inicio de sesión de doctores al emitirlos, por ejemplo MGE, CAR, DER, GIN, NEF, NUT, OFT, ONC, ORT, PED (D-27; RN-41); obligatorio para toda especialidad porque cualquiera puede asignarse a un doctor; la especialidad actual del doctor sigue viniendo de doctor.specialty_id |
| consultation_price | decimal(12,2) | no |  |  | CK consultation_price > 0 | Precio de consulta vigente en MXN; estrictamente positivo (propuesto, §1) |
| is_active | bit | no | 1 |  |  | Las especialidades inactivas se ocultan al agendar pero conservan su historial; el administrador las desactiva y reactiva, nunca las elimina, y una desactivación se rechaza mientras doctores activos o citas futuras usen la especialidad o cuando quedarían activas menos de diez (D-62; RN-18) |

### consultation_room

Consultorio físico donde se realizan las consultas; se asigna mediante los bloques de jornada del doctor, nunca a dos doctores en horarios que se traslapen (D-73), y se congela en cada cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_room_id | smallint | no | identity | PK |  | Llave sustituta |
| code | varchar(10) | no |  |  | UQ uq_consultation_room_code | Código corto del consultorio impreso en los documentos |
| name | nvarchar(60) | no |  |  |  | Nombre descriptivo del consultorio |
| floor | smallint | sí |  |  |  | Piso o nivel donde se ubica el consultorio; opcional, impreso junto con el consultorio en el comprobante (propuesto) |
| is_active | bit | no | 1 |  |  | Los consultorios inactivos no pueden programarse |

### service

Servicio adicional del hospital, distinto de consultas y medicamentos; se requieren al menos tres (RN-18). Los servicios generales no están ligados a una especialidad y se realizan en el Laboratorio de Servicios generales; los de especialidad se agrupan bajo su especialidad mediante `specialty_service` y se realizan en el laboratorio de esa especialidad, así que el lugar que se muestra al paciente se deriva del catálogo (D-25; D-26; D-83). Desde D-77 el doctor escribe los servicios indicados como texto en la receta, sin vínculo con el catálogo. El administrador mantiene todas las columnas (RN-38); el catálogo adoptado por D-26 está en `03-business-rules.md`. Todo servicio se paga antes de realizarse, ya sea que se reserve en línea o se compre en el hospital mediante recepción y caja, y dura una hora, dos espacios de 30 minutos, en cualquier turno (D-32; D-83); el paciente registra su llegada con recepción antes de que se realice (D-33). No existe un servicio simple personalizado: todo servicio que se reserva o se vende es una fila de este catálogo (D-123).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK | | Llave sustituta |
| name | nvarchar(80) | no | | | UQ uq_service_name | Nombre del servicio mostrado en español |
| price | decimal(12,2) | no | | | CK price > 0 | Precio vigente en MXN, estrictamente positivo (propuesto, §1); se congela en cada solicitud de servicio y en cada línea de venta |
| scope | varchar(10) | no | general | | CK scope in (general, specialty) | general: no está ligado a una especialidad y se realiza en el Laboratorio de Servicios generales; specialty: se agrupa bajo su especialidad en specialty_service y se realiza en el laboratorio de esa especialidad (D-25; PRN-15; D-83) |
| description | nvarchar(300) | sí | | | | Descripción mostrada en el catálogo y en los documentos (RN-38) |
| is_online_bookable | bit | no | 0 | | | 1 cuando un paciente puede reservarlo en línea (RN-35) |
| requires_prescription | bit | no | 0 | | | 1 cuando el servicio administra o suministra un medicamento que requiere receta; se verifica una receta válida antes de que el servicio se realice (RN-36) |
| is_active | bit | no | 1 | | | Los servicios inactivos no pueden reservarse ni venderse |
| payment_before_fulfillment | bit | no | 1 | | CK payment_before_fulfillment = 1 when is_custom = 1 | «Se paga antes de realizarse» (D-94 punto 2): en línea siempre se paga antes; con 0, una compra que registra recepción puede realizarse antes de pagarse y, si sigue sin pagar, se vuelve incidencia (D-105); fija en 1 para el personalizado (D-108); en 0 solo para Vacunación infantil, Examen de agudeza visual y Antropometría completa en los datos de prueba (D-111) |

### specialty_service

Enlace entre una especialidad y los servicios de alcance de especialidad de su catálogo (D-25). Las filas cargan el catálogo académico adoptado por D-26, que resolvió P-20 y sustituyó el catálogo candidato de PRN-15; los servicios generales no necesitan fila. Desde D-77 el doctor escribe los servicios de una receta como texto, así que el enlace ya no limita lo que un doctor indica. Desde D-96 (que sustituye a D-83 en parte) un servicio de especialidad se liga a una o varias especialidades, y el laboratorio que realiza uno reservado es el de la especialidad elegida al reservarlo (la reserva que registra la elección es del módulo M6 y no está construida): un enlace vigente por cada especialidad del servicio, al menos uno para un servicio de especialidad y ninguno para uno general; los enlaces retirados quedan inactivos y las reglas del laboratorio los ignoran. Desde D-104, desactivar una especialidad retira su enlace (inactivo, con `retired_at`, nunca se borra) en cada servicio activo que conserva otro enlace vigente con una especialidad activa, y reactivar un servicio exige al menos un enlace vigente con una especialidad activa, retirando los enlaces con las inactivas.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK |  | Llave sustituta |
| specialty_id | smallint | no |  | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Especialidad cuyo catálogo ofrece el servicio |
| service_id | smallint | no |  | FK → service.service_id | Cross-table rule: service.scope = specialty, and each specialty service is linked to one or more specialties and a general service to none (D-96), enforced by the maintenance procedure | Servicio de alcance de especialidad ofrecido |
| is_active | bit | no | 1 |  |  | Los enlaces inactivos ocultan el servicio del catálogo de esa especialidad; el valor del enlace vigente sigue a service.is_active |
| retired_at | datetime2(3) | sí |  |  | Cross-table rule: a specialty service has one link with retired_at null per specialty it is currently linked to (its current links, active or inactive; D-96); links left behind by a change of scope or of the specialty list are kept with is_active = 0 and retired_at set, and a retired link that becomes current again has retired_at set back to null, enforced by the maintenance procedure | Instante en que se retiró el enlace; nulo en el enlace vigente |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del enlace en UTC |

### medication

Artículo del catálogo de farmacia con su unidad vendible explícita (D-24), su clase de dispensación y su requisito de receta (D-38; D-49), y un saldo de existencias en caché conciliado contra `stock_movement` (propuesto, P-08). El inventario registra existencias pero nunca fechas de caducidad (D-38); los lotes no se modelan (P-08). Para el entorno académico, cerrado y simulado, la clase es la fracción del art. 226 de la LGS investigada en `12-prescription-medicines-mexico.md`: las fracciones I–IV requieren la verificación de receta por el cajero y las fracciones V–VI no, y los antibióticos, que pertenecen a la fracción IV, conservan la bandera adicional de verificación simulada que describe la nota (D-49). Es un modelo académico, no una afirmación de cumplimiento legal; la validación real sigue abierta (P-08; IQ-12), y si el catálogo académico vende las fracciones I–III sigue abierto (P-08), así que ninguna restricción las excluye.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| medication_id | int | no | identity | PK |  | Llave sustituta |
| name | nvarchar(120) | no |  |  | UQ uq_medication_name_presentation (name, presentation) | Nombre comercial o genérico |
| presentation | nvarchar(80) | no |  |  |  | Presentación, por ejemplo caja de 10 tabletas de 500 mg |
| sellable_unit | nvarchar(30) | no |  |  |  | La única unidad en la que se cuentan existencias y ventas, por ejemplo caja o tableta (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price > 0 | Precio vigente por unidad vendible en MXN, estrictamente positivo (propuesto, §1); se congela en cada línea de venta |
| stock_quantity | int | no | 0 |  | CK stock_quantity >= 0 | Saldo en caché en unidades vendibles; todo cambio es también un movimiento de existencias (PRN-03) |
| dispensing_class | varchar(3) | no | | | CK dispensing_class in (I, II, III, IV, V, VI) | Fracción del art. 226 de la LGS tomada del registro o la etiqueta del producto, ficticia en los datos de prueba; determina el requisito de receta (D-49; validación real P-08; IQ-12) |
| requires_prescription | bit | no | | | CK requires_prescription = 1 exactly when dispensing_class in (I, II, III, IV) | 1 cuando el cajero debe verificar una receta antes de registrar la venta (D-38; RN-60): fracciones I–IV, 0 para las fracciones V–VI (D-49); nunca se fija por separado, y el CHECK lo mantiene congruente con la clase |
| is_antibiotic | bit | no | 0 | | CK is_antibiotic = 0 or dispensing_class = IV | Antibiótico conforme al acuerdo de 2010, marcado para las obligaciones adicionales de verificación simulada de la nota de investigación (sello, retención, registro, ventana de duración del tratamiento), que van más allá de la fracción IV (D-49); la vigencia actual del acuerdo no está certificada (P-08; IQ-12) |
| is_active | bit | no | 1 |  |  | Los medicamentos inactivos no pueden venderse |

### hospital_shift

Catálogo fijo de los tres turnos del hospital en hora local (D-32): matutino 07:00–14:00, vespertino 14:00–21:00 y nocturno 21:00–07:00 del día siguiente. Las consultas se programan solo en los turnos matutino y vespertino y caben completas en uno de ellos; los servicios pueden programarse en cualquier turno, y un servicio nocturno puede cruzar la medianoche solo dentro de la ventana nocturna. La caja opera las 24 horas y vende medicamentos en todos los turnos; desde D-94 vende servicios solo en los turnos matutino y vespertino (`cash_desk_sells_services`), así que de noche vende solo medicamentos y un servicio nocturno existe solo si se reservó y pagó en línea (D-94 punto 1; D-106). Las filas se cargan una sola vez; el conteo de filas está exento de los diez registros (IQ-06).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| hospital_shift_id | tinyint | no | | PK | CK hospital_shift_id between 1 and 3 | Llave cargada: 1 matutino, 2 vespertino, 3 nocturno |
| code | varchar(10) | no | | | UQ uq_hospital_shift_code; CK code in (morning, afternoon, night) | Código estable del turno que usan los procedimientos de agenda y de venta |
| name_es | nvarchar(30) | no | | | | Nombre que se muestra en la interfaz en español, por ejemplo Matutino |
| start_local | time(0) | no | | | CK minutes in (0, 30) | Inicio del turno en hora local del hospital (America/Mexico_City), inclusivo |
| end_local | time(0) | no | | | CK minutes in (0, 30) | Fin del turno en hora local, exclusivo; para el turno nocturno cae en el día siguiente |
| crosses_midnight | bit | no | | | CK crosses_midnight = 1 exactly when end_local <= start_local | 1 solo para el turno nocturno (D-32) |
| allows_consultations | bit | no | | | | 1 para los turnos matutino y vespertino, 0 para el nocturno (D-32) |
| allows_services | bit | no | 1 | | | 1 para todos los turnos (D-32) |
| cash_desk_sells_services | bit | no | 1 | | CK cash_desk_sells_services = 0 when code = night | La caja vende servicios en el turno: 1 en matutino y vespertino, 0 en nocturno, cuando la caja vende solo medicamentos y un servicio nocturno solo se reserva y paga en línea (D-94 punto 1; D-106) |

### schedule_block

Bloque semanal de jornada de un doctor: día de la semana, inicio y fin locales en la rejilla de 30 minutos, consultorio y fechas de vigencia (PRN-07). Una jornada no tiene descansos: sus bloques se llenan con consultas consecutivas de dos horas, cada una dentro del bloque y del turno matutino o vespertino, así que no hay filas de descanso ni una regla de alineación aparte (RN-04; RN-47; D-127); el procedimiento de reserva revisa ambos, y el bloque no lleva restricción de turno. Las consultas se programan solo en los turnos matutino y vespertino (D-32). No se modelan las ausencias de los doctores: la disponibilidad de un doctor son los bloques menos las citas ya reservadas, un doctor que no asistirá solicita la cancelación de cada cita, que recepción aprueba (RN-08), y recepción cambia los bloques hacia adelante (D-132). Cada bloque indica un consultorio, así que un doctor usa un consultorio por turno, y un consultorio nunca se asigna a dos doctores en horarios que se traslapen; el procedimiento de bloques de jornada revisa el traslape al crear o cambiar un bloque (D-73). Recepción registra y cambia los bloques y los consultorios de cada doctor, y el doctor los consulta en "Mi perfil" (D-121).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| schedule_block_id | int | no | identity | PK |  | Llave sustituta |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que trabaja el bloque |
| weekday | tinyint | no |  |  | CK weekday between 1 and 7 | Día de la semana, 1 = lunes … 7 = domingo |
| start_local | time(0) | no |  |  | CK start_local < end_local; CK minutes in (0, 30) | Inicio del bloque en hora local del hospital |
| end_local | time(0) | no |  |  | CK minutes in (0, 30) | Fin del bloque en hora local del hospital, exclusivo; los bloques no cruzan la medianoche |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id | Cross-table rule: no block of another doctor has the same room and weekday with overlapping local times and overlapping effective dates, enforced by the schedule block procedure when a block is created or changed (D-73) | El único consultorio del bloque (D-73) |
| effective_from | date | no |  |  |  | Primera fecha en que aplica el bloque |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from | Última fecha en que aplica el bloque; nulo mientras siga abierto |
| created_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista que creó el bloque (D-121) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |
| start_time_local | time(0) | sí |  |  | CK las dos horas nulas o las dos con valor, en la rejilla de 30 minutos, y el intervalo no es vacío (`ck_indisponibilidad_doctor_horas`) | Hora local en que empieza el primer día; nulo significa días completos (027, SPEC-011; PROVISIONAL, sin ID: lectura del dueño de que una ausencia lleva hora de inicio y de fin) |
| end_time_local | time(0) | sí |  |  | Mismo CK | Hora local en que termina el último día, exclusiva; nulo significa días completos (027) |

### appointment_status

Catálogo fijo de los ocho estados de cita: los siete de la fuente con su numeración (RN-09) y el estado 8 "Atención incompleta" (en inglés, Incomplete care), que se asigna cuando una consulta se declara incompleta y no está en S1 (D-81; IQ-15). Filas cargadas (`name_es`): 1 "Agendada pendiente de pago", 2 "Pagada pendiente por atender", 3 "Cancelada Falta de pago", 4 "Cancelada Paciente", 5 "Cancelada Doctor", 6 "Atendida", 7 "No acudió" y 8 "Atención incompleta". El conteo de filas está exento de los diez registros (IQ-06).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_status_id | tinyint | no | | PK | CK appointment_status_id between 1 and 8 | Número del estado en la fuente; el 8 lo agrega D-81 |
| name_es | nvarchar(60) | no | | | UQ uq_appointment_status_name_es | Nombre del estado tal como aparece en la fuente, o como lo fija D-81 para el estado 8 |
| is_terminal | bit | no | | | | 1 para los estados 3 a 8, que no permiten más transiciones |

### cancellation_policy

Política de devolución versionada para consultas (RN-07): umbrales en horas antes del inicio congelado y los porcentajes que otorgan. Versión cargada: consultas con 48 y 24 horas y 100, 50 y 0 % (RN-07; D-75). La versión vigente se congela en cada cita (PRN-05); el reembolso de una consulta incompleta es del 100 %, prevalece sobre las bandas y no requiere validación del administrador (D-36; D-79). Los servicios no son cancelables, así que no existe una versión de servicios (D-78). El conteo de filas está exento de los diez registros (IQ-06).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(60) | no |  |  | UQ uq_cancellation_policy_name | Nombre de la versión mostrado en el comprobante |
| full_refund_min_hours | smallint | no |  |  | CK full_refund_min_hours > half_refund_min_hours | Horas mínimas antes del inicio para el porcentaje completo: 48 para consultas (RN-07) |
| half_refund_min_hours | smallint | no |  |  | CK half_refund_min_hours > 0 | Horas mínimas antes del inicio para el porcentaje parcial: 24 para consultas (RN-07) |
| full_refund_percent | decimal(5,2) | no | 100.00 |  | CK between 0 and 100 | Porcentaje cuando se cumple el umbral completo |
| half_refund_percent | decimal(5,2) | no | 50.00 |  | CK between 0 and 100 | Porcentaje entre los dos umbrales |
| late_refund_percent | decimal(5,2) | no | 0.00 |  | CK between 0 and 100 | Porcentaje por debajo del umbral parcial, antes del inicio |
| effective_from | date | no |  |  |  | Primera fecha de agendamiento a la que aplica la versión |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from; UQ uq_cancellation_policy_current filtered (effective_to) where effective_to is null | Última fecha de agendamiento; nulo mientras sea la vigente; una sola versión vigente |

### appointment

Cita de consulta con los datos congelados al agendar (PRN-05), su estado (RN-09), el plazo de pago inclusivo (D-24) y el registro de cancelación. Dura dos horas, cuatro espacios de 30 minutos, completa dentro del turno matutino o vespertino (D-32). Índices únicos filtrados sobre los estados activos 1 y 2 hacen cumplir RN-02, RN-03 con PRN-08, PRN-01 y la propuesta PRN-13 para inicios idénticos; como una cita abarca cuatro espacios, el procedimiento de reserva también rechaza intervalos traslapados del mismo doctor, consultorio y paciente bajo el bloqueo del recurso (propuesto). Recepción registra la llegada desde 15 minutos antes hasta 15 minutos después del inicio congelado (D-43; `check_in`); si no existe registro de llegada una vez que pasa el inicio + 15 minutos, el sistema pone automáticamente el estado 7 (No acudió), sin reembolso, y recepción ya no lo registra (D-43; D-131; `usp_mark_consultation_no_shows`, propuesto). Una cita de reposición sin costo tras un No acudió (D-43), o una cita de seguimiento sin costo tras una consulta incompleta (D-42), es una fila nueva con precio 0.00, sin plazo de pago y con una fila de `appointment_replacement` que nombra la original; se crea directamente en el estado 2, la agenda el paciente, un tutor o recepción en nombre del paciente dentro de 48 horas, y nunca se cobra (D-80). Una consulta que no puede completarse pasa al estado 8 Atención incompleta, que es final, y abre un `consultation_follow_up_case` en la misma transacción (D-36; D-57; D-81).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_appointment_folio | Folio de la cita impreso en el comprobante; único, se permiten huecos |
| patient_id | int | no |  | FK → patient.patient_id | UQ uq_appointment_patient_doctor_active filtered (patient_id, doctor_id) where appointment_status_id in (1, 2); UQ uq_appointment_patient_start_active filtered (patient_id, start_at) where appointment_status_id in (1, 2), PRN-13 proposed | Paciente que asiste |
| doctor_id | int | no |  | FK → doctor.doctor_id | UQ uq_appointment_doctor_start_active filtered (doctor_id, start_at) where appointment_status_id in (1, 2) | Doctor que atiende; una cita activa por espacio (RN-02) |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad congelada al agendar |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id | UQ uq_appointment_room_start_active filtered (consultation_room_id, start_at) where appointment_status_id in (1, 2), PRN-01 proposed | Consultorio congelado al agendar |
| hospital_shift_id | tinyint | no | | FK → hospital_shift.hospital_shift_id | Cross-table rule: the shift allows consultations and contains the whole interval in local time, enforced by the booking procedure | Turno que contiene la consulta, congelado al agendar como hecho validado (propuesto; D-32) |
| cancellation_policy_id | smallint | no |  | FK → cancellation_policy.cancellation_policy_id |  | Versión de la política de consultas congelada al agendar |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id |  | Estado actual 1–8; las transiciones siguen la tabla de guardas de `03-business-rules.md`; una cita de reposición o de seguimiento sin costo empieza en el estado 2 (D-80) |
| start_at | datetime2(3) | no |  |  | CK minutes in (0, 30) and seconds = 0 | Inicio en UTC en la rejilla de 30 minutos; en hora local de 07:00 a 12:00 o de 14:00 a 19:00, para que la consulta quepa en un turno (D-32), verificado por el procedimiento de reserva |
| end_at | datetime2(3) | no |  |  | CK end_at = dateadd(minute, 120, start_at) | Fin en UTC, exclusivo: dos horas, cuatro espacios, después del inicio (D-32) |
| price | decimal(12,2) | no | | | CK price >= 0; cross-table rule: price = 0 exactly when an appointment_replacement row exists for the appointment, enforced by the booking procedure | Precio de consulta congelado al agendar (RN-19); 0.00 para una cita de reposición o de seguimiento sin costo, que nunca se cobra (D-42/D-43) |
| payment_deadline_at | datetime2(3) | sí | | | CK payment_deadline_at is null or payment_deadline_at = dateadd(hour, 8, created_at); cross-table rule: present unless an appointment_replacement row exists for the appointment | Plazo de pago; un pago verificado se acepta mientras now <= deadline (RN-06; D-24); una cita de reposición o de seguimiento sin costo no tiene (D-80) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que agendó: el paciente, la cuenta de un tutor para un menor vinculado (D-34) o el recepcionista que actuó en nombre del paciente; para una cita de seguimiento o de reposición sin costo, el paciente, un tutor o la recepcionista que la agendó en nombre del paciente (D-80) |
| canceled_at | datetime2(3) | sí |  |  | CK null unless status in (3, 4, 5) | Instante de cancelación en UTC |
| canceled_by_account_id | int | sí |  | FK → user_account.user_account_id |  | Cuenta que canceló; nulo en el vencimiento por el sistema (estado 3) |
| cancellation_reason | nvarchar(300) | sí |  |  |  | Motivo registrado al cancelar |
| cancellation_evidence | nvarchar(300) | sí |  |  | CK required when status = 5 and canceled_at >= start_at | Referencia de evidencia de la cancelación excepcional por doctor después del inicio (D-24) |
| refund_entitlement | decimal(12,2) | sí |  |  | CK refund_entitlement >= 0 | Derecho calculado al cancelar a partir del pago verificado, redondeado con empates alejándose de cero (D-24); el cero se guarda, no nulo |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de agendamiento en UTC; origen del plazo de pago |

### cancellation_request

Solicitud del doctor para cancelar una cita, decidida por recepción (RN-08); el doctor nunca cancela directamente (D-36). Es un trámite asociado a la cita, no un estado de cita; a lo sumo una solicitud está pendiente por cita. El doctor la envía con un motivo obligatorio antes del inicio y no puede retirarla, y recepción la aprueba o la rechaza antes del inicio, así que ninguna queda pendiente al inicio; se confirman sus estados pending (Pendiente), approved (Aprobada) y rejected (Rechazada) (D-122).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ uq_cancellation_request_pending filtered (appointment_id) where state = pending | Cita que el doctor pide cancelar |
| requested_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que solicita; debe ser el doctor asignado |
| reason | nvarchar(300) | no |  |  | CK len(trim(reason)) > 0 | Motivo obligatorio dado por el doctor (D-122) |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  | Cross-table rule: requested_at < appointment.start_at, enforced by the request procedure (D-122) | Instante de la solicitud en UTC, antes del inicio |
| state | varchar(10) | no | pending |  | CK state in (pending, approved, rejected) | Pendiente, Aprobada o Rechazada (D-122); no hay estado de retirada, porque el doctor no puede retirar una solicitud |
| decided_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when state <> pending | Recepcionista que decidió |
| decided_at | datetime2(3) | sí |  |  | CK decided_at >= requested_at; cross-table rule: decided_at < appointment.start_at, enforced by the decision procedure (D-122) | Instante de la decisión en UTC, antes del inicio; la aprobación cancela con estado 5 |
| decision_note | nvarchar(300) | sí |  |  |  | Nota registrada con la decisión; un rechazo deja la cita sin cambios |

### consultation_follow_up_case

Consulta incompleta (D-36; D-42; D-57; D-79–D-81), declarada por el doctor asignado o, cuando el doctor no puede, por recepción dentro de la ventana clínica que termina 24 horas después del inicio programado, o por el sistema cuando esa ventana termina con la consulta aún en curso; la misma transacción pone la cita en el estado 8 Atención incompleta (D-81). El caso guarda el motivo administrativo, que se muestra al paciente, y la elección del paciente entre seguimiento y reembolso. Elegir seguimiento es reservarlo: la cita de seguimiento, creada sin costo por el paciente, un tutor o recepción en nombre del paciente dentro de 48 horas desde `opened_at`, se vincula con la cita original y con este caso mediante `appointment_replacement`, y la elección se registra en la misma transacción; la consulta original nunca se reanuda (D-42; D-80). El plazo de 48 horas se deriva como `opened_at` + 48 horas y no se almacena. Elegir el reembolso, que no tiene plazo, hace que el sistema cree en la misma transacción un `refund_request` del 100 % del pago verificado de la consulta, sin validación, aprobación ni rechazo del administrador; esa solicitud lleva los propios estados de procesamiento del reembolso (D-79). El caso se cierra cuando se registra la elección, y la cita conserva el estado 8 sin importar la elección (D-81). El caso no contiene contenido clínico; solo el doctor asignado ve una consulta en curso, y la receta de una consulta incompleta se conserva y nunca se emite (D-30; D-42; D-57). La elección se escribe una sola vez y un trigger rechaza las actualizaciones posteriores de sus columnas (propuesto), así que la fila es su propio rastro de auditoría; retirar o cambiar una elección sigue abierto (P-28). La aprobación de cancelaciones de cita por recepción sigue separada, y recepción no procesa ningún reembolso.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_follow_up_case_id | int | no | identity | PK | | Llave sustituta |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_follow_up_case_appointment; cross-table rule: the appointment is in status 8 (D-81) | Cita cuya consulta no pudo completarse; un caso por cita |
| prescription_id | int | sí | | FK → prescription.prescription_id | CK care_provided in (none, partial) con o sin receta (D-92) | Receta incompleta de la consulta que inició, guardada siempre que exista, sin importar si se declaró sin atención o atención parcial (D-92); nula cuando la consulta nunca inició; la llave no da al administrador acceso a su contenido (D-42; D-57) |
| declared_by_kind | varchar(12) | no | | | CK declared_by_kind in (doctor, receptionist, system) | Quién declaró incompleta la consulta: el doctor asignado, recepción cuando el doctor no puede o el sistema al terminar la ventana clínica (D-57) |
| opened_by_account_id | int | sí | | FK → user_account.user_account_id | CK present exactly when declared_by_kind <> system | Cuenta que declaró y registró el caso: el doctor asignado o una recepcionista (D-57) |
| opened_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante en que se registró el caso, en UTC, el mismo del cambio al estado 8; origen del plazo de 48 horas del seguimiento (D-80) |
| reason | nvarchar(300) | no | | | | Motivo administrativo por el que no pudo completarse la consulta, registrado sin detalle clínico y mostrado al paciente; para una declaración del sistema, que no se cerró dentro de la ventana clínica de 24 horas (D-42; D-57; D-79) |
| care_provided | varchar(8) | no | | | CK care_provided in (none, partial) | Si no hubo atención o solo atención parcial; ambas dan el reembolso del 100 % cuando el paciente lo elige (D-36; D-79) |
| patient_choice | varchar(10) | sí | | | CK patient_choice in (follow_up, refund) | Elección del paciente (D-36; D-79): follow_up cuando se reserva la cita de seguimiento, refund cuando se solicita el reembolso; nula hasta entonces |
| patient_choice_at | datetime2(3) | sí | | | CK present when patient_choice is not null; CK patient_choice_at >= opened_at; CK patient_choice_at <= dateadd(hour, 48, opened_at) when patient_choice = follow_up | Instante de la elección en UTC; un seguimiento se reserva dentro de 48 horas desde la apertura, inclusive (límite propuesto), y el reembolso no tiene plazo (D-80) |
| patient_choice_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when patient_choice is not null | Cuenta que registró la elección: el paciente, un tutor para un menor vinculado o una recepcionista que reservó el seguimiento en nombre del paciente (D-80); que una recepcionista registre la elección de reembolso es P-28 |
| case_state | varchar(18) | no | awaiting_choice | | CK case_state in (awaiting_choice, closed); CK case_state = closed exactly when patient_choice is not null | Estado del caso (D-79): en espera de la elección del paciente, o cerrado una vez registrada la elección; se conserva con la verificación que lo liga a patient_choice para que el aviso de casos pendientes filtre por una columna (propuesto) |

### appointment_replacement

Extensión uno a uno de una cita de consulta sin costo creada para reponer otra (D-42; D-43; D-80): la cita de reposición sin costo adicional tras un No acudió, que desde D-131 pone el sistema, cuyo pago original no se reembolsa (D-43), o la cita de seguimiento tras una consulta incompleta, vinculada con la cita original y con su caso (D-42). El paciente, un tutor de un menor vinculado o recepción en nombre del paciente cuando está presente la agenda dentro de 48 horas desde el registro del No acudió (la entrada de `appointment_status_log`, escrita por el sistema, que puso el estado 7; D-131) o desde `opened_at` del caso; el plazo se deriva y no se almacena, y `appointment.booked_by_account_id` registra quién la agendó (D-80). Conserva la especialidad de la original, con cualquier doctor de esa especialidad, y se crea directamente en el estado 2 con precio 0.00, sin plazo de pago y sin línea de captura, y nunca se cobra. Una cita sin costo por cita original, así que un caso tiene a lo sumo un seguimiento; una cita sin costo a la que se falta no da otra cita sin costo, y una cancelada se pierde sin reembolso (D-80). La consulta original nunca se reanuda. La reposición sin costo aplica solo a consultas, nunca a servicios. La cancelación por el doctor de una cita sin costo sigue abierta (P-34), y si una cita sin costo que a su vez termina incompleta da otra sigue abierto (P-28). La extensión evita que las citas ordinarias lleven columnas de reposición.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_replacement_id | int | no | | PK, FK → appointment.appointment_id | | Mismo valor que la llave de la cita de reposición o de seguimiento sin costo; una fila por cada una de esas citas |
| replaces_appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_appointment_replacement_original; CK replaces_appointment_id <> appointment_replacement_id | Cita original que repone la cita sin costo, conservada para trazabilidad (D-42; D-43); a lo sumo una cita sin costo por cita original (D-80) |
| replacement_reason | varchar(24) | no | | | CK replacement_reason in (no_show, incomplete_consultation); cross-table rule: no_show requires the original in status 7, not itself a free appointment, and booked within 48 hours from its scheduled start plus 15 minutes (D-102); incomplete_consultation requires the original in status 8 with its case awaiting the choice and booked within 48 hours from the case's opened_at; both keep the original's specialty (D-80); enforced by the booking procedure | Por qué existe la cita sin costo: una reposición tras un No acudió (D-43) o un seguimiento de consulta incompleta (D-42) |
| consultation_follow_up_case_id | int | sí | | FK → consultation_follow_up_case.consultation_follow_up_case_id | UQ uq_appointment_replacement_case filtered where not null; CK present exactly when replacement_reason = incomplete_consultation; cross-table rule: the case's appointment_id = replaces_appointment_id, and the booking records the case's follow_up choice in the same transaction | Caso de consulta incompleta al que da continuidad la cita de seguimiento (D-42; D-80); nulo para una reposición tras un No acudió |

### payment_reference

Línea de captura emitida cuando se agenda una cita de consulta (D-04; D-54): la referencia que el paciente paga en línea, el costo de la consulta y su ventana de validez, que es igual al plazo de pago de la cita. Una referencia por cita; una cita de reposición o de seguimiento sin costo no tiene (D-80). Los servicios no tienen línea de captura: una reserva de servicios se paga en el mismo paso en que se crea (D-83; `online_payment`). En la versión académica el pago se simula con una referencia ficticia y un botón de pago simulado, y no se integra ningún proveedor real (D-38); un proveedor de producción sigue en P-01.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK | | Llave sustituta |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_payment_reference_appointment; cross-table rule: never a free replacement or follow-up appointment (D-42/D-43; D-80) | Cita cuyo costo de consulta cobra la referencia |
| reference_code | varchar(30) | no | | | UQ uq_payment_reference_code | Línea de captura impresa en el comprobante; nunca una credencial |
| amount | decimal(12,2) | no | | | CK amount > 0 | Monto a pagar: el costo de la consulta congelado en la cita (RN-19; PRN-05), congelado al emitir (RN-33) |
| currency | char(3) | no | MXN | | CK currency = MXN | Moneda; un solo pago completo en MXN (propuesto) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de emisión en UTC |
| expires_at | datetime2(3) | no | | | CK expires_at > issued_at | Fin de la validez: el plazo de pago de la cita (D-24) |
| state | varchar(12) | no | issued | | CK state in (issued, paid, expired, canceled) | Estado de la referencia; derivado de la cita pero guardado para la conciliación con el proveedor |
| provider_reference | varchar(60) | sí | | | | Identificador asignado por el proveedor, si el proveedor elegido emite uno (P-01) |

### payment_provider_event

Toda notificación recibida del simulador de pago en línea de la versión académica (D-38), o de un proveedor en un diseño de producción (P-01), guardada en crudo antes de cualquier decisión, con clave de deduplicación, la hora de pago del proveedor separada de las horas de recepción y verificación del sistema, el resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero (D-24; PRN-04/PRN-09). En la versión académica cada uso del botón de pago simulado inserta un evento, de modo que el plazo de 8 horas de una cita se comprueba contra una hora de verificación registrada; ningún evento afirma un proveedor real (D-38; D-50). Un evento que paga una reserva de servicios no corresponde a ninguna referencia, porque los servicios no tienen: la reserva, sus solicitudes de servicio y su `online_payment` se crean a partir del evento verificado en la misma transacción, y un pago fallido o no verificado no crea nada (D-83).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK |  | Llave sustituta |
| payment_reference_id | int | sí |  | FK → payment_reference.payment_reference_id |  | Referencia con la que se concilió el evento; nulo mientras no tenga correspondencia y para el pago de una reserva de servicios, que no tiene referencia (D-83) |
| dedup_key | varchar(100) | no |  |  | UQ uq_payment_provider_event_dedup | Identificador del evento del proveedor o del simulador, o clave de idempotencia; una clave repetida es un duplicado, nunca un segundo pago |
| provider_transaction_id | varchar(60) | sí |  |  |  | Identificador de transacción reportado por el proveedor o el simulador (D-50) |
| reference_code | varchar(30) | sí |  |  |  | Línea de captura según la reporta el proveedor; nula para el pago de una reserva de servicios (D-83) |
| amount | decimal(12,2) | sí |  |  | CK amount is null or amount > 0 | Monto reportado por el proveedor |
| currency | char(3) | sí |  |  |  | Moneda reportada por el proveedor |
| provider_paid_at | datetime2(3) | sí |  |  |  | Hora de pago afirmada por el proveedor o el simulador; nulo cuando falta o no es confiable, nunca se inventa (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante en que el sistema recibió la notificación, en UTC |
| verified_at | datetime2(3) | sí |  |  | CK verified_at is null or verified_at >= received_at; CK un evento declined no tiene verified_at; CK los eventos matched y late sí lo tienen (SPEC-012, M3) | Instante en que la evidencia se verificó en el servidor; se compara con el plazo (D-24) |
| raw_payload | nvarchar(max) | no |  |  |  | Notificación tal como se recibió del proveedor o del simulador, para auditoría y conciliación |
| match_result | varchar(12) | no | pending |  | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Resultado de conciliar el evento contra referencias y plazos |
| resolved_by_kind | varchar(10) | sí |  |  | CK resolved_by_kind in (system, account) | Si el sistema o una persona resolvió el evento |
| resolved_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Persona que resolvió un evento apartado (responsable de excepciones, P-07) |
| resolved_at | datetime2(3) | sí |  |  |  | Instante de resolución en UTC |
| resolution_outcome | varchar(20) | sí |  |  | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Resultado financiero de la resolución (D-24) |

### online_payment

Pago en línea verificado (D-26 generaliza el pago de consulta de D-04): ya sea de la línea de captura de una cita, que marca la cita como pagada (estado 2), o de una reserva de servicios, que se crea en la misma transacción a partir del evento verificado, de modo que una reserva pagada en línea nunca existe sin su pago y un pago fallido no crea nada (D-83). Exactamente uno por referencia o reserva y uno por transacción del proveedor (PRN-04); el monto y las horas se copian del evento verificado, que en la versión académica es un evento del simulador (D-50).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| online_payment_id | int | no | identity | PK | | Llave sustituta |
| payment_reference_id | int | sí | | FK → payment_reference.payment_reference_id | UQ uq_online_payment_reference filtered where not null; CK exactly one of payment_reference_id, service_booking_id is present | Referencia de cita que se pagó; la cita se alcanza a través de ella |
| service_booking_id | int | sí | | FK → service_booking.service_booking_id | UQ uq_online_payment_booking filtered where not null; cross-table rule: the booking's booking_channel = online, and the payment is inserted in the same transaction as the booking (D-83) | Reserva de servicios pagada en línea en el mismo paso en que se creó (D-83) |
| payment_provider_event_id | bigint | no | | FK → payment_provider_event.payment_provider_event_id | UQ uq_online_payment_event | Evento verificado que evidenció el pago |
| provider_transaction_id | varchar(60) | no | | | UQ uq_online_payment_transaction | Identificador de transacción del proveedor; un identificador repetido nunca es un segundo pago (PRN-04) |
| amount | decimal(12,2) | no | | | CK amount > 0 | Monto verificado en MXN; igual al monto de la referencia o al total de las solicitudes de servicio de la reserva (D-83) |
| currency | char(3) | no | MXN | | | Moneda |
| provider_paid_at | datetime2(3) | no | | | | Hora de pago del proveedor (D-24) |
| verified_at | datetime2(3) | no | | | | Instante de verificación; para una cita debe ser en el plazo o antes para el estado 2 (D-24); una reserva de servicios no tiene plazo (D-83) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación de la fila en UTC |

### refund_request

Derecho a reembolso en línea creado por una cancelación, por la elección de reembolso del paciente en un caso de consulta incompleta (D-79; en una cadena de seguimientos sin costo, el 100% del pago verificado de la cita original, D-82) o por un pago verificado no aplicado, con una clave de operación durable y el estado financiero de procesamiento. Las cancelaciones de consultas siguen las bandas de consulta (RN-07), y un reembolso de consulta incompleta es del 100 %, prevalece sobre ellas y no requiere validación del administrador (D-36; D-79); los servicios no son cancelables y no tienen ningún reembolso, así que un reembolso nunca pertenece a una reserva de servicios (D-78; D-83); un No acudió en una consulta no da reembolso (D-43). Los reembolsos se simulan en la versión académica (D-38); ni caja ni recepción ejecutan reembolsos (RN-22), y la ejecución en producción, los plazos y el responsable de excepciones siguen en P-07.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no | | FK → appointment.appointment_id | | Cita a la que pertenece el reembolso |
| consultation_follow_up_case_id | int | sí | | FK → consultation_follow_up_case.consultation_follow_up_case_id | UQ uq_refund_request_follow_up_case filtered where not null; CK present exactly when origin = incomplete_consultation | Caso de consulta incompleta cuyo paciente eligió el reembolso (D-79); se crea en la misma transacción que la elección, y su estado es el propio procesamiento del reembolso |
| online_payment_id | int | no | | FK → online_payment.online_payment_id | UQ uq_refund_request_online_payment; Cross-table rule: the payment of the appointment's reference, never of a service booking (D-83) | Pago en línea verificado de la cita que se reembolsa |
| operation_key | uniqueidentifier | no | newid() |  | UQ uq_refund_request_operation_key | Identificador durable de operación; un reintento con la misma clave devuelve la misma solicitud (PRN-04) |
| amount | decimal(12,2) | no |  |  | CK amount >= 0 | Derecho en MXN, redondeado a dos decimales con empates alejándose de cero (D-24); 100 % del pago verificado para una consulta incompleta (D-36; D-79); la línea de captura de una consulta no cubre servicios (D-54) |
| origin | varchar(28) | no |  |  | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment, incomplete_consultation) | Por qué procede el reembolso: una cita cancelada por el paciente o por el doctor, un caso de consulta incompleta cuyo paciente eligió el reembolso (D-79) o un pago no aplicado de una cita; los servicios no tienen reembolsos (D-78; D-83) |
| state | varchar(12) | no | processing |  | CK state in (pending, processing, failed, completed) | Estado financiero de procesamiento; no es un estado de cita. Un reembolso nace en proceso (PAC-15) y el paciente solo ve en proceso y completado (UI-P08 aún dice realizado o fallido y se reconcilia después, D-86); el índice único sobre `online_payment_id` (un pago verificado se reembolsa como máximo una vez) es la lectura provisional de la implementación de la pregunta abierta (4) de SPEC-013, no una decisión: D-82 solo cubre una cadena de consultas incompletas, y el índice además impide una nueva fila de reembolso tras una `failed` (preguntas abiertas (1) y (8)) |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |
| executed_at | datetime2(3) | sí |  |  | CK present when state = completed | Instante en que el proveedor confirmó la ejecución |
| provider_refund_id | varchar(60) | sí |  |  |  | Identificador de reembolso del proveedor, la evidencia de ejecución |
| evidence_reference | nvarchar(200) | sí |  |  |  | Referencia a la evidencia conservada |
| failure_reason | nvarchar(300) | sí |  |  | CK present when state = failed | Motivo reportado en caso de falla |
| created_by_kind | varchar(10) | no | system |  | CK created_by_kind in (system, account) | Si el sistema o una persona creó la solicitud |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Cuenta cuya decisión originó la solicitud, cuando aplica: la recepcionista que aprobó una cancelación del doctor, o la cuenta del paciente o del tutor que eligió el reembolso en un caso de consulta incompleta (D-79). El sistema crea el reembolso como consecuencia de esa decisión o elección; la aprobación de recepción se refiere solo a la cancelación, y recepción no tiene ningún permiso de reembolso (D-04; RN-22) |

### guardian_access_grant

Acceso con límite de tiempo para el tutor de un menor a la línea de captura y al estado de pago o reembolso de una cita, sin datos clínicos (D-24). Se diseñó para el modelo de menores gestionado por recepción de PRN-12, que D-34 sustituyó; si un tutor sin cuenta todavía lo necesita sigue abierto (P-31), así que la tabla se conserva como propuesta. La línea de captura nunca es una credencial.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_access_grant_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | La única cita que cubre el acceso |
| patient_id | int | no |  | FK → patient.patient_id |  | Paciente menor |
| guardian_id | int | no | | FK → guardian.guardian_id | Cross-table rule: an active patient_guardian link exists for patient_id | Tutor que recibe el acceso (D-34; P-31) |
| guardian_contact | nvarchar(254) | no |  |  |  | Contacto verificado (correo o teléfono) al que se entregó el acceso |
| contact_verified_at | datetime2(3) | no |  |  |  | Instante en que recepción verificó el contacto |
| token_hash | varchar(255) | no |  |  | UQ uq_guardian_access_grant_token | Hash del token de acceso; el token nunca se guarda en claro |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC |
| expires_at | datetime2(3) | no |  |  | CK expires_at <= dateadd(hour, 24, issued_at) | Vencimiento dentro de 24 horas; la reemisión requiere un nuevo acceso tras verificar el contacto |
| revoked_at | datetime2(3) | sí |  |  |  | Instante de revocación, si se revocó antes del vencimiento |
| issued_by_account_id | int | no |  | FK → user_account.user_account_id |  | Recepcionista que emitió el acceso |

### service_booking

Reserva de servicios (D-26; D-54; D-83), la única forma de reservar servicios, que nunca se agregan a una cita ni se vinculan a una consulta o receta (D-77): el encabezado que agrupa los servicios reservados, cada uno programado desde el siguiente espacio de 30 minutos hasta tres meses después, en cualquier turno, por una hora (D-32; D-74; D-83). Nunca es una consulta, y se crea ya pagada. En línea, el paciente o un tutor elige los servicios, la fecha y la hora, revisa y paga en el mismo paso mediante el pago en línea simulado (D-38); la reserva, sus solicitudes de servicio y su `online_payment` se crean en la misma transacción a partir del evento verificado, así que un pago fallido no crea nada. En el hospital, recepción registra la compra, para un paciente registrado o un cliente sin cuenta (D-45), y caja la cobra en ese momento, a cualquier hora, así que la reserva y sus solicitudes se crean en la misma transacción que finaliza la venta, cuyas líneas vinculan cada solicitud (`sale_line.service_request_id`). No hay línea de captura, plazo de pago, estado pendiente de pago ni vencimiento (D-83). Una reserva nunca la cancela el paciente, un tutor ni recepción y no tiene reembolso (D-78; D-83), así que no congela ninguna política de cancelación ni registra cancelaciones. Desde D-94 (`019_servicios.sql`): una compra que registra recepción se crea antes de pagarse, cada solicitud en pending_collection cuando el servicio se paga antes de realizarse (hasta que la caja la cobra) o en to_perform cuando se paga después (PROVISIONAL, RN-39); la caja puede agregar un servicio directamente a una venta, reservado por una cuenta de cajero y pagado en esa venta; y si una solicitud está pagada se deriva (un online_payment de su reserva o una línea de una venta finalizada, `fn_pago_solicitud`), nunca se guarda.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_booking_id | int | no | identity | PK | | Llave sustituta |
| folio | varchar(20) | no | | | UQ uq_service_booking_folio | Folio de la reserva mostrado al paciente en el comprobante; distinto de los folios de cita |
| booking_channel | varchar(10) | no | online | | CK booking_channel in (online, cashier); cross-table rule: online exactly when an online_payment row references the booking, and cashier exactly when every request of the booking is paid by a line of one finalized sale, both inserted in the same transaction as the booking (D-83) | Cómo se hizo y se pagó la reserva: en línea por el paciente o un tutor, pagada en el mismo paso, o en el hospital, registrada por recepción y cobrada por caja en ese momento (D-83) |
| patient_id | int | sí | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Paciente registrado para quien son los servicios, cuando aplica |
| walk_in_customer_id | int | sí | | FK → walk_in_customer.walk_in_customer_id | CK walk_in_customer_id is null when booking_channel = online | Cliente sin cuenta cuya compra registró recepción en el hospital (D-45; D-83) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | Cross-table rule: a receptionist or cashier account exactly when booking_channel = cashier (D-94 point 4; checked by 019 before migrating, 50020) | Cuenta que reservó: el paciente, o la cuenta de un tutor para un menor vinculado (D-34), en línea; la recepcionista que registró la compra en el hospital (D-83) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de la reserva y del pago en UTC; los servicios inician desde el siguiente espacio de 30 minutos después de él (D-83) |
| registration_key | varchar(40) | sí | | | UQ uq_service_booking_registration_key filtered where not null; binary collation | Clave durable de la compra que registra recepción; un reintento con la misma clave no crea otra (D-94 punto 3) |

### medical_record

Un historial médico por paciente (S1): tipo de sangre y un marcador explícito de estado de alergias que distingue desconocido de sin alergias conocidas. Las alergias y los padecimientos previos son tablas hijas; el peso y la estatura se registran por consulta (IQ-04). Los pacientes nunca modifican su historial médico, y los doctores lo consultan sin modificarlo directamente; las correcciones siguen D-24 y D-30 (D-34). Las alergias, la estatura y el peso reportados por el paciente son filas separadas reportadas por el paciente que nunca cambian una entrada clínica (D-46). El administrador puede leerlo (D-35).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| medical_record_id | int | no | identity | PK |  | Identificador del historial médico impreso en los documentos clínicos |
| patient_id | int | no |  | FK → patient.patient_id | UQ uq_medical_record_patient | Paciente al que pertenece el historial |
| blood_type | varchar(3) | sí |  |  | CK blood_type in (A+, A-, B+, B-, AB+, AB-, O+, O-) | Tipo de sangre; nulo mientras no se registre |
| allergy_status | varchar(12) | no | unknown |  | CK allergy_status in (unknown, none_known, recorded) | Desconocido, sin alergias conocidas o alergias registradas en `patient_allergy` |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |

### patient_allergy

Alergias multivaluadas de un historial médico como versiones vinculadas: una actualización crea una fila nueva que referencia a la que sustituye y conserva los valores originales, autor, hora y motivo; las filas se desactivan, nunca se borran (D-24; PRN-14). Un paciente puede capturar alergias en el alta (D-34) y actualizarlas después (D-46): cada actualización agrega una versión reportada por el paciente y conserva la anterior, y una versión reportada por el paciente nunca sustituye ni edita una entrada clínica, que solo registra un doctor, durante una consulta, nunca como corrección después del cierre (D-30; D-120). Las entradas reportadas por el paciente y las clínicas se mantienen distintas mediante `source`; cada versión se muestra con su origen y su fecha y la más reciente es la vigente; un paciente puede retirar una alergia que reportó, lo que desactiva esa versión reportada con el motivo y la conserva, y nunca retira una registrada por el clínico; un tutor puede hacer lo mismo para un menor vinculado mientras dure su acceso (D-61).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id | UQ uq_patient_allergy_line (medical_record_id, line_number) | Historial al que pertenece la alergia |
| line_number | smallint | no |  |  | CK line_number > 0 | Número de entrada dentro del historial, asignado por el procedimiento de registro; una actualización toma el número siguiente y la versión que sustituye conserva el suyo (clave parcial de la entidad débil en el modelo conceptual) |
| description | nvarchar(200) | no |  |  |  | Alergia tal como se registró |
| source | varchar(14) | no | clinician | | CK source in (clinician, self_reported) | Quién proporcionó la entrada: un doctor, o el paciente en el alta o en una actualización posterior (D-34; D-46) |
| recorded_by_doctor_id | int | sí | | FK → doctor.doctor_id | CK present when source = clinician | Doctor que registró esta versión; nulo para una entrada reportada por el paciente |
| reported_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when source = self_reported | Cuenta que capturó una versión reportada por el paciente: la del propio paciente (D-34; D-46) o, para un menor vinculado, la de un tutor mientras dure su acceso (D-61) |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_allergy_id | int | sí | | FK → patient_allergy.patient_allergy_id | Cross-row rule: the superseded version belongs to the same medical record and has the same source, enforced by the recording procedures (D-46) | Versión que esta fila actualiza; nulo en la primera versión |

### patient_condition

Padecimientos previos multivaluados de un historial médico, con el mismo patrón de versiones vinculadas que `patient_allergy` (D-24; PRN-14); un doctor los actualiza solo en una consulta posterior, nunca como corrección después del cierre (D-120).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id | UQ uq_patient_condition_line (medical_record_id, line_number) | Historial al que pertenece el padecimiento |
| line_number | smallint | no |  |  | CK line_number > 0 | Número de entrada dentro del historial, asignado por el procedimiento de registro; una actualización en una consulta posterior toma el número siguiente y la versión que sustituye conserva el suyo (clave parcial de la entidad débil en el modelo conceptual) |
| description | nvarchar(200) | no |  |  |  | Padecimiento previo tal como se registró |
| recorded_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que registró esta versión |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_condition_id | int | sí |  | FK → patient_condition.patient_condition_id |  | Versión que esta fila actualiza; nulo en la primera versión |

### prescription

Registro de una consulta y su receta (D-55): el doctor asignado la inicia con "Iniciar consulta" después de que recepción registró la llegada, es el estado autoritativo en el servidor de la consulta en curso (D-30) y el cierre explícito la emite como receta definitiva (RF-12). Mientras está en curso autoguarda las mediciones, hallazgos, diagnóstico, tratamiento, observaciones, resultado, líneas de medicamentos (`prescription_item`) y líneas de servicios (`prescription_service_item`, D-77), solo la ve el doctor asignado, nunca el administrador (D-35; D-42), y nunca se muestra como receta, se envía ni se presenta en caja. El cierre se permite hasta que termina la ventana clínica, 24 horas después del inicio programado (D-24; D-57); asigna el folio y el instante de emisión, congela los datos del doctor y del paciente para que ediciones posteriores del perfil no alteren el documento y pasa la cita al estado 6 (RF-16). El peso y la estatura se imprimen en la receta (D-55), cuyas secciones siguen el orden hallazgos, diagnóstico, tratamiento, medicamentos, servicios y observaciones (D-77). Una receta emitida es definitiva: nunca se modifica ni se sustituye y no tiene adendas, correcciones ni versiones vinculadas (D-55; D-120). Una consulta que no se puede completar pasa a incompleta, nunca se emite ni se reanuda y se sigue en `consultation_follow_up_case` (D-36; D-42; D-57).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_id | int | no | identity | PK | | Llave sustituta |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_prescription_appointment; cross-table rule: a paid appointment with a recorded check-in, enforced by the start procedure (D-43; D-55) | Cita atendida; un registro de consulta por cita |
| doctor_id | int | no | | FK → doctor.doctor_id | | Doctor que atiende; debe ser el doctor de la cita |
| medical_record_id | int | no | | FK → medical_record.medical_record_id | | Expediente del paciente atendido |
| state | varchar(12) | no | in_progress | | CK state in (in_progress, issued, incomplete) | Consulta en curso, receta definitiva emitida o consulta incompleta que nunca se emite (D-55; D-57) |
| folio | varchar(20) | sí | | | UQ uq_prescription_folio filtered where not null; CK present exactly when state = issued | Referencia de la receta asignada al cierre; el único valor que recepción puede ver, como referencia opaca, y el valor que busca el cajero (RN-14; D-56) |
| started_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante en que el doctor inició la consulta, en UTC; no antes del inicio programado (D-24) |
| last_saved_at | datetime2(3) | no | SYSUTCDATETIME() | | CK last_saved_at >= started_at | Guardado más reciente confirmado por el servidor de la consulta en curso; se actualiza solo después de un guardado exitoso (D-30) |
| prescription_row_version | rowversion | no | | | | Token de concurrencia devuelto con la consulta en curso y requerido en el siguiente guardado; un token obsoleto se rechaza (D-30) |
| issued_at | datetime2(3) | sí | | | CK present exactly when state = issued; CK issued_at is null or issued_at >= started_at | Instante de emisión en UTC, asignado por el cierre explícito |
| weight_kg | decimal(5,2) | sí | | | CK weight_kg is null or weight_kg > 0 | Peso medido en esta consulta e impreso en la receta (IQ-04; D-55) |
| height_cm | decimal(5,1) | sí | | | CK height_cm is null or height_cm > 0 | Estatura medida en esta consulta e impresa en la receta (IQ-04; D-55) |
| findings | nvarchar(max) | sí | | | | Hallazgos clínicos de la visita (D-25), impresos primero en la receta (D-77) |
| diagnosis | nvarchar(max) | sí | | | CK required when state = issued | Diagnóstico, impreso |
| treatment | nvarchar(max) | sí | | | CK required when state = issued | Tratamiento, impreso |
| treatment_duration | nvarchar(100) | sí | | | CK required when state = issued | Duración del tratamiento como texto corto, escrita por el doctor, autoguardada, congelada al cierre e impresa con el tratamiento (decisión del dueño de 2026-12-04; el integrador registra su número en docs/00-context.md) |
| observations | nvarchar(max) | sí | | | | Observaciones, impresas |
| outcome | nvarchar(300) | sí | | | CK required when state = issued | Resultado de la consulta registrado al cierre, por ejemplo seguimiento, referencia o alta (D-26) |
| doctor_name_snapshot | nvarchar(200) | sí | | | CK present exactly when state = issued | Nombre del doctor tal como se imprime, congelado al emitir |
| doctor_license_snapshot | varchar(20) | sí | | | CK present exactly when state = issued | Cédula profesional tal como se imprime, congelada al emitir |
| patient_name_snapshot | nvarchar(200) | sí | | | CK present exactly when state = issued | Nombre del paciente tal como se imprime, congelado al emitir |
| patient_age_years | tinyint | sí | | | CK present exactly when state = issued; CK patient_age_years is null or patient_age_years between 0 and 130 | Edad al emitir, congelada; nunca se recalcula |

### prescription_item

Líneas de medicamentos de una receta (D-55; D-56): el doctor escribe cada medicamento y sus indicaciones como texto, sin vínculo con el catálogo de medicamentos, de modo que un medicamento que el hospital no tiene nunca bloquea la receta. Mientras la consulta está en curso, las líneas son datos de trabajo autoguardados que solo ve el doctor asignado (D-30); el cierre las congela con la receta emitida y después nunca cambian.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_item_id | int | no | identity | PK | | Llave sustituta |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_item_line (prescription_id, line_number) | Receta a la que pertenece la línea |
| line_number | smallint | no | | | CK line_number > 0 | Orden de la línea en el documento |
| medication_text | nvarchar(200) | no | | | | Medicamento tal como lo escribe el doctor y se imprime |
| instructions | nvarchar(300) | no | | | | Dosis e indicaciones tal como se imprimen; nunca se muestran al cajero (RN-31) |

### prescription_service_item

Líneas de servicios de una receta (D-77): el doctor escribe cada servicio indicado y su indicación como texto, sin vínculo con el catálogo de servicios, de modo que un servicio que el hospital no ofrece nunca bloquea la receta; obtenerlo es una reserva aparte y opcional que nunca se vincula a la receta. Mientras la consulta está en curso, las líneas son datos de trabajo autoguardados que solo ve el doctor asignado (D-30); el cierre las congela con la receta emitida y después nunca cambian.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_service_item_id | int | no | identity | PK | | Llave sustituta |
| prescription_id | int | no | | FK → prescription.prescription_id | UQ uq_prescription_service_item_line (prescription_id, line_number) | Receta a la que pertenece la línea |
| line_number | smallint | no | | | CK line_number > 0 | Orden de la línea en el documento |
| service_text | nvarchar(200) | no | | | | Servicio tal como lo escribe el doctor y se imprime |
| indication | nvarchar(300) | no | | | | Indicación tal como se imprime; nunca se muestra a recepción ni al cajero (RN-14; RN-31) |

### service_request

Un servicio adicional de una reserva de servicios (D-26; D-54; RF-22): el registro autoritativo de lo que se reservó, cuánto costó, dónde se realiza y cómo terminó. Toda solicitud pertenece a una reserva de servicios, en línea o registrada por recepción y cobrada por caja, y se crea ya pagada, así que el pago no es un estado de la solicitud (D-83); la persona atendida es el paciente registrado o el cliente sin cuenta de la reserva (D-45), y un servicio nunca se vincula a una consulta, una cita ni una receta (D-77). Cada servicio dura una hora, dos espacios de 30 minutos, desde el siguiente espacio de 30 minutos hasta tres meses después, en cualquier turno, y un servicio nocturno puede cruzar la medianoche solo dentro de la ventana nocturna (D-32; D-83). No hay límites de capacidad, porque cada laboratorio tiene varios técnicos (D-83); el procedimiento de reserva rechaza solo intervalos traslapados para el mismo paciente (propuesto), y el procedimiento de registro de llegada nunca asigna un técnico a dos servicios traslapados. Su estado de realización se establece así (D-83): to_perform (Por realizar) lo pone el sistema cuando se paga la reserva; arrival_registered (Llegada registrada) lo pone recepción, que registra la llegada desde 15 minutos antes hasta 15 minutos después del inicio (`check_in`) y asigna como quien realiza a un técnico disponible del laboratorio del servicio (D-33); performed (Realizado) lo pone el sistema cuando termina la hora del servicio con la llegada registrada, en la misma operación que genera el resultado simulado (D-48; `service_result`); y no_show (No acudió) lo pone el sistema cuando pasa el inicio + 15 minutos sin llegada registrada, sin reembolso y sin reagendar sin costo (D-43; D-78). Cada cambio se escribe en `service_request_log`. Desde D-94 (`019_servicios.sql`): una solicitud no siempre se crea pagada. Su pago se deriva (`fn_pago_solicitud`); pending_collection va antes de to_perform en una compra prepagada de recepción y nunca llega a no_show (PROVISIONAL, D-109); un servicio que agrega la caja no tiene horario hasta la llegada, que asigna el primer inicio de la rejilla que cabe en un turno de día (D-110); un servicio de pago después puede llegar y realizarse sin pagar, y el sistema lo vuelve una `service_payment_incident` (D-105). El barrido pone performed al terminar la hora (outcome_at = scheduled_end_at) con el resultado simulado, y no_show un milisegundo después de inicio + 15 minutos.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_id | int | no | identity | PK | | Llave sustituta |
| service_id | smallint | no | | FK → service.service_id | | Servicio del catálogo reservado |
| service_name_snapshot | nvarchar(80) | no | | | | Nombre del servicio tal como se imprimió; congelado al reservar |
| service_booking_id | int | no | | FK → service_booking.service_booking_id | | Reserva de servicios a la que pertenece la solicitud; la persona, el canal y el pago se alcanzan a través de ella (D-83) |
| quantity | smallint | no | 1 | | CK quantity > 0 | Número de veces que se reserva el servicio |
| unit_price | decimal(12,2) | no | | | CK unit_price >= 0 | Precio de catálogo congelado al reservar y pagado con la reserva (RN-33; D-83) |
| scheduled_at | datetime2(3) | no | | | CK minutes in (0, 30) and seconds = 0; cross-table rule: from the next 30-minute slot after the booking's created_at up to three months ahead (D-74), enforced by the booking procedure (D-83) | Inicio programado en UTC en la rejilla de 30 minutos (D-32); todo servicio tiene uno, se reserve en línea o en el hospital (D-83) |
| scheduled_end_at | datetime2(3) | no | | | CK scheduled_end_at = dateadd(minute, 60, scheduled_at) | Fin programado en UTC, exclusivo: una hora, dos espacios, después del inicio (D-32); cuando llega con la llegada registrada, el sistema pone performed (D-83) |
| scheduled_shift_id | tinyint | no | | FK → hospital_shift.hospital_shift_id | Cross-table rule: the interval lies within this shift, a night interval possibly crossing midnight, enforced by the scheduling procedure | Turno que contiene el servicio programado, congelado al reservar (propuesto; D-32); si un servicio puede abarcar dos turnos es P-24 |
| laboratory_name_snapshot | nvarchar(80) | no | | | | Laboratorio donde se realiza el servicio, derivado del catálogo al reservar y congelado: Laboratorio de seguido de la especialidad del enlace vigente de un servicio de especialidad (specialty_service), o Laboratorio de Servicios generales para un servicio general; se muestra al paciente (D-83) |
| fulfillment_state | varchar(18) | no | to_perform | | CK fulfillment_state in (to_perform, arrival_registered, performed, no_show) | Estado de realización (RN-39; D-83): to_perform (Por realizar) una vez pagado; arrival_registered (Llegada registrada) por recepción en el registro de llegada; performed (Realizado) por el sistema cuando termina la hora del servicio; no_show (No acudió) por el sistema después de scheduled_at + 15 minutos sin registro de llegada; no hay estado canceled ni failed (D-78; D-83) |
| performed_by_technician_id | int | sí | | FK → technician.technician_id | CK present exactly when fulfillment_state in (arrival_registered, performed); cross-table rule: an active technician of the service's laboratory, that is, whose technician.specialty_id is the specialty of the service's current specialty_service row (retired_at null), or is null for a general service (D-84), and not assigned to another service with an overlapping interval, enforced by the check-in procedure | Técnico del laboratorio asignado por recepción en el registro de llegada y registrado como quien realizó el servicio; el doctor nunca realiza servicios (D-33; D-54; D-83) |
| technician_assigned_at | datetime2(3) | sí | | | CK present exactly when performed_by_technician_id is present | Instante de la asignación en UTC, el del registro de llegada (D-83) |
| technician_assigned_by_account_id | int | sí | | FK → user_account.user_account_id | CK present exactly when performed_by_technician_id is present | Recepcionista que registró la llegada y asignó al técnico (D-33; D-83) |
| outcome_at | datetime2(3) | sí | | | CK present exactly when fulfillment_state in (performed, no_show); CK outcome_at >= scheduled_end_at when fulfillment_state = performed; CK outcome_at > dateadd(minute, 15, scheduled_at) when fulfillment_state = no_show | Instante en que el sistema puso el estado final: al terminar la hora del servicio para performed, o al pasar el inicio + 15 minutos sin registro de llegada para no_show (D-83) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación de la fila en UTC, el de la reserva y el pago |

### check_in

Registro de llegada en persona de un paciente o de un cliente sin cuenta con recepción antes de una consulta o de un servicio adicional, ya sea que la reserva se haya hecho en línea o en persona (D-33; RN-51); una venta solo de medicamentos no lo necesita. Recepción verifica la identidad del paciente o, para un menor, la del tutor, con una identificación oficial en el registro de llegada, por lo que el doctor ya no la verifica (D-55). Una fila por cita o por solicitud de servicio; las filas son de solo inserción y sirven como registro de la llegada. No se inserta ninguna fila sin una identificación oficial (INE, pasaporte u otra): la persona puede volver dentro de la ventana, y al pasar la ventana aplica la regla de inasistencia (D-128). Para una consulta, el procedimiento de registro de llegada lo acepta solo cuando inicio − 15 minutos ≤ checked_in_at ≤ inicio + 15 minutos, con el inicio congelado de la cita; después del inicio + 15 minutos sin registro de llegada, el sistema pone automáticamente la cita en el estado 7 (No acudió), sin reembolso y con la posibilidad de una cita de reposición sin costo (D-43; D-131; `appointment_replacement`). La llegada de un menor se registra solo con el tutor presente, cuya identificación oficial verifica recepción (D-55; D-70). Para un servicio aplica la misma ventana alrededor de su inicio programado, y el registro de llegada asigna un técnico del laboratorio del servicio y pone la solicitud en arrival_registered; después del inicio + 15 minutos sin registro de llegada el sistema pone la solicitud en no_show, sin reembolso y sin reagendar sin costo (D-83). Un registro de llegada es definitivo: ningún rol de la aplicación actualiza ni borra la fila, y no hay corrección ni anulación; las mismas reglas aplican en todos los turnos, incluida la noche para los servicios, sin excepción (D-128).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| check_in_id | int | no | identity | PK | | Llave sustituta |
| appointment_id | int | sí | | FK → appointment.appointment_id | UQ uq_check_in_appointment filtered where not null; CK exactly one of appointment_id, service_request_id is present; cross-table rule: dateadd(minute, -15, appointment.start_at) <= checked_in_at <= dateadd(minute, 15, appointment.start_at), enforced by the check-in procedure (D-43) | Cita de consulta cuya llegada se registra, dentro de la ventana de 15 minutos alrededor de su inicio (D-43) |
| service_request_id | int | sí | | FK → service_request.service_request_id | UQ uq_check_in_service_request filtered where not null; cross-table rule: dateadd(minute, -15, service_request.scheduled_at) <= checked_in_at <= dateadd(minute, 15, service_request.scheduled_at), enforced by the check-in procedure (D-83) | Servicio adicional cuya llegada se registra, dentro de la ventana de 15 minutos alrededor de su inicio (D-83); la ventana no aplica mientras scheduled_at es nulo, porque la llegada asigna el horario de un servicio que agregó la caja (D-110) |
| checked_in_by_account_id | int | no | | FK → user_account.user_account_id | | Recepcionista que registró la llegada en persona (D-33) |
| checked_in_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro de llegada en UTC |
| identity_document_type | varchar(10) | no | | | CK identity_document_type in (ine, passport, other) | Identificación oficial que verificó recepción en el registro de llegada: la del paciente o del cliente sin cuenta o, para un menor, la del tutor (D-55); sin ella no se registra la llegada (D-128) |
| guardian_id | int | sí | | FK → guardian.guardian_id | Cross-table rule: present when the patient or walk-in customer is a minor at checked_in_at, enforced by the check-in procedure (D-70) | Tutor presente con un menor, obligatorio para registrar la llegada de un menor (D-34; D-45; D-70); para un menor sin cuenta, el tutor nombrado en walk_in_customer; la identidad del tutor es la que se verifica (D-55) |
| notes | nvarchar(300) | sí | | | | Observaciones no clínicas registradas por recepción |

### service_result

Resultado simulado de un servicio realizado (D-33; RN-53), generado con la única plantilla genérica: un PDF con el servicio, la fecha, la hora, el laboratorio, el técnico y valores de ejemplo, sin gráficas por servicio (D-122). El sistema lo genera cuando termina la hora del servicio con la llegada registrada, en la misma operación que pone la solicitud en performed (D-48; D-83); un servicio en no_show no tiene resultado. Es contenido clínico: el paciente ve sus propios resultados en su historial de servicios, el doctor ve todos los resultados del paciente dentro de la ventana autorizada (D-24; D-122) y el administrador puede leerlos; recepción y caja nunca lo hacen (D-48). Una fila por servicio realizado: un resultado nunca se corrige y se conserva indefinidamente, así que la tabla no tiene versiones ni columnas de corrección (D-122). Un cliente sin cuenta recibe el PDF impreso en papel cuando se genera el resultado y lo conserva, sin acceso al portal; entregar la copia impresa no es una acción de ningún rol del sistema (D-129).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_result_id | int | no | identity | PK | | Llave sustituta |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_result_request | Servicio realizado al que pertenece el resultado; un resultado por servicio, que nunca se corrige ni se reemplaza (D-122) |
| result_summary | nvarchar(500) | sí | | | | Valores de ejemplo impresos en el PDF genérico (D-122) |
| report_document_ref | nvarchar(260) | sí | | | | Referencia al reporte PDF generado en el almacenamiento de documentos, que depende del stack (P-10) |
| is_simulated | bit | no | 1 | | CK is_simulated = 1 | Todo resultado es simulado en esta versión (D-33) |
| generated_at | datetime2(3) | no | SYSUTCDATETIME() | | Cross-table rule: a check_in row exists for the request and generated_at >= service_request.scheduled_end_at, enforced by the generation procedure (D-48; D-83) | Instante de generación en UTC, al terminar la hora del servicio; el resultado nunca se regenera (D-122) |

### service_request_log

Historial de solo inserción de cada solicitud de servicio (RN-17; RN-39): la creación de la solicitud pagada, sus cambios de estado de realización (D-83) y las correcciones posteriores, cada uno con actor, motivo y hora. Ningún rol de la aplicación actualiza ni borra filas; la fila original de la solicitud nunca se reescribe por una corrección, y un registro de llegada, con el estado arrival_registered y la asignación de técnico que pone, nunca se corrige ni se anula (D-128).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_log_id | bigint | no | identity | PK |  | Llave sustituta |
| service_request_id | int | no |  | FK → service_request.service_request_id |  | Solicitud en cuestión |
| aspect | varchar(12) | no |  |  | CK aspect in (request, fulfillment, correction, payment) | La creación de la solicitud pagada, un cambio de su estado de realización o una corrección (D-83); o el pago: cobro, incidencia «Servicio realizado sin pagar», pago posterior y revisión (D-94; D-105–D-107) |
| old_value | nvarchar(100) | sí |  |  |  | Valor o estado anterior |
| new_value | nvarchar(100) | sí |  |  |  | Valor o estado nuevo |
| detail | nvarchar(500) | sí | | | | Texto libre: qué se corrigió, referencia de evidencia, asignación del técnico |
| actor_kind | varchar(14) | no | | | CK actor_kind in (patient, receptionist, cashier, administrator, system) | Quién actuó: el paciente o el tutor que reservó en línea, la recepcionista que registró la compra o la llegada, el cajero que la cobró, un administrador o el sistema, que pone performed y no_show (D-83); los técnicos no tienen cuenta y nunca actúan en la aplicación (D-33), y los doctores nunca crean, corrigen ni realizan una solicitud de servicio (D-54; D-77) |
| actor_account_id | int | sí | | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta del actor |
| reason | nvarchar(300) | sí |  |  | CK present when aspect = correction | Motivo registrado con las correcciones |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |

### service_payment_incident

Incidencia «Servicio realizado sin pagar» (D-94 punto 2; D-105–D-107; `019_servicios.sql`): una por solicitud de servicio, para siempre. Solo el sistema la registra, en el primer barrido desde el inicio del turno de noche (cuando la caja deja de vender servicios) del día en que el servicio quedó Realizado, o al quedar Realizado si ya era de noche (D-105), y solo para una compra que registró recepción de un servicio con la bandera «Se paga antes de realizarse» apagada que sigue sin pagar. Antes de ese momento recepción y caja leen «Realizado, por cobrar», una etiqueta derivada sin incidencia. Un No acudió no debe nada. La cierra el cobro diurno (`paid_later`, D-106) o la revisa el administrador (`reviewed`, D-107), y la revisión nunca perdona la deuda: una venta posterior la pasa de revisada a pagada después. El disparador `trg_incidencia_servicio_sin_pagar_transiciones` rechaza todo borrado, todo cambio de la solicitud, del monto, del registro y del motivo, y toda transición distinta de pending → paid_later, pending → reviewed y reviewed → paid_later; la aplicación no tiene UPDATE ni DELETE.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_payment_incident_id | int | no | identity | PK | | Llave sustituta |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_payment_incident_request | Servicio realizado y sin pagar; una incidencia por solicitud |
| amount_due | decimal(12,2) | no | | | CK amount_due > 0 | Precio congelado por cantidad, en MXN |
| recorded_by_kind | varchar(10) | no | system | | CK recorded_by_kind in (system) | Solo el sistema la registra; el cajero nunca (D-105) |
| recorded_by_account_id | int | sí | | FK → user_account.user_account_id | CK nulo cuando recorded_by_kind = system | Reservada; siempre nula mientras solo registre el sistema |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del barrido que la registró, en UTC |
| reason | nvarchar(300) | no | | | CK no vacío | Motivo, por ejemplo «Servicio realizado sin pagar al cerrar la caja de servicios del día» |
| state | varchar(12) | no | pending | | CK state in (pending, paid_later, reviewed) | Pendiente, Pagada después o Revisada (D-107) |
| paid_by_sale_id | int | sí | | FK → sale.sale_id | CK presente exactamente cuando state = paid_later | Venta que la saldó |
| paid_at | datetime2(3) | sí | | | CK presente exactamente con paid_by_sale_id; CK paid_at >= recorded_at | Instante del cobro |
| reviewed_by_account_id | int | sí | | FK → user_account.user_account_id | CK las tres columnas de revisión van juntas; presente cuando state = reviewed | Administrador que la revisó (D-107) |
| reviewed_at | datetime2(3) | sí | | | CK reviewed_at >= recorded_at | Instante de la revisión |
| review_reason | nvarchar(500) | sí | | | CK no vacío cuando está presente | Motivo obligatorio de la revisión (D-107) |

### sale

Venta de caja de medicamentos y de compras de servicios a un paciente registrado, a un cliente sin cuenta de un servicio registrado por recepción (D-45) o a un comprador con nombre solo de medicamentos (RN-16; RN-22). Una venta es borrador hasta el cobro; una venta finalizada nunca se edita ni se borra, y la base de datos lo rechaza con un disparador para cualquier identidad (SPEC-015), los errores se vuelven incidencias (D-24) y una anulación se solicita por separado (D-38). Una venta es independiente: no hay orden de pago en el hospital, y comprar los medicamentos recetados es opcional (D-56). La caja opera las 24 horas y a cualquier hora vende medicamentos y cobra las compras de servicios que registra recepción; finalizar esa venta crea la reserva de servicios y sus solicitudes en la misma transacción (D-83).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK |  | Llave sustituta |
| receipt_folio | varchar(20) | sí |  |  | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized; CK ck_sale_folio_format: null or VTA-YYYY-NNNNNN (four digits, hyphen, six digits, compared in binary collation) | Folio del ticket de venta, asignado al finalizar |
| cashier_account_id | int | no |  | FK → user_account.user_account_id |  | Cajero que registra la venta |
| patient_id | int | sí | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id, customer_name is present | Paciente registrado que compra, cuando aplica |
| walk_in_customer_id | int | sí | | FK → walk_in_customer.walk_in_customer_id | Cross-table rule: equals the walk_in_customer_id of the booking of every service request the sale pays, enforced by the sale procedure | Cliente sin cuenta de un servicio cuyos servicios cobra la venta (D-45) |
| customer_name | nvarchar(150) | sí | | | | Nombre de un comprador ocasional solo de medicamentos, para quien no se define registro de cliente sin cuenta (RN-16); un medicamento para un menor se vende al tutor presente (D-70); si se registra a ese tutor es P-31 |
| state | varchar(10) | no | draft |  | CK state in (draft, finalized) | Borrador hasta que se cobra el pago (D-24) |
| total_amount | decimal(12,2) | sí |  |  | CK present when state = finalized; CK total_amount >= 0 | Total congelado al finalizar; es igual a la suma de las líneas |
| finalized_at | datetime2(3) | sí |  |  | CK present when state = finalized | Instante de cobro en UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del borrador en UTC |
| collection_token | varchar(40) | sí |  |  | UQ uq_sale_collection_token filtered where not null; intercalación binaria, así que dos tokens que solo difieren en mayúsculas son distintos | Token que el navegador manda una vez por intento de cobro: hace idempotente el cobro, de modo que una solicitud repetida de la misma venta devuelve el ticket original y el mismo token con otra venta se rechaza (SPEC-015); nulo en las ventas de la semilla y en los borradores |

### sale_line

Línea de una venta: exactamente un medicamento o un servicio, la cantidad en la unidad vendible, y el precio unitario congelado al momento de la venta. Una línea es de solo inserción: un disparador rechaza toda actualización o borrado para cualquier identidad (SPEC-015; RN-61). La verificación de receta del cajero de una venta vive en `sale_prescription_verification` (una fila por venta) y ya no en cada línea.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK |  | Llave sustituta |
| sale_id | int | no |  | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Venta a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el ticket |
| medication_id | int | sí |  | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medicamento vendido, cuando aplica |
| service_id | smallint | sí |  | FK → service.service_id |  | Servicio vendido, cuando aplica |
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when service_id is present; UQ uq_sale_line_service_request filtered where not null | Solicitud de servicio que esta línea paga: la venta cobra una compra que recepción ya registró (D-94 punto 3) o un servicio de pago después, y crea en la misma transacción solo la reserva y las solicitudes de los servicios que agrega la caja (D-94 punto 4; D-110); una solicitud pagada en línea nunca se vende (RN-33) |
| quantity | int | no |  |  | CK quantity > 0 | Cantidad en la unidad vendible del medicamento, o número de servicios (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio por unidad congelado al momento de la venta |

### sale_prescription_verification

La verificación de receta del cajero de una venta (D-38; D-49; RN-60; SPEC-015): una fila por venta que lleva verificación, obligatoria cuando alguna línea es un medicamento que requiere receta (fracciones I a IV) y opcional en los demás casos, por ejemplo una venta iniciada desde un folio del hospital. Reemplaza las ocho columnas de verificación que llevaba cada línea de venta: la evidencia pertenece a la venta, no a una línea. No se captura nombre del prescriptor, cédula ni fecha de la receta; si el catálogo académico vende las fracciones I a III, la conservación de la receta y de la verificación, las ventanas de vigencia y el cotejo de los nombres de la receta con la venta siguen abiertos (P-08; IQ-12). La simulación es académica y no afirma cumplimiento legal (D-49). Un disparador rechaza toda actualización o borrado para cualquier identidad (SPEC-015). El cajero ve solo el folio de una receta del hospital, Reglas entre tablas, que aplica el procedimiento de cobro y no un CHECK: la fila existe cuando alguna línea de la venta requiere receta; las tres columnas de antibiótico están presentes exactamente cuando alguna línea de la venta es un antibiótico; y una receta del hospital debe existir y estar emitida. El cajero ve solo el folio de una receta del hospital, nunca la dosis, las indicaciones ni el diagnóstico (RN-31).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | | PK, FK → sale.sale_id | | Venta verificada; una verificación por venta |
| prescription_source | varchar(10) | no | | | CK prescription_source in (hospital, external) | Si la receta presentada la emitió este hospital o es una receta externa en papel |
| prescription_id | int | sí | | FK → prescription.prescription_id | CK present exactly when prescription_source = hospital | Receta del hospital presentada, una emitida que se busca por su folio; la llave no otorga acceso de lectura y el cajero ve solo su folio (RN-31) |
| verified_by_account_id | int | no | | FK → user_account.user_account_id | | Cajero que verificó la receta (D-38; D-87) |
| verified_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de la verificación en UTC; el mismo instante en que se finaliza la venta |
| antibiotic_register_recorded | bit | sí | | | CK null or 1; CK ck_sale_prescription_verification_antibiotic_complete: the three antibiotic columns are all null or all present | El cajero anotó la venta en el registro de antibióticos (solo un antibiótico de la fracción IV); nulo en cualquier otra venta |
| validity_and_remaining_confirmed | bit | sí | | | CK null or 1; same CK on the three columns | El cajero confirmó que la receta es vigente y tiene saldo (solo antibióticos) |
| document_action | varchar(16) | sí | | | CK null or document_action in (stamped_returned, retained); same CK on the three columns | Destino del documento de la receta de un antibiótico: sellado y devuelto, o retenido |

### stock_movement

Registro inmutable de todo cambio en las existencias de un medicamento, en su unidad vendible (un disparador rechaza toda actualización o borrado para cualquier identidad, SPEC-015): entradas y ajustes del administrador, y descuentos producidos por ventas finalizadas. El saldo en caché de `medication` se concilia contra estas filas (propuesto, PRN-03). Los movimientos nunca se alteran (D-38); si una anulación de venta aprobada restituye existencias sigue abierto (P-07), y cualquier efecto así sería una fila compensatoria nueva.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| stock_movement_id | bigint | no | identity | PK |  | Llave sustituta |
| medication_id | int | no |  | FK → medication.medication_id |  | Medicamento movido |
| movement_type | varchar(12) | no |  |  | CK movement_type in (entry, sale, adjustment) | Tipo de movimiento |
| quantity | int | no |  |  | CK quantity <> 0; CK quantity > 0 when movement_type = entry; CK quantity < 0 when movement_type = sale | Cantidad con signo en unidades vendibles |
| sale_line_id | int | sí |  | FK → sale_line.sale_line_id | CK present when movement_type = sale | Línea de venta que consumió existencias |
| reason | nvarchar(300) | sí |  |  | CK present when movement_type = adjustment | Motivo explícito de los ajustes |
| created_by_kind | varchar(10) | no |  |  | CK created_by_kind in (system, account) | Cuenta para entradas, ajustes y descuentos por venta (el cajero que cobró la venta); sistema queda para movimientos automáticos |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Administrador que registró la entrada o el ajuste, o el cajero que cobró la venta |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del movimiento en UTC |

### sale_incident

Error reportado sobre una venta finalizada para revisión del administrador (D-24). Registrar una incidencia no cambia dinero ni existencias; el flujo de reversión financiera sigue abierto en P-07. Una solicitud para anular la venta es una `sale_void_request` separada (D-38).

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

### sale_void_request

Solicitud del cajero para anular una venta finalizada, con un motivo, y la aprobación o el rechazo del administrador (D-38; RN-62): quién solicita, quién decide, motivo, evidencia, estado e instantes. La decisión se escribe una sola vez y un trigger rechaza actualizaciones posteriores (propuesto), así que la fila es su propia pista de auditoría. El efecto en dinero y existencias de una anulación aprobada sigue abierto (P-07); no se modela ningún efecto hasta que se decida P-07.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_void_request_id | int | no | identity | PK | | Llave sustituta |
| sale_id | int | no | | FK → sale.sale_id | UQ uq_sale_void_request_pending filtered (sale_id) where state = pending | Venta finalizada a la que se refiere la solicitud; a lo sumo una solicitud pendiente por venta |
| requested_by_account_id | int | no | | FK → user_account.user_account_id | | Cajero que solicitó la anulación (D-38) |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de la solicitud en UTC |
| reason | nvarchar(300) | no | | | | Motivo dado por el cajero (D-38) |
| evidence_reference | nvarchar(300) | sí | | | | Referencia a la evidencia de soporte |
| state | varchar(10) | no | pending | | CK state in (pending, approved, rejected) | Estado de la decisión |
| decided_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when state <> pending; CK decided_by_account_id <> requested_by_account_id | Administrador que aprobó o rechazó la solicitud (D-38) |
| decided_at | datetime2(3) | sí | | | CK present when state <> pending; CK decided_at >= requested_at | Instante de la decisión en UTC |
| decision_note | nvarchar(500) | sí | | | | Nota registrada con la decisión |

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
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Quién realizó el cambio; sistema para la verificación de pago y el vencimiento y para el No acudió de una consulta (D-131) |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta que realizó el cambio |
| reason | nvarchar(300) | sí |  |  |  | Motivo registrado con cancelaciones y resoluciones |

### consultation_history_log

Bitácora de historial de consulta doctor–paciente con los campos que exige la fuente (S1 p. 4), escrita en los resultados de consulta y en las decisiones sobre solicitudes de cancelación. La referencia de la receta es un valor opaco para recepción (RN-14). Solo inserción y consulta (RN-17). Una consulta incompleta se registra con el resultado incomplete (D-57).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_history_log_id | bigint | no | identity | PK |  | Identificador del historial |
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Usuario que realiza la acción; sistema para el No acudió de una consulta (D-131) |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta del actor |
| client_ip | varchar(45) | sí |  |  |  | Máquina o dirección IP, opcional en la fuente |
| appointment_id | int | no |  | FK → appointment.appointment_id |  | Cita involucrada |
| appointment_folio | varchar(20) | no |  |  |  | Folio de la cita, instantánea |
| appointment_date | date | no |  |  |  | Fecha de la cita en hora local del hospital, instantánea |
| appointment_time | time(0) | no |  |  |  | Hora de la cita en hora local del hospital, instantánea |
| patient_id | int | no |  | FK → patient.patient_id |  | Identificador del paciente |
| prescription_folio | varchar(20) | sí |  |  |  | Folio de la receta, opaco para recepción |
| doctor_id | int | no |  | FK → doctor.doctor_id |  | Identificador del doctor |
| consultation_outcome | varchar(20) | no | | | CK consultation_outcome in (completed, incomplete, no_show, canceled_by_doctor, request_rejected) | Estado de la consulta; la fuente nombra atendida y no acudió, que el sistema registra una vez que vence la tolerancia de 15 minutos sin registro de llegada (D-43; D-131); incomplete registra una consulta declarada o marcada incompleta (D-57); los otros dos registran el trámite de cancelación |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad, instantánea |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id |  | Consultorio, instantánea |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |

### account_event_log

Bitácora de solo inserción de eventos de cuentas y registros (D-27; RN-44), con llaves internas y nunca con el identificador de inicio de sesión con formato: creación de cuentas de personal, emisión del identificador institucional, desactivación, reactivación, cambios de rol, cambios de especialidad del doctor, intentos rechazados de modificar un identificador, intentos de inicio de sesión, el registro, la desactivación y la reactivación de registros sin cuenta (técnicos, D-33, y pacientes sin cuenta), los cambios del laboratorio de un técnico (D-84), las correcciones de recepción a los datos sensibles de un doctor y los cambios de datos de contacto del propio doctor (D-121) y la vinculación automática de la cuenta adulta propia de quien dejó de ser menor a su registro, escrita por el sistema en la misma transacción que termina los vínculos de tutela (D-34; D-45). Los actores siguen D-35 y D-47: una recepcionista para el registro de doctores, recepcionistas, técnicos y cajeros, para la desactivación y reactivación de pacientes, doctores, cajeros y técnicos y para los cambios del laboratorio de un técnico (D-84) y las correcciones de los datos de un doctor (D-121); el doctor para sus propios cambios de datos de contacto y de contraseña (D-121); el administrador para el alta, la desactivación y la reactivación de cuentas de recepcionista (D-47); ningún rol tiene cambios de rol (P-02). Solo inserción y consulta (RN-17); ningún rol de la aplicación actualiza ni borra filas.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| account_event_log_id | bigint | no | identity | PK |  | Llave sustituta |
| user_account_id | int | sí | | FK → user_account.user_account_id | CK present unless event_type = login_failed or the event concerns a record without an account (employee_id or patient_id present) | Cuenta afectada, por llave interna; nula para un inicio de sesión fallido que no coincidió con ninguna cuenta y para eventos de registros sin cuenta |
| employee_id | int | sí | | FK → employee.employee_id | CK present when event_type = technician_laboratory_changed, or when event_type in (record_registered, record_deactivated, record_reactivated) and patient_id is null | Registro de técnico afectado, que no tiene cuenta (D-33; D-35; D-84) |
| patient_id | int | sí | | FK → patient.patient_id | CK present when event_type = adult_account_linked | Registro de paciente afectado cuando no tiene cuenta, o el registro al que se vinculó la cuenta adulta propia de quien dejó de ser menor (D-34; D-35; D-45) |
| event_type | varchar(32) | no | | | CK event_type in (account_created, identifier_issued, deactivated, reactivated, role_changed, specialty_changed, identifier_change_rejected, login_succeeded, login_failed, record_registered, record_deactivated, record_reactivated, adult_account_linked, login_email_changed, password_changed, attends_minors_set, attends_minors_reset_rejected, technician_laboratory_changed, contact_data_changed, doctor_data_corrected) | Qué ocurrió; el establecimiento de "Atiende a menores" de un doctor por recepción, o un intento rechazado de restablecerlo (D-69); el cambio del laboratorio de un técnico por recepción (D-84); el cambio de correo o de contraseña que hace un paciente se registra sin los valores anteriores ni nuevos (D-64); el cambio de datos de contacto o de contraseña que hace un doctor se registra sin valores, y la corrección de recepción a los datos de un doctor nombra solo los campos corregidos (D-121) |
| attempted_login | nvarchar(254) | sí |  |  | CK present when event_type = login_failed and user_account_id is null | Valor de inicio de sesión capturado en un intento fallido que no coincidió con ninguna cuenta, normalizado; nunca una contraseña |
| old_value | nvarchar(100) | sí |  |  |  | Valor anterior en cambios de rol, de especialidad y del laboratorio de un técnico (la especialidad o Servicios generales, D-84), o el identificador que una edición intentó cambiar |
| new_value | nvarchar(100) | sí |  |  |  | Valor nuevo en cambios de rol, de especialidad y del laboratorio de un técnico, el laboratorio registrado en el alta de un técnico, el identificador emitido o el reemplazo rechazado; para `doctor_data_corrected`, solo los nombres de los campos corregidos (D-121) |
| actor_kind | varchar(14) | no |  |  | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Quién actuó; system para eventos automáticos |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Llave interna del actor |
| client_ip | varchar(45) | sí |  |  |  | Dirección del cliente cuando se conoce |
| reason | nvarchar(300) | sí | | | CK present when event_type in (deactivated, reactivated, record_deactivated, record_reactivated, identifier_change_rejected) | Motivo registrado con las desactivaciones, las reactivaciones de cuentas y de registros sin cuenta y las ediciones rechazadas (RF-03; RN-15) |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |

### catalog_change_log

Bitácora de solo inserción de los cambios del catálogo de servicios (ADM-28; PROVISIONAL, una propuesta del lienzo construida para la entrega final y no registrada como decisión). Un disparador sobre `service` escribe una fila por cada campo de un servicio que se crea (todos los campos, con el valor nuevo) o se cambia (solo los campos cuyo valor difiere); un disparador sobre `specialty_service` escribe una fila `specialty_link` cuando se agrega o se retira una liga con una especialidad. Las existencias de los medicamentos no se registran aquí (sus movimientos están en `stock_movement`). El actor es la cuenta de administrador que el procedimiento marcó en el contexto de la conexión (`CONTEXT_INFO`) menos de 10 segundos antes; sin ella la fila se guarda sin actor. Solo se inserta y se consulta; ningún rol puede actualizar ni borrar filas (RN-17), y la aplicación la lee únicamente con `usp_listar_bitacora_catalogo`.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| catalog_change_log_id | bigint | no | identity | PK |  | Llave sustituta |
| entity | varchar(24) | no | | | CK entity in (service) | Entidad del catálogo que cambió; por ahora solo el catálogo de servicios |
| entity_id | int | no | | | | Identificador de la fila cambiada de la entidad (el servicio) |
| operation | varchar(10) | no | | | CK operation in (insert, update) | Creación o cambio |
| field | varchar(40) | no | | | | Campo cambiado: name, price, scope, description, bookable_online, requires_prescription, is_custom, active, payment_before_fulfillment o specialty_link |
| previous_value | nvarchar(400) | sí | | | | Valor antes del cambio; nulo al crear y en una liga agregada |
| new_value | nvarchar(400) | sí | | | | Valor después del cambio; nulo en una liga retirada |
| actor_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta de administrador que hizo el cambio; nula si no hay una marca reciente de administrador |
| reason | nvarchar(300) | sí | | | | Motivo, todavía no se captura |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro en UTC |
