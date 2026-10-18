# Contexto y decisiones

Estado: borrador v0.1, 2026-10-12. Nombre provisional: Sistema hospitalario.

## Fuentes y estatus

| Clave | Fuente | Uso |
| --- | --- | --- |
| S1 | `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, cinco páginas | Funciones, reglas, datos y permisos académicos |
| S2 | `contexto/Rúbrica_Eval_Proyecto_1P.pdf` | Entregables de primera evaluación |
| S3 | `contexto/Rúbrica_Eval_Proyecto_2P.pdf` | Entregables de segunda evaluación |
| EQUIPO | Conversación con el equipo del 2026-10-12 | Decisiones explícitas de alcance y forma de trabajo |

**Confirmado:** proviene de una instrucción explícita del equipo. **Fuente:** requerido por un PDF. **Propuesto:** recomendación todavía revisable. **Pendiente:** información sin decidir. Todo el paquete está en borrador; la extracción de un requisito no equivale a la aprobación de su redacción final.

## Decisiones confirmadas

| ID | Decisión | Origen |
| --- | --- | --- |
| D-01 | Cinco roles: paciente, doctor, recepcionista, administrador y cajero | EQUIPO |
| D-02 | Todas las interfaces serán web; se descarta la aplicación de escritorio | EQUIPO |
| D-03 | Las funciones de recepcionista, administrador y cajero están restringidas a la red privada del hospital mediante VPN | EQUIPO; alcance de red aclarado por el usuario, 2026-10-16 |
| D-04 | El cajero cobra únicamente medicamentos y servicios adicionales del hospital. Las consultas se pagan por anticipado en línea mediante línea de captura; sus pagos, cancelaciones y reembolsos se gestionan en línea, fuera del flujo de caja. Recepción no cobra | EQUIPO; aclaración explícita del usuario, 2026-10-16 |
| D-05 | Desarrollo guiado por especificaciones, usando Codex y Claude | EQUIPO |
| D-06 | Primer trabajo de Claude Design: mapa general de los cinco roles | EQUIPO |
| D-07 | Claude Code y Codex comparten las skills del proyecto; las actualizaciones de las skills del proyecto de Claude también deben estar disponibles para Codex | Instrucción explícita del usuario, 2026-10-15 |
| D-08 | Usar nombres de documentos Markdown en inglés en ambas versiones de idioma; la documentación principal está en inglés con espejos en español. El documento 06 extrae el contenido de las fuentes pertinente al proyecto; los PDFs originales conservan sus nombres | Instrucción explícita del usuario, 2026-10-16; conservar los PDFs sigue las instrucciones del proyecto |
| D-09 | El doctor debe usar el mismo acceso por VPN a la red del hospital para las funciones de consultorio: atención, datos del paciente/clínicos, historial médico, diagnósticos, tratamientos y recetas | Instrucción explícita del usuario, 2026-10-16 |
| D-24 | Adoptar las correcciones de revisión siguientes para la planeación M1 y especificaciones posteriores; las demás propuestas del plan siguen sin aprobarse | El usuario delegó los cambios necesarios de la revisión, 2026-10-16 |
| D-25 | Flujo de consulta con orden de servicios y orden de pago pendiente: el doctor asignado verifica la identidad, registra hallazgos, diagnóstico, tratamiento y receta, y puede indicar servicios adicionales; el sistema emite una orden de servicios y una orden de pago pendiente que el cajero cobra y comprueba con ticket; el costo de la consulta sigue prepagado en línea y el cajero no ve contenido clínico | Instrucción del propietario del proyecto, 2026-10-17 |

Restricción académica: Microsoft SQL Server (S1, p. 1). El lenguaje de programación es libre. La implementación concreta de la VPN sigue pendiente; la decisión de exigirla está confirmada.

## Correcciones de revisión autorizadas (D-24)

Estas correcciones son decisiones documentadas, no controles implementados. Precisan D-04 y el plan revisado sin aprobar todo el stack ni las demás propuestas.

- **Pago:** el vencimiento es `created_at + 8 hours`. Aceptar pago verificado hasta el instante exacto del límite (`now <= deadline`); vencer solo cuando `now > deadline`. Guardar por separado la fecha de pago verificada del proveedor y la fecha de recepción/verificación. Una notificación verificada después del límite pasa a conciliación en línea aunque el proveedor indique pago oportuno; resolver primero el vencimiento y nunca reactivar ni reasignar una cita vencida/cancelada. Devolver un pago verificado que no pueda aplicarse mediante el flujo de reembolso en línea. Si falta evidencia/fecha confiable, conservar el evento para conciliación; nunca inventar la fecha de pago. Proveedor, autenticación, responsable de excepciones y ejecución de reembolsos siguen en P-01/P-07.
- **Acceso clínico:** el acceso amplio del doctor asignado empieza 24 horas antes de una cita pagada y termina al ocurrir primero cierre, cancelación/inasistencia o 24 horas después del inicio programado. La captura clínica empieza como mínimo al inicio programado y comparte ese límite superior. Después, el doctor puede leer su consulta/recetas y agregar una corrección justificada a su propio registro clínico; esto no concede acceso más amplio al expediente. Las citas sin resolver entran a seguimiento de recepción al terminar el turno. No inferir automáticamente atención/inasistencia; recepción coordina una resolución documentada antes de otra reserva con ese doctor según RN-03.
- **Doctor imposibilitado para atender:** recepción puede cancelar excepcionalmente después del inicio una cita aún pagada como estado 5 cuando no se brindó atención ni comenzó una consulta. Registrar motivo, evidencia, actor y fecha; devolver 100% en línea. Las cancelaciones del paciente siguen requiriendo tiempo anterior al inicio. No reescribir resultados finales ni registrar la ausencia del doctor como inasistencia del paciente. Atención interrumpida o resultado final registrado por error siguen requiriendo política separada en P-06. Validar con el profesor esta interpretación de un vacío de la fuente.
- **Menores:** si se adopta el autorregistro exclusivo de adultos, recepción registra al responsable y verifica su contacto; esa persona recibe acceso limitado a la línea de captura y al estado de pago/reembolso de una cita, sin datos clínicos. El acceso vence en un máximo de 24 horas y se puede renovar tras verificar el contacto; la línea de captura no es por sí misma una credencial. Reserva/cancelación permanece en recepción en este modelo. La restricción a adultos y el mecanismo de entrega/verificación siguen en P-09; validar la restricción contra S1 con el profesor.
- **Permisos e historia:** el doctor puede leer sus campos sensibles de perfil pero no editarlos (RN-12). Corregir alergias/padecimientos agrega versiones vinculadas que conservan valores originales, autor, fecha y motivo; la desactivación lógica nunca elimina contenido clínico previo. Recepción no puede leer esas revisiones clínicas.
- **Dinero y ventas:** redondear reembolsos a dos decimales con empates alejándose de cero. Cada medicamento tiene una unidad de venta explícita; existencias y cantidades vendidas usan esa misma unidad. El cajero puede corregir un borrador antes del cobro; las ventas finalizadas no se editan silenciosamente. Los errores posteriores se registran como incidencias para revisión del administrador; el flujo de reversión financiera sigue en P-07 y no debe simularse con un ajuste exclusivo de existencias.
- **Entrega M1:** conservar ER con pata de cuervo y usar símbolos fieles de Yourdon-DeMarco, incluidas dos líneas paralelas para almacenes. Las pruebas iniciales del exportador deben incluir todos sus destinos FK. El PDF final en español es obligatorio. Estas decisiones preparan entregables, no seleccionan el stack de aplicación.

El [plan de ejecución M1](../plans/2026-10-16-m1-execution.md) versionado sustituye las instrucciones locales de ejecución “What's next” de Claude. La primera entrega puede avanzar sin interpretar que ya existe autorización para commit/push.

## Consulta, orden de servicios y orden de pago pendiente (D-25)

Instrucción del propietario del proyecto del 2026-10-17. Es una decisión documentada, no un comportamiento implementado; precisa RF-11, RF-12, RF-14 y RF-19 sin cambiar el alcance del cajero según D-04.

- **Interfaz de consulta:** durante una cita programada y pagada, el doctor asignado abre la consulta mediante la VPN a la red del hospital (D-09) dentro de la ventana clínica (D-24). La interfaz carga el nombre del paciente y los datos pertinentes de la cita y del historial médico para que el doctor verifique la identidad, y después registra hallazgos, diagnóstico, tratamiento y la receta (medicamentos e indicaciones médicas).
- **Servicios adicionales:** en el mismo flujo el doctor puede seleccionar servicios adicionales del catálogo general, cuyas entradas son los ejemplos de la fuente (inyección, vacunación, curación de heridas, análisis de sangre), y del catálogo de su especialidad. El catálogo candidato de hasta tres servicios por especialidad es una propuesta (PRN-15) y debe etiquetarse como tal donde aparezca; ninguno es una oferta aprobada del hospital.
- **Registros:** la receta registra medicamentos e indicaciones; una orden de servicios registra los servicios indicados; el sistema prepara una orden de pago pendiente por consulta con los servicios indicados y los medicamentos recetados que el paciente comprará, con folio de la orden, nombre del paciente, artículos, cantidades, precios y total.
- **Caja:** cobra la orden de pago pendiente por medicamentos y servicios adicionales y emite el ticket de venta final. El costo de la consulta sigue prepagado en línea mediante la línea de captura y nunca forma parte del cobro en caja (D-04; RN-22). El cajero ve solo los datos que la venta necesita y nunca el diagnóstico, el tratamiento, los hallazgos, las indicaciones de la receta ni el historial médico (RN-31). Las ventas a clientes sin cuenta de paciente siguen funcionando sin orden (RN-16).
- **Pendiente:** si los medicamentos recetados entran automáticamente en la orden de pago o solo cuando el paciente decide comprarlos (P-18); vigencia, cancelación, compra parcial, cambios de precio y realización de los servicios (P-19); el catálogo por especialidad y su mantenimiento (P-20). PRN-16 propone valores por defecto para el boceto.

## Acceso a la red del hospital mediante VPN

D-03 y D-09 restringen las operaciones de recepción, administración y caja, y las funciones de consultorio del doctor, a la red privada del hospital mediante una conexión VPN autorizada. Estas funciones protegidas no deben ser accesibles directamente desde Internet público, aunque se tengan credenciales válidas de la aplicación.

Para el doctor, la restricción abarca leer datos del paciente y datos clínicos durante la atención, consultar el historial médico, registrar la consulta, diagnósticos y tratamientos, y emitir o consultar recetas (RF-11/RF-12; UI-D02/UI-D03/UI-D04). Esta decisión no extiende automáticamente la misma restricción a todas las funciones del doctor: la política de red para agenda, perfil y solicitudes de cancelación queda por definir en P-10.

El acceso por VPN complementa la autenticación y autorización por rol de la aplicación; el servidor debe aplicar ambas. Una conexión VPN por sí sola no concede permisos clínicos ni elimina la prohibición de que recepción consulte recetas e historiales médicos. Es un requisito documentado, no un control implementado.

P-10 debe distinguir el acceso a la red del hospital de la presencia física en él: sigue pendiente si la VPN admitirá conexiones originadas fuera de las instalaciones. También están pendientes el proveedor, la topología y el comportamiento ante la pérdida de conexión. D-03/D-09 son decisiones del equipo adicionales a la fuente académica, que no especifica una VPN.

## Alcance

Incluye cuentas y roles, pacientes, doctores y jornadas, empleados, especialidades, consultorios, citas con prepago, cancelaciones, consultas, historial médico, recetas, farmacia, servicios extras, cobros, tickets, devoluciones y bitácoras.

El prepago de consultas en línea mediante línea de captura y la gestión en línea de cancelaciones/reembolsos están confirmados por D-04. El proveedor, el mecanismo de verificación/conciliación y si la demostración académica usa una integración real o una simulación explícitamente identificada siguen pendientes en P-01/P-05/P-07. Estos flujos no involucran al cajero. La cancelación del doctor sigue requiriendo aprobación de recepción mediante la aplicación web (RN-08).

No comprometidos para esta versión: aseguradoras, hospitalización, telemedicina, facturación fiscal, aplicación móvil nativa o escritorio. Son límites propuestos, no prohibiciones académicas.

## Distribución de responsabilidades

| Rol | Responsabilidad | Restricción / estatus |
| --- | --- | --- |
| Paciente | Registro propio; sus datos y citas; agendar y cancelar | S1. Acceso a recetas propias aún por decidir |
| Doctor | Agenda, atención, historial médico, recetas y solicitud de cancelación | S1. Sin autorregistro ni edición de datos sensibles; las funciones de consultorio requieren acceso por VPN a la red del hospital (D-09) |
| Recepcionista | Altas administrativas, agenda y cancelaciones; aprobación de solicitudes del doctor | S1 + D-04. Sin cobros, recetas ni historial médico |
| Cajero | Ventas, cobros y tickets de medicamentos y servicios adicionales | D-04; sin pagos, cancelaciones ni reembolsos de consultas |
| Administrador | Cuentas, roles, catálogos, inventario y consulta de bitácoras | Distribución propuesta; S1 solo explicita su posibilidad de registrar recepcionistas |

S1 permite a recepción registrar doctores y otras recepcionistas. No se elimina ese permiso automáticamente al añadir administrador. Compartir o reasignar esas operaciones debe resolverse en P-02. Como propuesta inicial, cajero y administrador no reciben acceso al contenido clínico por el solo hecho de tener esos roles.

## Decisiones pendientes

| ID | Pregunta | Impacta |
| --- | --- | --- |
| P-01 | El prepago de consultas en línea mediante línea de captura está confirmado (D-04). ¿Qué proveedor emite/verifica la referencia, qué evidencia se conserva y la integración académica será real o simulada? | Integración de pago en línea; los bocetos no deben afirmar una conexión real |
| P-02 | ¿Qué altas/ediciones comparten administración y recepción? ¿Quién administra jornadas, precios e inventario? ¿Un usuario puede tener varios roles? | Matriz definitiva de permisos |
| P-03 | ¿Cuánto dura una consulta y cómo se representa una jornada con descansos? | Disponibilidad, traslapes y agenda |
| P-04 | Siguen abiertos la definición de pendiente y el acceso del paciente a recetas. D-24 adopta acceso clínico acotado y seguimiento de resultados sin resolver; PRN-08 contiene la propuesta de estados pendientes | Agenda y permisos |
| P-05 | D-24 fija origen de ocho horas, límite inclusivo de aceptación, vencimiento estricto y tratamiento de notificaciones tardías. Faltan interpretación de meses calendario y verificación de fechas específica del proveedor | Límites temporales restantes e integración |
| P-06 | D-24 permite cancelación excepcional del doctor después del inicio solo si no comenzó atención. Faltan responsables de atención/inasistencia, atención interrumpida y corrección de resultados finales erróneos | Resolución de resultados; validación de la excepción con el profesor |
| P-07 | Los reembolsos de consultas se gestionan en línea, fuera de caja (D-04). ¿Qué proveedor/proceso los ejecuta, con qué plazos, evidencia, base de cálculo y responsable de excepciones? Por separado, ¿se pueden anular ventas de medicamentos/servicios? | Reembolsos de consultas en línea; política separada de ventas |
| P-08 | ¿Una venta de medicamento exige receta? ¿Se controlan lotes/caducidad y unidades? ¿Cómo se registran existencias iniciales? | Farmacia; S1 no establece estas reglas |
| P-09 | Siguen abiertos nombre, identidad visual, campos obligatorios y autorregistro solo de adultos. D-24 exige acceso financiero limitado del responsable si se adopta el modelo de menores gestionado por recepción; elegir entrega verificada | Identidad, menores y acceso a pagos |
| P-10 | Stack, despliegue, proveedor/topología de VPN, si se permiten conexiones VPN desde fuera de las instalaciones del hospital, política de red para las funciones no clínicas del doctor, cierre de sesión y comportamiento si se pierde VPN durante una operación | Diseño técnico y acceso a la red del hospital; D-03/D-09 definen las funciones protegidas |
| P-11 | ¿Cómo se reservan consultorios y se impiden traslapes entre doctores que comparten uno? | Agenda; regla adicional propuesta |
| P-12 | ¿Qué acciones clínicas requieren corrección posterior y cómo se conserva su historial? ¿Quién puede consultar cada bitácora? | Historial, recetas y auditoría |
| P-18 | ¿Los medicamentos recetados entran automáticamente en la orden de pago pendiente o solo cuando el paciente decide comprarlos en el hospital? | RF-19; artículos opcionales de la orden; UI-D02/UI-K03; PRN-16 propone artículos opcionales |
| P-19 | Ciclo de vida de la orden de servicios y de la orden de pago: vigencia y vencimiento, cancelación, compra parcial, cambios de precio antes del cobro, quién realiza el servicio y cuándo, y si un servicio de especialidad exige la indicación del doctor o también se vende a clientes ocasionales | RF-14/RF-19; RN-16; PRN-16 propone valores por defecto |
| P-20 | Catálogo de servicios por especialidad: qué servicios ofrece cada especialidad (los candidatos de PRN-15 son propuestas), cuáles son generales, sus precios y quién mantiene la relación | Catálogos; permisos del administrador P-02 |

Los bocetos pueden representar los pendientes como alternativas explícitas; una opción visual no los resuelve por sí sola. Definir P-01/P-02/P-03 antes de concretar los flujos operativos correspondientes.

Las respuestas propuestas a P-03/P-04/P-05/P-06/P-09/P-11/P-12 están registradas como PRN-07–PRN-14 en `03-business-rules.md` y como propuestas identificadas en el modelo; las preguntas al profesor están como IQ-* en `09-roadmap.md`. Solo están confirmadas las correcciones adoptadas explícitamente en D-24; las demás propuestas siguen pendientes. PRN-15 y PRN-16 proponen el catálogo de servicios y el ciclo de vida de las órdenes para D-25; sus pendientes son P-18, P-19 y P-20.

## Próximo ciclo

1. Revisar problemática, RF/RNF y reglas con el equipo.
2. Elaborar el mapa general y navegación de cinco roles en Claude Design.
3. Registrar lo aprendido del boceto; resolver los pendientes que afecten al siguiente flujo.
4. Especificar el agendamiento y su pago; después elaborar modelo de datos y diseño técnico.
