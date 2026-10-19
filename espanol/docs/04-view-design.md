# Mapa de vistas y acuerdos de diseño

Estado: borrador v0.4, 2026-10-18 (pantallas de servicios según D-26; identificadores de inicio de sesión según D-27; gestión de cuentas de cajero por recepción según D-28). Objetivo confirmado D-06: explorar el mapa general de los cinco roles. Este documento es propietario de los identificadores `UI-*` y de los acuerdos que todo boceto debe conservar; el encargo de diseño para Claude Design es el [brief del mapa de navegación por rol](briefs/role-navigation-map.md). Bocetos pendientes.

## Acuerdos que el boceto debe conservar

- Todo es web. Paciente: móvil y computadora. Doctor: computadora/tableta. Recepción, caja y administración: web enfocada en computadora.
- Las funciones de recepción, caja y administrador requieren acceso por VPN a la red privada del hospital. La misma restricción aplica a las vistas de consulta, historial médico y recetas del doctor (UI-D02/UI-D03/UI-D04; D-09). Sin VPN, mostrar el estado de acceso denegado sin datos del paciente ni contenido clínico. El prototipo solo representa el comportamiento; la política para otras vistas del doctor sigue en P-10.
- Recepción gestiona agenda y aprobaciones de cancelación en línea. El prepago de consultas por línea de captura, cancelaciones y reembolsos se gestionan en línea sin intervención del cajero (D-04). Caja cobra únicamente medicamentos y servicios adicionales. Cancelar no significa que el reembolso ya se haya ejecutado.
- Recepción no tiene recetas, historial médico ni acciones de cobro.
- Recepción registra, consulta y desactiva cuentas de cajero (D-28); el administrador hace lo mismo y además las reactiva. La pantalla de personal de recepción no ofrece ninguna acción sobre cuentas de administrador, ninguna reactivación ni cambio de rol, y no muestra datos de ventas ni de pagos del cajero.
- Doctor no se registra solo ni edita nombre, CURP, cédula, número de empleado o especialidad. Solicita cancelación para aprobación de recepción.
- Los pacientes inician sesión con su correo electrónico registrado; doctores, administradores, recepcionistas y cajeros inician sesión con su identificador institucional (D-27). La pantalla de inicio de sesión separa ambos accesos, muestra el formato del identificador como ayuda y sus mensajes nunca revelan si una cuenta existe, la especialidad, los permisos ni datos médicos (RNF-11).
- No hay botón Reagendar. Cancelar y solicitar una nueva cita son operaciones distintas.
- Agendamiento: especialidad/costo → doctor → fecha → horario → revisión → comprobante con línea de captura para prepago en línea y plazo de 8 horas.
- Fechas desde 48 horas hasta tres meses; horarios disponibles dentro de jornada; sin otra cita pendiente con el mismo doctor.
- El canal en línea de consultas está confirmado; proveedor, mecanismo de verificación e integración real o simulada siguen pendientes (P-01/P-05/P-07), al igual que permisos detallados de administrador y reglas de inventario. No convertir un control visual en una decisión de negocio.

## Navegación propuesta

| Perfil | Menú principal | Vista de entrada |
| --- | --- | --- |
| Paciente | Inicio, Agendar, Servicios, Mis citas, Mis datos | Próxima cita y plazo de pago, si aplica; orden en el hospital pendiente o servicio programado cuando aplique |
| Doctor | Agenda, Consultas, Servicios, Recetas, Solicitudes, Mi perfil | Agenda del día |
| Recepcionista | Inicio, Agenda, Pacientes, Personal, Cancelaciones | Citas y solicitudes pendientes |
| Cajero | Inicio, Ventas, Tickets, Existencias | Ventas de medicamentos y servicios adicionales |
| Administrador | Inicio, Usuarios, Catálogos, Farmacia, Servicios, Incidencias de servicios, Bitácoras | Resumen administrativo propuesto |

La ubicación de funciones en menús es propuesta. Los permisos de altas administrativas compartidas deben resolverse en P-02.

## Inventario de vistas y trazabilidad

Los IDs se conservan aunque cambien los nombres. Una vista puede implementarse como página, pestaña o diálogo; esa decisión se valida con el boceto.

| ID | Vista | Contenido y acción principal | Referencias |
| --- | --- | --- | --- |
| UI-C01 | Login | Dos accesos en una pantalla: "Acceso de pacientes" con "Correo electrónico" y contraseña, y "Acceso de personal" con "Identificador institucional" (ayuda de formato como `DOC-CAR-00001`, `ADM-00001`, `REC-00001`, `CAJ-00001`; entrada normalizada a mayúsculas) y contraseña; enlace de registro de paciente; estados: formato de correo inválido, formato de identificador inválido, credenciales inválidas (genérico), cuenta inactiva, rol no autorizado, acceso por VPN requerido y una falla genérica que no revela si la cuenta existe; ningún mensaje muestra especialidad, permisos ni datos médicos | RF-01; RNF-03/RNF-04/RNF-11; D-27; RN-40/RN-41 |
| UI-C02 | Registro de paciente | Datos personales y de acceso; el correo registrado se vuelve el identificador de inicio de sesión (D-27); demás campos pendientes | RF-02; D-27; P-09 |
| UI-C03 | Acceso interno no disponible | Explicar restricción de VPN y permitir reintentar; representar también sesión vencida | RNF-03; P-10 |
| UI-P01 | Inicio paciente | Próxima cita, estado, plazo de pago y acceso a agendar | RF-06/08 |
| UI-P02 | Mis datos | Consulta de ficha personal; edición solo si se acuerda | RF-02; P-09 |
| UI-P03 | Agendar cita | Pasos de especialidad, doctor, fecha, horario, servicios adicionales opcionales marcados como reservables en línea (cada uno con precio; `Servicio personalizado` nunca se ofrece) y revisión con el total combinado | RF-05/RF-20; RN-01/02/03/04; RN-35/RN-37; D-26 |
| UI-P04 | Comprobante | Folio, datos de cita, línea de captura, plazo e instrucciones de prepago en línea; cuando se agregaron servicios, cada servicio con su precio congelado y el total combinado; sin paso por caja | RF-06/RF-20; D-04; D-26; RN-33; P-01 |
| UI-P05 | Mis citas y detalle | Filtros de fecha/estado, comprobante, cancelación, historial y enlace a la orden de pago pendiente de una cita atendida (UI-P09) | RF-08/09; D-25 |
| UI-P06 | Confirmar cancelación | Política aplicable y devolución estimada antes de aceptar en línea; enlace al seguimiento del reembolso | RF-09/10; RN-07; D-04 |
| UI-P07 | Pago en línea de una referencia | Línea de captura, importe (costo de la consulta más servicios agregados, o solo servicios), plazo, instrucciones de pago y estado verificado con la marca de prepagado por servicio; integración aún no seleccionada | RF-07/RF-20/RF-21; D-04; D-26; P-01/P-05 |
| UI-P08 | Seguimiento de reembolso de consulta en línea | Derecho al reembolso, procesamiento, ejecución verificada o falla; sin visita a caja | RF-10; D-04; P-07 |
| UI-P09 | Orden de pago pendiente en el hospital | Folio, nombre e identificador del paciente, líneas obligatorias de servicios realizados, líneas opcionales de medicamentos recetados (nombre, presentación, unidad, cantidad, precio), total, estado de pago y hora de emisión; servicios prepagados mostrados como ya pagados; impresa en la consulta; sin contenido clínico más allá de los nombres de artículos | RF-19; D-25; D-26; RN-30/RN-31/RN-32/RN-34 |
| UI-P10 | Reservar solo servicios | Seleccionar servicios reservables en línea, fecha y hora cuando el servicio requiere programación, revisar el total, recibir el folio de la reserva de servicios y la línea de captura; nunca se presenta como consulta; campos de política marcados como abiertos (P-22) | RF-21; D-26; RN-35; P-22/P-24; vista propuesta |
| UI-P11 | Mis servicios | Servicios solicitados, programados, pagados, realizados, cancelados o fallidos con origen (consulta, reserva, reserva de solo servicios), estado y canal de pago, fecha y lugar, y la marca de prepagado; enlace a la orden pendiente o a la línea de captura | RF-22; D-26; RN-33/RN-39; vista propuesta |
| UI-D01 | Agenda doctor | Día/semana, pacientes, horarios y consultorios | RF-08 |
| UI-D02 | Consulta | Panel de identidad con el nombre del paciente, los datos de la cita y la información clínica permitida, y una acción obligatoria de verificación de identidad; campos reanudables de la consulta en progreso para hallazgos, mediciones, diagnóstico, tratamiento, observaciones, resultado, entradas para la receta y servicios seleccionados; estados persistentes `Guardando`, `Guardado a las <hora>`, `No se pudo guardar` y conflicto de revisión, más guardado manual y advertencia al salir con cambios pendientes; acción explícita de cierre deshabilitada hasta guardar la última revisión y validar los campos obligatorios; el cierre crea la receta definitiva, la orden de servicios y la orden de pago en el hospital, pone en cola el PDF de la receta para el correo registrado del paciente y marca la cita como Atendida; la pantalla informa correo pendiente/enviado/fallido sin anunciar éxito antes de tiempo, ofrece reintento cuando falla y, si no existe correo registrado, informa que solo está disponible la copia imprimible; requiere acceso por VPN a la red del hospital | RF-11/RF-12/RF-19; RNF-03; D-09; D-25; D-26; D-30/D-31; RN-29/RN-30/RN-32/RN-37/RN-45/RN-46; P-06/P-21/P-25 |
| UI-D03 | Historial médico | Alergias, sangre, antecedentes, peso, estatura y consultas; requiere acceso por VPN a la red del hospital | RF-11; RNF-03; D-09; P-04/P-12 |
| UI-D04 | Recetas | Listado de recetas definitivas, indicaciones de medicamentos, vista imprimible siempre disponible y estado del envío por correo (pendiente, enviado, fallido con reintento o sin correo registrado); requiere acceso por VPN a la red del hospital | RF-12; RNF-03; D-09; D-25; D-31; RN-46; P-25 |
| UI-D05 | Mi perfil | Datos sensibles de consulta, incluido el identificador institucional de solo lectura, y jornada | RN-12/13; RN-43; D-27 |
| UI-D06 | Solicitudes de cancelación | Solicitar y seguir respuesta de recepción | RF-09; RN-08 |
| UI-D07 | Servicios de mis consultas | Servicios solicitados y realizados por consulta con sus estados de solicitud, pago y realización; marcar un servicio que el doctor realizó personalmente como en curso o realizado con inicio, término, ubicación y resultado; correcciones mientras la consulta está abierta, correcciones agregadas después; otros ejecutores pendientes de P-21; requiere acceso por VPN a la red del hospital | RF-22; D-26; RN-39; PRN-17; P-21; vista propuesta |
| UI-R01 | Inicio recepción | Agenda de hoy y solicitudes de cancelación | RF-08/09 |
| UI-R02 | Agenda general | Filtros por doctor, especialidad, consultorio y fecha; alta y detalle de cita; servicios programados y reservas de solo servicios mostrados por fecha y consultorio sin indicación clínica | RF-05/08/09; RF-21/RF-22; D-26; P-24 |
| UI-R03 | Pacientes | Búsqueda, registro, ficha administrativa y citas | RF-02/08; RN-14 |
| UI-R04 | Personal | Altas/consulta de doctores, recepcionistas y cajeros; desactivar una cuenta de cajero con un diálogo de confirmación que exige un motivo (D-28); estado mostrado como activo o inactivo; el identificador institucional se genera al guardar, se muestra de solo lectura y nunca es editable; sin acción de crear, desactivar o reactivar administradores, sin reactivación y sin campo de rol; sin ventas, tickets ni datos clínicos; jornadas según permisos acordados | RF-03/04; RN-11/15; RN-42/RN-43/RN-44; D-27; D-28; P-02 |
| UI-R05 | Cancelaciones | Solicitudes del doctor, aprobación y cancelación por paciente | RF-09; RN-07/08 |
| UI-K01 | Inicio cajero | Lista de órdenes de pago en el hospital sin pagar provenientes de consultas, distinguiendo las órdenes con líneas obligatorias de servicios realizados; ventas de medicamentos y servicios adicionales; incidencias de pago de servicios registradas al fin de la visita; resumen propuesto del día; sin pagos de consultas | RF-14/RF-19/RF-22; D-04; D-25; D-26; RN-31/RN-32 |
| UI-K02 | Retirada: pagos de citas en caja | Identificador histórico conservado; fuera de navegación y permisos; reemplazo en línea UI-P07 | D-04; RF-07 |
| UI-K03 | Venta | Parte de una orden pendiente en el hospital (por folio o nombre del paciente) o desde cero para un paciente registrado o un cliente ocasional con nombre; las líneas obligatorias de servicios realizados no pueden retirarse, las líneas opcionales de medicamentos sí; servicios prepagados mostrados como pagados y no cobrables; aviso de verificación de receta antes de la realización cuando un servicio suministra un medicamento de receta; artículos, cantidades, precios, total, cobro, ticket; sin diagnóstico, hallazgos, indicaciones de dosis ni historial médico | RF-14/RF-19; RN-16/22; RN-30/RN-31/RN-32/RN-33/RN-34/RN-36; D-25; D-26; P-08 |
| UI-K04 | Tickets | Consultar y volver a obtener comprobantes | RF-14; reimpresión propuesta |
| UI-K05 | Retirada: reembolsos de consultas en caja | Identificador histórico conservado; fuera de navegación y permisos; seguimiento en línea UI-P08 | D-04; RF-10 |
| UI-K06 | Existencias | Consulta de medicamentos disponibles, sin contenido clínico | RF-13; permisos propuestos P-02 |
| UI-A01 | Inicio administrador | Resumen administrativo; métricas a validar | Propuesta; RF-08/13/15 |
| UI-A02 | Usuarios y empleados | Cuentas, perfiles, accesos, identificadores institucionales (solo lectura), desactivación y reactivación con su rastro de bitácora, incluidas las cuentas de cajero que recepción también puede registrar y desactivar (D-28); permisos restantes por resolver | RF-03; RN-15; RN-43/RN-44; D-27; D-28; P-02 |
| UI-A03 | Catálogos | Especialidades/costos, consultorios y jornadas según P-02 | RF-04 |
| UI-A04 | Farmacia | Medicamentos, precios, inventario y entradas propuestas | RF-13; P-02/P-08 |
| UI-A05 | Servicios | Catálogo y precios de servicios extras | RF-14; RN-18; P-02 |
| UI-A06 | Bitácoras | Filtros y consulta de movimientos; sin editar/borrar ni abrir contenido clínico por defecto | RF-15; RN-17; P-12 |
| UI-A07 | Catálogo de servicios, incidencias y revisión de servicios personalizados | Mantener nombres, descripciones, activación, precios, disponibilidad en línea, relaciones con especialidades, banderas de programación y de pago previo, y el precio fijo de `Servicio personalizado`; revisar incidencias de pago de servicios y descripciones repetidas de servicios personalizados para promoverlas; sin contenido clínico | RF-23/RF-22; D-26; RN-32/RN-37/RN-38; P-02/P-23; vista propuesta |

No dar al administrador todos los accesos por defecto: su matriz detallada se debe acordar. En este inventario sus funciones ampliadas son propuestas.

## Relaciones entre perfiles

- **Cita:** paciente o recepción agenda → comprobante/línea de captura/plazo → paciente paga en línea → sistema verifica pago → doctor consulta agenda y atiende.
- **Vencimiento:** cita sin confirmación dentro del plazo → cancelación por falta de pago → disponibilidad liberada. El proceso automático real se diseña después.
- **Cancelación por doctor:** doctor solicita en línea → recepción resuelve en línea → si aprueba, cita cancelada con derecho a reembolso del 100% → procesamiento en línea y resultado verificado; sin intervención de caja.
- **Cancelación por paciente:** paciente o recepción cancela en línea → cálculo conforme a política → procesamiento de reembolso en línea y resultado verificado, cuando corresponda.
- **Consulta y servicios (D-25, D-26, D-30, D-31):** doctor verifica la identidad → el sistema inicia o reanuda la consulta en progreso → los campos clínicos, las entradas para la receta y los servicios seleccionados se autoguardan con estado visible y control de revisión → el doctor cierra explícitamente solo después de un guardado correcto → una transacción crea la receta definitiva, la orden de servicios y la orden de pago en el hospital, pone en cola el correo de la receta, marca la cita como Atendida y escribe el historial → el sistema envía el PDF después de confirmar la transacción y registra el resultado de entrega → paciente paga en caja durante la visita los servicios obligatorios y los medicamentos elegidos → cajero emite el ticket; el costo de la consulta se prepagó en línea; un servicio realizado sin pagar se vuelve incidencia.
- **Servicios en línea (D-26):** paciente agrega servicios al agendar, o reserva solo servicios → línea de captura con el total combinado → el pago verificado marca los servicios como prepagados → el servicio se realiza en el hospital en su fecha → realización registrada con quien lo realizó y horas; los servicios prepagados nunca se cobran en caja.
- **Venta:** cajero parte de una orden de pago pendiente o selecciona medicamento/servicio para un cliente ocasional → registra cobro y ticket → inventario se actualiza según reglas por validar.
- **Administración:** mantiene los catálogos y cuentas que consumen los demás perfiles, según permisos aún por acordar.

El canal de prepago en línea está confirmado (D-04). No exigir visita a caja para pagar/cancelar/reembolsar consultas ni afirmar una integración real mientras P-01 siga pendiente. La aprobación de doctores por recepción se conserva en el flujo en línea.

## Estados a explorar

| Área | Estados y variantes |
| --- | --- |
| Cuentas de personal | Cajero registrado con su identificador emitido; confirmación de desactivación de cajero con motivo obligatorio; cajero ya inactivo; cajero desactivado con historial de ventas (solo lectura, nunca eliminado); acción no disponible para cuentas de administrador; solicitud rechazada por el servidor (D-28) |
| Común | Cargando, vacío, error, sesión vencida, acceso denegado por rol/VPN; inicio de sesión: formato de correo inválido, formato de identificador institucional inválido, credenciales inválidas, cuenta inactiva, rol no autorizado, acceso por VPN requerido, falla de autenticación genérica |
| Agenda | Con citas, sin citas, sin horarios, horario tomado durante confirmación, fecha inválida |
| Paciente | Sin próxima cita, pendiente de pago, pagada, vencida, cancelada, atendida, no acudió; servicios solicitados, pendientes de pago, pagados o prepagados, programados, realizados, cancelados, fallidos; reserva de solo servicios pendiente de pago o pagada (política abierta, P-22) |
| Cancelación | Devolución de 100/50/0%; solicitud del doctor pendiente/aprobada/rechazada, como propuesta |
| Caja | Venta/ticket no encontrado, venta ya cobrada, venta sin artículos, existencias insuficientes; orden pendiente no encontrada, ya pagada, vencida o cancelada; línea obligatoria de servicio realizado (no se puede retirar), línea opcional de medicamento retirada, servicio prepagado (no cobrable), receta requerida antes de la realización, incidencia de impago tras la realización; sin acciones de pago/reembolso de consultas |
| Pago/reembolso de consulta en línea | Línea de captura inválida o vencida, pendiente de verificación, notificación duplicada/tardía, pago fallido, reembolso pendiente/en proceso/completado/fallido; conciliación detallada en P-01/P-05/P-07 |
| Doctor | Paciente sin antecedentes, alergia registrada, receta nueva y receta existente; identidad no confirmada; consulta guardando, guardada, fallida, reanudada o en conflicto con una pestaña más reciente; advertencia al salir sin guardar; cierre bloqueado por revisión no guardada o campo obligatorio faltante; correo de receta pendiente, enviado o fallido con reintento; catálogo de la especialidad vacío, servicio inactivo, `Servicio personalizado` sin descripción o motivo, servicio solicitado frente a realizado, corrección tras la realización, resumen de orden sin nada que pagar |

Los estados de error que se presentan son escenarios de diseño; deben vincularse con criterios de aceptación antes de implementar. No crear nuevos estados de cita sin actualizar su especificación.

La dirección visual, el prompt para Claude Design, la lista de aceptación y el registro de lo realmente producido viven en el [brief del mapa de navegación por rol](briefs/role-navigation-map.md); cuando el diseño regrese, sus decisiones se incorporan aquí y en los documentos propietarios antes de encargar cualquier implementación.
