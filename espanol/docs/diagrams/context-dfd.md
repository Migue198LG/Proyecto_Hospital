# Diagrama de contexto y diagramas de flujo de datos (contexto, niveles 0, 1 y 2)

Estado: borrador v2.0, 2026-11-07 (corrección tras la revisión de la profesora: el nivel 0 pasa a ocho procesos que separan citas, servicios adicionales y pagos; el nivel 1 descompone ahora 3.0 Gestionar citas y el nivel 2 tiene cinco subprocesos; el cliente sin cuenta deja de ser entidad externa y sus flujos 5 y 6 se retiran; las etiquetas se acortan y ya no llevan referencias D-, P- ni RN-; D4 pasa a llamarse Jornadas y ausencias y D6 Pagos en línea);borrador v1.1, 2026-11-02 (los flujos 2 y 60 agregan la receta definitiva y su PDF según D-52); v1.0, 2026-10-22 (actualización por D-42–D-49); las fuentes Graphviz se sustituyeron por estas tablas el 2026-10-18, con elementos y etiquetas idénticos, y el conjunto se reestructuró según D-29 en cuatro diagramas separados en notación Gane y Sarson. La actualización del 2026-10-22 agrega el proceso 3.8 del nivel 1 para las citas de consulta de seguimiento y de reposición sin costo (D-42, D-43) y reetiqueta flujos para la ventana de registro de llegada a una consulta y la inasistencia (D-43), la validación del reembolso por el administrador solo con datos administrativos (D-42), las reservas diurnas de servicio el mismo día de recepción (D-44) y los registros del cliente sin cuenta y del tutor (D-45), los servicios nocturnos reservados y pagados solo en línea (D-44), la vinculación automática de la cuenta adulta a los 18 años (D-45), los datos de salud reportados por el paciente (D-46), la reactivación de recepcionistas por el administrador (D-47), la generación de resultados (D-48) y la verificación de receta según la clase de dispensación (D-49); el almacén D2 ahora también guarda registros de clientes sin cuenta y la entidad `Cliente sin registro` pasa a llamarse `Cliente sin cuenta`, se agregan dos flujos al nivel 0 y diez al nivel 1, y los flujos del nivel 2 no cambian. Las fuentes XML editables de draw.io derivadas de estas tablas se guardan en `espanol/diagramas/` a petición del propietario del proyecto del 2026-10-22; estas tablas prevalecen. La actualización del 2026-10-21 agregó el proceso 9.0 (registro de llegada y asignación de técnico, D-33) y el almacén D13, sustituyó a quien realiza el servicio genérico por el técnico como entidad externa (D-33) y agregó los flujos de tutores y menores (D-34), la asignación de cuentas de D-35, el seguimiento de consultas incompletas y la revisión del administrador (D-36), la cancelación de servicios y el vencimiento de reservas (D-37), la verificación de recetas y las solicitudes de anulación de venta (D-38), el servicio de pago simulado (D-38), los intentos automáticos de correo sin reintento del doctor (D-40) y los turnos y la rejilla de espacios en los niveles 1 y 2 (D-32). Versiones anteriores agregaron los flujos de recepción sobre cuentas de cajero (D-28), la entrega por correo de la receta definitiva (D-31), la consulta en progreso con autoguardado y el cierre explícito (D-30), las reservas de servicios, el proceso de realización 8.0 y el almacén D12 (D-26), y el flujo de eventos de cuenta (D-27). Definición textual canónica del entregable de flujo de datos de la primera evaluación (S2): cada proceso, entidad externa, almacén de datos y flujo etiquetado de los cuatro diagramas, en tablas. Las imágenes se encargan a Claude Design a partir del brief en español [`../briefs/context-dfd.md`](../briefs/context-dfd.md) y el repositorio no las genera; el resultado se registra en el brief. El sistema descrito es el caso ficticio de `../01-problem-statement.md`; los flujos marcados (D-24) siguen las correcciones de revisión adoptadas, los marcados (propuesto) o con una referencia P-* o PRN-* dependen de preguntas abiertas o propuestas, y nada aquí está implementado.

## Convenciones

Los cuatro diagramas usan la notación Gane y Sarson (D-29).

| Símbolo | Significado | Identificación |
| --- | --- | --- |
| Rectángulo redondeado dividido en dos compartimentos | Proceso que transforma datos: el compartimento superior lleva el número del proceso y el inferior su nombre | `0` para todo el sistema en el diagrama de contexto; `1.0`–`8.0` en el nivel 0; `3.1`–`3.8` en el nivel 1; `3.2.1`–`3.2.5` en el nivel 2 |
| Rectángulo | Entidad externa (persona o sistema fuera del límite) | Solo el nombre |
| Rectángulo abierto con compartimento de identificador | Almacén de datos, cerrado a la izquierda y abierto a la derecha | `D1`–`D13`, relacionados con tablas más abajo |
| Rectángulo abierto con una línea vertical adicional a la izquierda | El mismo almacén dibujado más de una vez en un diagrama para evitar cruces de flujos; cada copia es el mismo almacén | Mismo identificador del almacén |
| Flecha dirigida con etiqueta | Flujo de datos; la etiqueta nombra los datos, no la acción | — |
| Rectángulo redondeado punteado (solo nivel 2) | Proceso hermano del diagrama de nivel 1, mostrado solo como origen o destino de un flujo que cruza el límite del proceso descompuesto; no forma parte de la descomposición | Número del proceso hermano |

El servicio de pago en línea es una entidad externa (D-04); en la versión académica es un simulador con una línea de captura ficticia y un botón de pago simulado, y no se integra ningún proveedor real (D-38); un proveedor de producción sigue en P-01 (IQ-03). Los cobros, la verificación de pagos y los reembolsos en línea de citas y servicios se concentran en el proceso 6.0, que nunca se conecta con el cajero; el cajero solo opera el proceso 7.0, ventas de medicamentos y servicios adicionales, con solo ventas de medicamentos de noche (D-04; D-32; D-44), y verifica la receta según la clase de dispensación leída de D3 (D-49). El servicio de entrega de correo es una entidad externa (D-31): el proceso 5.0 le envía la receta definitiva en PDF con su destinatario y la clave de idempotencia, en como máximo tres intentos automáticos a los 0 minutos, 5 minutos y 1 hora (D-40), sin reintento del doctor; el doctor y el paciente ven el estado de envío y la selección del proveedor sigue en P-25. El doctor envía la consulta en progreso, que 5.0 autoguarda en D8, y solo el cierre explícito escribe la receta definitiva, las órdenes, el estado Atendida y el historial (D-30; RN-45/RN-46); el paciente consulta y descarga sus recetas definitivas (D-52). El cliente sin cuenta no es una entidad externa porque nunca opera el sistema: el cajero captura su compra (RN-16) y la recepcionista su registro para un servicio presencial (D-45; RN-66), que se guarda en D2. La entidad Paciente también representa a un tutor con cuenta que actúa por sus menores vinculados (D-34); un tutor sin cuenta participa solo en persona (D-45). El técnico es un registro de personal sin cuenta y no un sexto rol (D-33); aporta en 4.0 los datos de la realización del servicio, y cómo se capturan sigue pendiente (P-21). Los procesos del nivel 0 se comunican mediante los almacenes: 3.0 deja la cita reservada en D5 y 6.0 la lee para emitir el cobro y registrar el pago verificado; 4.0 deja las reservas y solicitudes de servicio en D12 y las cobran 6.0 (en línea) o 7.0 (en el hospital, D-26); 3.0 y 4.0 registran las cancelaciones y 6.0 calcula y tramita el reembolso (D-37; D-42). Recepción registra la llegada de todo paciente antes de una consulta (3.0) o de un servicio (4.0), donde también asigna al técnico (D-33); la llegada a una consulta se acepta desde 15 minutos antes hasta 15 minutos después del inicio, y después recepción registra la inasistencia, sin reembolso (D-43). La cita de seguimiento de una consulta incompleta y la de reposición tras una inasistencia son sin costo y nunca generan cobro (D-42; D-43; P-34). La edición de catálogos e inventario por el administrador y de jornadas y ausencias por recepción sigue la matriz de permisos propuesta (P-02/P-03). El administrador lee los registros del hospital en 8.0, nunca una consulta en progreso (D-35), valida en 6.0 los reembolsos por consulta incompleta solo con datos administrativos (D-36; D-42) y decide en 7.0 las anulaciones de venta (D-38). Las etiquetas de los diagramas no llevan referencias D-, P- ni RN-: las decisiones y reglas que respaldan cada flujo se citan en esta prosa y en los documentos de requerimientos y reglas de negocio.

## Conjunto de diagramas y procesos padre

| Diagrama | Nombre del artefacto (español) | Descompone | Contenido |
| --- | --- | --- | --- |
| Diagrama de contexto | `dfd-context-es` | — | Todo el sistema de gestión hospitalaria como proceso 0 con sus ocho entidades externas y flujos principales |
| DFD de nivel 0 | `dfd-level-0-es` | Proceso 0 del diagrama de contexto | Procesos principales 1.0–8.0 y almacenes D1–D13 |
| DFD de nivel 1 | `dfd-level-1-p3-scheduling-es` | Proceso 3.0 del nivel 0, "Gestionar citas" | Subprocesos 3.1–3.8 |
| DFD de nivel 2 | `dfd-level-2-p3-2-reservation-es` | Proceso 3.2 del nivel 1, "Validar reglas y reservar horario" | Subprocesos 3.2.1–3.2.5 |

Si este conjunto cumple la redacción de S2 "tres diagramas de contexto, niveles 0, 1 y 2" se confirma con el profesor (IQ-01); la lectura del equipo es D-29.

## Diagrama de contexto

Todo el sistema de gestión hospitalaria es un proceso (0); solo aparecen las entidades externas y los flujos principales entre ellas y el sistema. En este nivel no se dibujan almacenes. Los flujos 5 y 6 del cliente sin cuenta se retiraron el 2026-11-07 y sus números no se reutilizan.

**Procesos**

| Número | Nombre |
| --- | --- |
| 0 | Sistema de gestión hospitalaria |

**Entidades externas:** Paciente, Doctor, Recepcionista, Cajero, Administrador, Técnico, Servicio de pago en línea, Servicio de entrega de correo.

**Almacenes de datos:** Ninguno en este nivel.

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 0 | datos de registro y de salud, menores vinculados, solicitudes de cita y de servicios, cancelaciones, elección de seguimiento o reembolso |
| 2 | 0 | Paciente | acceso, horarios disponibles, comprobantes, estado de citas, servicios, pagos y reembolsos, resultados de servicios, recetas |
| 3 | Doctor | 0 | credenciales, consulta y receta, solicitudes de servicio, servicios realizados, solicitud de cancelación |
| 4 | 0 | Doctor | acceso, agenda, expediente, resultados de servicios, estado de guardado, receta definitiva y estado de envío |
| 7 | Técnico | 0 | servicio realizado, inicio y fin, resultado, evidencia |
| 8 | 0 | Técnico | servicios asignados por realizar |
| 9 | Recepcionista | 0 | credenciales, altas y bajas de pacientes y personal, clientes sin cuenta, horarios, reservas, cancelaciones, llegadas e inasistencias, asignación de técnicos, consultas de auditoría |
| 10 | 0 | Recepcionista | acceso, estados de cuentas, agenda, horarios disponibles, folios y motivos de rechazo, llegadas, técnicos disponibles, cola de seguimiento, bitácora |
| 11 | Cajero | 0 | credenciales, venta y pago cobrado, comprador sin cuenta, verificación de receta, incidencias y solicitudes de anulación |
| 12 | 0 | Cajero | acceso, órdenes de pago pendientes, precios, existencias, requisito de receta, comprobante de venta, estado de anulaciones |
| 13 | Administrador | 0 | credenciales, cuentas de recepcionista, catálogos e inventario, consultas de auditoría y de registros, decisiones de reembolso y de anulación |
| 14 | 0 | Administrador | acceso, estados de cuentas, bitácoras y registros del hospital, solicitudes de reembolso, incidencias y anulaciones por revisar |
| 15 | Servicio de pago en línea | 0 | notificación de pago, resultado del reembolso |
| 16 | 0 | Servicio de pago en línea | referencia de pago, solicitud de reembolso |
| 17 | 0 | Servicio de entrega de correo | receta definitiva en PDF y destinatario |
| 18 | Servicio de entrega de correo | 0 | resultado de cada envío |

## DFD de nivel 0: procesos principales y almacenes de datos

Descompone el proceso 0 del diagrama de contexto en ocho procesos que separan citas, servicios adicionales y pagos. Cada flujo externo del diagrama de contexto reaparece aquí dividido por proceso (primera tabla de balanceo más abajo). Los procesos no se conectan directamente entre sí: intercambian datos mediante los almacenes. Las entidades y los almacenes se dibujan junto a cada proceso que los usa; una figura dibujada más de una vez lleva la marca de copia.

**Procesos**

| Número | Nombre |
| --- | --- |
| 1.0 | Gestionar acceso y cuentas |
| 2.0 | Gestionar catálogos y horarios |
| 3.0 | Gestionar citas |
| 4.0 | Gestionar servicios adicionales |
| 5.0 | Gestionar consultas y recetas |
| 6.0 | Gestionar pagos y reembolsos |
| 7.0 | Gestionar ventas |
| 8.0 | Consultar bitácoras y registros |

**Entidades externas:** Paciente, Doctor, Recepcionista, Cajero, Administrador, Técnico, Servicio de pago en línea, Servicio de entrega de correo.

**Almacenes de datos**

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D1 | Cuentas, empleados y técnicos | 1.0, 4.0 |
| D2 | Pacientes, tutores y clientes sin cuenta | 1.0, 3.0, 4.0, 5.0, 7.0, 8.0 |
| D3 | Catálogos | 2.0, 3.0, 4.0, 5.0, 7.0 |
| D4 | Jornadas y ausencias | 2.0, 3.0 |
| D5 | Citas | 2.0, 3.0, 4.0, 5.0, 6.0 |
| D6 | Pagos en línea | 6.0 |
| D7 | Solicitudes de reembolso | 6.0 |
| D8 | Registros clínicos | 1.0, 4.0, 5.0, 8.0 |
| D9 | Medicamentos y movimientos de existencias | 2.0, 7.0 |
| D10 | Ventas y órdenes de pago | 5.0, 7.0 |
| D11 | Bitácoras de auditoría | 1.0, 3.0, 5.0, 6.0, 8.0 |
| D12 | Solicitudes de servicios e historial de realización | 4.0, 5.0, 6.0, 7.0, 8.0 |
| D13 | Registros de llegada | 3.0, 4.0, 5.0 |

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 1.0 | datos de registro, credenciales, cuenta adulta de quien fue menor, menores vinculados, datos de salud reportados |
| 2 | 1.0 | Paciente | acceso por rol, menores vinculados, aviso de mayoría de edad, datos de salud reportados |
| 3 | Doctor | 1.0 | credenciales |
| 4 | 1.0 | Doctor | acceso por rol |
| 5 | Cajero | 1.0 | credenciales |
| 6 | 1.0 | Cajero | acceso por rol |
| 7 | Recepcionista | 1.0 | credenciales, altas, bajas y reactivaciones de pacientes y personal, clientes sin cuenta y tutores, habilitaciones de técnicos |
| 8 | 1.0 | Recepcionista | acceso por rol, identificadores emitidos, estados de cuentas y registros |
| 9 | Administrador | 1.0 | credenciales, alta, baja y reactivación de cuentas de recepcionista |
| 10 | 1.0 | Administrador | acceso por rol, estados de cuentas de recepcionista |
| 11 | 1.0 | D1 Cuentas, empleados y técnicos | cuentas, empleados, técnicos y habilitaciones |
| 12 | D1 Cuentas, empleados y técnicos | 1.0 | identificador, credencial, rol y estado de cuenta |
| 13 | 1.0 | D2 Pacientes, tutores y clientes sin cuenta | pacientes, tutores, vínculos de tutela, clientes sin cuenta |
| 14 | D2 Pacientes, tutores y clientes sin cuenta | 1.0 | registro del paciente, vínculos de tutela, fecha de nacimiento |
| 15 | 1.0 | D8 Registros clínicos | datos de salud reportados por el paciente |
| 16 | D8 Registros clínicos | 1.0 | datos de salud reportados anteriores |
| 17 | 1.0 | D11 Bitácoras de auditoría | eventos de cuentas y accesos |
| 18 | Administrador | 2.0 | catálogos, precios, servicios y entradas de inventario |
| 19 | Recepcionista | 2.0 | bloques de horario y ausencias de doctores |
| 20 | 2.0 | D3 Catálogos | especialidades, consultorios, servicios, medicamentos y precios |
| 21 | 2.0 | D4 Jornadas y ausencias | bloques de horario y ausencias |
| 22 | D5 Citas | 2.0 | citas futuras para validar cambios |
| 23 | 2.0 | D9 Medicamentos y movimientos de existencias | entradas de inventario |
| 24 | Paciente | 3.0 | solicitud de cita, cancelación de cita, elección de seguimiento o reembolso |
| 25 | 3.0 | Paciente | horarios disponibles, motivos de rechazo, comprobante de cita, confirmación de cita sin costo, estado de la cancelación y del caso de seguimiento |
| 26 | Doctor | 3.0 | solicitud de cancelación |
| 27 | Recepcionista | 3.0 | reserva a nombre del paciente, solicitud de cita sin costo, aprobación o cancelación, llegada e inasistencia, caso de consulta incompleta |
| 28 | 3.0 | Recepcionista | agenda general, horarios disponibles, motivos de rechazo, confirmación de cita sin costo, cancelaciones por aprobar, lista de llegadas, cola de seguimiento |
| 29 | D2 Pacientes, tutores y clientes sin cuenta | 3.0 | registro del paciente y vínculos de tutela |
| 30 | D3 Catálogos | 3.0 | especialidades, costos, consultorios, turnos y políticas de cancelación |
| 31 | D4 Jornadas y ausencias | 3.0 | horarios laborales y ausencias |
| 32 | D5 Citas | 3.0 | horarios ocupados, citas y su estado, plazos vencidos, casos de seguimiento |
| 33 | 3.0 | D5 Citas | cita reservada o sin costo, vencimiento, cancelación, inasistencia, caso de seguimiento |
| 34 | 3.0 | D13 Registros de llegada | registro de llegada a consulta |
| 35 | D13 Registros de llegada | 3.0 | registros de llegada a consulta |
| 36 | 3.0 | D11 Bitácoras de auditoría | eventos de estado de cita |
| 37 | Paciente | 4.0 | servicios elegidos con la cita o solos, cancelación de servicio |
| 38 | 4.0 | Paciente | folio de reserva, motivos de rechazo, estado del servicio, resultados simulados |
| 39 | Recepcionista | 4.0 | reservas de servicios a nombre del paciente, reserva del mismo día, llegada al servicio, asignación de técnico |
| 40 | 4.0 | Recepcionista | folio de reserva, motivos de rechazo, llegadas a servicios, técnicos habilitados disponibles |
| 41 | Técnico | 4.0 | servicio realizado, inicio y fin, resultado, evidencia |
| 42 | 4.0 | Técnico | servicios asignados por realizar |
| 43 | 4.0 | Administrador | incidencias de servicios no pagados, revisiones de servicio personalizado |
| 44 | D1 Cuentas, empleados y técnicos | 4.0 | técnicos activos y sus habilitaciones |
| 45 | D2 Pacientes, tutores y clientes sin cuenta | 4.0 | registro del paciente o del cliente sin cuenta |
| 46 | D3 Catálogos | 4.0 | servicios, precios, turnos y política de cancelación de servicios |
| 47 | D5 Citas | 4.0 | cita reservada a la que se agregan servicios |
| 48 | 4.0 | D12 Solicitudes de servicios e historial de realización | reservas y solicitudes de servicio, técnico asignado, estado de realización, cancelaciones y vencimientos |
| 49 | D12 Solicitudes de servicios e historial de realización | 4.0 | servicios reservados, pagados o programados |
| 50 | 4.0 | D13 Registros de llegada | registro de llegada al servicio |
| 51 | D13 Registros de llegada | 4.0 | registros de llegada al servicio |
| 52 | 4.0 | D8 Registros clínicos | resultados simulados del servicio |
| 53 | D8 Registros clínicos | 4.0 | resultados para el historial de servicios |
| 54 | Doctor | 5.0 | consulta en progreso, entradas para la receta, cierre de consulta, solicitudes de servicio, servicios realizados, correcciones clínicas |
| 55 | 5.0 | Doctor | agenda propia, expediente del paciente, resultados de servicios, estado de guardado, receta definitiva y estado de envío |
| 56 | 5.0 | Paciente | receta definitiva y su PDF, estado de envío de la receta, orden de pago pendiente |
| 57 | 5.0 | Servicio de entrega de correo | receta definitiva en PDF y destinatario |
| 58 | Servicio de entrega de correo | 5.0 | resultado de cada envío |
| 59 | D5 Citas | 5.0 | cita pagada o sin costo y ventana de acceso |
| 60 | D13 Registros de llegada | 5.0 | registro de llegada de la cita |
| 61 | D2 Pacientes, tutores y clientes sin cuenta | 5.0 | datos del paciente |
| 62 | D3 Catálogos | 5.0 | catálogo de servicios |
| 63 | D8 Registros clínicos | 5.0 | expediente clínico, resultados de servicios, consulta guardada, envíos pendientes |
| 64 | 5.0 | D8 Registros clínicos | consulta, receta definitiva, orden de servicio, envíos de la receta |
| 65 | 5.0 | D5 Citas | estado atendida |
| 66 | 5.0 | D10 Ventas y órdenes de pago | orden de pago pendiente |
| 67 | 5.0 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio de la consulta |
| 68 | 5.0 | D11 Bitácoras de auditoría | eventos del historial de consultas |
| 69 | 6.0 | Paciente | referencia de pago, estado de pago y de reembolso, resultado de la revisión del reembolso |
| 70 | 6.0 | Servicio de pago en línea | referencia de pago, solicitud de reembolso |
| 71 | Servicio de pago en línea | 6.0 | notificación de pago, resultado del reembolso |
| 72 | Administrador | 6.0 | decisión de reembolso por consulta incompleta |
| 73 | 6.0 | Administrador | solicitudes de reembolso por consulta incompleta, solo datos administrativos |
| 74 | D5 Citas | 6.0 | citas por pagar y cancelaciones con derecho a reembolso |
| 75 | 6.0 | D5 Citas | pago verificado y decisión de reembolso |
| 76 | D12 Solicitudes de servicios e historial de realización | 6.0 | servicios por pagar y cancelaciones de servicios |
| 77 | 6.0 | D12 Solicitudes de servicios e historial de realización | servicios pagados |
| 78 | 6.0 | D6 Pagos en línea | referencia de pago, eventos del proveedor, conciliación |
| 79 | D6 Pagos en línea | 6.0 | referencias de pago y eventos previos |
| 80 | 6.0 | D7 Solicitudes de reembolso | solicitudes de reembolso |
| 81 | D7 Solicitudes de reembolso | 6.0 | estado del reembolso |
| 82 | 6.0 | D11 Bitácoras de auditoría | eventos de estado de pago |
| 83 | Cajero | 7.0 | líneas de venta, pago cobrado, comprador sin cuenta, verificación de receta, incidencias, solicitudes de anulación |
| 84 | 7.0 | Cajero | órdenes de pago pendientes, precios, existencias, requisito de receta, comprobante de venta, estado de anulaciones |
| 85 | Administrador | 7.0 | revisión de incidencias, decisión de anulación |
| 86 | 7.0 | Administrador | incidencias y solicitudes de anulación |
| 87 | D10 Ventas y órdenes de pago | 7.0 | órdenes de pago pendientes |
| 88 | D12 Solicitudes de servicios e historial de realización | 7.0 | servicios por cobrar |
| 89 | D3 Catálogos | 7.0 | precios y requisito de receta |
| 90 | D9 Medicamentos y movimientos de existencias | 7.0 | existencias |
| 91 | D2 Pacientes, tutores y clientes sin cuenta | 7.0 | paciente registrado o cliente sin cuenta |
| 92 | 7.0 | D10 Ventas y órdenes de pago | venta, comprobante, incidencias y anulaciones |
| 93 | 7.0 | D9 Medicamentos y movimientos de existencias | salida de existencias |
| 94 | 7.0 | D12 Solicitudes de servicios e historial de realización | servicios cobrados |
| 95 | Recepcionista | 8.0 | consulta de auditoría |
| 96 | 8.0 | Recepcionista | entradas de bitácora, solo metadatos |
| 97 | Administrador | 8.0 | consulta de auditoría y de registros |
| 98 | 8.0 | Administrador | bitácoras y registros del hospital, solo lectura |
| 99 | D11 Bitácoras de auditoría | 8.0 | entradas de bitácora |
| 100 | D2 Pacientes, tutores y clientes sin cuenta | 8.0 | registros de pacientes, tutores y clientes sin cuenta |
| 101 | D8 Registros clínicos | 8.0 | registros clínicos, recetas y resultados |
| 102 | D12 Solicitudes de servicios e historial de realización | 8.0 | historial de servicios |

## DFD de nivel 1: descomposición del proceso 3.0

Padre: proceso 3.0 del nivel 0, "Gestionar citas". Conserva todas las entradas y salidas de 3.0 (segunda tabla de balanceo más abajo) y no introduce entidades ni almacenes ausentes del padre. El cobro, la verificación del pago y el reembolso pertenecen a 6.0, y los servicios elegidos con la cita a 4.0; ambos leen la cita en D5, así que este diagrama no tiene procesos hermanos.

**Procesos**

| Número | Nombre |
| --- | --- |
| 3.1 | Seleccionar especialidad, doctor, fecha y horario |
| 3.2 | Validar reglas y reservar horario |
| 3.3 | Emitir comprobante de cita |
| 3.4 | Reservar cita de seguimiento o de reposición sin costo |
| 3.5 | Vencer citas no pagadas |
| 3.6 | Gestionar cancelaciones de citas |
| 3.7 | Registrar llegada e inasistencia |
| 3.8 | Gestionar consultas incompletas |

**Entidades externas:** Paciente, Doctor, Recepcionista.

**Almacenes de datos**

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes, tutores y clientes sin cuenta | 3.1, 3.2 |
| D3 | Catálogos | 3.1, 3.2, 3.4 |
| D4 | Jornadas y ausencias | 3.1, 3.2, 3.4 |
| D5 | Citas | 3.1, 3.2, 3.4, 3.5, 3.6, 3.7, 3.8 |
| D11 | Bitácoras de auditoría | 3.2, 3.4, 3.5, 3.6, 3.7 |
| D13 | Registros de llegada | 3.7 |

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 3.1 | solicitud de cita, propia o de un menor vinculado |
| 2 | Recepcionista | 3.1 | reserva a nombre del paciente |
| 3 | D2 Pacientes, tutores y clientes sin cuenta | 3.1 | menores vinculados y edad |
| 4 | D3 Catálogos | 3.1 | especialidades, costos, consultorios y turnos |
| 5 | D4 Jornadas y ausencias | 3.1 | horarios laborales y ausencias |
| 6 | D5 Citas | 3.1 | horarios ocupados |
| 7 | 3.1 | Paciente | horarios disponibles |
| 8 | 3.1 | Recepcionista | agenda general y horarios disponibles |
| 9 | 3.1 | 3.2 | horario elegido |
| 10 | D2 Pacientes, tutores y clientes sin cuenta | 3.2 | registro del paciente |
| 11 | D3 Catálogos | 3.2 | precio de consulta, política de cancelación, turnos y rejilla |
| 12 | D4 Jornadas y ausencias | 3.2 | horarios laborales y ausencias |
| 13 | D5 Citas | 3.2 | citas del doctor y del paciente |
| 14 | 3.2 | D5 Citas | cita reservada con datos congelados y plazo de pago |
| 15 | 3.2 | D11 Bitácoras de auditoría | evento de estado: creada |
| 16 | 3.2 | Paciente | motivos de rechazo |
| 17 | 3.2 | Recepcionista | motivos de rechazo |
| 18 | 3.2 | 3.3 | cita reservada |
| 19 | 3.3 | Paciente | comprobante de cita |
| 20 | Recepcionista | 3.4 | solicitud de cita de seguimiento o de reposición |
| 21 | D5 Citas | 3.4 | cita original, caso de seguimiento y horarios ocupados del doctor |
| 22 | D4 Jornadas y ausencias | 3.4 | horarios laborales y ausencias |
| 23 | D3 Catálogos | 3.4 | turnos y rejilla |
| 24 | 3.4 | D5 Citas | cita sin costo vinculada con la original |
| 25 | 3.4 | D11 Bitácoras de auditoría | evento de estado: cita sin costo creada |
| 26 | 3.4 | Recepcionista | confirmación o motivos de rechazo |
| 27 | 3.4 | Paciente | confirmación de la cita sin costo |
| 28 | D5 Citas | 3.5 | citas no pagadas con plazo vencido |
| 29 | 3.5 | D5 Citas | estado vencida y horario liberado |
| 30 | 3.5 | D11 Bitácoras de auditoría | evento de estado: vencida |
| 31 | Paciente | 3.6 | cancelación de cita |
| 32 | Doctor | 3.6 | solicitud de cancelación |
| 33 | Recepcionista | 3.6 | aprobación o cancelación a nombre del paciente |
| 34 | D5 Citas | 3.6 | cita y su estado |
| 35 | 3.6 | D5 Citas | cancelación y su motivo |
| 36 | 3.6 | D11 Bitácoras de auditoría | evento de estado: cancelada |
| 37 | 3.6 | Paciente | estado de la cancelación |
| 38 | 3.6 | Recepcionista | cancelaciones por aprobar |
| 39 | Recepcionista | 3.7 | llegada del paciente e inasistencia |
| 40 | D5 Citas | 3.7 | citas por registrar |
| 41 | D13 Registros de llegada | 3.7 | registros de llegada |
| 42 | 3.7 | D13 Registros de llegada | registro de llegada a consulta |
| 43 | 3.7 | D5 Citas | inasistencia |
| 44 | 3.7 | D11 Bitácoras de auditoría | evento de estado: no acudió |
| 45 | 3.7 | Recepcionista | lista de llegadas y ventana de registro |
| 46 | Recepcionista | 3.8 | caso de consulta incompleta |
| 47 | Paciente | 3.8 | elección de seguimiento o reembolso |
| 48 | D5 Citas | 3.8 | caso de seguimiento |
| 49 | 3.8 | D5 Citas | caso de seguimiento y elección del paciente |
| 50 | 3.8 | Paciente | estado del caso de seguimiento |
| 51 | 3.8 | Recepcionista | cola de seguimiento |

## DFD de nivel 2: descomposición del proceso 3.2

Padre: proceso 3.2 del nivel 1, "Validar reglas y reservar horario". Los procesos hermanos 3.1 y 3.3 aparecen punteados solo como origen y destino de los flujos que cruzan el límite de 3.2. Las validaciones se ejecutan en orden; cada una que falla envía la regla incumplida a 3.2.5, que devuelve los motivos de rechazo a quien reservó. 3.2.1 aplica la ventana de la consulta (RN-01); 3.2.2, el ajuste al turno, la jornada y el traslape con otras citas del doctor (RN-47, RN-02, RN-04); 3.2.3, las restricciones del paciente (RN-03; PRN-13 propuesta); y 3.2.4 vuelve a verificar el horario con bloqueo, congela los datos y fija el plazo de pago (PRN-02, PRN-05).

**Procesos**

| Número | Nombre |
| --- | --- |
| 3.1 | Seleccionar especialidad, doctor, fecha y horario (proceso hermano del nivel 1, solo referencia) |
| 3.2.1 | Validar ventana de reserva |
| 3.2.2 | Validar turno y disponibilidad del doctor |
| 3.2.3 | Validar restricciones del paciente |
| 3.2.4 | Reservar horario y congelar datos |
| 3.2.5 | Informar motivos de rechazo |
| 3.3 | Emitir comprobante de cita (proceso hermano del nivel 1, solo referencia) |

**Entidades externas:** Paciente, Recepcionista.

**Almacenes de datos**

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes, tutores y clientes sin cuenta | 3.2.3 |
| D3 | Catálogos | 3.2.2, 3.2.4 |
| D4 | Jornadas y ausencias | 3.2.2 |
| D5 | Citas | 3.2.2, 3.2.3, 3.2.4 |
| D11 | Bitácoras de auditoría | 3.2.4 |

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | 3.1 | 3.2.1 | horario elegido |
| 2 | 3.2.1 | 3.2.2 | solicitud dentro de la ventana |
| 3 | 3.2.2 | 3.2.3 | horario disponible |
| 4 | 3.2.3 | 3.2.4 | solicitud elegible |
| 5 | 3.2.4 | 3.3 | cita reservada |
| 6 | D4 Jornadas y ausencias | 3.2.2 | horarios laborales y ausencias |
| 7 | D5 Citas | 3.2.2 | citas del doctor que se traslapan con el horario |
| 8 | D3 Catálogos | 3.2.2 | turnos y rejilla de 30 minutos |
| 9 | D2 Pacientes, tutores y clientes sin cuenta | 3.2.3 | registro del paciente |
| 10 | D5 Citas | 3.2.3 | citas pendientes del paciente |
| 11 | D3 Catálogos | 3.2.4 | precio de consulta y política de cancelación |
| 12 | D5 Citas | 3.2.4 | confirmación de que el horario sigue libre |
| 13 | 3.2.4 | D5 Citas | cita reservada con datos congelados y plazo de pago |
| 14 | 3.2.4 | D11 Bitácoras de auditoría | evento de estado: creada |
| 15 | 3.2.1 | 3.2.5 | fecha de consulta fuera de 48 h a tres meses, o pasada |
| 16 | 3.2.2 | 3.2.5 | horario ocupado, fuera de jornada o sin dos horas libres en el turno |
| 17 | 3.2.3 | 3.2.5 | cita pendiente con el mismo doctor |
| 18 | 3.2.4 | 3.2.5 | horario tomado durante la confirmación |
| 19 | 3.2.5 | Paciente | motivos de rechazo |
| 20 | 3.2.5 | Recepcionista | motivos de rechazo |

## Balanceo entre diagramas

Cada diagrama hijo conserva las entradas y salidas de su padre: la misma entidad o almacén y los mismos datos, con la misma etiqueta o divididos en partes con nombre. Los flujos entre subprocesos del mismo padre son internos y no aparecen en el diagrama padre. Estas tablas se comprobaron con un script: ningún flujo del padre queda sin flujos hijos y ningún flujo hijo que cruza el límite queda sin flujo padre.

### Diagrama de contexto y nivel 0

| Flujo del contexto | Flujos del nivel 0 |
| --- | --- |
| Paciente → 0: datos de registro y de salud, menores vinculados, solicitudes de cita y de servicios, cancelaciones, elección de seguimiento o reembolso | → 1.0 datos de registro, credenciales, cuenta adulta de quien fue menor, menores vinculados, datos de salud reportados; → 3.0 solicitud de cita, cancelación de cita, elección de seguimiento o reembolso; → 4.0 servicios elegidos con la cita o solos, cancelación de servicio |
| 0 → Paciente: acceso, horarios disponibles, comprobantes, estado de citas, servicios, pagos y reembolsos, resultados de servicios, recetas | 1.0 → acceso por rol, menores vinculados, aviso de mayoría de edad, datos de salud reportados; 3.0 → horarios disponibles, motivos de rechazo, comprobante de cita, confirmación de cita sin costo, estado de la cancelación y del caso de seguimiento; 4.0 → folio de reserva, motivos de rechazo, estado del servicio, resultados simulados; 5.0 → receta definitiva y su PDF, estado de envío de la receta, orden de pago pendiente; 6.0 → referencia de pago, estado de pago y de reembolso, resultado de la revisión del reembolso |
| Doctor → 0: credenciales, consulta y receta, solicitudes de servicio, servicios realizados, solicitud de cancelación | → 1.0 credenciales; → 3.0 solicitud de cancelación; → 5.0 consulta en progreso, entradas para la receta, cierre de consulta, solicitudes de servicio, servicios realizados, correcciones clínicas |
| 0 → Doctor: acceso, agenda, expediente, resultados de servicios, estado de guardado, receta definitiva y estado de envío | 1.0 → acceso por rol; 5.0 → agenda propia, expediente del paciente, resultados de servicios, estado de guardado, receta definitiva y estado de envío |
| Técnico → 0: servicio realizado, inicio y fin, resultado, evidencia | → 4.0 servicio realizado, inicio y fin, resultado, evidencia |
| 0 → Técnico: servicios asignados por realizar | 4.0 → servicios asignados por realizar |
| Recepcionista → 0: credenciales, altas y bajas de pacientes y personal, clientes sin cuenta, horarios, reservas, cancelaciones, llegadas e inasistencias, asignación de técnicos, consultas de auditoría | → 1.0 credenciales, altas, bajas y reactivaciones de pacientes y personal, clientes sin cuenta y tutores, habilitaciones de técnicos; → 2.0 bloques de horario y ausencias de doctores; → 3.0 reserva a nombre del paciente, solicitud de cita sin costo, aprobación o cancelación, llegada e inasistencia, caso de consulta incompleta; → 4.0 reservas de servicios a nombre del paciente, reserva del mismo día, llegada al servicio, asignación de técnico; → 8.0 consulta de auditoría |
| 0 → Recepcionista: acceso, estados de cuentas, agenda, horarios disponibles, folios y motivos de rechazo, llegadas, técnicos disponibles, cola de seguimiento, bitácora | 1.0 → acceso por rol, identificadores emitidos, estados de cuentas y registros; 3.0 → agenda general, horarios disponibles, motivos de rechazo, confirmación de cita sin costo, cancelaciones por aprobar, lista de llegadas, cola de seguimiento; 4.0 → folio de reserva, motivos de rechazo, llegadas a servicios, técnicos habilitados disponibles; 8.0 → entradas de bitácora, solo metadatos |
| Cajero → 0: credenciales, venta y pago cobrado, comprador sin cuenta, verificación de receta, incidencias y solicitudes de anulación | → 1.0 credenciales; → 7.0 líneas de venta, pago cobrado, comprador sin cuenta, verificación de receta, incidencias, solicitudes de anulación |
| 0 → Cajero: acceso, órdenes de pago pendientes, precios, existencias, requisito de receta, comprobante de venta, estado de anulaciones | 1.0 → acceso por rol; 7.0 → órdenes de pago pendientes, precios, existencias, requisito de receta, comprobante de venta, estado de anulaciones |
| Administrador → 0: credenciales, cuentas de recepcionista, catálogos e inventario, consultas de auditoría y de registros, decisiones de reembolso y de anulación | → 1.0 credenciales, alta, baja y reactivación de cuentas de recepcionista; → 2.0 catálogos, precios, servicios y entradas de inventario; → 6.0 decisión de reembolso por consulta incompleta; → 7.0 revisión de incidencias, decisión de anulación; → 8.0 consulta de auditoría y de registros |
| 0 → Administrador: acceso, estados de cuentas, bitácoras y registros del hospital, solicitudes de reembolso, incidencias y anulaciones por revisar | 1.0 → acceso por rol, estados de cuentas de recepcionista; 4.0 → incidencias de servicios no pagados, revisiones de servicio personalizado; 6.0 → solicitudes de reembolso por consulta incompleta, solo datos administrativos; 7.0 → incidencias y solicitudes de anulación; 8.0 → bitácoras y registros del hospital, solo lectura |
| Servicio de pago en línea → 0: notificación de pago, resultado del reembolso | → 6.0 notificación de pago, resultado del reembolso |
| 0 → Servicio de pago en línea: referencia de pago, solicitud de reembolso | 6.0 → referencia de pago, solicitud de reembolso |
| 0 → Servicio de entrega de correo: receta definitiva en PDF y destinatario | 5.0 → receta definitiva en PDF y destinatario |
| Servicio de entrega de correo → 0: resultado de cada envío | → 5.0 resultado de cada envío |

### Proceso 3.0 del nivel 0 y nivel 1

| Flujo del padre | Flujos del hijo |
| --- | --- |
| Paciente → 3.0: solicitud de cita, cancelación de cita, elección de seguimiento o reembolso | → 3.1 solicitud de cita, propia o de un menor vinculado; → 3.6 cancelación de cita; → 3.8 elección de seguimiento o reembolso |
| 3.0 → Paciente: horarios disponibles, motivos de rechazo, comprobante de cita, confirmación de cita sin costo, estado de la cancelación y del caso de seguimiento | 3.1 → horarios disponibles; 3.2 → motivos de rechazo; 3.3 → comprobante de cita; 3.4 → confirmación de la cita sin costo; 3.6 → estado de la cancelación; 3.8 → estado del caso de seguimiento |
| Doctor → 3.0: solicitud de cancelación | → 3.6 solicitud de cancelación |
| Recepcionista → 3.0: reserva a nombre del paciente, solicitud de cita sin costo, aprobación o cancelación, llegada e inasistencia, caso de consulta incompleta | → 3.1 reserva a nombre del paciente; → 3.4 solicitud de cita de seguimiento o de reposición; → 3.6 aprobación o cancelación a nombre del paciente; → 3.7 llegada del paciente e inasistencia; → 3.8 caso de consulta incompleta |
| 3.0 → Recepcionista: agenda general, horarios disponibles, motivos de rechazo, confirmación de cita sin costo, cancelaciones por aprobar, lista de llegadas, cola de seguimiento | 3.1 → agenda general y horarios disponibles; 3.2 → motivos de rechazo; 3.4 → confirmación o motivos de rechazo; 3.6 → cancelaciones por aprobar; 3.7 → lista de llegadas y ventana de registro; 3.8 → cola de seguimiento |
| D2 Pacientes, tutores y clientes sin cuenta → 3.0: registro del paciente y vínculos de tutela | → 3.1 menores vinculados y edad; → 3.2 registro del paciente |
| D3 Catálogos → 3.0: especialidades, costos, consultorios, turnos y políticas de cancelación | → 3.1 especialidades, costos, consultorios y turnos; → 3.2 precio de consulta, política de cancelación, turnos y rejilla; → 3.4 turnos y rejilla |
| D4 Jornadas y ausencias → 3.0: horarios laborales y ausencias | → 3.1 horarios laborales y ausencias; → 3.2 horarios laborales y ausencias; → 3.4 horarios laborales y ausencias |
| D5 Citas → 3.0: horarios ocupados, citas y su estado, plazos vencidos, casos de seguimiento | → 3.1 horarios ocupados; → 3.2 citas del doctor y del paciente; → 3.4 cita original, caso de seguimiento y horarios ocupados del doctor; → 3.5 citas no pagadas con plazo vencido; → 3.6 cita y su estado; → 3.7 citas por registrar; → 3.8 caso de seguimiento |
| 3.0 → D5 Citas: cita reservada o sin costo, vencimiento, cancelación, inasistencia, caso de seguimiento | 3.2 → cita reservada con datos congelados y plazo de pago; 3.4 → cita sin costo vinculada con la original; 3.5 → estado vencida y horario liberado; 3.6 → cancelación y su motivo; 3.7 → inasistencia; 3.8 → caso de seguimiento y elección del paciente |
| 3.0 → D13 Registros de llegada: registro de llegada a consulta | 3.7 → registro de llegada a consulta |
| D13 Registros de llegada → 3.0: registros de llegada a consulta | → 3.7 registros de llegada |
| 3.0 → D11 Bitácoras de auditoría: eventos de estado de cita | 3.2 → evento de estado: creada; 3.4 → evento de estado: cita sin costo creada; 3.5 → evento de estado: vencida; 3.6 → evento de estado: cancelada; 3.7 → evento de estado: no acudió |

Internos a 3.0: 3.1 → 3.2, 3.2 → 3.3.

### Proceso 3.2 del nivel 1 y nivel 2

| Flujo del padre | Flujos del hijo |
| --- | --- |
| 3.1 → 3.2: horario elegido | → 3.2.1 horario elegido |
| D2 Pacientes, tutores y clientes sin cuenta → 3.2: registro del paciente | → 3.2.3 registro del paciente |
| D3 Catálogos → 3.2: precio de consulta, política de cancelación, turnos y rejilla | → 3.2.2 turnos y rejilla de 30 minutos; → 3.2.4 precio de consulta y política de cancelación |
| D4 Jornadas y ausencias → 3.2: horarios laborales y ausencias | → 3.2.2 horarios laborales y ausencias |
| D5 Citas → 3.2: citas del doctor y del paciente | → 3.2.2 citas del doctor que se traslapan con el horario; → 3.2.3 citas pendientes del paciente; → 3.2.4 confirmación de que el horario sigue libre |
| 3.2 → D5 Citas: cita reservada con datos congelados y plazo de pago | 3.2.4 → cita reservada con datos congelados y plazo de pago |
| 3.2 → D11 Bitácoras de auditoría: evento de estado: creada | 3.2.4 → evento de estado: creada |
| 3.2 → Paciente: motivos de rechazo | 3.2.5 → motivos de rechazo |
| 3.2 → Recepcionista: motivos de rechazo | 3.2.5 → motivos de rechazo |
| 3.2 → 3.3: cita reservada | 3.2.4 → cita reservada |

Internos a 3.2: 3.2.1 → 3.2.2, 3.2.2 → 3.2.3, 3.2.3 → 3.2.4, 3.2.1 → 3.2.5, 3.2.2 → 3.2.5, 3.2.3 → 3.2.5, 3.2.4 → 3.2.5.

## Almacenes de datos y tablas del modelo

Los almacenes agrupan las 58 tablas de `../07-data-model.md`. `medication` aparece en D3 por sus datos de catálogo (incluidos su clase de dispensación y su requisito de receta) y en D9 por su saldo de existencias.

| Almacén | Tablas |
| --- | --- |
| D1 cuentas, empleados y técnicos | `role`, `user_account`, `employee`, `doctor`, `technician`, `technician_qualification` (D-33) |
| D2 pacientes, tutores y clientes sin cuenta | `patient`, `guardian`, `patient_guardian` (D-34), `walk_in_customer` (D-45) |
| D3 catálogos | `specialty`, `consultation_room`, `service`, `specialty_service`, `medication` (datos de catálogo), `cancellation_policy`, `appointment_status`, `hospital_shift` (D-32) |
| D4 jornadas y ausencias | `schedule_block`, `doctor_unavailability` |
| D5 citas | `appointment`, `cancellation_request`, `consultation_follow_up_case` (D-36), `appointment_replacement` (D-42, D-43) |
| D6 pagos en línea | `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `guardian_access_grant` |
| D7 solicitudes de reembolso | `refund_request` |
| D8 registros clínicos | `medical_record`, `patient_allergy`, `self_reported_health_entry` (D-46), `patient_condition`, `consultation`, `consultation_addendum`, `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`, `prescription_email_attempt` (D-40), `service_order`, `service_result` (D-33) |
| D9 medicamentos y movimientos de existencias | `medication` (saldo de existencias), `stock_movement` |
| D10 ventas y órdenes de pago | `payment_order`, `payment_order_item` (D-25; el cajero lee solo estas de la consulta), `sale`, `sale_line`, `sale_incident`, `sale_void_request` (D-38) |
| D11 bitácoras de auditoría | `appointment_status_log`, `consultation_history_log`, `account_event_log` (D-27) |
| D12 solicitudes de servicios e historial de realización | `service_booking`, `service_request`, `service_request_log`, `service_payment_incident` (D-26) |
| D13 registros de llegada | `check_in` (D-33) |
