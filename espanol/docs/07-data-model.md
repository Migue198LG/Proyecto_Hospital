# Modelo de datos y diccionario de datos

Estado: borrador v0.6, 2026-10-22 (actualización por D-42–D-49; la v0.5 del 2026-10-21 cubrió D-32–D-41). Fuente canónica del diccionario de datos (el libro de Excel se genera a partir de la sección "Diccionario de datos" con `../scripts/data_dictionary_xlsx.py`), del modelo lógico entidad-relación y de las notas de normalización. Las entidades provienen de S1 (`06-source-requirements.md`); las formas marcadas "(propuesto)" provienen de `../plans/2026-10-16-project-plan.md` a través de PRN-07–PRN-14 y no están aprobadas; las cláusulas marcadas "(D-24)" siguen las correcciones de revisión registradas en `00-context.md`; las cláusulas marcadas "(D-27)" y "(D-28)" siguen las decisiones sobre identificadores de inicio de sesión y cuentas de cajero del 2026-10-18; las tablas y cláusulas marcadas "(D-25)" siguen el flujo de consulta decidido el 2026-10-17 (orden de servicios y orden de pago pendiente); las marcadas "(D-26)" siguen las decisiones sobre servicios adicionales de la misma fecha (medicamentos recetados opcionales, pago antes o después de la realización, selección de servicios en línea, reserva de solo servicios, historial de realización, catálogo); D-30 y D-31 definen el autoguardado de consulta, la creación de la receta definitiva y su entrega por correo después de confirmar la transacción; las cláusulas marcadas "(D-32)" a "(D-41)" siguen las decisiones del responsable del proyecto del 2026-10-21 (turnos y rejilla, registro de llegada y técnicos, menores y tutores, permisos de cuentas, consultas incompletas, cancelación de servicios, ventas y anulaciones, precio del servicio personalizado, intentos automáticos de correo y acceso desde la red del hospital); las cláusulas marcadas "(D-42)" a "(D-49)" siguen las decisiones del responsable del proyecto del 2026-10-22 (seguimiento de consultas incompletas y validación de reembolsos, ventana de registro de llegada de consultas con No acudió y citas de reposición sin costo, servicios nocturnos y del mismo día, menores, tutores, cuentas adultas y registros de clientes sin cuenta, datos de salud reportados por el paciente, reactivación de recepcionistas y alcance de la revisión del administrador, generación de resultados de servicios y clasificación académica de recetas). La clasificación de medicamentos sigue D-49, que adopta para el modelo académico la clasificación investigada en `12-prescription-medicines-mexico.md`, y las columnas que siguen marcadas "(propuesto; docs/12; P-08; IQ-12)" siguen esa nota, pendiente de validación. Nada de lo descrito aquí está implementado; el esquema SQL se derivará de este documento en un hito posterior.

## 1. Estado y convenciones

- Nombres: `snake_case` en inglés; nombres de tabla en singular; llave sustituta `<table>_id`; `created_at` para el instante de inserción; columnas de actor `actor_account_id` (nulable) con `actor_kind`, cuyos valores incluyen `system` para procesos e integraciones (propuesto).
- Tipos: los instantes son `datetime2(3)` en UTC con `SYSUTCDATETIME()` como reloj; las fechas de calendario son `date`; las horas locales recurrentes son `time(0)`; el dinero es `decimal(12,2)` en MXN; el texto libre es `nvarchar`; los códigos son `varchar` (propuesto).
- Catálogos fijos: los siete estados de cita conservan la numeración de la fuente (RN-09); los cinco roles siguen D-01, y los técnicos son registros de personal, no un rol (D-33); los tres turnos del hospital siguen D-32 (`hospital_shift`).
- Agenda (D-32): rejilla de 30 minutos en `:00`/`:30` con intervalos que incluyen el inicio y excluyen el fin; una consulta ocupa cuatro espacios (dos horas) completos dentro del turno matutino o vespertino; un servicio ocupa dos espacios (una hora) en cualquier turno y puede cruzar la medianoche solo dentro de la ventana nocturna. Los índices únicos filtrados sobre instantes de inicio solo detectan inicios idénticos, así que los procedimientos de reserva también rechazan intervalos traslapados del mismo doctor, consultorio, paciente y técnico bajo el bloqueo del recurso (propuesto); una tabla de ocupación de espacios queda diferida (sección 6).
- Identificadores de inicio de sesión (D-27): los pacientes inician sesión con `user_account.login_email`; el personal inicia sesión con `user_account.institutional_login_id`, construido por el sistema a partir del prefijo del rol en `role.login_prefix`, el código de especialidad del doctor al emitirlo en `specialty.institutional_code` y una secuencia de SQL Server por rol (sección 7). Las llaves internas nunca cambian y son los únicos valores usados en relaciones y registros de bitácora. Los técnicos no tienen cuenta ni reciben identificador (D-33).
- Dinero: los derechos de devolución se redondean a dos decimales con empates alejándose de cero; cada medicamento tiene una unidad vendible explícita compartida por existencias y ventas (D-24). Los precios de catálogo (consulta, servicio, medicamento) son estrictamente positivos, de modo que toda línea de captura tiene un monto por pagar y no existen conceptos de catálogo gratuitos en esta versión (propuesto); el único documento con precio cero es una cita de reposición o de seguimiento sin costo, que congela 0.00 y nunca se cobra (D-42/D-43); los totales, derechos y reembolsos pueden ser cero.
- Hora del pago: la hora de pago verificada por el proveedor y las horas de recepción y verificación del sistema son columnas separadas; la verificación del plazo es inclusiva (D-24).
- Congelación: una cita guarda la especialidad, el consultorio, el precio, la política, el inicio y el fin que aplicaban al agendarla (PRN-05); una receta emitida guarda los datos del doctor y del paciente tal como se imprimieron (PRN-14).
- Datos de personas (D-45/D-46): `gender` es una sola columna con la misma lista de valores en `patient`, `guardian` y `walk_in_customer`; la lista sigue abierta (P-09), y S1 no nombra ningún campo de sexo ni de género. La estatura, el peso y las alergias reportados por el paciente se agregan como filas nuevas que nunca sobrescriben un valor anterior ni una entrada clínica.
- Formato del diccionario: un encabezado `### table_name` por tabla, un párrafo con su propósito y después una tabla con exactamente las columnas Columna, Tipo, Nulo, Predeterminado, Clave, Restricciones y Descripción. `Nulo` es `sí` o `no`; `Clave` es `PK`, `FK → tabla.columna` o vacío. El exportador rechaza cualquier desviación. Cada índice único se escribe `UQ uq_<nombre>` en la fila de su primera columna, seguido, cuando es compuesto o filtrado, de `filtered`, su tupla ordenada de columnas y su cláusula where; `scripts/er_relationships.py` rechaza un índice único sin nombre o cuya tupla omite la columna de la fila (convención de nombres propuesta).

## 2. Inventario de entidades

Leyenda de la base: S1 = entidad exigida por la fuente; S1\* = entidad de la fuente cuya forma sigue una propuesta; P = tabla que existe solo por una propuesta. El conteo es de 58 tablas; es un punto de partida, no un compromiso.

| Grupo | Tabla | Propósito | Base |
| --- | --- | --- | --- |
| Acceso | `role` | Cinco roles fijos con el prefijo de inicio de sesión de los roles de personal | D-01; D-27; exención de conteo de filas (IQ-06) |
| Acceso | `user_account` | Identidad de inicio de sesión con un rol: correo registrado para pacientes y tutores con cuenta, identificador institucional generado por el sistema para el personal, hash de contraseña, estado activo con instantes de desactivación y reactivación | Módulo de login de S1; D-27; D-34/D-35/D-47; un rol por cuenta propuesto (P-02) |
| Personas | `employee` | Número de empleado, fecha de ingreso, nombre estructurado, CURP, contacto, cuenta que lo registró, bandera de activo; sin cuenta solo para técnicos | S1; D-33/D-35 |
| Personas | `doctor` | Extensión uno a uno de employee: cédula profesional, especialidad actual y la especialidad congelada al emitir el identificador institucional | S1; RN-12/RN-13; D-27 |
| Personas | `technician` | Extensión uno a uno de employee para técnicos: un registro de personal gestionado sin cuenta ni identificador | D-33; D-35 |
| Personas | `technician_qualification` | Servicios o especialidades que un técnico está habilitado para realizar, con quién registró o retiró cada habilitación | D-33; forma propuesta (P-21) |
| Personas | `patient` | Nombre estructurado, fecha de nacimiento, género opcional, CURP y datos de contacto opcionales, cuenta opcional y el instante en que la cuenta adulta de quien dejó de ser menor se vinculó al registro | S1\*; D-34; D-45 (P-09/P-31) |
| Personas | `self_reported_health_entry` | Valores de estatura y peso de solo inserción que el paciente reporta en el alta o actualiza después, separados de las mediciones clínicas; los valores anteriores se conservan | D-34; D-46 (P-32) |
| Personas | `guardian` | Tutor de menores: nombre estructurado, fecha de nacimiento, género, contacto, cuenta propia opcional; también el registro de un tutor presente en el servicio en persona de un menor | D-34; D-45 (P-09/P-31) |
| Personas | `patient_guardian` | Vínculo entre un menor y un tutor con el parentesco, actores e instantes de vinculación y desvinculación, motivo de término, incluido el término automático al vincularse la cuenta adulta de quien dejó de ser menor | D-34; D-45 (P-31) |
| Personas | `walk_in_customer` | Cliente sin cuenta de un servicio en persona: nombre estructurado, género, fecha de nacimiento, un medio de contacto (teléfono o correo), recepcionista que lo registra y, para un menor, el tutor que lo acompaña y el parentesco | D-45 (P-09/P-31) |
| Catálogo | `specialty` | Nombre, código institucional de tres letras, precio de consulta vigente, bandera de activo | S1; RN-18/RN-19; D-27 |
| Catálogo | `consultation_room` | Código, nombre y piso del consultorio | S1 |
| Catálogo | `service` | Servicios adicionales con descripción, precio, alcance (general o de especialidad), disponibilidad en línea, banderas de programación y de pago previo, requisito de receta y el marcador del servicio simple personalizado, cuyo precio configurado es MXN 100.00 | S1; RN-18; D-25; D-26; D-39; RN-37/RN-38 |
| Catálogo | `specialty_service` | Enlace entre una especialidad y los servicios que sus doctores pueden indicar en una consulta, cargado con el catálogo adoptado | D-25; D-26 (resolvió P-20) |
| Catálogo | `medication` | Nombre, presentación, unidad vendible explícita, precio unitario, saldo de existencias en caché, clase de dispensación, requisito de receta derivado de la clase, indicador de antibiótico; sin fechas de caducidad | S1\*; unidad vendible D-24; D-38; clases D-49 (validación real P-08; IQ-12); saldo de existencias propuesto (P-08) |
| Catálogo | `hospital_shift` | Tres turnos fijos en hora local con las banderas de consulta, servicio y caja nocturna | D-32; exención (IQ-06) |
| Agenda | `schedule_block` | Bloque semanal de jornada: doctor, día, inicio y fin locales, consultorio, fechas de vigencia | Jornada de S1\*; PRN-07 (P-03) |
| Agenda | `doctor_unavailability` | Intervalos con fechas en que un doctor no está disponible | P; PRN-07 |
| Agenda | `appointment_status` | Siete estados fijos | S1; RN-09; exención (IQ-06) |
| Agenda | `cancellation_policy` | Umbrales y porcentajes de devolución versionados para consultas o servicios, congelados en citas y reservas de servicios | PRN-05; D-37; exención (IQ-06) |
| Agenda | `appointment` | Folio, paciente, doctor, especialidad/consultorio/turno/precio/política congelados, intervalo de dos horas en UTC, estado, plazo de pago, datos de cancelación; precio 0.00 para una cita de reposición o de seguimiento sin costo | S1\*; RN-01–RN-09; D-32; D-42/D-43; PRN-07/PRN-13 |
| Agenda | `cancellation_request` | Solicitud de cancelación del doctor con la decisión de recepción | S1\*; RN-08; D-36 |
| Agenda | `consultation_follow_up_case` | Consulta incompleta: motivo administrativo, atención brindada, elección del paciente, decisión del administrador sobre el reembolso con motivo, actor y hora; sin contenido clínico | D-36; D-42; lista de estados propuesta (P-28) |
| Agenda | `appointment_replacement` | Extensión uno a uno de una cita de consulta sin costo: la cita original que repone, el motivo (No acudió o consulta incompleta) y el caso de consulta incompleta al que da continuidad | D-42; D-43; detalles abiertos (P-34) |
| Agenda | `service_booking` | Reserva de solo servicios, en línea o el mismo día por recepción: folio, paciente o cliente sin cuenta, canal de reserva, estado, plazo de pago `created_at` + 8 horas para una reserva en línea, política de servicios congelada, datos de cancelación | D-26; D-37; D-44; RF-21 (P-22/P-24) |
| Pagos | `payment_reference` | Línea de captura por cita, con o sin servicios agregados, o por reserva de solo servicios: referencia, suma de sus partidas, instantes de emisión y vencimiento, estado | Pago de S1\*; D-04; D-26; PRN-09 (P-01) |
| Pagos | `payment_reference_item` | Partidas de una referencia: el costo de la consulta y cada servicio cobrado en línea, con montos congelados; un servicio aparece a lo sumo en una referencia | D-26; RN-33/RN-35 |
| Pagos | `payment_provider_event` | Notificaciones crudas del proveedor con clave de deduplicación, hora de pago del proveedor, horas de recepción y verificación del sistema, resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero; en la versión académica, los eventos del botón de pago simulado | P; D-24; D-38; D-50; PRN-04/PRN-09 (P-01/P-05) |
| Pagos | `online_payment` | Pago en línea verificado de una referencia: monto, identificador de transacción del proveedor, horas del proveedor y de verificación; marca la cita o la reserva como pagada y sus servicios como prepagados | S1\*; D-26; PRN-04 |
| Pagos | `refund_request` | Monto del derecho, clave de operación, estado de procesamiento, evidencia, para una cita, una reserva de solo servicios o un caso de consulta incompleta aprobado | P; RN-07/RN-08; D-36/D-37/D-42; simulado D-38 (P-07) |
| Pagos | `guardian_access_grant` | Acceso con límite de tiempo para el tutor de un menor a la línea de captura y al estado de pago/reembolso de una cita, con vencimiento y reemisión tras verificar el contacto | D-24; conservado pendiente de P-31 desde que D-34 sustituyó a PRN-12 |
| Clínico | `medical_record` | Uno por paciente: tipo de sangre y marcador de estado de alergias | S1\* |
| Clínico | `patient_allergy` | Alergias multivaluadas como versiones vinculadas con origen (clínico o reportado por el paciente), autor, instante, estado inactivo, motivo y la versión que corrigen; una actualización del paciente agrega una versión reportada por el paciente y nunca edita una entrada clínica | S1\*; D-24; D-34; D-46; PRN-14; etiquetado y presentación P-32 |
| Clínico | `patient_condition` | Padecimientos previos multivaluados, mismo patrón versionado | S1\*; D-24; PRN-14 |
| Clínico | `consultation` | Consulta en progreso con autoguardado por cita, con verificación de identidad, hora de guardado y token de concurrencia; encuentro clínico congelado tras el cierre | S1\*; D-30; RF-11/RF-16 (IQ-04) |
| Clínico | `consultation_addendum` | Correcciones razonadas y vinculadas después del cierre | D-24; PRN-14 (P-12) |
| Clínico | `consultation_prescription_entry` | Entradas de medicamento e indicaciones autoguardadas en la consulta en progreso; copiadas a la receta definitiva al cerrar | D-30; RF-11/RF-12 |
| Clínico | `prescription` | Documento definitivo creado al cerrar explícitamente con folio, instante de emisión y textos congelados de doctor, paciente y clínica; enlace a la receta sustituida | S1\*; D-30; RF-12; PRN-14 |
| Clínico | `prescription_item` | Medicamentos multivaluados: texto congelado, referencia opcional al catálogo, indicaciones | S1\* |
| Clínico | `prescription_email_delivery` | Entrega posterior a la transacción de un PDF de la receta definitiva al correo registrado del paciente, con destinatario congelado, clave de idempotencia, calendario de intentos y estado pendiente/enviada/fallida | D-31; D-40; RF-12/RN-46 |
| Clínico | `prescription_email_attempt` | Registro de solo inserción de cada uno de los, como máximo, tres intentos automáticos: número, instantes planeado y real, resultado, mensaje del proveedor o código de error | D-40 |
| Clínico | `service_order` | Encabezado de los servicios solicitados o realizados durante una consulta; borrador hasta el cierre, después emitida; sus líneas son filas de `service_request` | D-25; D-26; RN-29 |
| Servicios | `service_request` | Un servicio solicitado o realizado de cualquier origen: consulta, cita o reserva de servicios relacionada, paciente o cliente sin cuenta, nombre y precio congelados, momento del pago, canal y estado, intervalo programado de una hora y turno, estado de realización, quien lo realizó (doctor o técnico asignado) con actor y hora de la asignación, horas reales, ubicación, descripción del servicio personalizado | D-26; D-32; D-33; D-44; D-45; RN-32/RN-33/RN-36/RN-37/RN-39; PRN-18 (P-21/P-24) |
| Servicios | `check_in` | Registro de llegada en persona con recepción para una cita o una solicitud de servicio: recepcionista, instante, tutor presente; para una consulta, desde 15 minutos antes hasta 15 minutos después del inicio | D-33; D-43; RN-51; otros detalles abiertos (P-33) |
| Servicios | `service_result` | Resultado simulado de un servicio realizado en versiones: plantilla, referencia al reporte PDF, datos de gráficas; se genera cuando llega el inicio programado y existe el registro de llegada, o en el punto de término de un servicio del mismo día | D-33; D-48; RN-53; plantillas y lo demás abiertos (P-30) |
| Servicios | `service_request_log` | Historial de solo inserción de eventos de solicitud, pago, realización y corrección con actor, motivo y hora | D-26; RN-17/RN-39 |
| Servicios | `service_payment_incident` | Servicio realizado sin pagar: paciente registrado o cliente sin cuenta, monto adeudado, quién lo registró y por qué, revisión del administrador, venta que lo liquida | D-26; D-45; D-47; RN-32 |
| Ventas | `payment_order` | Orden de pago pendiente emitida al cierre de la consulta para caja: folio, paciente, estado, total congelado, vigencia; sin contenido clínico | D-25; RN-30/RN-31; PRN-16 (P-18/P-19) |
| Ventas | `payment_order_item` | Exactamente un servicio o un medicamento por línea con cantidad, precio congelado, bandera de obligatoria u opcional y la solicitud de servicio o renglón de receta del que proviene | D-25; D-26; RN-32/RN-34 |
| Ventas | `sale` | Cajero, paciente registrado, cliente sin cuenta de un servicio o comprador con nombre solo de medicamentos, orden de pago pendiente opcional que cobra, estado borrador o finalizada, instante, folio del ticket | S1; RN-16/RN-22; estado borrador D-24; enlace a la orden D-25; D-45 |
| Ventas | `sale_line` | Exactamente un medicamento o un servicio, cantidad, precio unitario congelado, la solicitud de servicio que paga cuando es un servicio y la verificación de receta del cajero para un medicamento que la requiere | S1; D-26; RN-33; D-38; forma de la evidencia propuesta (docs/12; P-08; IQ-12) |
| Ventas | `stock_movement` | Entradas, descuentos y ajustes inmutables en la unidad vendible, que concilian el saldo en caché | P; D-24; PRN-03 (P-08) |
| Ventas | `sale_incident` | Error registrado sobre una venta finalizada con motivo, cajero y resultado de la revisión del administrador; sin cambio de dinero ni existencias | D-24; flujo de reversión P-07 |
| Ventas | `sale_void_request` | Solicitud del cajero para anular una venta finalizada con motivo y evidencia, y la aprobación o el rechazo del administrador | D-38; RN-62; efecto abierto (P-07) |
| Bitácoras | `appointment_status_log` | Campos de la fuente más estado anterior y nuevo, actor, motivo | S1; RN-17 |
| Bitácoras | `consultation_history_log` | Campos de la fuente, incluida la IP opcional y la referencia opaca de la receta | S1; RN-17; RN-14 |
| Bitácoras | `account_event_log` | Eventos de cuentas y registros de solo inserción: creación, emisión del identificador, desactivación, reactivación (de registros de pacientes, doctores, cajeros y técnicos por recepción, D-35, y de cuentas de recepcionista por el administrador, D-47), cambios de rol y de especialidad, ediciones rechazadas del identificador, intentos de inicio de sesión, eventos de registros de técnicos y pacientes sin cuenta y vinculación automática de la cuenta adulta, con llaves internas | D-27; D-34; D-35; D-45; D-47; RN-17/RN-44 |

## 3. Modelo lógico entidad-relación

<!-- er-relationships:start -->
Generado por `../scripts/er_relationships.py` a partir del diccionario de abajo; editar el diccionario, no estas tablas. Es el contenido semántico del diagrama entidad-relación en pata de gallo, que se encarga a Claude Design a partir del brief en español y que el repositorio no dibuja. Extremos de pata de gallo: `||` exactamente uno, `|o`/`o|` cero o uno, `o{` cero o más. El extremo del padre es opcional (`|o`) cuando la llave foránea acepta nulos; el extremo de la hija es cero o uno cuando la columna de llave foránea es la llave primaria o tiene una restricción de unicidad de una sola columna que aplica a todas las filas; una columna que es única solo junto con otras columnas, o solo para algunas filas (filtrada), da cero o más, igual que cualquier otra llave foránea (decisión G-1, 2026-10-19). Cada relación aparece una sola vez, en el panel cuyas tablas propias incluyen a la hija; las tablas propias muestran sus atributos (columnas con marcas PK y FK, y marca UK solo en una columna con restricción de unicidad incondicional de una sola columna) y las tablas de contexto se repiten sin atributos. Cualquier otro índice único del diccionario, sea compuesto, filtrado a algunas filas o filtrado a valores no nulos, se muestra a nivel de tabla con su nombre, sus columnas en orden y su cláusula where, y no da marca UK a ninguna de sus columnas. Los atributos compuestos y multivaluados aparecen como columnas y tablas hijas; ver la correspondencia en la sección 4.

### Panel 1: agenda y pagos en línea

Tablas propias (con atributos): `schedule_block`, `doctor_unavailability`, `appointment_status`, `cancellation_policy`, `appointment`, `cancellation_request`, `service_booking`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request`, `guardian_access_grant`, `consultation_follow_up_case`, `appointment_replacement`.

Tablas de contexto (sin atributos): `doctor`, `consultation_room`, `user_account`, `patient`, `specialty`, `hospital_shift`, `consultation`, `service_request`, `guardian`, `walk_in_customer`.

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

### Panel 2: personas y registros clínicos

Tablas propias (con atributos): `role`, `user_account`, `employee`, `doctor`, `patient`, `self_reported_health_entry`, `medical_record`, `patient_allergy`, `patient_condition`, `consultation`, `consultation_addendum`, `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`, `prescription_email_attempt`, `technician`, `technician_qualification`, `guardian`, `patient_guardian`.

Tablas de contexto (sin atributos): `specialty`, `service`, `appointment`, `medication`.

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

### Panel 3: catálogos y bitácoras

Tablas propias (con atributos): `hospital_shift`, `specialty`, `consultation_room`, `service`, `specialty_service`, `medication`, `appointment_status_log`, `consultation_history_log`, `account_event_log`.

Tablas de contexto (sin atributos): `appointment`, `appointment_status`, `cancellation_policy`, `user_account`, `patient`, `doctor`, `employee`.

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

### Panel 4: solicitudes de servicios y realización

Tablas propias (con atributos): `service_order`, `service_request`, `service_request_log`, `service_payment_incident`, `check_in`, `service_result`, `walk_in_customer`.

Tablas de contexto (sin atributos): `guardian`, `user_account`, `consultation`, `service`, `appointment`, `service_booking`, `patient`, `hospital_shift`, `consultation_room`, `doctor`, `technician`, `payment_order`, `sale`.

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

### Panel 5: órdenes de pago y ventas

Tablas propias (con atributos): `payment_order`, `payment_order_item`, `sale`, `sale_line`, `stock_movement`, `sale_incident`, `sale_void_request`.

Tablas de contexto (sin atributos): `consultation`, `patient`, `service`, `medication`, `service_request`, `prescription_item`, `user_account`, `walk_in_customer`, `prescription`.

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

Cobertura: 166 llaves foráneas en el diccionario, 166 relaciones listadas en los cinco paneles (48 en er-logical-scheduling-payments, 43 en er-logical-people-clinical, 18 en er-logical-catalogs-audit, 31 en er-logical-service-fulfillment, 26 en er-logical-orders-sales).
<!-- er-relationships:end -->

## 4. Atributos compuestos y multivaluados

El modelo lógico muestra los atributos compuestos como columnas separadas y los multivaluados como tablas hijas, como exige la notación pata de gallo. Esta tabla mantiene visibles los atributos conceptuales para la rúbrica.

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

## 5. Notas de normalización

Toda tabla tiene una llave sustituta de una sola columna, salvo la unicidad compuesta de las tablas de líneas, así que las dependencias parciales (2FN) solo pueden aparecer en ellas; las notas siguientes se concentran en la atomicidad (1FN), las dependencias transitivas (3FN) y la diferencia entre un hecho histórico congelado y la duplicación no controlada.

| Entidad | Llave | Dependencias funcionales notables | 1FN | 2FN | 3FN | Instantánea frente a duplicación |
| --- | --- | --- | --- | --- | --- | --- |
| `patient` | `patient_id` | paciente → partes del nombre, fecha de nacimiento, género opcional, CURP, contacto, cuenta y su instante de vinculación | Nombre compuesto dividido en columnas atómicas; alergias, padecimientos y mediciones reportadas por el paciente movidos a tablas hijas; tutores movidos a su propia entidad | Llave de una columna | La edad y la minoría de edad nunca se guardan; los datos del tutor dependen del tutor y el parentesco del vínculo | La estatura y el peso reportados por el paciente son filas de solo inserción de `self_reported_health_entry`, separadas de las mediciones de cada consulta (D-46; IQ-04) |
| `self_reported_health_entry` | `self_reported_health_entry_id` | entrada → paciente, estatura, peso, contexto, cuenta que reporta, instante | Una entrada es una fila; estatura y peso son columnas atómicas separadas | Llave de una columna | El valor vigente reportado por el paciente de cada medida se deriva de la fila más reciente y nunca se guarda en `patient` | Solo inserción: una actualización agrega una fila y nunca sobrescribe un valor anterior ni una medición clínica (D-46) |
| `guardian`, `patient_guardian` | `guardian_id`; id del vínculo; único filtrado activo (`patient_id`, `guardian_id`) | tutor → partes del nombre, fecha de nacimiento, género, contacto, cuenta; vínculo → parentesco, estado, actores, instantes, motivo de término | Los tutores de un menor son filas, no un grupo repetitivo | Llaves de una columna | El parentesco depende del par, así que vive en el vínculo, no en el tutor ni en el paciente | Un tutor que también tiene registro de paciente se registra de forma independiente; relacionar ambos es P-31; los vínculos terminados, incluidos los que termina la vinculación automática de la cuenta adulta (D-45), quedan como filas de historial |
| `walk_in_customer` | `walk_in_customer_id` | cliente → partes del nombre, género, fecha de nacimiento, contacto, cuenta que lo registra, tutor acompañante y parentesco | Nombre compuesto dividido en columnas atómicas; el medio de contacto son dos columnas atómicas, exactamente una presente | Llave de una columna | El parentesco depende del registro del cliente, que nombra a lo sumo un tutor acompañante, así que vive en el registro; los datos propios del tutor viven en `guardian` | `service_request`, `service_booking`, `sale` y `service_payment_incident` referencian el registro por llave en lugar de copiar el nombre (D-45); la reutilización por un cliente que regresa y la relación con un registro de paciente son P-31 |
| `medical_record`, `patient_allergy`, `patient_condition` | `medical_record_id`; ids de las hijas; (`medical_record_id`, `line_number`) en cada hija | historial → tipo de sangre, estado de alergias; versión → descripción, autor, hora, estado, versión sustituida | Los grupos repetitivos se volvieron filas | Llaves de una columna | Una descripción no determina nada más | Las versiones vinculadas son historia clínica deliberada (D-24), no duplicación |
| `employee`, `doctor`, `technician`, `technician_qualification` | `employee_id`; `doctor_id` = `technician_id` = `employee_id`; id de habilitación con único filtrado activo (`technician_id`, `service_id`, `specialty_id`) | empleado → datos de la persona; doctor → cédula, especialidad; técnico → nota de habilitación; habilitación → servicio o especialidad, estado, actores | Atómico; las habilitaciones son filas; servicio o especialidad excluyentes con CHECK | Llaves de una columna | El nombre de la especialidad vive en `specialty`; `doctor` solo guarda el id | Las extensiones uno a uno evitan columnas de cédula o de habilitación nulas para los demás empleados; la fila de empleado de un técnico no tiene cuenta (D-33) |
| `role`, `user_account`, `account_event_log` | `role_id`; `user_account_id`; id de bitácora; `login_prefix`, `login_email` e `institutional_login_id` únicos | rol → código, prefijo; cuenta → rol, identificador de inicio de sesión, hash, estado, instantes; evento → tipo, valores, actor, hora | Una columna de identificador por canal, cada una atómica; los eventos son filas | Llaves de una columna | El prefijo del identificador lo determina el rol y su código de especialidad la especialidad del doctor al emitirlo: ambos se copian al identificador al crearlo como hechos de emisión validados una vez, nunca recalculados (D-27) | `institutional_login_id` es una instantánea congelada e inmutable por regla (RN-43); `doctor.identifier_specialty_id` mantiene la especialidad de emisión separada de la `specialty_id` actual; la bitácora de eventos es historial de solo inserción (RN-17) |
| `specialty`, `consultation_room`, `service`, `medication`, `hospital_shift` | ids propios; código de turno único | id → nombre, precio vigente, unidad, bandera de activo; medicamento → clase de dispensación, requisito de receta, indicador de antibiótico; turno → horas locales y banderas | Atómico | Llaves de una columna | Los precios dependen solo del id de catálogo; `requires_prescription` lo determina `dispensing_class` (D-49) y `crosses_midnight` las horas del turno; ambos se conservan con un CHECK que los amarra (propuesto) | Valores vigentes; `appointment` y `sale_line` congelan el precio en vigor (PRN-05), un hecho con marca de tiempo y no una dependencia transitiva |
| `schedule_block`, `doctor_unavailability` | ids propios | bloque → doctor, día, horas locales, consultorio, fechas de vigencia | Los descansos son bloques separados, no una lista dentro de una fila | Llaves de una columna | Consultorio referenciado por id | Las fechas de vigencia versionan la jornada sin sobrescribir la historia |
| `appointment` | `appointment_id` | cita → paciente, doctor, intervalo, turno, estado, plazo, especialidad, consultorio, precio y política congelados, grupo de cancelación | Atómico; los datos de cancelación son un grupo opcional | Llave de una columna | `specialty_id`, `price` y `cancellation_policy_id` son copias de los hechos en vigor al agendar y dependen de la cita, no de la especialidad actual del doctor; `hospital_shift_id` lo determinan el inicio y el catálogo de turnos y se conserva como hecho congelado validado (propuesto) | Exigido por PRN-05 y por los campos de la bitácora; `end_at` se deriva de `start_at` (dos horas, D-32) y se conserva con un CHECK para indexar; una cita de reposición sin costo congela el precio 0.00 (D-42/D-43) |
| `appointment_replacement` | `appointment_replacement_id` = `appointment_id` de la cita sin costo | reposición → cita original, motivo, caso | Atómico | Llave de una columna | El caso lo determina la cita original, cuyo caso es único; se conserva como referencia validada porque D-42 vincula la cita de seguimiento con su caso (regla entre tablas) | Extensión uno a uno, como `doctor`, para que las citas ordinarias no lleven columnas de reposición; el número de reposiciones por cita original sigue abierto (P-34) |
| `consultation_follow_up_case` | `consultation_follow_up_case_id`; `appointment_id` único | caso → motivo administrativo, atención brindada, elección, estado, decisión del administrador | La elección y la decisión son grupos de columnas opcionales | Llave de una columna | La decisión depende del caso; el monto del reembolso y su ejecución viven en `refund_request`; las citas de seguimiento referencian el caso desde `appointment_replacement` | Un caso por cita; sin contenido clínico (D-42); la decisión se escribe una sola vez; la lista de estados es propuesta (P-28) |
| `payment_reference`, `payment_reference_item`, `online_payment`, `payment_provider_event`, `service_booking` | ids propios; cita o reserva única en la referencia y referencia única en el pago; `dedup_key` única; `provider_transaction_id` único; (`payment_reference_id`, `line_number`) | referencia → cita o reserva, monto, vigencia, estado; partida → tipo, documento cobrado, monto; evento → carga cruda, tres instantes, resultado de conciliación, resolución; reserva → paciente o cliente sin cuenta, canal, estado, plazo, política de servicios congelada | Las partidas son filas; la carga cruda es un solo atributo de texto | Los atributos de la partida dependen de la llave completa (referencia, línea) | El monto de la referencia es igual a la suma de sus partidas y se guarda como el valor impreso congelado; el resultado de conciliación y la resolución dependen del evento; el plazo de una reserva en línea se deriva de `created_at` (D-37) y se conserva con un CHECK | `provider_paid_at`, `received_at` y `verified_at` son hechos distintos (D-24); `online_payment` copia monto y horas del evento verificado como la instantánea que marcó la cita, la reserva y los servicios como pagados (D-26) |
| `refund_request` | `refund_request_id`; `operation_key` única; caso de seguimiento único cuando existe | solicitud → monto, origen, estado, evidencia, caso | Atómico | Llave de una columna | El monto depende de la solicitud, no de la política vigente | El derecho es una instantánea calculada con la regla de redondeo de D-24; 100 % para un caso de consulta incompleta aprobado (D-36; D-42) |
| `consultation`, `consultation_addendum` | `consultation_id`; `appointment_id` único | consulta → instantes, mediciones, textos | Atómico; las correcciones son filas de adenda | Llaves de una columna | `doctor_id` y `medical_record_id` quedan determinados por la cita y el paciente; se conservan como redundancia controlada protegida por un CHECK o trigger que exige coincidencia | Peso y estatura por consulta (IQ-04) |
| `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`, `prescription_email_attempt` | id de entrada de trabajo; `prescription_id`; `folio` único; (`prescription_id`, `line_number`); id de entrega con receta única; (`prescription_email_delivery_id`, `attempt_number`) | entrada de consulta → texto del medicamento e indicaciones; receta → instantáneas y textos; renglón definitivo → texto del medicamento e indicaciones; entrega → destinatario, clave de idempotencia, calendario, estado; intento → instantes, resultado, mensaje del proveedor o error | Las entradas de medicamento, los renglones definitivos y los intentos son filas; una entrega es una fila | Los atributos de línea y de intento dependen de toda su llave; los atributos de entrega dependen de una receta | Las referencias al catálogo son opcionales; el correo registrado solo se copia a la fila de entrega y no determina la receta; `attempt_count`, `first_attempt_at` y `next_attempt_at` son un resumen controlado de las filas de intento que se conserva para verificar el calendario (D-40) | Las entradas de trabajo existen solo mientras la consulta está en progreso; las instantáneas de doctor y paciente son hechos de emisión; el destinatario se congela al cerrar (D-31); la inmutabilidad y la sustitución siguen en PRN-14 |
| `sale`, `sale_line`, `stock_movement`, `sale_incident`, `sale_void_request` | `sale_id`; (`sale_id`, `line_number`); ids de movimiento, incidencia y solicitud de anulación; solicitud pendiente única filtrada por venta | venta → cajero, comprador, estado, total; línea → artículo, cantidad, precio unitario, verificación de receta; solicitud de anulación → solicitante, motivo, evidencia, estado, quien decide | Columnas excluyentes (paciente, cliente sin cuenta o nombre del comprador; medicamento o servicio; receta del hospital o externa) con CHECK | Los atributos de la línea, incluida la evidencia de verificación, dependen de toda la llave de línea | `total_amount` se deriva de las líneas; se guarda solo al finalizar como el valor congelado del ticket | `unit_price` y la evidencia tal como se leyó se congelan; `medication.stock_quantity` es un saldo derivado controlado que se concilia contra los movimientos; la decisión de anulación se escribe una sola vez (D-38) |
| `service_order`, `service_request`, `service_request_log`, `service_payment_incident` | `service_order_id`; `service_request_id`; ids de bitácora e incidencia; `consultation_id` único en la orden; solicitud única en la incidencia | solicitud → servicio, origen, documento relacionado, paciente o cliente sin cuenta, nombre y precio congelados, momento del pago, tres estados, intervalo y turno, quien realiza y su asignación, horas; entrada de bitácora → aspecto, valores, actor, hora | Una fila por unidad de servicio; los tres estados son columnas atómicas separadas (RN-39); el historial son filas, no una lista | Llaves de una columna | Los estados de pago y realización dependen solo de la solicitud; quien realiza lo determina la asignación del técnico o el registro del doctor, no el servicio; `scheduled_end_at` se deriva del inicio (una hora, D-32) y se conserva con un CHECK | `service_name_snapshot` y `unit_price` son hechos del momento de la solicitud (RN-33); la bitácora es historial de solo inserción (RN-17); la incidencia congela el monto adeudado (RN-32) |
| `payment_order`, `payment_order_item` | `payment_order_id`; `folio` único; `consultation_id` único; (`payment_order_id`, `line_number`) | orden → paciente, estado, total, instantes; línea → artículo, cantidad, precio unitario, línea de origen | Columnas excluyentes (servicio o medicamento) con CHECK | Los atributos de la línea dependen de toda la llave de línea | `patient_name_snapshot` y `unit_price` son hechos de emisión que dependen de la orden, no de las filas actuales del paciente o del catálogo | Congelados para el documento del cajero (D-25); la venta vuelve a congelar sus propias líneas al cobrar, así que un cambio posterior del catálogo no altera ninguno |
| `check_in`, `service_result` | ids; cita o solicitud única en el registro de llegada; (`service_request_id`, `version_number`) | registro de llegada → destino, recepcionista, instante, tutor presente; resultado → versión, plantilla, documento, datos de gráficas, generación | Columnas de destino excluyentes con CHECK; los datos de gráficas son un solo atributo de texto | Los atributos del resultado dependen de toda la llave (solicitud, versión) | Un registro de llegada no determina nada de la cita o la solicitud que registra; la ventana de D-43 y el punto de generación de D-48 son reglas que se verifican contra el inicio congelado, no valores guardados | Registros de llegada de solo inserción; las versiones de resultados se conservan, nunca se sobrescriben (P-30) |
| `appointment_status_log`, `consultation_history_log` | ids de bitácora | entrada → campos instantánea | Atómico | Llaves de una columna | Desnormalizadas deliberadamente según las listas de campos que exige la fuente | Instantáneas de solo inserción; recalcularlas desde las filas actuales cambiaría la historia |

### Vistas y funciones planeadas (nombres propuestos para la segunda evaluación)

Los nombres provienen del plan del proyecto y no están implementados; las definiciones pertenecen a M3. Vistas: `vw_doctor_schedule` (agenda de un doctor a partir de bloques, indisponibilidad y citas de dos horas), `vw_patient_appointments` (citas de un paciente con estado y estado de pago, y las de los menores vinculados para un tutor hasta que se vincule la cuenta adulta del menor, D-34/D-45), `vw_appointment_payment_status` (estado de pago y reembolso para el flujo en línea, nunca otorgada al cajero), `vw_reception_follow_up_queue` (citas pagadas con fin vencido y sin resultado registrado, D-24, y consultas con su inicio + 15 minutos vencido sin registro de llegada, para las que recepción registra No acudió, D-43) y `vw_administrator_review_queue` (solicitudes pendientes de reembolso por consulta incompleta, solicitudes de anulación de venta y las incidencias revisadas conforme a D-24/D-26, que son todo el alcance de revisión de D-47). Funciones: `fn_patient_age(birth_date, as_of_date)`, `fn_refund_percentage(cancel_at, start_at, cancellation_policy_id)` (bandas de consulta o de servicios, D-37), `fn_doctor_slots(doctor_id, from_at, to_at, reference_at)` (inicios de cuatro espacios que caben en el turno matutino o vespertino, D-32) y `fn_sale_total(sale_id)`; cada función recibe su instante de referencia explícitamente en lugar de leer el reloj.

## 6. Tablas diferidas

No modeladas en este hito porque dependen del stack o de decisiones posteriores: `user_session` (sesiones del servidor), `schema_migration` (registro de versiones aplicadas), `operation_request` (identificadores durables de operación para reintentos) y `slot_reservation` (una fila por cada espacio de 30 minutos ocupado, para que índices únicos filtrados rechacen consultas y servicios de varios espacios que se traslapen por doctor, consultorio, paciente y técnico; mientras tanto, los procedimientos de reserva rechazan intervalos traslapados bajo el bloqueo del recurso, propuesto, D-32). La nota de investigación `12-prescription-medicines-mexico.md` sugiere una tabla separada `prescription_check` (una fila por receta presentada en una venta, con un número de retención tomado de una secuencia); esta versión conserva la evidencia de verificación en `sale_line` y difiere esa tabla hasta que P-08 decida la forma de la evidencia. La bitácora de eventos de cuenta que una versión anterior listaba como opcional se agregó el 2026-10-18 como `account_event_log` (D-27). No modeladas en absoluto en esta versión: una tabla de conciliación separada (cubierta por el resultado de conciliación en `payment_provider_event`), los lotes de medicamentos (P-08; D-38 excluye las fechas de caducidad), el efecto en dinero y existencias de una anulación de venta aprobada (P-07), consultorios y equipo para los servicios programados (P-24), la disponibilidad y las jornadas de los técnicos (P-21), las plantillas de resultados (P-30) y un aviso guardado para quien dejó de ser menor sin cuenta, que se deriva y se muestra al reservar un servicio o una consulta (D-34; D-45).

## 7. Generación de identificadores institucionales (D-27)

Los identificadores de inicio de sesión del personal los construye el procedimiento de alta de cuentas (`usp_create_staff_account`, nombre propuesto) dentro de la misma transacción que inserta las filas de `user_account`, `employee` y, para doctores, `doctor`, y las entradas de `account_event_log` de creación y emisión. El diseño físico usa una secuencia de SQL Server por rol, que da números seguros ante concurrencia y nunca reutilizados sin una tabla de contadores:

| Secuencia | Se usa para | Definición (propuesta) |
| --- | --- | --- |
| `seq_login_doctor` | Todos los doctores, sea cual sea la especialidad | `AS int START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 99999 NO CYCLE` |
| `seq_login_administrator` | Administradores | igual |
| `seq_login_receptionist` | Recepcionistas | igual |
| `seq_login_cashier` | Cajeros | igual |

Construcción: `prefix + '-' + [specialty code + '-'] + RIGHT('00000' + CAST(NEXT VALUE FOR <sequence> AS varchar(5)), 5)`, donde el prefijo proviene de `role.login_prefix` y el código de especialidad de `specialty.institutional_code` de la especialidad principal del doctor al emitir, guardada también en `doctor.identifier_specialty_id`. `NEXT VALUE FOR` nunca se revierte, así que un alta abortada deja un hueco y nunca un número reutilizado; los huecos se permiten, como con los folios. Llegar a `MAXVALUE` es una decisión operativa, no un reinicio automático. El procedimiento también verifica el rol de quien registra frente al rol que se crea antes de tomar cualquier valor de secuencia (D-35): una recepcionista puede crear cuentas de doctor, recepcionista y cajero y nunca una cuenta de administrador; el administrador puede crear solo cuentas de recepcionista; cómo se crean las cuentas de administrador, incluida la primera que provee el despliegue, sigue abierto (P-02). Recepción registra a los técnicos mediante `usp_register_technician` (nombre propuesto), que inserta las filas de `employee` y `technician` sin cuenta, no toma ningún valor de secuencia y no emite identificador institucional (D-33). La desactivación (`usp_deactivate_account`, nombre propuesto, y su contraparte para registros sin cuenta) acepta a una recepcionista para registros o cuentas de pacientes, doctores, cajeros y técnicos y al administrador solo para cuentas de recepcionista; la reactivación acepta a una recepcionista para registros o cuentas de pacientes, doctores, cajeros y técnicos y al administrador solo para cuentas de recepcionista (D-47); ningún rol cambia un rol (P-02). Cada uno de estos eventos se escribe en `account_event_log` (D-35; D-47). Capas de validación: el `CHECK` sobre `institutional_login_id` impone las cuatro formas con patrones `LIKE`; el índice único filtrado impone la unicidad entre el personal; el procedimiento verifica que el prefijo coincida con el rol de la cuenta y que el código de especialidad exista y esté activo; el trigger `trg_user_account_login_identifier` (propuesto) rechaza cualquier `UPDATE` de la columna y escribe un evento `identifier_change_rejected`. El inicio de sesión compara la entrada normalizada a mayúsculas con el valor canónico guardado. Nada de esto está implementado; es el diseño físico que el diccionario asume.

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

Identidad de inicio de sesión de toda persona que ingresa. Cada cuenta tiene exactamente un rol (propuesto, P-02); los pacientes registrados por recepción, los menores y los tutores sin cuenta no tienen cuenta (D-34), y los técnicos y los clientes sin cuenta de servicios nunca la tienen (D-33; D-45). Los pacientes, y los tutores con cuenta, inician sesión con `login_email` con el rol de paciente; doctores, administradores, recepcionistas y cajeros inician sesión con `institutional_login_id`, generado por el sistema como describe la sección 7 (D-27). El identificador se emite en la misma transacción que crea la cuenta, por lo que la cuenta no guarda un instante de emisión aparte: `created_at` registra la creación y el evento `identifier_issued` de `account_event_log` registra la emisión con su `logged_at`. `user_account_id` es la llave interna usada por toda relación, registro de bitácora y evento de autenticación; el identificador con formato es solo un nombre de inicio de sesión (RN-44). Las cuentas nunca se borran: la desactivación y la reactivación se registran aquí y en `account_event_log` con los actores que permiten D-35 y D-47 (sección 7), y el identificador sobrevive a ambas (RN-43).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| user_account_id | int | no | identity | PK | | Llave sustituta |
| role_id | tinyint | no | | FK → role.role_id | | Rol de la cuenta; los cambios se auditan (propuesto) |
| login_email | nvarchar(254) | sí | | | UQ uq_user_account_login_email filtered where not null; CK exactly one of login_email, institutional_login_id is present | Identificador de inicio de sesión del paciente (D-27; RN-40): el correo registrado, guardado sin espacios y en minúsculas y comparado en esa forma; nulo para cuentas de personal, cuyo correo es dato de contacto en employee; distinto de patient.contact_email |
| institutional_login_id | varchar(20) | sí | | | UQ uq_user_account_institutional_login_id filtered where not null; CK institutional_login_id LIKE 'DOC-[A-Z][A-Z][A-Z]-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'ADM-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'REC-[0-9][0-9][0-9][0-9][0-9]' or LIKE 'CAJ-[0-9][0-9][0-9][0-9][0-9]'; prefix = role.login_prefix and doctor code present in specialty.institutional_code, enforced by usp_create_staff_account; UPDATE rejected and logged by trg_user_account_login_identifier | Nombre de inicio de sesión del personal generado por el sistema al crear la cuenta desde la secuencia del rol (RN-42), por ejemplo DOC-CAR-00027, ADM-00003, REC-00018, CAJ-00007; forma canónica en mayúsculas, 13 caracteres hoy, longitud 20 para permitir la evolución del catálogo; único entre el personal, inmutable, nunca reutilizado, conservado tras la desactivación (RN-43); nulo para pacientes; un nombre de usuario, nunca una contraseña, token ni llave (D-27) |
| password_hash | varchar(255) | no | | | | Hash de contraseña producido por el algoritmo elegido en el diseño técnico; nunca texto plano (RNF-06) |
| is_active | bit | no | 1 | | | Activa o desactivada; las cuentas desactivadas no pueden iniciar sesión; las cuentas nunca se borran y conservan su identificador (RN-43) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación en UTC |
| deactivated_at | datetime2(3) | sí | | | CK deactivated_at is null or deactivated_at >= created_at | Instante de la última desactivación en UTC; la bitácora de eventos conserva todas las anteriores |
| reactivated_at | datetime2(3) | sí | | | CK reactivated_at is null or (deactivated_at is not null and reactivated_at >= deactivated_at) | Instante de la última reactivación en UTC; regresan la misma cuenta y el mismo identificador (RN-43) |

### employee

Integrante del personal del hospital (doctor, recepcionista, cajero, administrador o técnico) con los datos de empleado que enumera la fuente. Todo empleado tiene exactamente una cuenta, salvo los técnicos, que son registros de personal gestionados sin cuenta de aplicación (D-33); `technician` extiende la fila como lo hace `doctor`.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| employee_id | int | no | identity | PK |  | Llave sustituta |
| user_account_id | int | sí |  | FK → user_account.user_account_id | UQ uq_employee_user_account filtered where user_account_id is not null; cross-table rule: null exactly when a technician row exists, enforced by usp_register_technician and usp_create_staff_account | Cuenta de inicio de sesión del empleado; nula solo para los técnicos, que no tienen cuenta (D-33) |
| employee_number | varchar(20) | no |  |  | UQ uq_employee_number | Número de empleado impreso en los registros del personal; el doctor no puede cambiarlo (RN-12) |
| first_name | nvarchar(60) | no |  |  |  | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no |  |  |  | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí |  |  |  | Apellido materno |
| curp | char(18) | no |  |  | UQ uq_employee_curp; CK format pattern | CURP; solo validación de formato |
| hire_date | date | no |  |  | CK hire_date <= cast(SYSUTCDATETIME() as date) | Fecha de ingreso |
| contact_email | nvarchar(254) | sí |  |  |  | Correo de contacto; nunca identificador de inicio de sesión, el personal inicia sesión con el identificador institucional (D-27) |
| phone | varchar(20) | sí |  |  |  | Teléfono de contacto |
| registered_by_account_id | int | sí |  | FK → user_account.user_account_id | CK registered_by_account_id is null or registered_by_account_id <> user_account_id | Cuenta que registró al empleado (RN-11; RN-15): una recepcionista para doctores, recepcionistas, técnicos y cajeros, o el administrador solo para recepcionistas (D-35), lo que imponen los procedimientos de alta; nunca la cuenta del propio empleado; nula solo para el administrador inicial que provee el despliegue (propuesto; cuentas de administrador P-02) |
| is_active | bit | no | 1 |  |  | Los empleados inactivos conservan su historial; los registros nunca se borran; para un técnico esta bandera es el estado del registro, que recepción desactiva y reactiva (D-35) |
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

### technician

Extensión uno a uno de employee para técnicos (D-33): un registro de personal gestionado que realiza servicios adicionales, nunca una cuenta de aplicación ni un sexto rol (D-01). La fila de empleado no tiene cuenta y el técnico no recibe identificador institucional de inicio de sesión (sección 7). Recepción registra, desactiva y reactiva el registro (D-35); asignar un técnico a un servicio lo registra como quien lo realiza (`service_request`), y las habilitaciones son filas de `technician_qualification`.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| technician_id | int | no | | PK, FK → employee.employee_id | Cross-table rule: employee.user_account_id is null | Mismo valor que la llave del empleado; una fila de técnico por cada empleado técnico |
| qualification_note | nvarchar(300) | sí | | | | Resumen en texto libre de la formación o certificación que se muestra en el registro de personal (propuesto; modelo de habilitación P-21) |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de creación en UTC |

### technician_qualification

Servicio o especialidad que un técnico está habilitado para realizar (D-33: recepción asigna un técnico disponible y habilitado para el servicio o la especialidad). Cada fila nombra exactamente un servicio o una especialidad; la forma, quién la mantiene y cómo se registra la disponibilidad siguen abiertos (propuesto, P-21). Las filas se desactivan, nunca se borran.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| technician_qualification_id | int | no | identity | PK | | Llave sustituta |
| technician_id | int | no | | FK → technician.technician_id | UQ uq_technician_qualification_active filtered (technician_id, service_id, specialty_id) where is_active = 1 | Técnico habilitado |
| service_id | smallint | sí | | FK → service.service_id | CK exactly one of service_id, specialty_id is present | Servicio que el técnico puede realizar, cuando la habilitación es por servicio |
| specialty_id | smallint | sí | | FK → specialty.specialty_id | | Especialidad cuyos servicios puede realizar el técnico, cuando la habilitación es por especialidad |
| is_active | bit | no | 1 | | | 0 cuando la habilitación se retiró; la fila se conserva |
| granted_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que registró la habilitación; recepción en esta propuesta (P-21) |
| granted_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro en UTC |
| revoked_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when is_active = 0 | Cuenta que retiró la habilitación |
| revoked_at | datetime2(3) | sí | | | CK present when is_active = 0; CK revoked_at >= granted_at | Instante del retiro en UTC |

### patient

Persona que recibe atención, adulta o menor (D-34). Contiene el nombre compuesto, la fecha de nacimiento, datos opcionales de género, identidad y contacto, y la cuenta de inicio de sesión opcional; la estatura y el peso reportados por el paciente son filas de `self_reported_health_entry` (D-46). El alta de un adulto exige solo nombre, fecha de nacimiento, correo y contraseña, los dos últimos en `user_account`; toda otra columna personal es opcional, y cualquier otro campo obligatorio sigue abierto en P-09. Un adulto nuevo que quiere una consulta se registra en el sitio web y agenda desde esa cuenta (D-45). El registro de un menor no tiene cuenta ni correo; sus tutores se vinculan mediante `patient_guardian`, y mientras no se vincule la cuenta adulta propia del menor un tutor puede ver toda la información del menor (D-45). La minoría de edad se deriva de `birth_date`, y el aviso persistente para quien dejó de ser menor y no tiene cuenta se deriva (18 años o más, sin cuenta, con un vínculo de tutela) en lugar de guardarse; se muestra al reservar un servicio o una consulta (D-45). Cuando esa persona crea su cuenta adulta mediante el flujo del menor vinculado, el sistema la vincula a este registro y su historial y termina todo vínculo de tutela activo y el acceso del tutor en la misma operación, sin paso de verificación del tutor (D-45); cómo se relaciona una cuenta adulta con un registro fuera de ese flujo sigue abierto (P-31). Los registros nunca se borran; recepción los desactiva y reactiva (D-35).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_id | int | no | identity | PK | | Llave sustituta; también el identificador impreso en los documentos |
| user_account_id | int | sí | | FK → user_account.user_account_id | UQ uq_patient_user_account filtered where not null | Cuenta de inicio de sesión (rol de paciente); nula para un menor, para una persona registrada por recepción sin cuenta y para quien dejó de ser menor hasta que se vincule su propia cuenta adulta (D-34; D-45) |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto que exige D-34 |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno; parte del nombre compuesto |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno; parte del nombre compuesto |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento, obligatoria (D-34); la edad y la minoría de edad se derivan en la fecha pertinente y nunca se guardan aquí |
| gender | varchar(20) | sí | | | CK gender is null or in the value list to be fixed in P-09 | Género registrado, el mismo atributo que D-45 nombra para clientes sin cuenta y tutores; D-34 no lo exige; lista de valores y longitud abiertas (P-09); sustituye la columna sex propuesta antes, ya que S1 no nombra ninguno de los dos |
| curp | char(18) | sí | | | UQ uq_patient_curp filtered where not null; CK format pattern | CURP; opcional, D-34 no la exige (P-09); solo validación de formato, no verificación de identidad |
| contact_email | nvarchar(254) | sí | | | | Correo de contacto; distinto de user_account.login_email, que es el identificador de inicio de sesión del paciente (D-27); el registro de un menor no tiene uno, y si un tutor recibe los documentos de un menor es P-31 |
| phone | varchar(20) | sí | | | | Teléfono de contacto; opcional (D-34) |
| registered_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que registró el registro: una recepcionista (D-35), o la cuenta de un tutor que crea el registro de un menor si P-31 lo permite; nula en el autorregistro |
| account_linked_at | datetime2(3) | sí | | | CK account_linked_at is null or user_account_id is not null | Instante en que la cuenta adulta propia de quien dejó de ser menor se vinculó automáticamente a este registro existente y su historial, en la misma transacción que termina todo vínculo de tutela activo con end_reason adult_account_linked y escribe el evento adult_account_linked; sin paso de verificación del tutor (D-45); nulo para registros creados con su cuenta |
| is_active | bit | no | 1 | | | Los pacientes inactivos no pueden agendar; los registros nunca se borran; recepción los desactiva y reactiva (D-35); el efecto sobre reservas pendientes y menores vinculados es P-02 |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de alta en UTC |

### self_reported_health_entry

Bitácora de solo inserción de la estatura y el peso que un paciente reporta sobre sí mismo (D-34; D-46): una fila por entrada hecha en el alta de adulto o en una actualización posterior de sus datos. Una entrada nueva nunca sobrescribe ni borra una anterior, y el valor vigente reportado por el paciente de cada medida es la fila más reciente que lo contiene, derivado y nunca guardado. Estos valores se mantienen distintos de las estaturas y los pesos que un doctor mide en una consulta (`consultation`, D-30), que una edición del paciente nunca cambia; las alergias reportadas por el paciente son versiones de `patient_allergy` con origen self_reported. Cómo se etiqueta cada origen para el paciente y el doctor y qué valor se muestra como vigente junto a un valor clínico siguen abiertos (P-32). Solo inserción y consulta; ningún rol de la aplicación actualiza ni borra filas.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| self_reported_health_entry_id | bigint | no | identity | PK | | Llave sustituta |
| patient_id | int | no | | FK → patient.patient_id | | Paciente al que se refieren los valores |
| height_cm | decimal(5,1) | sí | | | CK height_cm is null or height_cm > 0; CK at least one of height_cm, weight_kg is present | Estatura que reportó el paciente, en centímetros; nula cuando la entrada reporta solo el peso |
| weight_kg | decimal(5,2) | sí | | | CK weight_kg is null or weight_kg > 0 | Peso que reportó el paciente, en kilogramos; nulo cuando la entrada reporta solo la estatura |
| entry_context | varchar(16) | no | | | CK entry_context in (registration, profile_update) | Si el valor se capturó en el alta de adulto (D-34) o en una actualización posterior de los datos del paciente (D-46) |
| reported_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que capturó el valor: la del propio paciente conforme a D-46; si un tutor puede capturar valores de un menor vinculado sigue abierto (P-32) |
| reported_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante de la entrada en UTC |

### guardian

Tutor de uno o más menores (D-34): nombre y fecha de nacimiento tal como se registran para el menor, y la cuenta propia del tutor cuando la tiene. Un tutor con cuenta inicia sesión con el rol de paciente, administra a los menores vinculados y agenda por ellos; mientras no se vincule la cuenta adulta propia de un menor vinculado, el tutor puede ver toda la información de ese menor, y después ninguna (D-45). Un tutor sin cuenta participa solo en persona. Cuando un tutor está presente en el servicio en persona de un menor, recepción registra su nombre, género, fecha de nacimiento, parentesco con el menor y un medio de contacto, como registro y nunca como cuenta (D-45); el parentesco se guarda en `walk_in_customer` o en el vínculo `patient_guardian`. No se define ninguna verificación de identidad ni de parentesco para la simulación académica (IQ-02). Quién crea los registros de tutores en otros casos, los tutores múltiples y cómo se relaciona un tutor con su propio registro de paciente siguen abiertos (P-31); la lista de valores de género sigue abierta (P-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| guardian_id | int | no | identity | PK | | Llave sustituta |
| user_account_id | int | sí | | FK → user_account.user_account_id | UQ uq_guardian_user_account filtered where not null | Cuenta propia del tutor (rol de paciente), cuando la tiene (D-34); nula para un tutor sin cuenta |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento del tutor (D-34) |
| gender | varchar(20) | sí | | | CK gender is null or in the value list to be fixed in P-09; cross-table rule: present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45) | Género del tutor tal como se registró (D-45); lista de valores abierta (P-09) |
| contact_email | nvarchar(254) | sí | | | Cross-table rule: exactly one of phone, contact_email is present for a guardian recorded at a minor's in-person service, enforced by the walk-in record procedure (D-45) | Correo de contacto; solo dato de contacto, nunca un identificador de inicio de sesión; un tutor con cuenta inicia sesión con user_account.login_email |
| phone | varchar(20) | sí | | | | Teléfono de contacto (D-45) |
| registered_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que registró al tutor: una recepcionista para un tutor presente en el servicio en persona de un menor (D-45), o la cuenta propia del tutor; quién puede hacerlo en otros casos es P-31 |
| created_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro en UTC |

### patient_guardian

Vínculo entre el registro de paciente de un menor y un tutor, con el parentesco del tutor con el menor (D-34). Un tutor con cuenta administra a los menores vinculados aquí y agenda por ellos mientras el vínculo está activo, y puede ver toda su información (D-45). Desvincular solo termina el vínculo: el registro del paciente y su historial médico nunca se borran. Cuando quien dejó de ser menor crea su propia cuenta adulta mediante el flujo del menor vinculado, el sistema la vincula al registro y su historial y termina todo vínculo activo en la misma operación, con end_reason adult_account_linked y sin cuenta que desvincule; el acceso del tutor se detiene y no se pide la aprobación del tutor (D-45). Cada vínculo nuevo es una fila nueva, así que los vínculos terminados quedan como historial. Si un menor puede tener varios tutores y quién puede crear o terminar un vínculo siguen abiertos (P-31).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_guardian_id | int | no | identity | PK | | Llave sustituta |
| patient_id | int | no | | FK → patient.patient_id | UQ uq_patient_guardian_active filtered (patient_id, guardian_id) where is_active = 1 | Registro de paciente del menor |
| guardian_id | int | no | | FK → guardian.guardian_id | | Tutor vinculado |
| relationship | nvarchar(40) | no | | | | Parentesco del tutor con el menor tal como se registró (D-34) |
| is_active | bit | no | 1 | | | 1 mientras el tutor puede actuar por el menor |
| linked_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del vínculo en UTC |
| linked_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que creó el vínculo; quién puede hacerlo es P-31 |
| unlinked_at | datetime2(3) | sí | | | CK present when is_active = 0; CK unlinked_at >= linked_at | Instante en que terminó el vínculo |
| unlinked_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que terminó el vínculo; nula cuando el sistema lo terminó porque se vinculó la cuenta adulta propia de quien dejó de ser menor (D-45) |
| end_reason | varchar(24) | sí | | | CK end_reason in (unlinked, adult_account_linked); CK present when is_active = 0 | Por qué terminó el vínculo: una desvinculación, o la vinculación automática de la cuenta adulta propia de quien dejó de ser menor (D-34; D-45) |

### walk_in_customer

Registro básico de un cliente de un servicio en persona que no tiene cuenta de paciente (D-45): nombre, género, fecha de nacimiento y exactamente un medio de contacto, teléfono o correo, registrado por recepción; no se crea ninguna cuenta y el registro no otorga ningún acceso. Para un menor que recibe un servicio en persona con un tutor presente, el registro nombra al tutor, cuyos datos propios viven en `guardian`, y su parentesco con el menor. Las solicitudes de servicio, las reservas de servicio el mismo día hechas por recepción, las ventas y las incidencias de servicios sin pagar referencian este registro por llave en lugar de copiar el nombre del cliente. No se define ninguna verificación de identidad ni de parentesco para la simulación académica (IQ-02). Si un cliente que regresa reutiliza un registro, cómo se relaciona un registro con un registro de paciente o una cuenta y si un menor puede atenderse sin un tutor presente siguen abiertos (P-31); la lista de valores de género sigue abierta (P-09).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| walk_in_customer_id | int | no | identity | PK | | Llave sustituta |
| first_name | nvarchar(60) | no | | | | Nombres; parte del nombre compuesto (D-45) |
| last_name_paternal | nvarchar(60) | no | | | | Apellido paterno |
| last_name_maternal | nvarchar(60) | sí | | | | Apellido materno |
| gender | varchar(20) | no | | | CK gender in the value list to be fixed in P-09 | Género tal como se registró (D-45); lista de valores abierta (P-09) |
| birth_date | date | no | | | CK birth_date <= cast(SYSUTCDATETIME() as date) | Fecha de nacimiento (D-45); la minoría de edad se deriva de ella en la fecha del servicio |
| phone | varchar(20) | sí | | | CK exactly one of phone, contact_email is present | Teléfono de contacto, cuando es el medio de contacto proporcionado (D-45) |
| contact_email | nvarchar(254) | sí | | | | Correo de contacto, cuando es el medio de contacto proporcionado (D-45); nunca un identificador de inicio de sesión |
| guardian_id | int | sí | | FK → guardian.guardian_id | CK guardian_id and guardian_relationship are both present or both null | Tutor presente con un cliente menor, registrado por recepción (D-45); si un menor puede atenderse sin él es P-31 |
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

Servicio adicional del hospital vendido por caja, distinto de consultas y medicamentos; se requieren al menos tres (RN-18). Los servicios generales aparecen en el catálogo de toda consulta; los de especialidad aparecen mediante `specialty_service` (D-25; D-26). El administrador mantiene todas las columnas (RN-38); el catálogo adoptado por D-26 está en `03-business-rules.md`. Todo servicio dura una hora, dos espacios de 30 minutos, en cualquier turno (D-32), y el paciente registra su llegada con recepción antes de que se realice (D-33).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(80) | no |  |  | UQ uq_service_name | Nombre del servicio mostrado en español |
| price | decimal(12,2) | no |  |  | CK price > 0 | Precio vigente en MXN, estrictamente positivo (propuesto, §1); se congela en cada línea de orden de pago y de venta; para Servicio personalizado el valor configurado es MXN 100.00 (D-39) |
| scope | varchar(10) | no | general |  | CK scope in (general, specialty) | general: se ofrece en toda consulta y a clientes ocasionales; specialty: se ofrece mediante las especialidades vinculadas en specialty_service (D-25; PRN-15); la venta a clientes ocasionales de servicios de especialidad es P-19 |
| description | nvarchar(300) | sí |  |  |  | Descripción mostrada en el catálogo y en los documentos (RN-38) |
| is_online_bookable | bit | no | 0 |  | CK is_online_bookable = 0 when is_custom = 1 | 1 cuando un paciente puede agregarlo a una reserva o reservarlo solo en línea (RN-35); nunca para el servicio personalizado (RN-37) |
| requires_scheduling | bit | no | 0 |  |  | 1 cuando el servicio necesita fecha y hora antes de la realización; la duración es de una hora en la rejilla de 30 minutos (D-32); consultorios y equipo siguen en P-24 |
| payment_before_fulfillment | bit | no | 1 |  |  | 1 cuando el pago precede a la realización; 0 cuando puede realizarse en el consultorio y cobrarse después (D-26) |
| requires_prescription | bit | no | 0 |  |  | 1 cuando el servicio administra o suministra un medicamento que requiere receta; se verifica una receta válida antes de la realización (RN-36) |
| is_custom | bit | no | 0 |  | UQ uq_service_custom filtered (is_custom) where is_custom = 1 | 1 solo para la fila mostrada como Servicio personalizado; exactamente una fila así; su precio fijo configurado centralmente es MXN 100.00 (D-39; RN-37), congelado en cada uso; quién puede cambiarlo después es P-02 |
| is_active | bit | no | 1 |  |  | Los servicios inactivos no pueden solicitarse, reservarse ni venderse |

### specialty_service

Enlace entre una especialidad y los servicios de alcance de especialidad que sus doctores pueden indicar durante una consulta (D-25). Las filas cargan el catálogo académico adoptado por D-26, que resolvió P-20 y sustituyó el catálogo candidato de PRN-15; los servicios generales no necesitan fila.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| specialty_service_id | int | no | identity | PK |  | Llave sustituta |
| specialty_id | smallint | no |  | FK → specialty.specialty_id | UQ uq_specialty_service (specialty_id, service_id) | Especialidad cuyos doctores pueden indicar el servicio |
| service_id | smallint | no |  | FK → service.service_id | Cross-table rule: service.scope = specialty, enforced by the maintenance procedure | Servicio de alcance de especialidad ofrecido |
| is_active | bit | no | 1 |  |  | Los enlaces inactivos ocultan el servicio del catálogo de consulta de esa especialidad |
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

Catálogo fijo de los tres turnos del hospital en hora local (D-32): matutino 07:00–14:00, vespertino 14:00–21:00 y nocturno 21:00–07:00 del día siguiente. Las consultas se programan solo en los turnos matutino y vespertino y caben completas en uno de ellos; los servicios pueden programarse en cualquier turno, y un servicio nocturno puede cruzar la medianoche solo dentro de la ventana nocturna. La caja opera las 24 horas, pero de noche solo vende medicamentos; un servicio nocturno existe solo si se reservó y pagó en línea por adelantado (D-44), y cómo se liquida una línea de servicio que sigue sin pagar al iniciar la noche sigue abierto (P-26). Las filas se cargan una sola vez; el conteo de filas está exento de los diez registros (IQ-06).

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
| cash_desk_sells_services | bit | no | | | | 0 para el turno nocturno, cuando la caja solo vende medicamentos y no cobra ninguna línea de servicio (D-32; D-44; RN-50); las líneas de servicio sin pagar de noche son P-26 |

### schedule_block

Bloque semanal de jornada de un doctor: día de la semana, inicio y fin locales en la rejilla de 30 minutos, consultorio y fechas de vigencia (PRN-07). Los descansos son simplemente huecos entre bloques; las citas deben caer dentro de un bloque (RN-04). Las consultas se programan solo en los turnos matutino y vespertino (D-32); cómo se alinean los bloques de jornada con los turnos y cómo se representan los descansos siguen abiertos (P-03), así que el bloque no lleva restricción de turno.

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

Política de devolución versionada para consultas (RN-07) y para servicios (D-37): umbrales en horas antes del inicio congelado y los porcentajes que otorgan. Versiones cargadas: consultas con 48 y 24 horas y 100, 50 y 0 % (RN-07), y servicios con 24 y 8 horas y 100, 50 y 0 % (D-37). La versión vigente se congela en cada cita y en cada reserva de servicios (PRN-05); un reembolso por consulta incompleta aprobado por el administrador es del 100 % y prevalece sobre las bandas (D-36; D-42); las bandas de servicios las confirma D-44. El conteo de filas está exento de los diez registros (IQ-06).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_policy_id | smallint | no | identity | PK |  | Llave sustituta |
| name | nvarchar(60) | no |  |  | UQ uq_cancellation_policy_name | Nombre de la versión mostrado en el comprobante |
| applies_to | varchar(12) | no | | | CK applies_to in (consultation, service); UQ uq_cancellation_policy_current filtered (applies_to) where effective_to is null | Si la versión rige consultas o servicios (D-37); una versión vigente por tipo |
| full_refund_min_hours | smallint | no |  |  | CK full_refund_min_hours > half_refund_min_hours | Horas mínimas antes del inicio para el porcentaje completo: 48 para consultas, 24 para servicios |
| half_refund_min_hours | smallint | no |  |  | CK half_refund_min_hours > 0 | Horas mínimas antes del inicio para el porcentaje parcial: 24 para consultas, 8 para servicios |
| full_refund_percent | decimal(5,2) | no | 100.00 |  | CK between 0 and 100 | Porcentaje cuando se cumple el umbral completo |
| half_refund_percent | decimal(5,2) | no | 50.00 |  | CK between 0 and 100 | Porcentaje entre los dos umbrales |
| late_refund_percent | decimal(5,2) | no | 0.00 |  | CK between 0 and 100 | Porcentaje por debajo del umbral parcial, antes del inicio |
| effective_from | date | no |  |  |  | Primera fecha de agendamiento a la que aplica la versión |
| effective_to | date | sí |  |  | CK effective_to is null or effective_to >= effective_from | Última fecha de agendamiento; nulo mientras sea la vigente |

### appointment

Cita de consulta con los datos congelados al agendar (PRN-05), su estado (RN-09), el plazo de pago inclusivo (D-24) y el registro de cancelación. Dura dos horas, cuatro espacios de 30 minutos, completa dentro del turno matutino o vespertino (D-32). Índices únicos filtrados sobre los estados activos 1 y 2 hacen cumplir RN-02, RN-03 con PRN-08, PRN-01 y la propuesta PRN-13 para inicios idénticos; como una cita abarca cuatro espacios, el procedimiento de reserva también rechaza intervalos traslapados del mismo doctor, consultorio y paciente bajo el bloqueo del recurso (propuesto). Recepción registra la llegada desde 15 minutos antes hasta 15 minutos después del inicio congelado (D-43; `check_in`); si no existe registro de llegada al inicio + 15 minutos, recepción registra el estado 7 (No acudió), una acción registrada que nunca se infiere automáticamente y no da reembolso (D-24; D-43). Una cita de reposición sin costo tras un No acudió (D-43), o una cita de seguimiento sin costo tras una consulta incompleta (D-42), es una fila nueva con precio 0.00 y una fila de `appointment_replacement` que nombra la original, y nunca se cobra. Cómo entra esa cita en los siete estados, quién agenda una reposición tras un No acudió y con qué límites, y cuántas reposiciones admite una cita original siguen abiertos (P-34). Una consulta que no puede completarse conserva los siete estados y abre un `consultation_follow_up_case` (D-36; D-42; P-28).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_appointment_folio | Folio de la cita impreso en el comprobante; único, se permiten huecos |
| patient_id | int | no |  | FK → patient.patient_id | UQ uq_appointment_patient_doctor_active filtered (patient_id, doctor_id) where appointment_status_id in (1, 2); UQ uq_appointment_patient_start_active filtered (patient_id, start_at) where appointment_status_id in (1, 2), PRN-13 proposed | Paciente que asiste |
| doctor_id | int | no |  | FK → doctor.doctor_id | UQ uq_appointment_doctor_start_active filtered (doctor_id, start_at) where appointment_status_id in (1, 2) | Doctor que atiende; una cita activa por espacio (RN-02) |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad congelada al agendar |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id | UQ uq_appointment_room_start_active filtered (consultation_room_id, start_at) where appointment_status_id in (1, 2), PRN-01 proposed | Consultorio congelado al agendar |
| hospital_shift_id | tinyint | no | | FK → hospital_shift.hospital_shift_id | Cross-table rule: the shift allows consultations and contains the whole interval in local time, enforced by the booking procedure | Turno que contiene la consulta, congelado al agendar como hecho validado (propuesto; D-32) |
| cancellation_policy_id | smallint | no |  | FK → cancellation_policy.cancellation_policy_id | Cross-table rule: applies_to = consultation | Versión de la política de consultas congelada al agendar |
| appointment_status_id | tinyint | no | 1 | FK → appointment_status.appointment_status_id |  | Estado actual 1–7; las transiciones siguen la tabla de guardas de `03-business-rules.md` |
| start_at | datetime2(3) | no |  |  | CK minutes in (0, 30) and seconds = 0 | Inicio en UTC en la rejilla de 30 minutos; en hora local de 07:00 a 12:00 o de 14:00 a 19:00, para que la consulta quepa en un turno (D-32), verificado por el procedimiento de reserva |
| end_at | datetime2(3) | no |  |  | CK end_at = dateadd(minute, 120, start_at) | Fin en UTC, exclusivo: dos horas, cuatro espacios, después del inicio (D-32) |
| price | decimal(12,2) | no | | | CK price >= 0; cross-table rule: price = 0 exactly when an appointment_replacement row exists for the appointment, enforced by the booking procedure | Precio de consulta congelado al agendar (RN-19); 0.00 para una cita de reposición o de seguimiento sin costo, que nunca se cobra (D-42/D-43) |
| payment_deadline_at | datetime2(3) | sí | | | CK payment_deadline_at is null or payment_deadline_at = dateadd(hour, 8, created_at); cross-table rule: present unless an appointment_replacement row exists for the appointment | Plazo de pago; un pago verificado se acepta mientras now <= deadline (RN-06; D-24); si una cita de reposición sin costo tiene plazo es P-34 |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | | Cuenta que agendó: el paciente, la cuenta de un tutor para un menor vinculado (D-34) o el recepcionista que actuó en nombre del paciente; recepción para una cita de seguimiento (D-42); quién agenda una reposición tras un No acudió es P-34 |
| canceled_at | datetime2(3) | sí |  |  | CK null unless status in (3, 4, 5) | Instante de cancelación en UTC |
| canceled_by_account_id | int | sí |  | FK → user_account.user_account_id |  | Cuenta que canceló; nulo en el vencimiento por el sistema (estado 3) |
| cancellation_reason | nvarchar(300) | sí |  |  |  | Motivo registrado al cancelar |
| cancellation_evidence | nvarchar(300) | sí |  |  | CK required when status = 5 and canceled_at >= start_at | Referencia de evidencia de la cancelación excepcional por doctor después del inicio (D-24) |
| refund_entitlement | decimal(12,2) | sí |  |  | CK refund_entitlement >= 0 | Derecho calculado al cancelar a partir del pago verificado, redondeado con empates alejándose de cero (D-24); el cero se guarda, no nulo |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de agendamiento en UTC; origen del plazo de pago |

### cancellation_request

Solicitud del doctor para cancelar una cita, decidida por recepción (RN-08); el doctor nunca cancela directamente (D-36). Es un trámite asociado a la cita, no un octavo estado; a lo sumo una solicitud está pendiente por cita.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| cancellation_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | no |  | FK → appointment.appointment_id | UQ uq_cancellation_request_pending filtered (appointment_id) where state = pending | Cita que el doctor pide cancelar |
| requested_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que solicita; debe ser el doctor asignado |
| reason | nvarchar(300) | no |  |  |  | Motivo dado por el doctor |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de la solicitud en UTC |
| state | varchar(10) | no | pending |  | CK state in (pending, approved, rejected) | Estado de la decisión |
| decided_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when state <> pending | Recepcionista que decidió |
| decided_at | datetime2(3) | sí |  |  | CK decided_at >= requested_at | Instante de la decisión en UTC; la aprobación antes del inicio cancela con estado 5 |
| decision_note | nvarchar(300) | sí |  |  |  | Nota registrada con la decisión; un rechazo deja la cita sin cambios |

### consultation_follow_up_case

Consulta incompleta que queda pendiente (D-36; D-42): el motivo administrativo por el que no pudo completarse, la elección del paciente entre seguimiento y una solicitud de reembolso, y la decisión del administrador sobre esa solicitud. El seguimiento es una cita de consulta nueva que recepción crea sin costo y vincula con la cita original y con este caso mediante `appointment_replacement`; la consulta original nunca se reanuda (D-42). Una solicitud de reembolso pasa a la sección de revisión del administrador (D-47); el administrador la valida hablando en persona con el doctor, fuera del sistema, y el caso guarda solo la decisión, su motivo, el administrador que actuó y la hora, mientras que el resultado del reembolso es el `refund_request` vinculado. El caso no contiene contenido clínico ni la conversación con el doctor; solo el doctor asignado ve una consulta en progreso (D-30; D-42). Una solicitud aprobada crea un reembolso del 100 %, haya habido atención nula o solo parcial, que prevalece sobre las bandas por tiempo, y el caso se cierra después del reembolso; una rechazada mantiene el caso pendiente de seguimiento (D-36; D-42). La decisión se escribe una sola vez y un trigger rechaza las actualizaciones posteriores de sus columnas (propuesto), así que la fila es su propio rastro de auditoría. La aprobación de cancelaciones de cita por recepción sigue separada, y recepción no procesa ningún reembolso. El caso es un trámite asociado a la cita, no un octavo estado; quién lo declara y cuándo, el estado de la cita original en cada desenlace, el destino de su consulta en progreso autoguardada y si el 100 % cubre los servicios prepagados en la misma referencia siguen abiertos (P-28), así que la lista de estados es propuesta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| consultation_follow_up_case_id | int | no | identity | PK | | Llave sustituta |
| appointment_id | int | no | | FK → appointment.appointment_id | UQ uq_consultation_follow_up_case_appointment | Cita pagada cuya consulta no pudo completarse; un caso por cita |
| consultation_id | int | sí | | FK → consultation.consultation_id | | Consulta que inició, cuando hubo atención parcial; nula cuando no hubo atención; la llave no da al administrador acceso a su contenido (D-42); cómo se relaciona un caso sin consulta iniciada con la cancelación excepcional en estado 5 de D-24 es P-28 |
| opened_by_account_id | int | sí | | FK → user_account.user_account_id | | Cuenta que registró el caso; quién declara una consulta incompleta, y cuándo, es P-28 |
| opened_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante en que se registró el caso, en UTC |
| reason | nvarchar(300) | no | | | | Motivo administrativo por el que no pudo completarse la consulta, registrado sin detalle clínico (D-42) |
| care_provided | varchar(8) | no | | | CK care_provided in (none, partial) | Si no hubo atención o solo atención parcial; ambas califican para el reembolso del 100 % cuando se aprueba (D-36; D-42) |
| patient_choice | varchar(10) | sí | | | CK patient_choice in (follow_up, refund) | Elección del paciente entre seguimiento y una solicitud de reembolso (D-36); nula hasta que el paciente elige |
| patient_choice_at | datetime2(3) | sí | | | CK present when patient_choice is not null | Instante de la elección en UTC |
| patient_choice_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when patient_choice is not null | Cuenta que registró la elección: el paciente, o un tutor para un menor vinculado; cualquier papel de recepción es P-28 |
| case_state | varchar(18) | no | awaiting_choice | | CK case_state in (awaiting_choice, follow_up_pending, refund_review, refund_approved, closed) | Estado del caso (propuesto; P-28): en espera de la elección del paciente; pendiente de seguimiento, también tras una solicitud de reembolso rechazada (D-36); en espera del administrador; reembolso aprobado y en proceso; cerrado después del reembolso aprobado (D-42) |
| refund_decision | varchar(10) | sí | | | CK refund_decision in (approved, rejected); CK refund_decision = approved when case_state in (refund_approved, closed) | Decisión del administrador sobre la solicitud de reembolso (D-36; D-42) |
| decided_by_account_id | int | sí | | FK → user_account.user_account_id | CK present exactly when refund_decision is not null; cross-table rule: an administrator account | Administrador que decidió (D-42; D-47) |
| decided_at | datetime2(3) | sí | | | CK present exactly when refund_decision is not null; CK decided_at >= patient_choice_at | Instante de la decisión en UTC |
| decision_reason | nvarchar(300) | sí | | | CK present exactly when refund_decision is not null | Motivo administrativo registrado con la decisión; nunca detalles clínicos ni la conversación con el doctor (D-42) |

### appointment_replacement

Extensión uno a uno de una cita de consulta sin costo creada para reponer otra (D-42; D-43): la cita de reposición sin costo adicional tras un No acudió registrado por recepción, cuyo pago original no se reembolsa (D-43), o la cita de seguimiento que recepción crea sin costo tras una consulta incompleta cuyo paciente eligió seguimiento, vinculada con la cita original y con su caso (D-42). La consulta original nunca se reanuda. La fila propia de la cita sin costo lleva precio 0.00 y nunca se cobra. La reposición sin costo aplica solo a consultas, nunca a servicios. Quién agenda una reposición tras un No acudió y hasta cuándo, si aplican RN-01 y RN-03, si deben conservarse el doctor o la especialidad, cuántas reposiciones admite una cita original y qué pasa cuando también se falta a una reposición, la entrada en los estados de una cita sin cargo y si los servicios prepagados en la referencia original se trasladan siguen abiertos (P-34), así que ninguna restricción limita el número de reposiciones por cita original. La extensión evita que las citas ordinarias lleven columnas de reposición.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| appointment_replacement_id | int | no | | PK, FK → appointment.appointment_id | | Mismo valor que la llave de la cita de reposición o de seguimiento sin costo; una fila por cada una de esas citas |
| replaces_appointment_id | int | no | | FK → appointment.appointment_id | CK replaces_appointment_id <> appointment_replacement_id | Cita original que repone la cita sin costo, conservada para trazabilidad (D-42; D-43); no se excluyen varias reposiciones de una misma cita original mientras P-34 siga abierto |
| replacement_reason | varchar(24) | no | | | CK replacement_reason in (no_show, incomplete_consultation); cross-table rule: no_show requires the original in status 7 (D-43), and incomplete_consultation requires a case on the original whose patient_choice = follow_up (D-42), enforced by the booking procedure | Por qué existe la cita sin costo: una reposición tras un No acudió (D-43) o un seguimiento de consulta incompleta (D-42) |
| consultation_follow_up_case_id | int | sí | | FK → consultation_follow_up_case.consultation_follow_up_case_id | CK present exactly when replacement_reason = incomplete_consultation; cross-table rule: the case's appointment_id = replaces_appointment_id | Caso de consulta incompleta al que da continuidad la cita de seguimiento (D-42); nulo para una reposición tras un No acudió |

### payment_reference

Línea de captura emitida al agendar para una cita, con o sin servicios agregados, o para una reserva de solo servicios (D-04; D-26): la referencia que el paciente paga en línea, la suma de sus partidas y su ventana de validez. Para una cita la ventana es igual al plazo de pago; para una reserva de solo servicios es igual al plazo de la reserva, `created_at` + 8 horas (D-37). Una referencia por cita o reserva. En la versión académica el pago se simula con una referencia ficticia y un botón de pago simulado, y no se integra ningún proveedor real (D-38); un proveedor de producción sigue en P-01.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_reference_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | sí |  | FK → appointment.appointment_id | UQ uq_payment_reference_appointment filtered where not null; CK exactly one of appointment_id, service_booking_id is present | Cita que paga la referencia, cuando aplica |
| service_booking_id | int | sí |  | FK → service_booking.service_booking_id | UQ uq_payment_reference_booking filtered where not null | Reserva de solo servicios que paga la referencia (D-26) |
| reference_code | varchar(30) | no |  |  | UQ uq_payment_reference_code | Línea de captura impresa en el comprobante; nunca una credencial |
| amount | decimal(12,2) | no |  |  | CK amount > 0 | Monto a pagar: la suma de las partidas de la referencia (costo de la consulta más servicios agregados, o los servicios reservados), congelado al emitir (RN-33) |
| currency | char(3) | no | MXN |  | CK currency = MXN | Moneda; un solo pago completo en MXN (propuesto) |
| issued_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de emisión en UTC |
| expires_at | datetime2(3) | no |  |  | CK expires_at > issued_at | Fin de la validez: el plazo de pago de la cita o de la reserva de servicios (D-24; D-37) |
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
| appointment_id | int | sí | | FK → appointment.appointment_id | CK present when item_kind = consultation; UQ uq_payment_reference_item_appointment filtered where not null; cross-table rule: never a free replacement appointment (D-42/D-43) | Cita cuyo costo se cobra; una partida de costo por cita, y ninguna para una cita de reposición o de seguimiento sin costo |
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when item_kind = service; UQ uq_payment_reference_item_service_request filtered where not null | Servicio cobrado en línea; a lo sumo una referencia por solicitud (RN-33) |
| description_snapshot | nvarchar(120) | no |  |  |  | Nombre de la partida tal como se imprimió en la referencia |
| amount | decimal(12,2) | no |  |  | CK amount >= 0 | Monto congelado en MXN |

### payment_provider_event

Toda notificación recibida del simulador de pago en línea de la versión académica (D-38), o de un proveedor en un diseño de producción (P-01), guardada en crudo antes de cualquier decisión, con clave de deduplicación, la hora de pago del proveedor separada de las horas de recepción y verificación del sistema, el resultado de conciliación y quién o qué la resolvió, cuándo y con qué resultado financiero (D-24; PRN-04/PRN-09). En la versión académica cada uso del botón de pago simulado inserta un evento, de modo que el plazo de 8 horas se comprueba contra una hora de verificación registrada; ningún evento afirma un proveedor real (D-38; D-50).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| payment_provider_event_id | bigint | no | identity | PK |  | Llave sustituta |
| payment_reference_id | int | sí |  | FK → payment_reference.payment_reference_id |  | Referencia con la que se concilió el evento; nulo mientras no tenga correspondencia |
| dedup_key | varchar(100) | no |  |  | UQ uq_payment_provider_event_dedup | Identificador del evento del proveedor o del simulador, o clave de idempotencia; una clave repetida es un duplicado, nunca un segundo pago |
| provider_transaction_id | varchar(60) | sí |  |  |  | Identificador de transacción reportado por el proveedor o el simulador (D-50) |
| reference_code | varchar(30) | sí |  |  |  | Línea de captura según la reporta el proveedor |
| amount | decimal(12,2) | sí |  |  | CK amount is null or amount > 0 | Monto reportado por el proveedor |
| currency | char(3) | sí |  |  |  | Moneda reportada por el proveedor |
| provider_paid_at | datetime2(3) | sí |  |  |  | Hora de pago afirmada por el proveedor o el simulador; nulo cuando falta o no es confiable, nunca se inventa (D-24) |
| received_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante en que el sistema recibió la notificación, en UTC |
| verified_at | datetime2(3) | sí |  |  | CK verified_at is null or verified_at >= received_at | Instante en que la evidencia se verificó en el servidor; se compara con el plazo (D-24) |
| raw_payload | nvarchar(max) | no |  |  |  | Notificación tal como se recibió del proveedor o del simulador, para auditoría y conciliación |
| match_result | varchar(12) | no | pending |  | CK match_result in (pending, matched, duplicate, late, unmatched, untrusted) | Resultado de conciliar el evento contra referencias y plazos |
| resolved_by_kind | varchar(10) | sí |  |  | CK resolved_by_kind in (system, account) | Si el sistema o una persona resolvió el evento |
| resolved_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when resolved_by_kind = account | Persona que resolvió un evento apartado (responsable de excepciones, P-07) |
| resolved_at | datetime2(3) | sí |  |  |  | Instante de resolución en UTC |
| resolution_outcome | varchar(20) | sí |  |  | CK resolution_outcome in (applied, refund_requested, discarded, pending_follow_up) | Resultado financiero de la resolución (D-24) |

### online_payment

Pago en línea verificado de una línea de captura (D-26 generaliza el pago de consulta de D-04): marca la cita como pagada (estado 2) o la reserva de servicios como pagada, y todas las partidas de servicio de la referencia como prepagadas (RN-33). Exactamente uno por referencia y uno por transacción del proveedor (PRN-04); el monto y las horas se copian del evento verificado, que en la versión académica es un evento del simulador (D-50).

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

Derecho a reembolso en línea creado por una cancelación, por un caso de consulta incompleta aprobado por el administrador o por un pago verificado no aplicado, con una clave de operación durable y el estado financiero de procesamiento. Las cancelaciones de consultas siguen las bandas de consulta (RN-07), las de servicios las bandas de servicios (D-37), y un caso de consulta incompleta aprobado es del 100 % y prevalece sobre ambas (D-36; D-42); un No acudió en una consulta no da reembolso (D-43). Los reembolsos se simulan en la versión académica (D-38); ni caja ni recepción ejecutan reembolsos (RN-22), y la ejecución en producción, los plazos y el responsable de excepciones siguen en P-07.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| refund_request_id | int | no | identity | PK |  | Llave sustituta |
| appointment_id | int | sí |  | FK → appointment.appointment_id | CK exactly one of appointment_id, service_booking_id is present | Cita a la que pertenece el reembolso, cuando aplica |
| service_booking_id | int | sí |  | FK → service_booking.service_booking_id |  | Reserva de solo servicios a la que pertenece el reembolso, con las bandas de servicios (D-37) |
| consultation_follow_up_case_id | int | sí | | FK → consultation_follow_up_case.consultation_follow_up_case_id | UQ uq_refund_request_follow_up_case filtered where not null; CK present exactly when origin = incomplete_consultation | Caso de consulta incompleta cuyo reembolso aprobó el administrador (D-36; D-42); esta solicitud y su estado son el resultado del reembolso del caso |
| online_payment_id | int | no |  | FK → online_payment.online_payment_id |  | Pago en línea verificado que se reembolsa |
| operation_key | uniqueidentifier | no | newid() |  | UQ uq_refund_request_operation_key | Identificador durable de operación; un reintento con la misma clave devuelve la misma solicitud (PRN-04) |
| amount | decimal(12,2) | no |  |  | CK amount >= 0 | Derecho en MXN, redondeado a dos decimales con empates alejándose de cero (D-24); 100 % del pago verificado para una consulta incompleta aprobada (D-36; D-42), y si incluye los servicios prepagados en la misma referencia es P-28 |
| origin | varchar(28) | no |  |  | CK origin in (patient_cancellation, doctor_cancellation, unapplied_payment, service_booking_cancellation, incomplete_consultation) | Por qué procede el reembolso: una cita cancelada por el paciente o por el doctor, una reserva de servicios cancelada por el paciente con las bandas de servicios (D-37), un caso de consulta incompleta aprobado (D-36) o un pago no aplicado; la cancelación parcial de una reserva es P-22 |
| state | varchar(12) | no | pending |  | CK state in (pending, processing, failed, completed) | Estado financiero de procesamiento; no es un estado de cita |
| requested_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación en UTC |
| executed_at | datetime2(3) | sí |  |  | CK present when state = completed | Instante en que el proveedor confirmó la ejecución |
| provider_refund_id | varchar(60) | sí |  |  |  | Identificador de reembolso del proveedor, la evidencia de ejecución |
| evidence_reference | nvarchar(200) | sí |  |  |  | Referencia a la evidencia conservada |
| failure_reason | nvarchar(300) | sí |  |  | CK present when state = failed | Motivo reportado en caso de falla |
| created_by_kind | varchar(10) | no | system |  | CK created_by_kind in (system, account) | Si el sistema o una persona creó la solicitud |
| created_by_account_id | int | sí |  | FK → user_account.user_account_id | CK present when created_by_kind = account | Cuenta cuya decisión originó la solicitud, cuando aplica: la recepcionista que aprobó una cancelación del doctor, o el administrador que aprobó un reembolso por consulta incompleta (D-36; D-42). El sistema crea el reembolso como consecuencia de esa decisión; la aprobación de recepción se refiere solo a la cancelación, y recepción no tiene ningún permiso de reembolso (D-04; RN-22) |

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

Reserva de solo servicios (D-26; D-44): el encabezado que agrupa los servicios reservados sin consulta, ya sea en línea por el paciente (RF-21) o, durante los turnos matutino y vespertino, el mismo día o de inmediato por recepción para una persona que está en el hospital (D-44). Nunca es una consulta. Una reserva en línea ubica cada servicio con 24 horas a tres meses de anticipación, en cualquier turno, por una hora (D-32), y se paga mediante una línea de captura con plazo `created_at` + 8 horas, aceptación inclusiva y vencimiento estricto (D-37); un servicio en el turno nocturno existe solo si se reservó y pagó en línea por adelantado (D-44). Una reserva de servicio el mismo día por recepción no tiene el mínimo de 24 horas, sigue la misma asignación de técnico, registro de llegada y realización (D-33) y se paga conforme a las reglas de servicios en el hospital (D-26); recepción no cobra nada (D-04), y si también puede pagarse en línea sigue abierto (P-24). La persona es un paciente registrado o, solo en una reserva de recepción, un cliente sin cuenta (D-45). La política de cancelación de servicios se congela aquí y sus bandas son las de D-37, confirmadas por D-44; el paciente puede cancelar solo antes de que inicie el servicio; si las bandas aplican por servicio o por reserva, la cancelación parcial y la ejecución del reembolso de un servicio pagado en caja siguen abiertas (P-22).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_booking_id | int | no | identity | PK |  | Llave sustituta |
| folio | varchar(20) | no |  |  | UQ uq_service_booking_folio | Folio de la reserva mostrado al paciente; distinto de los folios de cita |
| booking_channel | varchar(20) | no | online | | CK booking_channel in (online, reception_same_day); cross-table rule: reception_same_day only while the morning or afternoon shift is in force, with every service scheduled on the same local date within the morning or afternoon shift, enforced by the booking procedure (D-44) | Cómo se hizo la reserva: en línea por el paciente o un tutor, con 24 horas a tres meses de anticipación (D-32; D-37), o el mismo día por recepción para una persona que está en el hospital, sin el mínimo de 24 horas (D-44); si un servicio puede abarcar dos turnos diurnos es P-24 |
| patient_id | int | sí | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Paciente registrado para quien son los servicios, cuando aplica |
| walk_in_customer_id | int | sí | | FK → walk_in_customer.walk_in_customer_id | CK walk_in_customer_id is null when booking_channel = online | Cliente sin cuenta, reservado en persona por recepción (D-44; D-45) |
| booked_by_account_id | int | no | | FK → user_account.user_account_id | Cross-table rule: a receptionist account when booking_channel = reception_same_day | Cuenta que reservó: el paciente, la cuenta de un tutor para un menor vinculado (D-34) o una recepcionista en nombre del paciente, y la recepcionista de una reserva del mismo día (D-44) |
| cancellation_policy_id | smallint | no | | FK → cancellation_policy.cancellation_policy_id | Cross-table rule: applies_to = service | Versión de la política de cancelación de servicios congelada al reservar (D-37) |
| state | varchar(16) | no | awaiting_payment | | CK state in (awaiting_payment, paid, canceled, expired) | Estado de la reserva; cada servicio conserva sus propios estados en service_request; expired aplica solo a una reserva con plazo de pago |
| payment_deadline_at | datetime2(3) | sí | | | CK payment_deadline_at is null or payment_deadline_at = dateadd(hour, 8, created_at); CK present when booking_channel = online | Plazo de pago de una reserva en línea; un pago verificado se acepta mientras now <= plazo y la reserva vence cuando now > plazo (D-37; RN-06; D-24); una reserva del mismo día por recepción se paga conforme a las reglas del hospital (D-26), y si puede pagarse en línea es P-24 |
| canceled_at | datetime2(3) | sí |  |  | CK present when state = canceled | Instante de cancelación en UTC; solo antes de que inicie el servicio (D-37) |
| canceled_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when state = canceled | Cuenta que canceló: el paciente, un tutor para un menor vinculado o una recepcionista en nombre del paciente |
| cancel_reason | nvarchar(300) | sí |  |  | CK present when state = canceled | Motivo registrado al cancelar |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de la reserva en UTC |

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

Alergias multivaluadas de un historial médico como versiones vinculadas: una corrección crea una fila nueva que referencia a la que sustituye y conserva los valores originales, autor, hora y motivo; las filas se desactivan, nunca se borran (D-24; PRN-14). Un paciente puede capturar alergias en el alta (D-34) y actualizarlas después (D-46): cada actualización agrega una versión reportada por el paciente y conserva la anterior, y una versión reportada por el paciente nunca sustituye ni edita una entrada clínica, que solo registra un doctor, durante una consulta y conforme a sus reglas de corrección (D-24; D-30). Las entradas reportadas por el paciente y las clínicas se mantienen distintas mediante `source`; cómo se etiqueta cada una para el paciente y el doctor, cuál se muestra como vigente y si un paciente puede retirar una entrada reportada por él o solo sustituirla siguen abiertos (P-32).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_allergy_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id | UQ uq_patient_allergy_line (medical_record_id, line_number) | Historial al que pertenece la alergia |
| line_number | smallint | no |  |  | CK line_number > 0 | Número de entrada dentro del historial, asignado por el procedimiento de registro; una corrección o actualización toma el número siguiente y la versión que sustituye conserva el suyo (clave parcial de la entidad débil en el modelo conceptual) |
| description | nvarchar(200) | no |  |  |  | Alergia tal como se registró |
| source | varchar(14) | no | clinician | | CK source in (clinician, self_reported) | Quién proporcionó la entrada: un doctor, o el paciente en el alta o en una actualización posterior (D-34; D-46) |
| recorded_by_doctor_id | int | sí | | FK → doctor.doctor_id | CK present when source = clinician | Doctor que registró esta versión; nulo para una entrada reportada por el paciente |
| reported_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when source = self_reported | Cuenta que capturó una versión reportada por el paciente (D-34; D-46); si un tutor puede hacerlo para un menor vinculado es P-32 |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_allergy_id | int | sí | | FK → patient_allergy.patient_allergy_id | Cross-row rule: the superseded version belongs to the same medical record and has the same source, enforced by the recording procedures (D-46) | Versión que esta fila corrige o actualiza; nulo en la primera versión |

### patient_condition

Padecimientos previos multivaluados de un historial médico, con el mismo patrón de versiones vinculadas que `patient_allergy` (D-24; PRN-14).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| patient_condition_id | int | no | identity | PK |  | Llave sustituta |
| medical_record_id | int | no |  | FK → medical_record.medical_record_id | UQ uq_patient_condition_line (medical_record_id, line_number) | Historial al que pertenece el padecimiento |
| line_number | smallint | no |  |  | CK line_number > 0 | Número de entrada dentro del historial, asignado por el procedimiento de registro; una corrección toma el número siguiente y la versión que sustituye conserva el suyo (clave parcial de la entidad débil en el modelo conceptual) |
| description | nvarchar(200) | no |  |  |  | Padecimiento previo tal como se registró |
| recorded_by_doctor_id | int | no |  | FK → doctor.doctor_id |  | Doctor que registró esta versión |
| recorded_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |
| is_active | bit | no | 1 |  |  | 0 cuando fue sustituida o desactivada; el contenido se conserva |
| inactivated_at | datetime2(3) | sí |  |  | CK present when is_active = 0 | Instante de desactivación en UTC |
| inactivation_reason | nvarchar(300) | sí |  |  | CK present when is_active = 0 | Por qué se desactivó o corrigió la versión |
| supersedes_patient_condition_id | int | sí |  | FK → patient_condition.patient_condition_id |  | Versión que esta fila corrige; nulo en la primera versión |

### consultation

Encuentro clínico de una cita pagada (RF-11) y su estado autoritativo en el servidor mientras está en progreso (D-30): verificación de identidad, metadatos de guardado, mediciones, hallazgos, diagnóstico, tratamiento y observaciones; las entradas para la receta y los servicios seleccionados se guardan como filas de trabajo relacionadas. Cerrar la consulta pasa la cita al estado 6 (RF-16); la escritura se permite desde el inicio programado hasta que termina la ventana de acceso (D-24), y el contenido cerrado nunca se reabre para edición. Una consulta en progreso solo es visible para su doctor asignado, nunca para el administrador (D-35; D-42); una consulta que no puede completarse queda pendiente en `consultation_follow_up_case` y nunca se reanuda, ya que el seguimiento es una cita nueva sin costo (D-36; D-42; P-28).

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
| consultation_id | int | no |  | FK → consultation.consultation_id | UQ uq_prescription_original_consultation filtered (consultation_id) where supersedes_prescription_id is null | Consulta cerrada que creó la receta definitiva; máximo una receta original por consulta, mientras una corrección puede referir la misma consulta |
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

Registro operativo de la entrega automática, después de confirmar la transacción, de un PDF de la receta definitiva al correo registrado del paciente (D-31; D-40; RN-46). La transacción de cierre inserta como máximo una fila pendiente con el destinatario congelado; después de confirmarla, el proceso de entrega hace como máximo tres intentos: el primero, un reintento 5 minutos después de él y un segundo reintento 1 hora después de él (D-40), cada uno registrado en `prescription_email_attempt`. El estado pasa a fallida solo después de que falla el tercer intento; el paciente ve pendiente, enviada o fallida en su historial y el doctor lo ve en solo lectura; ningún rol inicia ni reintenta una entrega. El cuerpo del correo no contiene texto clínico y un envío fallido nunca cambia la receta ni reabre la consulta.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_email_delivery_id | bigint | no | identity | PK |  | Llave sustituta |
| prescription_id | int | no |  | FK → prescription.prescription_id | UQ uq_prescription_email_delivery_prescription | Receta definitiva; máximo un registro de entrega automática |
| recipient_email_snapshot | nvarchar(254) | no |  |  |  | Correo registrado del paciente vigente al cierre, sin espacios y en minúsculas |
| idempotency_key | uniqueidentifier | no | newid() | | UQ uq_prescription_email_delivery_idempotency | Clave enviada con cada intento para que el proveedor nunca entregue el mismo correo dos veces; el proveedor sigue en P-25 |
| state | varchar(10) | no | pending | | CK state in (pending, sent, failed); CK state = failed only when attempt_count = 3 | Estado de la entrega que ve el paciente y, en solo lectura, el doctor; enviada solo tras la confirmación del proveedor (D-40) |
| attempt_count | smallint | no | 0 | | CK attempt_count between 0 and 3 | Intentos realizados, igual a las filas de prescription_email_attempt (conteo controlado, D-40) |
| queued_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante en que la transacción de cierre encoló la entrega; el primer intento sigue a la confirmación |
| first_attempt_at | datetime2(3) | sí | | | CK present when attempt_count >= 1; CK first_attempt_at >= queued_at | Instante del primer intento, origen del calendario de reintentos (D-40) |
| next_attempt_at | datetime2(3) | sí | | | CK next_attempt_at = dateadd(minute, 5, first_attempt_at) when state = pending and attempt_count = 1; CK next_attempt_at = dateadd(hour, 1, first_attempt_at) when state = pending and attempt_count = 2; CK null when state <> pending | Instante del siguiente intento automático (D-40); nulo una vez enviada o fallida la entrega |
| sent_at | datetime2(3) | sí |  |  | CK present only when state = sent and sent_at >= queued_at | Instante confirmado de envío |
| failed_at | datetime2(3) | sí | | | CK present only when state = failed | Instante en que falló el tercer intento; la consulta sigue cerrada y la copia imprimible permanece (D-40) |

### prescription_email_attempt

Registro de solo inserción de cada intento automático de entregar el PDF de una receta definitiva (D-40): su número, el instante para el que se planeó y el instante en que se hizo, el resultado y el identificador de mensaje del proveedor o un código de error no clínico. Una entrega tiene como máximo tres intentos, y ningún intento proviene de una acción manual.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| prescription_email_attempt_id | bigint | no | identity | PK | | Llave sustituta |
| prescription_email_delivery_id | bigint | no | | FK → prescription_email_delivery.prescription_email_delivery_id | UQ uq_prescription_email_attempt_number (prescription_email_delivery_id, attempt_number) | Entrega a la que pertenece el intento |
| attempt_number | tinyint | no | | | CK attempt_number between 1 and 3 | 1 intento inicial, 2 reintento 5 minutos después de él, 3 reintento 1 hora después de él (D-40) |
| scheduled_for | datetime2(3) | no | | | | Instante planeado: después de la confirmación para el intento 1, primer intento + 5 minutos para el intento 2, primer intento + 1 hora para el intento 3 |
| attempted_at | datetime2(3) | no | SYSUTCDATETIME() | | CK attempted_at >= scheduled_for | Instante en que se hizo el intento |
| outcome | varchar(8) | no | | | CK outcome in (sent, failed) | Resultado del proveedor para el intento |
| provider_message_id | nvarchar(200) | sí | | | UQ uq_prescription_email_attempt_provider_message filtered where provider_message_id is not null | Identificador de mensaje del proveedor; el proveedor sigue en P-25 |
| error_code | nvarchar(80) | sí | | | CK present when outcome = failed | Código de error no clínico del proveedor; sin contenido de la receta |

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

Un servicio adicional solicitado o realizado, sea cual sea su origen (D-26; RF-22): el registro autoritativo de qué se pidió, cuánto cuesta, cómo se paga y cómo se realizó. Las líneas de la orden de servicios de una consulta, los servicios agregados a una reserva, los servicios de una reserva de solo servicios (en línea, o el mismo día por recepción, D-44) y las ventas a clientes ocasionales crean filas aquí; la persona atendida es un paciente registrado o un cliente sin cuenta (D-45). Los estados de solicitud, pago y realización son columnas separadas (RN-39); cada cambio se escribe en `service_request_log`. Quien realiza es el técnico que asigna recepción, registrado con el actor y la hora de la asignación (D-33), o el doctor que realiza el servicio en la consulta (D-26); si un servicio que realiza el doctor también necesita asignación de técnico, y quién registra el inicio y la terminación, siguen abiertos (P-21). Cada servicio dura una hora, dos espacios de 30 minutos, en cualquier turno, y un servicio nocturno puede cruzar la medianoche solo dentro de la ventana nocturna (D-32); el procedimiento de reserva rechaza intervalos traslapados del mismo técnico, consultorio y paciente bajo el bloqueo del recurso (propuesto). El paciente registra su llegada con recepción antes del servicio (D-33; `check_in`). Un servicio en el turno nocturno existe solo si se reservó y pagó en línea por adelantado, y ninguna línea de servicio se vende ni se cobra en persona de noche (D-44; RN-50); cómo se liquida una línea de servicio obligatoria que sigue sin pagar al iniciar la noche sigue abierto (P-26). El consultorio programado sigue PRN-18 (P-24).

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
| patient_id | int | sí | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Paciente registrado, cuando aplica |
| walk_in_customer_id | int | sí | | FK → walk_in_customer.walk_in_customer_id | | Cliente sin cuenta registrado por recepción (D-45; RN-36) |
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
| scheduled_at | datetime2(3) | sí | | | CK scheduled_at is null or (minutes in (0, 30) and seconds = 0); cross-table rule: scheduled_at >= dateadd(hour, 24, requested_at) when origin = service_booking and the booking's booking_channel = online, and on the booking's local date when it is reception_same_day, enforced by the booking procedure | Inicio programado en UTC en la rejilla de 30 minutos (D-32); para una reserva de solo servicios en línea, al menos 24 horas después de la solicitud (D-32; D-37), sin ese mínimo para una reserva del mismo día por recepción (D-44); si ese mínimo aplica a servicios agregados a una reserva de consulta o programados desde una consulta es P-24; el límite de tres meses lo verifica el procedimiento de reserva (P-05); nulo para un servicio que no requiere programación, y cómo aplican la ventana de reserva y las bandas de cancelación a ese servicio es P-24 |
| scheduled_end_at | datetime2(3) | sí | | | CK present exactly when scheduled_at is present; CK scheduled_end_at = dateadd(minute, 60, scheduled_at) | Fin programado en UTC, exclusivo: una hora, dos espacios, después del inicio (D-32) |
| scheduled_shift_id | tinyint | sí | | FK → hospital_shift.hospital_shift_id | CK present when scheduled_at is present; cross-table rule: the interval lies within this shift, a night interval possibly crossing midnight, enforced by the scheduling procedure; cross-table rule: the night shift only for a service booked online and paid online before its start (D-44) | Turno que contiene el servicio programado, congelado al programar (propuesto; D-32; D-44); si un servicio diurno puede abarcar dos turnos es P-24 |
| scheduled_room_id | smallint | sí |  | FK → consultation_room.consultation_room_id |  | Consultorio reservado para el servicio, cuando aplica (propuesto, PRN-18; P-24) |
| fulfillment_state | varchar(12) | no | not_started |  | CK fulfillment_state in (not_started, ready, in_progress, performed, canceled, failed) | Estado de realización (RN-39) |
| performed_by_kind | varchar(10) | sí | | | CK performed_by_kind in (doctor, technician); CK present when fulfillment_state in (in_progress, performed, failed) | Doctor que lo realizó en la consulta, o el técnico asignado por recepción (D-33) |
| performed_by_doctor_id | int | sí |  | FK → doctor.doctor_id | CK present when performed_by_kind = doctor | Doctor que realiza |
| performed_by_technician_id | int | sí | | FK → technician.technician_id | CK present when performed_by_kind = technician; cross-table rule: an active technician qualified for the service or its specialty, enforced by the assignment procedure | Técnico asignado por recepción y registrado como quien realizó el servicio (D-33) |
| technician_assigned_at | datetime2(3) | sí | | | CK present exactly when performed_by_technician_id is present | Instante de la asignación en UTC |
| technician_assigned_by_account_id | int | sí | | FK → user_account.user_account_id | CK present exactly when performed_by_technician_id is present | Recepcionista que asignó al técnico (D-33) |
| started_at | datetime2(3) | sí |  |  | CK present when fulfillment_state in (in_progress, performed, failed) | Inicio real en UTC; quién lo registra es P-21 |
| completed_at | datetime2(3) | sí |  |  | CK present when fulfillment_state in (performed, failed); CK completed_at >= started_at | Instante real de término o falla en UTC |
| location | nvarchar(80) | sí |  |  |  | Lugar físico de la realización cuando no es el consultorio programado |
| outcome_reason | nvarchar(300) | sí |  |  | CK present when fulfillment_state in (canceled, failed) | Motivo de cancelación, rechazo, falla o no realización |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación de la fila en UTC |

### check_in

Registro de llegada en persona de un paciente o de un cliente sin cuenta con recepción antes de una consulta o de un servicio adicional, ya sea que la reserva se haya hecho en línea o en persona (D-33; RN-51); una venta solo de medicamentos no lo necesita. Una fila por cita o por solicitud de servicio; las filas son de solo inserción y sirven como registro de la llegada (propuesto). Para una consulta, el procedimiento de registro de llegada lo acepta solo cuando inicio − 15 minutos ≤ checked_in_at ≤ inicio + 15 minutos, con el inicio congelado de la cita; después del inicio + 15 minutos sin registro de llegada, recepción registra el estado 7 (No acudió) en la cita, nunca de forma automática, sin reembolso y con la posibilidad de una cita de reposición sin costo (D-43; `appointment_replacement`). Si la misma ventana y el No acudió aplican a los servicios programados, la verificación de identidad, cómo se verifica la presencia del tutor de un menor, la corrección de un registro equivocado, los registros nocturnos y cualquier excepción siguen abiertos (P-33).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| check_in_id | int | no | identity | PK | | Llave sustituta |
| appointment_id | int | sí | | FK → appointment.appointment_id | UQ uq_check_in_appointment filtered where not null; CK exactly one of appointment_id, service_request_id is present; cross-table rule: dateadd(minute, -15, appointment.start_at) <= checked_in_at <= dateadd(minute, 15, appointment.start_at), enforced by the check-in procedure (D-43) | Cita de consulta cuya llegada se registra, dentro de la ventana de 15 minutos alrededor de su inicio (D-43) |
| service_request_id | int | sí | | FK → service_request.service_request_id | UQ uq_check_in_service_request filtered where not null | Servicio adicional cuya llegada se registra; si la ventana de consultas aplica a los servicios es P-33 |
| checked_in_by_account_id | int | no | | FK → user_account.user_account_id | | Recepcionista que registró la llegada en persona (D-33) |
| checked_in_at | datetime2(3) | no | SYSUTCDATETIME() | | | Instante del registro de llegada en UTC |
| guardian_id | int | sí | | FK → guardian.guardian_id | | Tutor presente con un menor, cuando se registra (D-34; D-45); para un menor sin cuenta, el tutor nombrado en walk_in_customer; cómo se verifica la presencia es P-33 |
| notes | nvarchar(300) | sí | | | | Observaciones no clínicas registradas por recepción |

### service_result

Resultado simulado de un servicio realizado (D-33; RN-53): un reporte en PDF y gráficas. Para un servicio programado, el sistema lo genera cuando llega el inicio programado y existe el registro de llegada; para un servicio del mismo día reservado por recepción (D-44) aplica el mismo proceso de registro de llegada y realización, y el resultado se genera en el punto de término del servicio (D-48). Las plantillas todavía están por diseñarse y no existen, así que la lista de códigos de plantilla sigue abierta (P-30). Es contenido clínico: el paciente ve sus propios resultados en su historial de servicios, el doctor ve los resultados pertinentes durante una consulta y el administrador puede leerlos; recepción y caja nunca lo hacen (D-48). Una corrección agrega una versión nueva y conserva las anteriores (propuesto); el momento de generación en casos límite, cómo se corrige un resultado equivocado y la conservación siguen abiertos (P-30).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_result_id | int | no | identity | PK | | Llave sustituta |
| service_request_id | int | no | | FK → service_request.service_request_id | UQ uq_service_result_version (service_request_id, version_number) | Servicio realizado al que pertenece el resultado |
| version_number | smallint | no | 1 | | CK version_number > 0 | Versión del resultado; una corrección agrega el número siguiente (propuesto; P-30) |
| template_code | varchar(40) | sí | | | | Plantilla a partir de la cual se generó el resultado; todavía no existe ninguna plantilla, así que la lista de códigos está abierta (P-30) |
| result_summary | nvarchar(500) | sí | | | | Texto breve del resultado que se muestra con el reporte |
| report_document_ref | nvarchar(260) | sí | | | | Referencia al reporte PDF generado en el almacenamiento de documentos, que depende del stack (P-10) |
| graph_data | nvarchar(max) | sí | | | | Series de datos para las gráficas del resultado; formato abierto (P-30) |
| is_simulated | bit | no | 1 | | CK is_simulated = 1 | Todo resultado es simulado en esta versión (D-33) |
| generated_by_kind | varchar(10) | no | system | | CK generated_by_kind in (system, account) | system para la generación automática en el punto de D-48; account para una versión de corrección posterior, cuyo procedimiento es P-30 |
| generated_by_account_id | int | sí | | FK → user_account.user_account_id | CK present when generated_by_kind = account | Cuenta que generó una versión de corrección, cuando aplica (P-30) |
| generated_at | datetime2(3) | no | SYSUTCDATETIME() | | Cross-table rule: a check_in row exists for the request; generated_at >= service_request.scheduled_at for a scheduled service, and at or after the completion point for a same-day reception booking, enforced by the generation procedure (D-48) | Instante de generación en UTC; los casos límite, como un registro de llegada posterior al inicio programado, son P-30 |

### service_request_log

Historial de solo inserción de cada solicitud de servicio (RN-17; RN-39): cambios de estado de solicitud, pago y realización y correcciones posteriores a la realización, cada uno con actor, motivo y hora. Ningún rol de la aplicación actualiza ni borra filas; la fila original de la solicitud nunca se reescribe por una corrección.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_request_log_id | bigint | no | identity | PK |  | Llave sustituta |
| service_request_id | int | no |  | FK → service_request.service_request_id |  | Solicitud en cuestión |
| aspect | varchar(12) | no |  |  | CK aspect in (request, payment, fulfillment, correction) | Qué estado cambió, o una corrección posterior a la realización |
| old_value | nvarchar(100) | sí |  |  |  | Valor o estado anterior |
| new_value | nvarchar(100) | sí |  |  |  | Valor o estado nuevo |
| detail | nvarchar(500) | sí | | | | Texto libre: qué se corrigió, referencia de evidencia, ubicación, asignación del técnico |
| actor_kind | varchar(14) | no | | | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Quién actuó; los técnicos no tienen cuenta y nunca actúan en la aplicación (D-33) |
| actor_account_id | int | sí | | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta del actor |
| reason | nvarchar(300) | sí |  |  | CK present when aspect = correction or new_value in (canceled, failed) | Motivo registrado con correcciones y resultados negativos |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |

### service_payment_incident

Servicio realizado que quedó sin pagar cuando el paciente o el cliente sin cuenta se retiró (D-26; RN-32): saldo pendiente conservado para revisión del administrador en la sección de revisión del administrador (D-47), con el monto, quién lo registró y por qué, la revisión y la venta posterior que lo liquidó, si la hay. Registrar una incidencia no cambia existencias ni condona nada; quien realizó y las marcas de tiempo están en la solicitud de servicio.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| service_payment_incident_id | int | no | identity | PK |  | Llave sustituta |
| service_request_id | int | no |  | FK → service_request.service_request_id | UQ uq_service_payment_incident_request | Servicio realizado y sin pagar |
| payment_order_id | int | sí |  | FK → payment_order.payment_order_id |  | Orden en el hospital que no se cobró, cuando el servicio provino de una consulta |
| patient_id | int | sí | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id is present | Paciente registrado que adeuda el monto |
| walk_in_customer_id | int | sí | | FK → walk_in_customer.walk_in_customer_id | | Cliente sin cuenta que adeuda el monto (D-45) |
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

Orden de pago pendiente en el hospital preparada por el sistema al cierre de la consulta para caja (D-25; D-26; RN-30), pagadera durante la misma visita: los servicios solicitados o realizados y cada medicamento recetado como línea opcional, con los datos que la venta necesita y sin contenido clínico (RN-31). El costo de la consulta y los servicios prepagados en línea nunca se incluyen (RN-22; RN-33). Una orden con una línea de servicio realizado no puede cancelarse ni vencer (RN-32); los demás valores del ciclo de vida son propuestas (PRN-16; P-19). Ninguna línea de servicio se cobra de noche (D-44); cómo se liquida una línea de servicio que sigue sin pagar cuando empieza el turno nocturno sigue abierto (P-26).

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
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when service_id is present; UQ uq_payment_order_item_service_request filtered where not null | Solicitud de servicio que cobra la línea; una línea de orden por solicitud, y nunca una ya prepagada en línea |
| prescription_item_id | int | sí |  | FK → prescription_item.prescription_item_id | CK present when medication_id is present | Renglón de la receta que originó la línea; el cajero ve medicamento y cantidad, nunca las indicaciones |
| description_snapshot | nvarchar(200) | no |  |  |  | Nombre del artículo tal como se imprimió: nombre del servicio, o nombre y presentación del medicamento; sin dosis ni indicación clínica (RN-31) |
| sellable_unit_snapshot | nvarchar(30) | sí |  |  | CK present when medication_id is present | Unidad vendible del medicamento tal como se imprimió (RN-31) |
| quantity | int | no |  |  | CK quantity > 0 | Número de servicios, o cantidad del medicamento en su unidad vendible (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio de catálogo congelado al emitir; un cambio de precio posterior conserva este valor (RN-33) |
| is_optional | bit | no | 0 |  | CK is_optional = 1 when medication_id is present | 1 para líneas de medicamentos, que el paciente puede rechazar (RN-34); 0 para líneas de servicios, obligatorias una vez realizado (RN-32) |

### sale

Venta de caja de medicamentos y servicios adicionales a un paciente registrado, a un cliente sin cuenta de un servicio registrado por recepción (D-45) o a un comprador con nombre solo de medicamentos (RN-16; RN-22). Una venta es borrador hasta el cobro; una venta finalizada nunca se edita, los errores se vuelven incidencias (D-24) y una anulación se solicita por separado (D-38). Una venta puede cobrar una orden de pago pendiente (D-25) o ser independiente para un cliente ocasional. La caja opera las 24 horas, pero de noche solo vende medicamentos y no cobra ninguna línea de servicio (D-32; D-44), lo que el procedimiento de venta verifica contra `hospital_shift`.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_id | int | no | identity | PK |  | Llave sustituta |
| receipt_folio | varchar(20) | sí |  |  | UQ uq_sale_receipt_folio filtered where not null; CK present when state = finalized | Folio del ticket de venta, asignado al finalizar |
| cashier_account_id | int | no |  | FK → user_account.user_account_id |  | Cajero que registra la venta |
| patient_id | int | sí | | FK → patient.patient_id | CK exactly one of patient_id, walk_in_customer_id, customer_name is present | Paciente registrado que compra, cuando aplica |
| walk_in_customer_id | int | sí | | FK → walk_in_customer.walk_in_customer_id | Cross-table rule: equals the walk_in_customer_id of every service request the sale pays, enforced by the sale procedure | Cliente sin cuenta de un servicio cuyos servicios cobra la venta (D-45) |
| customer_name | nvarchar(150) | sí | | | | Nombre de un comprador ocasional solo de medicamentos, para quien no se define registro de cliente sin cuenta (RN-16); si se registra al tutor presente en la venta de medicamentos a un menor es P-31 |
| payment_order_id | int | sí |  | FK → payment_order.payment_order_id | UQ uq_sale_payment_order filtered where not null | Orden de pago pendiente que esta venta cobra, cuando parte de una; finalizar la venta marca la orden como pagada; las ventas a clientes ocasionales no tienen ninguna (RN-16; D-25) |
| state | varchar(10) | no | draft |  | CK state in (draft, finalized) | Borrador hasta que se cobra el pago (D-24) |
| total_amount | decimal(12,2) | sí |  |  | CK present when state = finalized; CK total_amount >= 0 | Total congelado al finalizar; es igual a la suma de las líneas |
| finalized_at | datetime2(3) | sí |  |  | CK present when state = finalized | Instante de cobro en UTC |
| created_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de creación del borrador en UTC |

### sale_line

Línea de una venta: exactamente un medicamento o un servicio, la cantidad en la unidad vendible, el precio unitario congelado al momento de la venta y, para un medicamento que requiere receta, la verificación del cajero registrada antes de registrar la venta (D-38; RN-60). Las columnas de verificación siguen la nota de investigación `12-prescription-medicines-mexico.md` y son propuestas; la forma de la evidencia, qué se hace con la receta y su conservación siguen abiertas (P-08; IQ-12). El cajero ve solo el folio de una receta del hospital y la evidencia que la venta necesita, nunca la dosis, las indicaciones ni el diagnóstico (RN-31).

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| sale_line_id | int | no | identity | PK |  | Llave sustituta |
| sale_id | int | no |  | FK → sale.sale_id | UQ uq_sale_line_number (sale_id, line_number) | Venta a la que pertenece la línea |
| line_number | smallint | no |  |  | CK line_number > 0 | Orden en el ticket |
| medication_id | int | sí |  | FK → medication.medication_id | CK exactly one of medication_id, service_id is present | Medicamento vendido, cuando aplica |
| service_id | smallint | sí |  | FK → service.service_id |  | Servicio vendido, cuando aplica |
| service_request_id | int | sí |  | FK → service_request.service_request_id | CK present when service_id is present; UQ uq_sale_line_service_request filtered where not null | Solicitud de servicio que esta línea paga por el canal de caja; una venta de servicio a cliente ocasional crea la solicitud; una solicitud prepagada en línea nunca se vuelve a vender (RN-33) |
| quantity | int | no |  |  | CK quantity > 0 | Cantidad en la unidad vendible del medicamento, o número de servicios (D-24) |
| unit_price | decimal(12,2) | no |  |  | CK unit_price >= 0 | Precio por unidad congelado al momento de la venta |
| prescription_source | varchar(10) | sí | | | CK prescription_source in (hospital, external); CK present when the medication requires a prescription (fractions I–IV, D-49), enforced by the sale procedure (cross-table); CK null when medication_id is null | Si la receta presentada la emitió este hospital o es externa (propuesto; docs/12; P-08; IQ-12) |
| prescription_id | int | sí | | FK → prescription.prescription_id | CK present exactly when prescription_source = hospital | Receta del hospital presentada; la llave no otorga acceso de lectura, que controla la autorización en el servidor, y el cajero ve solo su folio (RN-31) (propuesto; docs/12; P-08; IQ-12) |
| prescriber_name | nvarchar(180) | sí | | | CK present exactly when prescription_source = external | Nombre de quien prescribe, tal como se lee en una receta externa (propuesto; docs/12; P-08; IQ-12) |
| prescriber_license | varchar(20) | sí | | | CK present exactly when prescription_source = external | Cédula profesional de quien prescribe, tal como se lee (propuesto; docs/12; P-08; IQ-12) |
| prescribed_on | date | sí | | | CK present exactly when prescription_source = external | Fecha de la receta, tal como se lee (propuesto; docs/12; P-08; IQ-12) |
| document_action | varchar(10) | sí | | | CK document_action in (returned, stamped, retained); CK present exactly when prescription_source is not null | Qué se hizo con la receta; qué acción exige cada clase sigue abierto (propuesto; docs/12; P-08; IQ-12) |
| prescription_verified_by_account_id | int | sí | | FK → user_account.user_account_id | CK present exactly when prescription_source is not null | Cajero que verificó la receta antes de registrar la venta (D-38) |
| prescription_verified_at | datetime2(3) | sí | | | CK present exactly when prescription_source is not null | Instante de la verificación en UTC, antes de finalizar la venta (D-38) |

### stock_movement

Registro inmutable de todo cambio en las existencias de un medicamento, en su unidad vendible: entradas y ajustes del administrador, y descuentos producidos por ventas finalizadas. El saldo en caché de `medication` se concilia contra estas filas (propuesto, PRN-03). Los movimientos nunca se alteran (D-38); si una anulación de venta aprobada restituye existencias sigue abierto (P-07), y cualquier efecto así sería una fila compensatoria nueva.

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
| actor_kind | varchar(12) | no |  |  | CK actor_kind in (patient, doctor, receptionist, system) | Quién realizó el cambio; sistema para la verificación de pago y el vencimiento |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Cuenta que realizó el cambio |
| reason | nvarchar(300) | sí |  |  |  | Motivo registrado con cancelaciones y resoluciones |

### consultation_history_log

Bitácora de historial de consulta doctor–paciente con los campos que exige la fuente (S1 p. 4), escrita en los resultados de consulta y en las decisiones sobre solicitudes de cancelación. La referencia de la receta es un valor opaco para recepción (RN-14). Solo inserción y consulta (RN-17). Cómo se registra aquí una consulta incompleta (D-36) espera a P-28.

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
| consultation_outcome | varchar(20) | no | | | CK consultation_outcome in (completed, no_show, canceled_by_doctor, request_rejected) | Estado de la consulta; la fuente nombra atendida y no acudió, que recepción registra al vencer la tolerancia de 15 minutos (D-43); los otros dos registran el trámite de cancelación |
| specialty_id | smallint | no |  | FK → specialty.specialty_id |  | Especialidad, instantánea |
| consultation_room_id | smallint | no |  | FK → consultation_room.consultation_room_id |  | Consultorio, instantánea |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante de registro en UTC |

### account_event_log

Bitácora de solo inserción de eventos de cuentas y registros (D-27; RN-44), con llaves internas y nunca con el identificador de inicio de sesión con formato: creación de cuentas de personal, emisión del identificador institucional, desactivación, reactivación, cambios de rol, cambios de especialidad del doctor, intentos rechazados de modificar un identificador, intentos de inicio de sesión, el registro, la desactivación y la reactivación de registros sin cuenta (técnicos, D-33, y pacientes sin cuenta) y la vinculación automática de la cuenta adulta propia de quien dejó de ser menor a su registro, escrita por el sistema en la misma transacción que termina los vínculos de tutela (D-34; D-45). Los actores siguen D-35 y D-47: una recepcionista para el registro de doctores, recepcionistas, técnicos y cajeros y para la desactivación y reactivación de pacientes, doctores, cajeros y técnicos; el administrador para el alta, la desactivación y la reactivación de cuentas de recepcionista (D-47); ningún rol tiene cambios de rol (P-02). Solo inserción y consulta (RN-17); ningún rol de la aplicación actualiza ni borra filas.

| Columna | Tipo | Nulo | Predeterminado | Clave | Restricciones | Descripción |
| --- | --- | --- | --- | --- | --- | --- |
| account_event_log_id | bigint | no | identity | PK |  | Llave sustituta |
| user_account_id | int | sí | | FK → user_account.user_account_id | CK present unless event_type = login_failed or the event concerns a record without an account (employee_id or patient_id present) | Cuenta afectada, por llave interna; nula para un inicio de sesión fallido que no coincidió con ninguna cuenta y para eventos de registros sin cuenta |
| employee_id | int | sí | | FK → employee.employee_id | CK present when event_type in (record_registered, record_deactivated, record_reactivated) and patient_id is null | Registro de técnico afectado, que no tiene cuenta (D-33; D-35) |
| patient_id | int | sí | | FK → patient.patient_id | CK present when event_type = adult_account_linked | Registro de paciente afectado cuando no tiene cuenta, o el registro al que se vinculó la cuenta adulta propia de quien dejó de ser menor (D-34; D-35; D-45) |
| event_type | varchar(32) | no | | | CK event_type in (account_created, identifier_issued, deactivated, reactivated, role_changed, specialty_changed, identifier_change_rejected, login_succeeded, login_failed, record_registered, record_deactivated, record_reactivated, adult_account_linked) | Qué ocurrió |
| attempted_login | nvarchar(254) | sí |  |  | CK present when event_type = login_failed and user_account_id is null | Valor de inicio de sesión capturado en un intento fallido que no coincidió con ninguna cuenta, normalizado; nunca una contraseña |
| old_value | nvarchar(100) | sí |  |  |  | Valor anterior en cambios de rol y especialidad, o el identificador que una edición intentó cambiar |
| new_value | nvarchar(100) | sí |  |  |  | Valor nuevo en cambios de rol y especialidad, el identificador emitido o el reemplazo rechazado |
| actor_kind | varchar(14) | no |  |  | CK actor_kind in (patient, doctor, receptionist, cashier, administrator, system) | Quién actuó; system para eventos automáticos |
| actor_account_id | int | sí |  | FK → user_account.user_account_id | CK present when actor_kind <> system | Llave interna del actor |
| client_ip | varchar(45) | sí |  |  |  | Dirección del cliente cuando se conoce |
| reason | nvarchar(300) | sí | | | CK present when event_type in (deactivated, reactivated, record_deactivated, record_reactivated, identifier_change_rejected) | Motivo registrado con las desactivaciones, las reactivaciones de cuentas y de registros sin cuenta y las ediciones rechazadas (RF-03; RN-15) |
| logged_at | datetime2(3) | no | SYSUTCDATETIME() |  |  | Instante del registro en UTC |
