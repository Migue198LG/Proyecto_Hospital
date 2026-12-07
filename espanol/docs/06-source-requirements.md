# Requisitos del proyecto extraídos de las fuentes originales

Estado: extracción de fuentes para planear el proyecto, 2026-10-16. Este documento conserva los requisitos, reglas, datos, ejemplos y criterios de evaluación del proyecto contenidos en los tres PDFs. Se omiten encabezados institucionales, logotipos y pies de página repetidos. La redacción y las etiquetas de campos se presentan de forma legible; no es una transcripción literal ni una propuesta de esquema de base de datos.

Estos son requisitos de las fuentes académicas. Las decisiones posteriores del equipo y las interpretaciones pendientes se registran por separado en [contexto y decisiones](00-context.md). Consultar [requerimientos](02-requirements.md) y [reglas de negocio](03-business-rules.md) para los identificadores RF/RNF/RN existentes; este documento no los sustituye ni renumera.

## Fuentes

| Clave | Documento original | Cobertura |
| --- | --- | --- |
| S1 | [Especificaciones del proyecto](../../contexto/ESPECIFICACIONES%20PROYECTO%20FINAL%20BASES%20DE%20DATOS%2026-2.pdf) | Alcance, funciones, datos y permisos del proyecto; cinco páginas físicas |
| S2 | [Rúbrica de la primera evaluación](../../contexto/Ru%CC%81brica_Eval_Proyecto_1P.pdf) | Entregables y ponderaciones de la primera entrega; una página |
| S3 | [Rúbrica de la segunda evaluación](../../contexto/Ru%CC%81brica_Eval_Proyecto_2P.pdf) | Entregables y ponderaciones de la segunda entrega; una página |

## Objetivo y requisitos generales

Fuente: S1, p. 1. Requisitos relacionados: RF-01 y RNF-01.

- Desarrollar un sistema gestor de base de datos que gestione citas de un hospital, farmacia, servicios, recetas y consultorios.
- Los equipos pueden tener como máximo cuatro alumnos.
- El lenguaje de programación es libre.
- El manejador de base de datos debe ser Microsoft SQL Server.
- El sistema debe incluir un módulo de inicio de sesión.
- La fuente exige al menos tres perfiles: doctor, paciente y recepcionista. Los perfiles de cajero o farmacéutico son opcionales en la fuente.

Entidades mínimas a desarrollar (S1, p. 2): empleados, doctores, pacientes, citas, consultorios, especialidades, recetas, farmacia/medicamentos, bitácora, pago y servicios.

## Agendamiento de citas y pago

Fuente: S1, pp. 1–2. Requisitos relacionados: RF-05/RF-06/RF-07; reglas RN-01 a RN-06 y RN-09.

- Las citas deben agendarse con al menos 48 horas y como máximo tres meses de anticipación. No se permiten citas para el mismo día ni fechas pasadas.
- No se puede agendar con un doctor que ya esté ocupado en esa fecha y horario.
- Un paciente no puede agendar otra cita con el mismo doctor mientras tenga una cita pendiente con él.
- Las citas deben estar dentro de la jornada laboral del doctor.
- Las citas no se pueden reagendar. Se deben cancelar y solicitar una nueva.
- Al agendar, se conceden ocho horas al paciente para confirmar el pago.
- La cancelación por falta de pago libera el horario de la cita.

Los siete estados de cita incluidos en la fuente son:

1. Agendada pendiente de pago.
2. Pagada pendiente por atender.
3. Cancelada por falta de pago (se libera el horario).
4. Cancelada por el paciente (aplica la política de cancelación).
5. Cancelada por el doctor (devolución del 100%).
6. Atendida.
7. No acudió.

## Cancelaciones y devoluciones

Fuente: S1, pp. 1–3 y 5. Requisitos relacionados: RF-09/RF-10; reglas RN-07/RN-08.

La política de cancelación del paciente se expresa en la fuente de la siguiente manera:

| Anticipación indicada en la fuente | Devolución del pago |
| --- | --- |
| 48 horas | 100% |
| 24 horas | 50% |
| Menos de 24 horas | 0% |

Los pacientes pueden cancelar sus citas conforme a esta política. Los doctores requieren la aprobación previa de recepción para cancelar una cita, y las cancelaciones del doctor reciben una devolución del 100%. Recepción puede cancelar citas por parte del paciente o del doctor.

Nota para la planeación: la fuente no define explícitamente intervalos de tiempo completos, cancelaciones después del inicio de la cita, la base para calcular la devolución ni cómo se entrega. D-75 (2026-11-27) confirma la interpretación de intervalos en RN-07 y que un paciente no puede cancelar en el inicio ni después; el resto de P-06 y P-07 siguen abiertas.

## Funciones del paciente y flujo de agendamiento

Fuente: S1, pp. 2–3. Requisitos relacionados: RF-02/RF-05/RF-06/RF-08/RF-09; reglas RN-10/RN-18/RN-19.

Los pacientes pueden registrarse, consultar sus datos personales, consultar su historial de citas y cancelar sus citas. La lista debe mostrar todas las citas que haya realizado el paciente, con todos sus datos y estado actual, permitir la cancelación y filtrar por fecha(s) o estado.

La interfaz de ejemplo para pacientes tiene secciones de datos personales, citas agendadas y agendamiento de una nueva cita. Su secuencia de agendamiento es:

1. Seleccionar una especialidad. El costo de la consulta depende de la especialidad y debe haber al menos diez especialidades.
2. Seleccionar un doctor. Debe haber al menos cuatro doctores por especialidad.
3. Seleccionar una fecha, mostrando únicamente las fechas disponibles.
4. Seleccionar un horario, mostrando únicamente los horarios disponibles.
5. Si la operación tiene éxito, generar un comprobante de cita y una línea de pago. Si falla, mostrar los errores mediante un mensaje y reiniciar el flujo.

Las especialidades enumeradas son cardiología, dermatología, ginecología, medicina general, nefrología, nutriología, oftalmología, oncología, ortopedia y pediatría.

El comprobante de cita incluye:

- Folio de la cita.
- Nombre del paciente.
- Fecha y horario.
- Consultorio.
- Especialidad y doctor.
- Línea de pago.
- Una leyenda con el plazo de ocho horas para pagar.
- Una leyenda con la política de cancelación.

## Funciones del doctor y datos clínicos

Fuente: S1, p. 3. Requisitos relacionados: RF-03/RF-04/RF-08/RF-11/RF-12; reglas RN-11/RN-12/RN-13.

La interfaz de ejemplo para doctores incluye datos del doctor, recetas, datos del paciente, citas e historial médico del paciente.

- Los doctores no pueden registrarse por sí mismos; recepción los registra.
- Los doctores no pueden editar su número de empleado, cédula profesional, CURP, nombre ni especialidad.
- Los doctores solo pueden cancelar una cita con la aprobación previa de una recepcionista.
- Un doctor solo puede ejercer una especialidad a la vez.
- Cada doctor tiene una jornada laboral; no se pueden agendar citas fuera de ella.

| Documento | Campos enumerados en la fuente |
| --- | --- |
| Receta | Folio de receta, fecha, nombre del doctor, cédula profesional, nombre del paciente, edad, diagnóstico, medicamento(s), tratamiento(s), observaciones |
| Historial médico del paciente | Identificador del historial médico, identificador del paciente, nombre del paciente, alergias, tipo de sangre, padecimientos previos, peso, estatura |

## Recepción, farmacia, servicios y ventas

Fuente: S1, pp. 3–5. Requisitos relacionados: RF-03/RF-04/RF-09/RF-13/RF-14; reglas RN-14/RN-15/RN-16/RN-18.

La interfaz de ejemplo de recepción incluye recepcionistas, doctores, especialidades, consultorios, pacientes, citas, servicios adicionales, farmacia/inventario de medicamentos, cobros/tickets y las dos bitácoras descritas más adelante.

- Una recepcionista puede ser registrada por otra recepcionista o por un administrador.
- Recepción puede registrar y consultar recepcionistas, doctores y pacientes.
- Recepción no puede consultar recetas médicas ni el historial médico de un paciente.
- Recepción puede cancelar citas por parte del paciente o del doctor.
- La fuente permite que una recepcionista cobre medicamentos y servicios, o que se cree un perfil específico para esa actividad. La reasignación posterior del equipo se indica más adelante.
- Los servicios adicionales deben ser distintos de las consultas y los medicamentos. Se requieren al menos tres. Ejemplos: inyección, vacuna, curación y estudio de sangre.
- La sección de farmacia abarca el inventario de medicamentos.
- La sección de cobros/tickets suma los importes de servicios y medicamentos, según corresponda.
- Un cliente no necesita estar registrado como paciente del hospital para comprar un servicio o medicamento.

## Bitácoras y permisos

Fuente: S1, pp. 4–5. Requisito relacionado: RF-15; regla RN-17.

| Bitácora | Campos enumerados en la fuente |
| --- | --- |
| Estado de la cita | Folio de cita, fecha del movimiento, estado de la cita, fecha de la cita, identificador de especialidad, costo, política de cancelación, monto devuelto |
| Historial de citas médico–paciente | Identificador del historial, usuario que realiza el movimiento (paciente/doctor/recepcionista), máquina/IP (opcional), folio de cita, fecha de la cita, hora de la cita, identificador del paciente, folio de receta, identificador del doctor, estado de la consulta (atendida/no asistió), especialidad, consultorio |

Las bitácoras permiten únicamente consulta e inserción. Actualizar y eliminar registros está prohibido para todos los usuarios. Incluir un folio de receta en una bitácora no anula la prohibición de que recepción consulte las recetas. La fuente imprime el estado de la consulta de esta bitácora como «Atendida / No aumentará»; este documento lee el segundo valor como inasistencia («No acudió»), el único valor consistente con el estado 7 de la cita, y la revisión del compañero del 2026-10-17 llegó a la misma lectura de forma independiente (IQ-10).

## Entregables de la primera evaluación

Fuente: S2, p. 1.

| Entregable | Instrucciones de la fuente | Ponderación |
| --- | --- | --- |
| Problemática | Describir la problemática que se pretende resolver | 5% |
| Reglas de negocio | Definir las reglas aplicables al proyecto; solo algunas fueron proporcionadas | 5% |
| Requerimientos funcionales | Sin observación adicional en la rúbrica | 8% |
| Requerimientos no funcionales | Sin observación adicional en la rúbrica | 7% |
| Tres diagramas de contexto | Niveles 0, 1 y 2 | 30% |
| Diagrama entidad–relación | Indicar PK, FK, cardinalidad, atributos multivaluados y compuestos, etc. | 30% |
| Diccionario de datos en tablas de Excel | Incluir llave, campo, tipo de dato, tamaño y si acepta nulos | 15% |
| Total | | 100% |

## Entregables de la segunda evaluación

Fuente: S3, p. 1.

| Entregable | Instrucciones de la fuente | Ponderación |
| --- | --- | --- |
| Diagrama de casos de uso | Documentación | 10% |
| Diagramas de secuencia | Documentación | 10% |
| Modelo relacional normalizado | Documentación | 10% |
| Script de estructura de la base de datos | Adjuntar un script `.sql` | 10% |
| Conexión a la base de datos | Demostrar durante la revisión en clase | 10% |
| Al menos diez registros por tabla, cuando aplique | Insertar antes de la revisión | 5% |
| Cuatro vistas | Documentar y programar en SQL | 7.5% |
| Cuatro funciones | Documentar y programar en SQL | 7.5% |
| Insertar una cita desde la aplicación, con sus validaciones | Desde una aplicación o página web | 30% |
| Total | | 100% |

## Expectativas de validación y entrega

Fuente: S1, p. 5.

Conforme se aborden los temas en clase, los alumnos deben desarrollar los entregables indicados en la presentación de bienvenida. Se anunciarán la rúbrica, las ponderaciones y la fecha de cada entrega. Los alumnos deben analizar, diseñar e implementar todas las validaciones necesarias para el funcionamiento correcto del sistema. La fuente no enumera todas las validaciones ni resuelve cada detalle de negocio.

## Decisiones posteriores del equipo y preguntas pendientes

Esta sección es contexto para la planeación, no texto de los PDFs. Consultar [00-context.md](00-context.md) como registro de referencia de decisiones y preguntas.

- D-01 confirma cinco roles: paciente, doctor, recepcionista, cajero y administrador. El carácter opcional del cajero en la fuente no revierte esta decisión.
- D-02 confirma una aplicación completamente web. D-03 restringe a recepcionistas, cajeros y administradores a la red del hospital; son decisiones posteriores del equipo, no requisitos expresados en S1.
- D-03 restringe esas operaciones a la red privada del hospital mediante VPN. D-09 aplica el mismo requisito de acceso a las funciones de consultorio del doctor, incluidos datos del paciente/clínicos, historial médico, diagnósticos, tratamientos y recetas. D-41 (2026-10-21) fija el mecanismo: estas funciones operan solo mientras se está conectado físicamente dentro de la red del hospital y nunca mediante acceso remoto ni una VPN de acceso remoto; el diseño de producción sigue pendiente en P-10, y D-122 (2026-11-30) extiende la regla de presencia en sitio a toda función del doctor.
- D-04, aclarada por el usuario el 2026-10-16, limita al cajero a cobros de medicamentos y servicios adicionales; el cajero no cobra el costo de la consulta. El costo total de la consulta se paga por anticipado en línea mediante una línea de captura; los pagos, cancelaciones y reembolsos de consultas se gestionan en línea sin intervención del cajero. Recepción sigue aprobando solicitudes de cancelación del doctor mediante la aplicación web y no cobra. Esta aclaración es una decisión del equipo; la fuente no identifica un proveedor de pagos ni una integración técnica.
- D-28 (2026-10-18), una decisión del equipo autorizada por el usuario, permite a recepción registrar, consultar y desactivar cuentas de cajero, capacidad que el administrador conserva. La fuente no la otorga: S1 p. 5 enumera solo recepcionistas, doctores y pacientes entre las personas que recepción registra y consulta. D-35 (2026-10-21) sustituye su asignación de cuentas de cajero: recepción registra pacientes, doctores, recepcionistas, técnicos y cajeros y desactiva y reactiva pacientes, doctores, cajeros y técnicos; el administrador solo crea y desactiva cuentas de recepcionista (S1 p. 5 también permite a un administrador registrar recepcionistas) y lee todos los datos del hospital excepto las consultas en progreso. D-47 (2026-10-22) agrega la reactivación de cuentas de recepcionista por el administrador; recepción sigue sin desactivarlas ni reactivarlas nunca.
- D-29 (2026-10-18) entrega el rubro de S2 "tres diagramas de contexto, niveles 0, 1 y 2" como cuatro diagramas separados (diagrama de contexto, nivel 0, nivel 1, nivel 2) en notación de Gane y Sarson; la interpretación se valida con el profesor (IQ-01). El 2026-11-07 la profesora fijó en cambio tres diagramas, con el diagrama de contexto como nivel 0 (D-53), lo que responde IQ-01. El texto de la rúbrica anterior no cambia.
- D-30 (2026-10-18), una decisión de flujo del propietario del proyecto no indicada en S1, autoguarda la consulta en progreso en el servidor y exige un cierre atómico explícito antes de crear la receta definitiva y marcar la cita como Atendida. La interfaz no presenta una receta en borrador y el autoguardado no vuelve visible el contenido clínico en progreso para recepción, caja ni administración.
- D-31 (2026-10-18), tampoco indicada en S1, pone en cola el PDF de la receta definitiva para entregarlo al correo registrado del paciente después de cerrar correctamente, cuando existe una dirección. S1 no exige la entrega por correo, así que D-31 sigue identificada como una decisión del propietario del proyecto. Una falla de entrega no reabre la consulta. D-40 (2026-10-21) sustituye el reintento manual del doctor por tres intentos automáticos y muestra al paciente el estado del envío; el proveedor de correo, el manejo de credenciales y la conservación de entregas fallidas siguen en P-25. **Sustituida en parte por D-76 (2026-11-28):** el sistema no envía ningún correo; la receta definitiva y el comprobante de la cita solo se consultan y descargan en PDF en el portal del paciente, P-25 queda cerrada, y el cierre y su carácter definitivo siguen como se decidieron.
- D-32–D-39 (2026-10-21), decisiones del propietario del proyecto que van más allá de S1, fijan los turnos del hospital y la retícula de 30 minutos (consultas de dos horas en el turno matutino o vespertino, servicios de una hora en cualquier turno, una caja de 24 horas con solo venta de medicamentos de noche, que D-83 sustituyó por el cobro de servicios en todos los turnos), el registro de llegada en persona antes de consultas y servicios, los técnicos como registros de personal sin cuenta que realizan los servicios y cuyos resultados son simulados, el modelo de datos de pacientes, menores y tutores, el reembolso de consultas incompletas validado por el administrador (ya sin validación desde D-79), los tramos de cancelación de servicios, la verificación de receta y las anulaciones de ventas en caja, el inventario sin fechas de caducidad y el precio de MXN 100.00 de `Servicio personalizado` (eliminado con el servicio personalizado por D-123, 2026-11-30). S1 no cubre estos puntos; los que se apartan de una regla de S1 o la amplían están listados para validación con el profesor en `09-roadmap.md` (IQ-02, IQ-03, IQ-11, IQ-12). La nota de investigación `12-prescription-medicines-mexico.md` respalda la verificación de receta y no afirma cumplimiento normativo.
- D-42–D-49 (2026-10-22), decisiones del propietario del proyecto que van más allá de S1, convierten el seguimiento de una consulta incompleta en una cita de consulta nueva sin costo creada por recepción y permiten que el administrador valide el reembolso sin ver contenido clínico (D-42); fijan la ventana de registro de llegada de la consulta desde 15 minutos antes hasta 15 minutos después del inicio, tras la cual recepción registra el no acudió (estado 7) sin devolución y el paciente puede recibir una cita de reposición sin costo (D-43; desde D-131 ese no acudió lo registra el sistema); confirman los tramos de cancelación de servicios, ofrecen los servicios nocturnos solo cuando se reservaron y pagaron en línea por anticipado y permiten que recepción reserve servicios diurnos el mismo día para una persona que está en el hospital sin el mínimo de 24 horas (D-44); vinculan automáticamente a los 18 años la cuenta de adulto de quien fue menor, terminan el acceso del tutor y registran sin cuenta a los clientes de servicios y a los tutores acompañantes (D-45); permiten que los pacientes actualicen sus alergias, estatura y peso reportados por el paciente conservando su historial (D-46); dan al administrador la reactivación de cuentas de recepcionista y cierran el alcance de la sección de revisión del administrador (D-47); fijan cuándo se generan los resultados simulados de servicios (D-48); y adoptan las fracciones I–IV del art. 226 de la LGS como clasificación académica de las recetas (D-49). Relación con S1: el momento del no acudió precisa el estado 7 de la fuente sin agregar un estado; las citas de reposición y de seguimiento sin costo no tienen cargo aunque S1 hace depender el costo de la consulta de la especialidad, y si la ventana de 48 horas a tres meses de S1 les aplica está pendiente (P-34) *(desde D-80, 2026-11-29, sí aplica)*; la reserva el mismo día de recepción se refiere a servicios, así que no contradice la prohibición de S1 de citas el mismo día, que se refiere a consultas; el registro de cliente sin cuenta conserva la regla de S1 de que un cliente no necesita registrarse como paciente y agrega solo los datos básicos que necesita el registro de un servicio; la reactivación de recepcionistas por el administrador amplía S1 p. 5, que permite a un administrador registrar recepcionistas; el modelo de menores, incluida la vinculación automática de la cuenta de adulto sin verificación del tutor, se valida con el profesor (IQ-02); el reembolso de consultas incompletas sigue en IQ-11; y la clasificación de recetas es un modelo académico, no una afirmación de cumplimiento normativo, que se valida mediante IQ-12. S1 no establece ninguna de estas reglas.
- D-77 (2026-11-28), instrucción del propietario del proyecto más allá de S1, agrega a la receta una sección de servicios, después de los medicamentos y antes de las observaciones, en la que el doctor escribe cada servicio indicado y su indicación como texto; los campos de la receta de S1 de arriba no incluyen servicios. Obtener los servicios sigue aparte de la consulta, como reserva de servicios o venta en caja (S1 p. 5), y nunca se vincula a la receta.
- D-78 (2026-11-29), instrucción del propietario del proyecto más allá de S1, hace que los servicios no los cancele el paciente, un tutor ni recepción, y elimina los tramos de cancelación de servicios de D-37/D-44. S1 define la política de cancelación y sus devoluciones solo para las citas (arriba) y no establece ninguna cancelación de servicios, así que las cancelaciones de consultas conservan la política de S1 (RN-07; D-75); una cancelación por parte del hospital sigue pendiente (P-22).
- D-79–D-81 (2026-11-29), instrucciones del propietario del proyecto más allá de S1, crean el reembolso de una consulta incompleta al 100% cuando el paciente lo elige, sin validación del administrador (D-79); permiten que el paciente reserve la cita de seguimiento o de reposición sin costo dentro de 48 horas con las reglas de fechas de S1 (D-80); y agregan el estado de cita 8 "Atención incompleta" para una consulta declarada incompleta (D-81). S1 enumera los siete estados de arriba y ninguna consulta incompleta, así que el estado 8 amplía la fuente y se valida con el profesor (IQ-15), y el reembolso del 100% sigue en IQ-11.
- D-83 (2026-11-29), una instrucción del propietario del proyecto que va más allá de S1, hace que comprar un servicio funcione como comprar un medicamento: un servicio se paga antes de realizarse, en línea en el mismo paso en que se reserva o en caja cuando recepción registra la compra, a cualquier hora desde el siguiente espacio de 30 minutos hasta tres meses después, y se realiza en el laboratorio de su especialidad o en el Laboratorio de Servicios generales, con los estados de realización Por realizar, Llegada registrada, Realizado y No acudió. S1 p. 5 permite que caja cobre servicios y venda a personas sin registro (arriba), lo que se conserva; la reserva en línea, los laboratorios y los estados de realización son decisiones del proyecto, y la opinión del profesor sobre el recorrido en línea es IQ-09.
- El canal de pago en línea de consultas está confirmado y se simula en la versión académica (D-38); el proveedor de producción y la verificación siguen en P-01, tratamiento de notificaciones tardías en P-05 y ejecución de reembolsos en línea en P-07. Siguen pendientes los permisos administrativos que D-35/D-47 no otorgan (P-02, que D-121, D-124 y D-125 acotan a la desactivación y reactivación de cuentas de administrador y a quién mantiene los demás precios y el inventario), significado de cita pendiente (P-04) y demás límites temporales (P-05), junto con P-28 y P-31 (P-27 y P-29 quedaron resueltas por D-47, P-34 por D-80 salvo la cancelación por el doctor de una cita sin costo, P-22 y P-26 por D-83, P-30 por D-122 y D-129, P-03 y P-21 por D-127, P-33 por D-128 y P-35 por D-129, y P-23 quedó retirada por D-123). Otros detalles de cancelaciones, reglas de farmacia, datos personales, infraestructura, conflictos de consultorios y correcciones clínicas/acceso a bitácoras permanecen en P-06 a P-12 (P-11 resuelta por D-73 y P-12 por D-120).

Conservar estas distinciones al redactar especificaciones de funcionalidades. Los bocetos y esta extracción no demuestran que la autenticación, los permisos, el acceso desde la red del hospital o las reglas de negocio estén implementados.
