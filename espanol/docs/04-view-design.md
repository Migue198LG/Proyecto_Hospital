# Mapa de vistas y acuerdos de diseño

Estado: borrador v0.2, 2026-10-17. Objetivo confirmado D-06: explorar el mapa general de los cinco roles. Este documento es propietario de los identificadores `UI-*` y de los acuerdos que todo boceto debe conservar; el encargo de diseño para Claude Design es el [brief del mapa de navegación por rol](briefs/role-navigation-map.md). Bocetos pendientes.

## Acuerdos que el boceto debe conservar

- Todo es web. Paciente: móvil y computadora. Doctor: computadora/tableta. Recepción, caja y administración: web enfocada en computadora.
- Las funciones de recepción, caja y administrador requieren acceso por VPN a la red privada del hospital. La misma restricción aplica a las vistas de consulta, historial médico y recetas del doctor (UI-D02/UI-D03/UI-D04; D-09). Sin VPN, mostrar el estado de acceso denegado sin datos del paciente ni contenido clínico. El prototipo solo representa el comportamiento; la política para otras vistas del doctor sigue en P-10.
- Recepción gestiona agenda y aprobaciones de cancelación en línea. El prepago de consultas por línea de captura, cancelaciones y reembolsos se gestionan en línea sin intervención del cajero (D-04). Caja cobra únicamente medicamentos y servicios adicionales. Cancelar no significa que el reembolso ya se haya ejecutado.
- Recepción no tiene recetas, historial médico ni acciones de cobro.
- Doctor no se registra solo ni edita nombre, CURP, cédula, número de empleado o especialidad. Solicita cancelación para aprobación de recepción.
- No hay botón Reagendar. Cancelar y solicitar una nueva cita son operaciones distintas.
- Agendamiento: especialidad/costo → doctor → fecha → horario → revisión → comprobante con línea de captura para prepago en línea y plazo de 8 horas.
- Fechas desde 48 horas hasta tres meses; horarios disponibles dentro de jornada; sin otra cita pendiente con el mismo doctor.
- El canal en línea de consultas está confirmado; proveedor, mecanismo de verificación e integración real o simulada siguen pendientes (P-01/P-05/P-07), al igual que permisos detallados de administrador y reglas de inventario. No convertir un control visual en una decisión de negocio.

## Navegación propuesta

| Perfil | Menú principal | Vista de entrada |
| --- | --- | --- |
| Paciente | Inicio, Agendar, Mis citas, Mis datos | Próxima cita y plazo de pago, si aplica |
| Doctor | Agenda, Consultas, Recetas, Solicitudes, Mi perfil | Agenda del día |
| Recepcionista | Inicio, Agenda, Pacientes, Personal, Cancelaciones | Citas y solicitudes pendientes |
| Cajero | Inicio, Ventas, Tickets, Existencias | Ventas de medicamentos y servicios adicionales |
| Administrador | Inicio, Usuarios, Catálogos, Farmacia, Servicios, Bitácoras | Resumen administrativo propuesto |

La ubicación de funciones en menús es propuesta. Los permisos de altas administrativas compartidas deben resolverse en P-02.

## Inventario de vistas y trazabilidad

Los IDs se conservan aunque cambien los nombres. Una vista puede implementarse como página, pestaña o diálogo; esa decisión se valida con el boceto.

| ID | Vista | Contenido y acción principal | Referencias |
| --- | --- | --- | --- |
| UI-C01 | Login | Credenciales, entrada por cuenta, enlace de registro de paciente | RF-01 |
| UI-C02 | Registro de paciente | Datos personales y acceso; campos pendientes | RF-02; P-09 |
| UI-C03 | Acceso interno no disponible | Explicar restricción de VPN y permitir reintentar; representar también sesión vencida | RNF-03; P-10 |
| UI-P01 | Inicio paciente | Próxima cita, estado, plazo de pago y acceso a agendar | RF-06/08 |
| UI-P02 | Mis datos | Consulta de ficha personal; edición solo si se acuerda | RF-02; P-09 |
| UI-P03 | Agendar cita | Pasos de especialidad, doctor, fecha, horario y revisión | RF-05; RN-01/02/03/04 |
| UI-P04 | Comprobante | Folio, datos de cita, línea de captura, plazo e instrucciones de prepago en línea; sin paso por caja | RF-06; D-04; P-01 |
| UI-P05 | Mis citas y detalle | Filtros de fecha/estado, comprobante, cancelación, historial y enlace a la orden de pago pendiente de una cita atendida (UI-P09) | RF-08/09; D-25 |
| UI-P06 | Confirmar cancelación | Política aplicable y devolución estimada antes de aceptar en línea; enlace al seguimiento del reembolso | RF-09/10; RN-07; D-04 |
| UI-P07 | Pago de consulta en línea | Línea de captura, importe, plazo, instrucciones de pago y estado verificado; integración aún no seleccionada | RF-07; D-04; P-01/P-05 |
| UI-P08 | Seguimiento de reembolso de consulta en línea | Derecho al reembolso, procesamiento, ejecución verificada o falla; sin visita a caja | RF-10; D-04; P-07 |
| UI-P09 | Orden de pago pendiente | Folio, artículos, cantidades, precios, total, vigencia y estado de la orden emitida en la consulta, también impresa en la consulta; solo nombres de artículos, sin contenido clínico | RF-19; D-25; RN-30/RN-31; P-18/P-19; vista propuesta |
| UI-D01 | Agenda doctor | Día/semana, pacientes, horarios y consultorios | RF-08 |
| UI-D02 | Consulta | Panel de identidad con el nombre del paciente y los datos pertinentes de la cita y del historial médico; hallazgos, peso, estatura, diagnóstico, tratamiento y observaciones; receta con medicamentos e indicaciones; selección de servicios adicionales del catálogo general y del catálogo de la especialidad (entradas candidatas etiquetadas como propuestas) con el resumen de la orden de servicios y de la orden de pago pendiente emitidas al cierre; resultado de atención; requiere acceso por VPN a la red del hospital | RF-11/RF-12/RF-19; RNF-03; D-09; D-25; RN-29/RN-30; PRN-15/PRN-16; P-06/P-18/P-19 |
| UI-D03 | Historial médico | Alergias, sangre, antecedentes, peso, estatura y consultas; requiere acceso por VPN a la red del hospital | RF-11; RNF-03; D-09; P-04/P-12 |
| UI-D04 | Recetas | Listado, emisión con medicamentos e indicaciones médicas, y vista imprimible; requiere acceso por VPN a la red del hospital | RF-12; RNF-03; D-09; D-25 |
| UI-D05 | Mi perfil | Datos sensibles de consulta y jornada | RN-12/13 |
| UI-D06 | Solicitudes de cancelación | Solicitar y seguir respuesta de recepción | RF-09; RN-08 |
| UI-R01 | Inicio recepción | Agenda de hoy y solicitudes de cancelación | RF-08/09 |
| UI-R02 | Agenda general | Filtros por doctor, especialidad, consultorio y fecha; alta y detalle de cita | RF-05/08/09 |
| UI-R03 | Pacientes | Búsqueda, registro, ficha administrativa y citas | RF-02/08; RN-14 |
| UI-R04 | Personal | Altas/consulta de doctores y recepcionistas; jornadas según permisos acordados | RF-03/04; RN-11/15; P-02 |
| UI-R05 | Cancelaciones | Solicitudes del doctor, aprobación y cancelación por paciente | RF-09; RN-07/08 |
| UI-K01 | Inicio cajero | Lista de órdenes de pago pendientes provenientes de consultas, ventas de medicamentos/servicios adicionales y resumen propuesto del día; sin pagos de consultas | RF-14/RF-19; D-04; D-25; RN-31 |
| UI-K02 | Retirada: pagos de citas en caja | Identificador histórico conservado; fuera de navegación y permisos; reemplazo en línea UI-P07 | D-04; RF-07 |
| UI-K03 | Venta | Parte de una orden de pago pendiente (por folio o nombre del paciente) o desde cero para un cliente ocasional; artículos, cantidades, precios, total y cobro; líneas opcionales de medicamentos que pueden retirarse a petición del paciente; sin diagnóstico, hallazgos, indicaciones de la receta ni historial médico | RF-14/RF-19; RN-16/22; RN-30/RN-31; D-25; P-18/P-19 |
| UI-K04 | Tickets | Consultar y volver a obtener comprobantes | RF-14; reimpresión propuesta |
| UI-K05 | Retirada: reembolsos de consultas en caja | Identificador histórico conservado; fuera de navegación y permisos; seguimiento en línea UI-P08 | D-04; RF-10 |
| UI-K06 | Existencias | Consulta de medicamentos disponibles, sin contenido clínico | RF-13; permisos propuestos P-02 |
| UI-A01 | Inicio administrador | Resumen administrativo; métricas a validar | Propuesta; RF-08/13/15 |
| UI-A02 | Usuarios y empleados | Cuentas, perfiles y accesos; permisos por resolver | RF-03; P-02 |
| UI-A03 | Catálogos | Especialidades/costos, consultorios y jornadas según P-02 | RF-04 |
| UI-A04 | Farmacia | Medicamentos, precios, inventario y entradas propuestas | RF-13; P-02/P-08 |
| UI-A05 | Servicios | Catálogo y precios de servicios extras | RF-14; RN-18; P-02 |
| UI-A06 | Bitácoras | Filtros y consulta de movimientos; sin editar/borrar ni abrir contenido clínico por defecto | RF-15; RN-17; P-12 |

No dar al administrador todos los accesos por defecto: su matriz detallada se debe acordar. En este inventario sus funciones ampliadas son propuestas.

## Relaciones entre perfiles

- **Cita:** paciente o recepción agenda → comprobante/línea de captura/plazo → paciente paga en línea → sistema verifica pago → doctor consulta agenda y atiende.
- **Vencimiento:** cita sin confirmación dentro del plazo → cancelación por falta de pago → disponibilidad liberada. El proceso automático real se diseña después.
- **Cancelación por doctor:** doctor solicita en línea → recepción resuelve en línea → si aprueba, cita cancelada con derecho a reembolso del 100% → procesamiento en línea y resultado verificado; sin intervención de caja.
- **Cancelación por paciente:** paciente o recepción cancela en línea → cálculo conforme a política → procesamiento de reembolso en línea y resultado verificado, cuando corresponda.
- **Consulta y servicios (D-25):** doctor verifica identidad → registra hallazgos, diagnóstico, tratamiento y receta → indica servicios adicionales → al cierre el sistema emite la orden de servicios y la orden de pago pendiente → paciente paga medicamentos y servicios en caja si los compra (P-18) → cajero emite el ticket; el costo de la consulta se prepagó en línea.
- **Venta:** cajero parte de una orden de pago pendiente o selecciona medicamento/servicio para un cliente ocasional → registra cobro y ticket → inventario se actualiza según reglas por validar.
- **Administración:** mantiene los catálogos y cuentas que consumen los demás perfiles, según permisos aún por acordar.

El canal de prepago en línea está confirmado (D-04). No exigir visita a caja para pagar/cancelar/reembolsar consultas ni afirmar una integración real mientras P-01 siga pendiente. La aprobación de doctores por recepción se conserva en el flujo en línea.

## Estados a explorar

| Área | Estados y variantes |
| --- | --- |
| Común | Cargando, vacío, error, sesión vencida, acceso denegado por rol/VPN |
| Agenda | Con citas, sin citas, sin horarios, horario tomado durante confirmación, fecha inválida |
| Paciente | Sin próxima cita, pendiente de pago, pagada, vencida, cancelada, atendida, no acudió |
| Cancelación | Devolución de 100/50/0%; solicitud del doctor pendiente/aprobada/rechazada, como propuesta |
| Caja | Venta/ticket no encontrado, venta ya cobrada, venta sin artículos, existencias insuficientes; orden pendiente no encontrada, ya pagada, vencida o cancelada; línea opcional retirada a petición del paciente (P-18); sin acciones de pago/reembolso de consultas |
| Pago/reembolso de consulta en línea | Línea de captura inválida o vencida, pendiente de verificación, notificación duplicada/tardía, pago fallido, reembolso pendiente/en proceso/completado/fallido; conciliación detallada en P-01/P-05/P-07 |
| Doctor | Paciente sin antecedentes, alergia registrada, receta nueva y receta existente; identidad no confirmada, catálogo de la especialidad sin candidatos, servicio inactivo, resumen de orden sin nada que pagar |

Los estados de error que se presentan son escenarios de diseño; deben vincularse con criterios de aceptación antes de implementar. No crear nuevos estados de cita sin actualizar su especificación.

La dirección visual, el prompt para Claude Design, la lista de aceptación y el registro de lo realmente producido viven en el [brief del mapa de navegación por rol](briefs/role-navigation-map.md); cuando el diseño regrese, sus decisiones se incorporan aquí y en los documentos propietarios antes de encargar cualquier implementación.
