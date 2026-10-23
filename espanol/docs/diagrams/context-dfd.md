# Diagrama de contexto y diagramas de flujo de datos (contexto, niveles 0, 1 y 2)

Estado: borrador v1.0, 2026-10-22 (actualización por D-42–D-49); las fuentes Graphviz se sustituyeron por estas tablas el 2026-10-18, con elementos y etiquetas idénticos, y el conjunto se reestructuró según D-29 en cuatro diagramas separados en notación Gane y Sarson. La actualización del 2026-10-22 agrega el proceso 3.8 del nivel 1 para las citas de consulta de seguimiento y de reposición sin costo (D-42, D-43) y reetiqueta flujos para la ventana de registro de llegada a una consulta y la inasistencia (D-43), la validación del reembolso por el administrador solo con datos administrativos (D-42), las reservas diurnas de servicio el mismo día de recepción (D-44) y los registros del cliente sin cuenta y del tutor (D-45), los servicios nocturnos reservados y pagados solo en línea (D-44), la vinculación automática de la cuenta adulta a los 18 años (D-45), los datos de salud reportados por el paciente (D-46), la reactivación de recepcionistas por el administrador (D-47), la generación de resultados (D-48) y la verificación de receta según la clase de dispensación (D-49); el almacén D2 ahora también guarda registros de clientes sin cuenta y la entidad `Cliente sin registro` pasa a llamarse `Cliente sin cuenta`, se agregan dos flujos al nivel 0 y diez al nivel 1, y los flujos del nivel 2 no cambian. Las fuentes XML editables de draw.io derivadas de estas tablas se guardan en `espanol/diagramas/` a petición del propietario del proyecto del 2026-10-22; estas tablas prevalecen. La actualización del 2026-10-21 agregó el proceso 9.0 (registro de llegada y asignación de técnico, D-33) y el almacén D13, sustituyó a quien realiza el servicio genérico por el técnico como entidad externa (D-33) y agregó los flujos de tutores y menores (D-34), la asignación de cuentas de D-35, el seguimiento de consultas incompletas y la revisión del administrador (D-36), la cancelación de servicios y el vencimiento de reservas (D-37), la verificación de recetas y las solicitudes de anulación de venta (D-38), el servicio de pago simulado (D-38), los intentos automáticos de correo sin reintento del doctor (D-40) y los turnos y la rejilla de espacios en los niveles 1 y 2 (D-32). Versiones anteriores agregaron los flujos de recepción sobre cuentas de cajero (D-28), la entrega por correo de la receta definitiva (D-31), la consulta en progreso con autoguardado y el cierre explícito (D-30), las reservas de servicios, el proceso de realización 8.0 y el almacén D12 (D-26), y el flujo de eventos de cuenta (D-27). Definición textual canónica del entregable de flujo de datos de la primera evaluación (S2): cada proceso, entidad externa, almacén de datos y flujo etiquetado de los cuatro diagramas, en tablas. Las imágenes se encargan a Claude Design a partir del brief en español [`../briefs/context-dfd.md`](../briefs/context-dfd.md) y el repositorio no las genera; el resultado se registra en el brief. El sistema descrito es el caso ficticio de `../01-problem-statement.md`; los flujos marcados (D-24) siguen las correcciones de revisión adoptadas, los marcados (propuesto) o con una referencia P-* o PRN-* dependen de preguntas abiertas o propuestas, y nada aquí está implementado.

## Convenciones

Los cuatro diagramas usan la notación Gane y Sarson (D-29).

| Símbolo | Significado | Identificación |
| --- | --- | --- |
| Rectángulo redondeado dividido en dos compartimentos | Proceso que transforma datos: el compartimento superior lleva el número del proceso y el inferior su nombre | `0` para todo el sistema en el diagrama de contexto; `1.0`–`9.0` en el nivel 0; `3.1`–`3.8` en el nivel 1; `3.2.1`–`3.2.6` en el nivel 2 |
| Rectángulo | Entidad externa (persona o sistema fuera del límite) | Solo el nombre |
| Rectángulo abierto con compartimento de identificador | Almacén de datos, cerrado a la izquierda y abierto a la derecha | `D1`–`D13`, relacionados con tablas más abajo |
| Rectángulo abierto con una línea vertical adicional a la izquierda | El mismo almacén dibujado más de una vez en un diagrama para evitar cruces de flujos; cada copia es el mismo almacén | Mismo identificador del almacén |
| Flecha dirigida con etiqueta | Flujo de datos; la etiqueta nombra los datos, no la acción | — |
| Rectángulo redondeado punteado (solo nivel 2) | Proceso hermano del diagrama de nivel 1, mostrado solo como origen o destino de un flujo que cruza el límite del proceso descompuesto; no forma parte de la descomposición | Número del proceso hermano |

El servicio de pago en línea es una entidad externa (D-04); en la versión académica es un simulador con una línea de captura ficticia y un botón de pago simulado, y no se integra ningún proveedor real (D-38); un proveedor de producción sigue en P-01 (IQ-03). El servicio de entrega de correo es una entidad externa (D-31): el proceso 5.0 le envía solo la dirección destinataria, el PDF de la receta definitiva y la clave de idempotencia, en como máximo tres intentos automáticos a los 0 minutos, 5 minutos y 1 hora después del primero (D-40), y recibe el resultado de cada intento y el identificador del mensaje; ningún flujo del doctor inicia ni reintenta una entrega, el doctor ve el estado de envío en solo lectura y el paciente lo ve en su historial; la selección del proveedor sigue en P-25. Según D-30 el doctor envía la consulta en progreso y sus entradas para la receta, que 5.0 autoguarda en D8 como revisión guardada; solo el cierre explícito de la consulta escribe la receta definitiva, las órdenes, el estado Atendida y el historial, y el registro de entrega pendiente y su calendario de intentos se leen de D8 para los intentos automáticos (RN-45/RN-46). El cliente sin cuenta compra a través de caja y aparece como entidad externa porque la fuente permite ventas a personas sin registro de paciente (RN-16); un cliente sin cuenta que recibe un servicio presencial da sus datos a recepción en persona, así que la entidad Recepcionista captura ese registro (D-45). La entidad Paciente también representa a un tutor con cuenta que actúa por los menores vinculados mediante el rol de paciente (D-34); hasta que quien fue menor crea una cuenta adulta, cada flujo hacia la entidad Paciente también lleva la información del menor vinculado a ese tutor, y después ninguna (D-45). Un tutor sin cuenta participa solo en persona, mediante el registro de llegada de recepción y, en el servicio presencial de un menor, un registro de tutor sin cuenta (D-45). El técnico es una entidad externa por los datos que aporta (servicio realizado, resultado): es un registro de personal gestionado sin cuenta y no un sexto rol (D-33), se conecta solo con 8.0, y el canal por el que se registran su inicio, su fin y su resultado sigue pendiente (P-21). Recepción registra la llegada de todo paciente antes de una consulta o servicio y asigna al técnico en el proceso 9.0 (D-33); el registro de llegada a una consulta se acepta desde 15 minutos antes hasta 15 minutos después del inicio congelado, y cuando termina esa tolerancia sin registro de llegada, recepción registra la inasistencia (estado 7, sin reembolso) en 4.0, que lee de D13 la falta de registro de llegada (D-43). La inasistencia es una acción de recepción, nunca una inferencia automática, y si la ventana aplica a los servicios sigue pendiente (P-33). El proceso 3.8 del nivel 1 reserva, a solicitud de recepción, la cita de seguimiento sin costo de una consulta incompleta (D-42) y la cita de reposición sin costo después de una inasistencia a consulta (D-43): la nueva cita se vincula con la cita original y su caso, no lleva línea de captura y nunca llega a 3.3 ni al servicio de pago; los servicios no tienen reprogramación sin costo. Quién reserva una reposición por inasistencia, su ventana de reserva y sus límites, y su estado siguen pendientes (P-34), igual que la correspondencia del caso de consulta incompleta con los estados (P-28). Durante los turnos matutino y vespertino, recepción reserva servicios el mismo día para una persona que está en el hospital sin el mínimo de 24 horas (D-44) y registra mediante 1.0 al cliente sin cuenta (nombre, género, fecha de nacimiento, un medio de contacto) y al tutor presente de un menor (D-45; valores de género P-09); recepción no cobra nada, el cajero cobra según las reglas de servicios en el hospital (D-26), y si esa reserva también puede pagarse en línea sigue pendiente (P-24). Un servicio nocturno existe solo cuando se reservó y se pagó en línea por anticipado, y ningún servicio se vende en persona de noche (D-44). Los pagos y reembolsos de consultas en línea (procesos 3.0 y 4.0, almacenes D6 y D7) nunca se conectan con el cajero, cuyo único proceso es 6.0 para ventas de medicamentos y servicios adicionales, con solo ventas de medicamentos de noche (D-04; D-32; D-44); el cajero verifica la receta según la clase de dispensación leída de D3, donde las fracciones I–IV del art. 226 de la LGS la requieren (D-49). Recepción no tiene flujos desde D8 y nunca recibe resultados ni registros clínicos (D-33). El administrador lee los registros del hospital mediante 7.0, nunca una consulta en progreso (D-35), valida los reembolsos por consulta incompleta en 4.0 solo con datos administrativos del caso y decide las anulaciones de venta en 6.0 (D-36; D-38; D-42); la conversación en persona del administrador con el doctor ocurre fuera del sistema y no es un flujo de datos, y solo se registran la decisión, su motivo, el administrador, la hora y el resultado del reembolso (D-42). Quién declara una consulta incompleta sigue pendiente (P-28), y el flujo que lleva el caso lo indica. Los flujos de cuentas y registros de recepción (D-35; D-45) llegan solo al proceso 1.0, que escribe cuentas, empleados y técnicos en D1 y pacientes, tutores y registros de clientes sin cuenta en D2, y sus eventos van a D11; ahí el administrador crea, desactiva y reactiva cuentas de recepcionista (D-47). Cuando quien fue menor crea la cuenta adulta, 1.0 la vincula con el expediente y el historial existentes del paciente y termina el vínculo de tutela en la misma operación (D-45). Una actualización de alergias, estatura o peso reportados por el paciente entra a D8 mediante 1.0 como una entrada nueva que conserva los valores anteriores y nunca cambia una entrada de un clínico (D-46); cómo se etiquetan y muestran ambas fuentes sigue pendiente (P-32). El proceso 8.0 genera el resultado simulado una vez que llega el inicio programado y está registrada la llegada, o en el punto de término de una reserva el mismo día (D-48); sus plantillas aún no existen (P-30).

## Conjunto de diagramas y procesos padre

| Diagrama | Nombre del artefacto (español) | Descompone | Contenido |
| --- | --- | --- | --- |
| Diagrama de contexto | `dfd-context-es` | — | Todo el sistema de gestión hospitalaria como proceso 0 con sus nueve entidades externas y flujos principales |
| DFD de nivel 0 | `dfd-level-0-es` | Proceso 0 del diagrama de contexto | Procesos principales 1.0–9.0 y almacenes D1–D13 |
| DFD de nivel 1 | `dfd-level-1-p3-scheduling-es` | Proceso 3.0 del nivel 0, "Agendar citas y servicios, verificar prepago en línea" | Subprocesos 3.1–3.8 |
| DFD de nivel 2 | `dfd-level-2-p3-2-reservation-es` | Proceso 3.2 del nivel 1, "Validar reglas y reservar horario" | Subprocesos 3.2.1–3.2.6 |

Si este conjunto cumple la redacción de S2 "tres diagramas de contexto, niveles 0, 1 y 2" se confirma con el profesor (IQ-01); la lectura del equipo es D-29.

## Diagrama de contexto

Todo el sistema de gestión hospitalaria es un proceso (0); solo aparecen las entidades externas y los flujos principales entre ellas y el sistema. En este nivel no se dibujan almacenes.

**Procesos**

| Número | Nombre |
| --- | --- |
| 0 | Sistema de gestión hospitalaria |

**Entidades externas:** Paciente, Doctor, Cliente sin cuenta, Técnico (registro de personal sin cuenta, D-33), Recepcionista, Cajero, Administrador, Servicio de pago en línea (simulado, D-38), Servicio de entrega de correo (proveedor pendiente, P-25).

**Almacenes de datos:** Ninguno en este nivel.

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 0 | datos de registro y credenciales, cuenta adulta de quien fue menor (D-45), menores vinculados (tutor, D-34), actualizaciones de alergias, estatura y peso reportados por el paciente (D-46), solicitud de cita, selección de servicios, reserva solo de servicios, cancelación, elección de seguimiento o reembolso (D-36) |
| 2 | 0 | Paciente | acceso por rol, menores vinculados y aviso de mayoría de edad (D-34, D-45), datos de salud reportados por el paciente (D-46), horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, confirmación de la cita sin costo (D-42, D-43), estado de pago y de reserva, estado de cancelación y reembolso, estado del caso de seguimiento (D-36), orden de pago pendiente (D-25), estado del servicio y resultados simulados (D-26, D-33), estado de envío de la receta (D-40) |
| 3 | Doctor | 0 | credenciales, consulta en progreso (autoguardado), entradas para la receta, cierre de consulta, solicitud de servicio, servicio realizado, corrección clínica, solicitud de cancelación |
| 4 | 0 | Doctor | acceso por rol, agenda propia, datos clínicos dentro de la ventana de acceso, resultados de servicios pertinentes (P-30), estado de guardado, receta definitiva y estado de envío (solo lectura) |
| 5 | Cliente sin cuenta | 0 | artículos solicitados y pago (a través de caja) |
| 6 | 0 | Cliente sin cuenta | comprobante de venta |
| 7 | Técnico (registro de personal sin cuenta, D-33) | 0 | servicio realizado, inicio y fin, resultado, evidencia (canal de registro pendiente, P-21) |
| 8 | 0 | Técnico (registro de personal sin cuenta, D-33) | servicios asignados por realizar |
| 9 | Recepcionista | 0 | credenciales; registros de pacientes, doctores, recepcionistas, técnicos y cajeros; bajas y reactivaciones de pacientes, doctores, cajeros y técnicos (D-35); registros del cliente sin cuenta y del tutor acompañante, sin crear cuenta (D-45); habilitaciones de técnicos (P-21); bloques de horario; reservas y cancelaciones a nombre de otros; reservas diurnas de servicio el mismo día (D-44); citas de consulta de seguimiento o de reposición sin costo (D-42, D-43; P-34); registro de llegada dentro de la ventana de la consulta (D-43) y asignación de técnico (D-33); aprobaciones, resoluciones de desenlace, inasistencias a consulta (D-43), registro del caso de consulta incompleta (si recepción lo declara está pendiente, P-28), consultas de auditoría |
| 10 | 0 | Recepcionista | acceso por rol, identificadores emitidos y estados de cuentas y registros (D-35); agenda general, horarios disponibles, motivos de rechazo, folio de reserva de servicios, confirmación de la cita sin costo; lista de llegadas, ventana de registro de llegada de la consulta (D-43) y técnicos habilitados disponibles (D-33); cola de seguimiento (D-24) y casos de consulta incompleta en espera de cita de seguimiento (D-42); entradas de bitácora (solo metadatos) |
| 11 | Cajero | 0 | credenciales, líneas de venta (solo medicamentos de noche, D-32, D-44) y pago cobrado, verificación de receta (D-38, D-49), incidencia de venta, solicitud de anulación (D-38) |
| 12 | 0 | Cajero | acceso por rol, órdenes de pago pendientes (solo datos de venta), precios, existencias, requisito de receta (D-49), comprobante, estado de la solicitud de anulación |
| 13 | Administrador | 0 | credenciales, alta, baja y reactivación de cuentas de recepcionista (D-35, D-47), catálogos, indicadores de servicio, entradas de inventario, consultas de auditoría y de registros del hospital, revisión de incidencias, decisiones de anulación y de reembolso por consulta incompleta (D-36, D-38, D-42) |
| 14 | 0 | Administrador | acceso por rol, estados de cuentas de recepcionista (D-35, D-47), entradas de bitácora, registros del hospital en solo lectura salvo consultas en progreso (D-35), cola de revisión (D-47): incidencias de venta, solicitudes de anulación, solicitudes de reembolso por consulta incompleta sin contenido clínico (D-42), incidencias de servicios no pagados y revisiones de servicio personalizado |
| 15 | Servicio de pago en línea (simulado, D-38) | 0 | notificación de pago (referencia, monto, hora de pago del proveedor, id de transacción), resultado del reembolso |
| 16 | 0 | Servicio de pago en línea (simulado, D-38) | línea de captura emitida, solicitud de reembolso |
| 17 | 0 | Servicio de entrega de correo (proveedor pendiente, P-25) | dirección destinataria, PDF de receta definitiva, clave de idempotencia, intentos automáticos a los 0 min, +5 min y +1 h (D-40) |
| 18 | Servicio de entrega de correo (proveedor pendiente, P-25) | 0 | resultado de entrega por intento, identificador de mensaje del proveedor (D-40) |

## DFD de nivel 0: procesos principales y almacenes de datos

Descompone el proceso 0 del diagrama de contexto. Cada flujo externo del diagrama de contexto reaparece aquí dividido por proceso (primera tabla de balanceo más abajo). Los almacenes se dibujan junto a cada proceso que los usa; un almacén dibujado más de una vez lleva la marca de duplicado.

**Procesos**

| Número | Nombre |
| --- | --- |
| 1.0 | Gestionar acceso y cuentas |
| 2.0 | Mantener catálogos y horarios |
| 3.0 | Agendar citas y servicios, verificar prepago en línea |
| 4.0 | Gestionar cancelaciones, desenlaces y reembolsos en línea |
| 5.0 | Atender consultas y emitir recetas |
| 6.0 | Vender medicamentos y servicios (caja) |
| 7.0 | Registrar y consultar bitácoras de auditoría y registros del hospital |
| 8.0 | Realizar servicios y registrar resultados e historial |
| 9.0 | Registrar llegada de pacientes y asignar técnicos |

**Entidades externas:** Paciente, Doctor, Cajero, Recepcionista, Administrador, Servicio de pago en línea (simulado, D-38), Servicio de entrega de correo (proveedor pendiente, P-25), Cliente sin cuenta, Técnico (registro de personal sin cuenta, D-33).

**Almacenes de datos**

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D1 | Cuentas, empleados y técnicos | 1.0, 9.0 |
| D2 | Pacientes, tutores y clientes sin cuenta | 1.0, 3.0, 5.0, 6.0, 7.0, 9.0 |
| D3 | Catálogos | 2.0, 3.0, 5.0, 6.0 |
| D4 | Jornadas | 2.0, 3.0 |
| D5 | Citas | 2.0, 3.0, 4.0, 5.0, 9.0 |
| D6 | Líneas de captura y eventos del proveedor | 3.0 |
| D7 | Solicitudes de reembolso | 3.0, 4.0 |
| D8 | Registros clínicos | 1.0, 5.0, 7.0, 8.0 |
| D9 | Medicamentos y movimientos de existencias | 2.0, 6.0 |
| D10 | Ventas y órdenes de pago | 5.0, 6.0 |
| D11 | Bitácoras de auditoría | 1.0, 3.0, 4.0, 5.0, 7.0 |
| D12 | Solicitudes de servicios e historial de realización | 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0 |
| D13 | Registros de llegada | 4.0, 5.0, 8.0, 9.0 |

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 1.0 | datos de registro (nombre, fecha de nacimiento, correo, contraseña; alergias, estatura, peso y teléfono opcionales), credenciales, cuenta adulta de quien fue menor (D-45), menores vinculados (tutor, D-34), actualizaciones de alergias, estatura y peso reportados por el paciente (D-46) |
| 2 | Doctor | 1.0 | credenciales |
| 3 | Cajero | 1.0 | credenciales |
| 4 | Recepcionista | 1.0 | credenciales; registros de pacientes, doctores, recepcionistas, técnicos y cajeros; bajas y reactivaciones de pacientes, doctores, cajeros y técnicos (D-35); registro del cliente sin cuenta (nombre, género, fecha de nacimiento, un medio de contacto) y registro del tutor acompañante de un menor (también parentesco), sin crear cuenta (D-45; valores de género P-09); habilitaciones de técnicos (P-21) |
| 5 | Administrador | 1.0 | credenciales, alta, baja y reactivación de cuentas de recepcionista (D-35, D-47) |
| 6 | 1.0 | Paciente | acceso por rol, menores vinculados, aviso de mayoría de edad (D-34), datos de salud reportados por el paciente (D-46; presentación P-32) |
| 7 | 1.0 | Doctor | acceso por rol |
| 8 | 1.0 | Cajero | acceso por rol |
| 9 | 1.0 | Recepcionista | acceso por rol, identificadores emitidos, estados de cuentas y registros (D-35) |
| 10 | 1.0 | Administrador | acceso por rol, estados de cuentas de recepcionista (D-35, D-47) |
| 11 | 1.0 | D1 Cuentas, empleados y técnicos | datos de cuenta, empleado y técnico, habilitaciones, identificador emitido, estado de cuenta y de registro |
| 12 | D1 Cuentas, empleados y técnicos | 1.0 | identificador de acceso, hash de credencial, rol y estado de cuenta |
| 13 | 1.0 | D2 Pacientes, tutores y clientes sin cuenta | paciente registrado, tutor y vínculos de tutela, cuenta adulta vinculada al expediente existente y vínculo de tutela terminado (D-45), registros del cliente sin cuenta y del tutor acompañante (D-45) |
| 14 | 1.0 | D11 Bitácoras de auditoría | eventos de cuentas y registros: alta, emisión de identificador, baja, reactivación, vinculación de la cuenta adulta y fin del vínculo de tutela, accesos (D-27, D-35, D-45) |
| 15 | Administrador | 2.0 | actualizaciones de catálogo, indicadores y asignaciones de servicios, entradas de inventario |
| 16 | Recepcionista | 2.0 | bloques de horario, ausencias |
| 17 | 2.0 | D3 Catálogos | especialidades, consultorios, servicios, precios |
| 18 | 2.0 | D4 Jornadas | bloques de horario |
| 19 | D5 Citas | 2.0 | citas futuras (validación de cambios) |
| 20 | 2.0 | D9 Medicamentos y movimientos de existencias | movimientos de inventario |
| 21 | Paciente | 3.0 | solicitud de cita, selección de servicios, reserva solo de servicios, propia o de un menor vinculado (D-34) |
| 22 | Recepcionista | 3.0 | reserva a nombre del paciente; reserva diurna de servicio el mismo día para una persona en el hospital (D-44); cita de consulta de seguimiento o de reposición por inasistencia, sin costo y vinculada con la original (D-42, D-43; P-34) |
| 23 | 3.0 | Recepcionista | agenda general, horarios disponibles, motivos de rechazo, folio de reserva de servicios, confirmación de la cita sin costo (D-42, D-43, D-44) |
| 24 | D2 Pacientes, tutores y clientes sin cuenta | 3.0 | registro del paciente, vínculos de tutela y edad (D-34, D-45), registros del cliente sin cuenta y del tutor (D-45) |
| 25 | D3 Catálogos | 3.0 | especialidades, costos, consultorios, políticas de consulta y de servicios, precios de servicios e indicadores en línea, turnos y rejilla (D-32) |
| 26 | D4 Jornadas | 3.0 | horarios laborales, ausencias |
| 27 | D5 Citas | 3.0 | horarios ocupados, citas pendientes, plazos, cita original y caso de seguimiento (D-42, D-43) |
| 28 | 3.0 | D5 Citas | reservación (intervalo de dos horas, turno), plazo de pago, estado 1/2/3, cita sin costo vinculada con la original sin línea de captura (D-42, D-43; estado P-34) |
| 29 | 3.0 | D6 Líneas de captura y eventos del proveedor | línea de captura, eventos del proveedor, resultados de conciliación |
| 30 | D6 Líneas de captura y eventos del proveedor | 3.0 | líneas de captura, eventos previos del proveedor |
| 31 | 3.0 | D7 Solicitudes de reembolso | pago verificado no aplicado para reembolso (D-24) |
| 32 | 3.0 | Servicio de pago en línea (simulado, D-38) | línea de captura emitida |
| 33 | Servicio de pago en línea (simulado, D-38) | 3.0 | notificación de pago |
| 34 | 3.0 | Paciente | horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, estado de pago, folio de reserva de servicios, aviso de mayoría de edad (D-34, D-45), confirmación de la cita sin costo (D-42, D-43) |
| 35 | 3.0 | D12 Solicitudes de servicios e historial de realización | reservas de servicios con plazo y política de servicios congelada, reservas de recepción el mismo día (D-44), solicitudes de servicio de reservas, marca de prepagado, vencimiento (D-26, D-37) |
| 36 | 3.0 | D11 Bitácoras de auditoría | eventos de estado de cita |
| 37 | Paciente | 4.0 | cancelación de cita o de servicio, elección de seguimiento o reembolso de una consulta incompleta (D-36, D-42) |
| 38 | Doctor | 4.0 | solicitud de cancelación |
| 39 | Recepcionista | 4.0 | aprobación, cancelación a nombre de otro, resolución de desenlace, inasistencia a consulta tras la tolerancia de 15 minutos (D-43), registro del caso de consulta incompleta (si recepción lo declara está pendiente, P-28) |
| 40 | D5 Citas | 4.0 | cita, inicio congelado, pago, caso de seguimiento |
| 41 | 4.0 | D5 Citas | estado 4/5/7 (inasistencia sin reembolso, D-43), datos de cancelación, caso de seguimiento y elección del paciente, decisión de reembolso con motivo, administrador y hora, caso cerrado tras un reembolso aprobado (D-36, D-42; P-28) |
| 42 | 4.0 | D7 Solicitudes de reembolso | derecho a reembolso (bandas de consulta o de servicios, D-37, D-44, o 100 % aprobado por consulta incompleta, D-42) |
| 43 | D7 Solicitudes de reembolso | 4.0 | estado del reembolso |
| 44 | 4.0 | Servicio de pago en línea (simulado, D-38) | solicitud de reembolso |
| 45 | Servicio de pago en línea (simulado, D-38) | 4.0 | resultado del reembolso |
| 46 | 4.0 | Paciente | estado de cancelación y reembolso, estado del caso de seguimiento y resultado de la revisión del reembolso (D-36, D-42) |
| 47 | 4.0 | Recepcionista | cola de seguimiento (D-24), casos de consulta incompleta en espera de cita de seguimiento, solo datos administrativos (D-42) |
| 48 | 4.0 | D11 Bitácoras de auditoría | eventos de estado de cita |
| 49 | Doctor | 5.0 | consulta en progreso (autoguardado), entradas para la receta, cierre de consulta, solicitud de servicio, servicio realizado, corrección clínica |
| 50 | D5 Citas | 5.0 | cita pagada o cita de seguimiento o de reposición sin costo, ventana de acceso (D-42, D-43) |
| 51 | D2 Pacientes, tutores y clientes sin cuenta | 5.0 | datos del paciente |
| 52 | D8 Registros clínicos | 5.0 | expediente clínico, datos de salud reportados por el paciente separados de las entradas clínicas (D-46; P-32), última consulta guardada, resultados de servicios pertinentes (P-30), envíos pendientes y calendario de intentos (D-40) |
| 53 | D3 Catálogos | 5.0 | catálogo de servicios (general y de especialidad) |
| 54 | 5.0 | D8 Registros clínicos | revisión guardada de la consulta, receta definitiva, orden de servicio, registro de envío de receta e intentos (D-40), versiones clínicas |
| 55 | 5.0 | D5 Citas | estado 6 atendida |
| 56 | 5.0 | Doctor | agenda propia, datos clínicos dentro de la ventana de acceso, resultados de servicios pertinentes (P-30), estado de guardado, receta definitiva y estado de envío (solo lectura) |
| 57 | 5.0 | D11 Bitácoras de auditoría | eventos del historial de consultas |
| 58 | 5.0 | D10 Ventas y órdenes de pago | orden de pago pendiente en hospital (D-25, D-26) |
| 59 | 5.0 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio, servicios realizados |
| 60 | 5.0 | Paciente | orden de pago pendiente (folio, artículos, total), estado de envío de la receta (D-40) |
| 61 | Cliente sin cuenta | 6.0 | artículos solicitados y pago (a través de caja) |
| 62 | Cajero | 6.0 | líneas de venta (solo medicamentos de noche, D-32, D-44), verificación de receta según la clase de dispensación (D-38, D-49), pago cobrado, reporte de incidencia, solicitud de anulación (D-38) |
| 63 | Administrador | 6.0 | revisión de incidencias, decisión de anulación (D-38) |
| 64 | D10 Ventas y órdenes de pago | 6.0 | orden de pago pendiente (solo datos de venta) |
| 65 | D12 Solicitudes de servicios e historial de realización | 6.0 | líneas de servicio obligatorias, marcas de prepagado, indicador de receta |
| 66 | D3 Catálogos | 6.0 | servicios y precios, clase de dispensación y requisito de receta del medicamento: fracciones I–IV, banderas de antibióticos (D-38, D-49), alcance de caja por turno (D-32) |
| 67 | D9 Medicamentos y movimientos de existencias | 6.0 | precio y existencias de medicamentos |
| 68 | D2 Pacientes, tutores y clientes sin cuenta | 6.0 | nombre del paciente registrado o del cliente sin cuenta (D-45) |
| 69 | 6.0 | D9 Medicamentos y movimientos de existencias | disminución de existencias |
| 70 | 6.0 | D10 Ventas y órdenes de pago | venta, comprobante, verificación de receta, incidencia, solicitud y decisión de anulación |
| 71 | 6.0 | D12 Solicitudes de servicios e historial de realización | vínculo de pago en caja, solicitud de servicio sin cita |
| 72 | 6.0 | Cajero | órdenes de pago pendientes (solo datos de venta), comprobante, precios, existencias, requisito de receta (D-49), estado de la solicitud de anulación |
| 73 | 6.0 | Cliente sin cuenta | comprobante de venta |
| 74 | 6.0 | Administrador | incidencias de venta y solicitudes de anulación para revisión (D-24, D-38) |
| 75 | Recepcionista | 7.0 | consulta de auditoría |
| 76 | Administrador | 7.0 | consulta de auditoría, consulta de registros del hospital (D-35) |
| 77 | D11 Bitácoras de auditoría | 7.0 | entradas de bitácora |
| 78 | 7.0 | Recepcionista | entradas de bitácora (solo metadatos) |
| 79 | 7.0 | Administrador | entradas de bitácora, registros del hospital en solo lectura (D-35) |
| 80 | Técnico (registro de personal sin cuenta, D-33) | 8.0 | servicio realizado, inicio y fin, resultado, evidencia (canal de registro pendiente, P-21) |
| 81 | D12 Solicitudes de servicios e historial de realización | 8.0 | servicios pagados, listos o programados con técnico asignado e inicio programado, reservas de recepción el mismo día (D-44, D-48) |
| 82 | 8.0 | D12 Solicitudes de servicios e historial de realización | estado de realización, correcciones, historial de solo inserción |
| 83 | 8.0 | Técnico (registro de personal sin cuenta, D-33) | servicios asignados por realizar |
| 84 | 8.0 | Paciente | estado del servicio, resultados simulados: reportes PDF y gráficas (D-33) |
| 85 | 8.0 | Administrador | incidencias de servicios no pagados, revisiones de servicio personalizado |
| 86 | 5.0 | Servicio de entrega de correo (proveedor pendiente, P-25) | dirección destinataria, PDF de receta definitiva, clave de idempotencia, intentos automáticos a los 0 min, +5 min y +1 h (D-40) |
| 87 | Servicio de entrega de correo (proveedor pendiente, P-25) | 5.0 | resultado de entrega por intento, identificador de mensaje del proveedor (D-40) |
| 88 | D2 Pacientes, tutores y clientes sin cuenta | 1.0 | registro del paciente, vínculos de tutela, fecha de nacimiento (mayoría de edad) |
| 89 | 1.0 | D8 Registros clínicos | alergias autorreportadas en el alta (ubicación propuesta, P-32) |
| 90 | D12 Solicitudes de servicios e historial de realización | 4.0 | reserva de servicios, inicio congelado del servicio, pago, política de servicios (D-37) |
| 91 | 4.0 | D12 Solicitudes de servicios e historial de realización | reserva de servicios o servicio cancelado (D-37) |
| 92 | Administrador | 4.0 | decisión de reembolso por consulta incompleta: aprobación o rechazo con motivo (D-36, D-42) |
| 93 | 4.0 | Administrador | solicitudes de reembolso por consulta incompleta para revisión, solo datos administrativos del caso, sin contenido clínico (D-36, D-42) |
| 94 | D13 Registros de llegada | 5.0 | registro de llegada de la cita (D-33) |
| 95 | D2 Pacientes, tutores y clientes sin cuenta | 7.0 | registros de pacientes, tutores y clientes sin cuenta (lectura del administrador, D-35, D-45) |
| 96 | D8 Registros clínicos | 7.0 | registros clínicos, recetas y resultados, nunca una consulta en progreso (D-35) |
| 97 | D12 Solicitudes de servicios e historial de realización | 7.0 | historial de servicios (lectura del administrador, D-35) |
| 98 | 8.0 | D8 Registros clínicos | resultados simulados de servicios: reporte PDF y gráfica generados al inicio programado con registro de llegada, o en el punto de término de una reserva el mismo día (D-48; plantillas y casos límite pendientes, P-30) |
| 99 | D8 Registros clínicos | 8.0 | resultados de servicios para el historial de servicios del paciente |
| 100 | D13 Registros de llegada | 8.0 | registro de llegada del servicio (D-33, D-48) |
| 101 | Recepcionista | 9.0 | registro de llegada en persona (consulta desde el inicio − 15 min hasta el inicio + 15 min, D-43; ventana de servicios pendiente, P-33; tutor presente para un menor), asignación de técnico (D-33) |
| 102 | D5 Citas | 9.0 | citas pagadas o sin costo por registrar, inicio congelado (D-43) |
| 103 | D12 Solicitudes de servicios e historial de realización | 9.0 | servicios programados y reservas de recepción el mismo día por registrar (D-44), asignaciones de técnicos (disponibilidad) |
| 104 | D2 Pacientes, tutores y clientes sin cuenta | 9.0 | identidad del paciente, tutores vinculados, registros del cliente sin cuenta y del tutor (D-45) |
| 105 | D1 Cuentas, empleados y técnicos | 9.0 | técnicos activos y sus habilitaciones |
| 106 | 9.0 | D13 Registros de llegada | registro de llegada |
| 107 | 9.0 | D12 Solicitudes de servicios e historial de realización | técnico asignado como quien realiza, actor y hora de la asignación (D-33) |
| 108 | 9.0 | Recepcionista | lista de llegadas, ventana de registro de llegada de la consulta (D-43), técnicos habilitados disponibles |
| 109 | D12 Solicitudes de servicios e historial de realización | 3.0 | reservas de servicios con plazo de pago vencido (D-37) |
| 110 | D8 Registros clínicos | 1.0 | entradas propias de salud reportadas por el paciente (D-46) |
| 111 | D13 Registros de llegada | 4.0 | registro de llegada de la consulta, o ninguno al inicio + 15 min (D-43) |

## DFD de nivel 1: descomposición del proceso 3.0

Padre: proceso 3.0 del nivel 0, "Agendar citas y servicios, verificar prepago en línea". Conserva todas las entradas y salidas externas de 3.0 (segunda tabla de balanceo más abajo) y no introduce ninguna entidad externa ausente de los flujos del padre. El reembolso en sí (solicitud al servicio de pago, resultado y estado para el paciente) pertenece a 4.0 y no se repite aquí; 3.6 solo registra el derecho a reembolsar un pago no aplicado. Las consultas ocupan cuatro espacios de 30 minutos dentro del turno matutino o vespertino y los servicios dos espacios en cualquier turno (D-32); las reservas de servicios siguen la ventana de 24 horas a tres meses, el plazo `created_at` + 8 horas y la política de servicios congelada (D-37). El proceso 3.8 reserva, a solicitud de recepción, la cita de seguimiento sin costo de una consulta incompleta (D-42) y la cita de reposición sin costo después de una inasistencia a consulta (D-43): se vincula con la cita original y su caso, no lleva línea de captura y no pasa por 3.2 ni por 3.3, así que para ella no se dibujan la ventana de RN-01, RN-03 ni el plazo de pago de ocho horas; si aplican, quién reserva una reposición por inasistencia y su estado siguen pendientes (P-34). La reserva diurna de servicio el mismo día de recepción (D-44) para un paciente o un registro de cliente sin cuenta (D-45) pasa por 3.7, y el aviso de mayoría de edad aparece al reservar una consulta (3.1) o un servicio (3.7) (D-45).

**Procesos**

| Número | Nombre |
| --- | --- |
| 3.1 | Seleccionar especialidad, doctor, fecha, horario y servicios |
| 3.2 | Validar reglas y reservar horario |
| 3.3 | Emitir comprobante de cita y línea de captura |
| 3.4 | Recibir y verificar notificación del proveedor |
| 3.5 | Vencer citas y reservas de servicios no pagadas (por tiempo) |
| 3.6 | Apartar eventos tardíos o sin coincidencia para seguimiento |
| 3.7 | Reservar solo servicios (sin consulta) |
| 3.8 | Reservar cita de seguimiento o de reposición sin costo (D-42, D-43; P-34) |

**Entidades externas:** Paciente, Recepcionista, Servicio de pago en línea (simulado, D-38).

**Almacenes de datos**

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes, tutores y clientes sin cuenta | 3.1, 3.2, 3.7 |
| D3 | Catálogos | 3.1, 3.2, 3.7, 3.8 |
| D4 | Jornadas | 3.1, 3.2, 3.8 |
| D5 | Citas | 3.1, 3.2, 3.4, 3.5, 3.8 |
| D6 | Líneas de captura y eventos del proveedor | 3.3, 3.4, 3.6 |
| D7 | Solicitudes de reembolso | 3.6 |
| D11 | Bitácoras de auditoría | 3.2, 3.4, 3.5, 3.8 |
| D12 | Solicitudes de servicios e historial de realización | 3.2, 3.4, 3.5, 3.7 |

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 3.1 | solicitud de cita (especialidad, doctor, fecha, horario, servicios opcionales), propia o de un menor vinculado (D-34) |
| 2 | Recepcionista | 3.1 | reserva a nombre del paciente |
| 3 | D3 Catálogos | 3.1 | especialidades, costos, consultorios, servicios reservables en línea, turnos y rejilla (D-32) |
| 4 | D4 Jornadas | 3.1 | horarios laborales, ausencias |
| 5 | D5 Citas | 3.1 | horarios ocupados |
| 6 | 3.1 | Paciente | fechas y horarios de dos horas disponibles en los turnos matutino y vespertino (D-32), aviso de mayoría de edad (D-45) |
| 7 | 3.1 | Recepcionista | agenda general, horarios disponibles |
| 8 | 3.1 | 3.2 | horario y servicios elegidos |
| 9 | D2 Pacientes, tutores y clientes sin cuenta | 3.2 | registro del paciente |
| 10 | D3 Catálogos | 3.2 | precio de consulta, política de cancelación de consultas, precios de servicios, turnos y rejilla (D-32) |
| 11 | D4 Jornadas | 3.2 | horarios laborales, ausencias (revalidación) |
| 12 | D5 Citas | 3.2 | reservaciones del doctor, citas pendientes del paciente, reverificación (cuatro espacios) |
| 13 | 3.2 | D5 Citas | reservación: estado 1, datos y turno congelados, intervalo de dos horas, plazo de pago = created_at + 8 h |
| 14 | 3.2 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio agregadas a la reserva (precios congelados, D-26) |
| 15 | 3.2 | D11 Bitácoras de auditoría | evento de estado: creada |
| 16 | 3.2 | Paciente | motivos de rechazo |
| 17 | 3.2 | Recepcionista | motivos de rechazo |
| 18 | 3.2 | 3.3 | cita reservada con servicios |
| 19 | 3.3 | D6 Líneas de captura y eventos del proveedor | línea de captura emitida (cuota más servicios, o solo servicios) |
| 20 | 3.3 | Paciente | comprobante de cita y línea de captura |
| 21 | 3.3 | Servicio de pago en línea (simulado, D-38) | línea de captura emitida (referencia ficticia, D-38) |
| 22 | Servicio de pago en línea (simulado, D-38) | 3.4 | notificación de pago |
| 23 | D6 Líneas de captura y eventos del proveedor | 3.4 | líneas de captura, eventos previos del proveedor |
| 24 | D5 Citas | 3.4 | reservación y plazo |
| 25 | 3.4 | D6 Líneas de captura y eventos del proveedor | evento del proveedor: clave de deduplicación, hora de pago del proveedor, hora de verificación, resultado |
| 26 | 3.4 | D5 Citas | estado 2 si se verifica en o antes del plazo (D-24) |
| 27 | 3.4 | D12 Solicitudes de servicios e historial de realización | servicios marcados prepagados, reserva pagada (D-26) |
| 28 | 3.4 | D11 Bitácoras de auditoría | evento de estado: pagada |
| 29 | 3.4 | Paciente | estado de pago |
| 30 | 3.4 | 3.6 | evento tardío, duplicado o sin coincidencia |
| 31 | D5 Citas | 3.5 | estado 1 vencido |
| 32 | 3.5 | D5 Citas | estado 3, horario liberado (ahora > plazo, D-24) |
| 33 | 3.5 | D11 Bitácoras de auditoría | evento de estado: vencida |
| 34 | 3.6 | D6 Líneas de captura y eventos del proveedor | resultado de conciliación, responsable, hora y desenlace de la resolución (D-24) |
| 35 | 3.6 | D7 Solicitudes de reembolso | pago verificado no aplicado para reembolso en línea |
| 36 | Paciente | 3.7 | reserva solo de servicios (servicios, fecha y hora; de 24 h a tres meses de anticipación, cualquier turno; un servicio nocturno solo reservado y pagado en línea por anticipado, D-44), propia o de un menor vinculado (D-32, D-34) |
| 37 | Recepcionista | 3.7 | reserva solo de servicios a nombre del paciente; reserva diurna de servicio el mismo día para una persona en el hospital, sin el mínimo de 24 horas, para un paciente o un registro de cliente sin cuenta (D-44, D-45) |
| 38 | D3 Catálogos | 3.7 | servicios reservables en línea, indicador de programación, política de cancelación de servicios, turnos y rejilla (D-32, D-37, D-44) |
| 39 | 3.7 | D12 Solicitudes de servicios e historial de realización | reserva de servicios (plazo de pago = created_at + 8 h, política de servicios congelada) y solicitudes de servicio con intervalos de una hora (D-37); reserva de recepción el mismo día pagada según las reglas de servicios en el hospital (D-26, D-44; pago en línea pendiente, P-24) |
| 40 | 3.7 | Paciente | folio de reserva de servicios, motivos de rechazo, aviso de mayoría de edad (D-34, D-45) |
| 41 | 3.7 | 3.3 | reserva de servicios por cobrar |
| 42 | D2 Pacientes, tutores y clientes sin cuenta | 3.7 | registro del paciente, vínculos de tutela y edad (D-34), registros del cliente sin cuenta y del tutor (D-45) |
| 43 | D12 Solicitudes de servicios e historial de realización | 3.5 | reservas de servicios con plazo de pago vencido (D-37) |
| 44 | 3.5 | D12 Solicitudes de servicios e historial de realización | reserva de servicios vencida, sus servicios cancelados (ahora > plazo, D-37) |
| 45 | D2 Pacientes, tutores y clientes sin cuenta | 3.1 | menores vinculados y edad (D-34, D-45) |
| 46 | 3.7 | Recepcionista | folio de reserva de servicios, motivos de rechazo (reserva el mismo día solo en los turnos matutino y vespertino, D-44) |
| 47 | Recepcionista | 3.8 | solicitud de cita de consulta de seguimiento (consulta incompleta, D-42) o de reposición por inasistencia (D-43; quién la reserva, P-34) vinculada con la cita original |
| 48 | D5 Citas | 3.8 | cita original y caso de seguimiento, reservaciones del doctor (cuatro espacios) |
| 49 | D4 Jornadas | 3.8 | horarios laborales, ausencias |
| 50 | D3 Catálogos | 3.8 | turnos y rejilla (D-32) |
| 51 | 3.8 | D5 Citas | cita sin costo: datos y turno congelados, intervalo de dos horas, vínculo con la cita original y el caso, sin línea de captura (estado P-34) |
| 52 | 3.8 | D11 Bitácoras de auditoría | evento de estado: cita sin costo creada (estado P-34) |
| 53 | 3.8 | Recepcionista | confirmación de la cita sin costo, motivos de rechazo |
| 54 | 3.8 | Paciente | confirmación de la cita sin costo (sin línea de captura) |

## DFD de nivel 2: descomposición del proceso 3.2

Padre: proceso 3.2 del nivel 1, "Validar reglas y reservar horario". Los procesos hermanos 3.1 y 3.3 aparecen punteados solo como origen y destino de los flujos que entran y salen de 3.2. Las validaciones se ejecutan en orden; cada una que falla envía la regla incumplida a 3.2.6, que devuelve los motivos de rechazo a quien reservó. 3.2.2 también verifica que los cuatro espacios quepan en un turno matutino o vespertino (D-32). RN-03 depende de la definición de pendiente (P-04; PRN-08 propone los estados 1 y 2), y la verificación de dos citas en el mismo instante es la propuesta PRN-13; el procedimiento de reserva rechaza intervalos traslapados bajo el bloqueo del recurso (propuesto). Las citas de seguimiento y de reposición sin costo las reserva el proceso 3.8 del nivel 1 y nunca pasan por 3.2; si la ventana de RN-01 les aplica sigue pendiente (P-34).

**Procesos**

| Número | Nombre |
| --- | --- |
| 3.1 | Seleccionar especialidad, doctor, fecha, horario y servicios (proceso hermano del nivel 1, solo referencia) |
| 3.2.1 | Validar ventana de reserva (RN-01) |
| 3.2.2 | Validar ajuste al turno y disponibilidad del doctor (RN-47, RN-02, RN-04) |
| 3.2.3 | Validar restricciones del paciente (RN-03; PRN-13 propuesta) |
| 3.2.4 | Reservar horario y congelar datos (PRN-02, PRN-05) |
| 3.2.5 | Agregar servicios elegidos a precio congelado (D-26) |
| 3.2.6 | Informar motivos de rechazo |
| 3.3 | Emitir comprobante de cita y línea de captura (proceso hermano del nivel 1, solo referencia) |

**Entidades externas:** Paciente, Recepcionista.

**Almacenes de datos**

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes, tutores y clientes sin cuenta | 3.2.3 |
| D3 | Catálogos | 3.2.2, 3.2.4, 3.2.5 |
| D4 | Jornadas | 3.2.2 |
| D5 | Citas | 3.2.2, 3.2.3, 3.2.4 |
| D11 | Bitácoras de auditoría | 3.2.4 |
| D12 | Solicitudes de servicios e historial de realización | 3.2.5 |

**Flujos de datos**

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | 3.1 | 3.2.1 | horario y servicios elegidos |
| 2 | 3.2.1 | 3.2.2 | solicitud dentro de la ventana |
| 3 | 3.2.2 | 3.2.3 | horario disponible |
| 4 | 3.2.3 | 3.2.4 | solicitud elegible |
| 5 | 3.2.4 | 3.2.5 | cita reservada, servicios elegidos |
| 6 | 3.2.5 | 3.3 | cita reservada con servicios |
| 7 | D4 Jornadas | 3.2.2 | horarios laborales, ausencias (revalidación) |
| 8 | D5 Citas | 3.2.2 | reservaciones del doctor (traslape en cuatro espacios) |
| 9 | D2 Pacientes, tutores y clientes sin cuenta | 3.2.3 | registro del paciente |
| 10 | D5 Citas | 3.2.3 | citas pendientes del paciente |
| 11 | D3 Catálogos | 3.2.4 | precio de consulta, política de cancelación de consultas |
| 12 | D5 Citas | 3.2.4 | reverificación del horario con bloqueo (los cuatro espacios) |
| 13 | 3.2.4 | D5 Citas | reservación: estado 1, datos y turno congelados, intervalo de dos horas, plazo de pago = created_at + 8 h |
| 14 | 3.2.4 | D11 Bitácoras de auditoría | evento de estado: creada |
| 15 | D3 Catálogos | 3.2.5 | precios de servicios |
| 16 | 3.2.5 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio agregadas a la reserva (precios congelados, D-26) |
| 17 | 3.2.1 | 3.2.6 | fecha fuera de 48 h a tres meses, o pasada |
| 18 | 3.2.2 | 3.2.6 | horario ocupado, fuera del horario laboral, o sin cuatro espacios consecutivos dentro de un turno matutino o vespertino |
| 19 | 3.2.3 | 3.2.6 | cita pendiente con el mismo doctor |
| 20 | 3.2.4 | 3.2.6 | horario tomado durante la confirmación |
| 21 | 3.2.6 | Paciente | motivos de rechazo |
| 22 | 3.2.6 | Recepcionista | motivos de rechazo |
| 23 | D3 Catálogos | 3.2.2 | turnos y rejilla de 30 minutos (D-32) |

## Balanceo entre diagramas

Cada diagrama hijo conserva las entradas y salidas de su padre: la misma entidad o almacén y los mismos datos, con la misma etiqueta o divididos en partes con nombre. Los flujos entre subprocesos del mismo padre son internos y no aparecen en el diagrama padre.

### Diagrama de contexto y nivel 0

| Flujo del contexto | Flujos del nivel 0 |
| --- | --- |
| Paciente → 0: datos de registro y credenciales, cuenta adulta de quien fue menor, menores vinculados, actualizaciones de salud reportadas por el paciente, solicitud de cita, selección de servicios, reserva solo de servicios, cancelación, elección de seguimiento o reembolso | Paciente → 1.0 datos de registro, credenciales, cuenta adulta de quien fue menor, menores vinculados, actualizaciones de alergias, estatura y peso reportados por el paciente; Paciente → 3.0 solicitud de cita, selección de servicios, reserva solo de servicios, propia o de un menor vinculado; Paciente → 4.0 cancelación de cita o de servicio, elección de seguimiento o reembolso |
| 0 → Paciente: acceso por rol, menores vinculados y aviso de mayoría de edad, datos de salud reportados por el paciente, horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, confirmación de la cita sin costo, estado de pago y de reserva, estado de cancelación y reembolso, estado del caso de seguimiento, orden de pago pendiente, estado del servicio y resultados simulados, estado de envío de la receta | 1.0 → acceso por rol, menores vinculados, aviso de mayoría de edad, datos de salud reportados por el paciente; 3.0 → horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, estado de pago, folio de reserva de servicios, aviso de mayoría de edad, confirmación de la cita sin costo; 4.0 → estado de cancelación y reembolso, estado del caso de seguimiento y resultado de la revisión del reembolso; 5.0 → orden de pago pendiente, estado de envío de la receta; 8.0 → estado del servicio, resultados simulados |
| Doctor → 0: credenciales, consulta en progreso (autoguardado), entradas para la receta, cierre de consulta, solicitud de servicio, servicio realizado, corrección clínica, solicitud de cancelación | Doctor → 1.0 credenciales; Doctor → 5.0 consulta en progreso (autoguardado), entradas para la receta, cierre de consulta, solicitud de servicio, servicio realizado, corrección clínica; Doctor → 4.0 solicitud de cancelación |
| 0 → Doctor: acceso por rol, agenda propia, datos clínicos dentro de la ventana de acceso, resultados de servicios pertinentes, estado de guardado, receta definitiva y estado de envío (solo lectura) | 1.0 → acceso por rol; 5.0 → agenda propia, datos clínicos dentro de la ventana de acceso, resultados de servicios pertinentes, estado de guardado, receta definitiva y estado de envío (solo lectura) |
| Cliente sin cuenta ↔ 0: artículos solicitados y pago; comprobante de venta | Cliente sin cuenta → 6.0 artículos solicitados y pago; 6.0 → comprobante de venta |
| Técnico ↔ 0: servicio realizado, inicio y fin, resultado, evidencia; servicios asignados por realizar | Técnico → 8.0 (canal de registro pendiente, P-21); 8.0 → servicios asignados por realizar |
| Recepcionista → 0: credenciales; registros; bajas y reactivaciones (D-35); registros del cliente sin cuenta y del tutor acompañante (D-45); habilitaciones de técnicos; bloques de horario; reservas y cancelaciones a nombre de otros; reservas diurnas de servicio el mismo día; citas de consulta de seguimiento o de reposición sin costo; registro de llegada dentro de la ventana de la consulta y asignación de técnico; aprobaciones, resoluciones de desenlace, inasistencias a consulta, registro del caso de consulta incompleta (si recepción lo declara está pendiente, P-28), consultas de auditoría | Recepcionista → 1.0 credenciales, registros, bajas y reactivaciones (D-35), registros del cliente sin cuenta y del tutor acompañante (D-45), habilitaciones de técnicos; → 2.0 bloques de horario, ausencias; → 3.0 reserva a nombre del paciente, reserva diurna de servicio el mismo día, cita de consulta de seguimiento o de reposición por inasistencia sin costo; → 4.0 aprobación, cancelación a nombre de otro, resolución de desenlace, inasistencia a consulta, registro del caso de consulta incompleta (si recepción lo declara está pendiente, P-28); → 7.0 consulta de auditoría; → 9.0 registro de llegada en persona (ventana de la consulta), asignación de técnico |
| 0 → Recepcionista: acceso por rol, identificadores emitidos y estados de cuentas y registros (D-35); agenda general, horarios disponibles, motivos de rechazo, folio de reserva de servicios, confirmación de la cita sin costo; lista de llegadas, ventana de registro de llegada de la consulta y técnicos habilitados disponibles; cola de seguimiento y casos de consulta incompleta en espera de cita de seguimiento; entradas de bitácora (solo metadatos) | 1.0 → acceso por rol, identificadores emitidos, estados de cuentas y registros (D-35); 3.0 → agenda general, horarios disponibles, motivos de rechazo, folio de reserva de servicios, confirmación de la cita sin costo; 9.0 → lista de llegadas, ventana de registro de llegada de la consulta, técnicos habilitados disponibles; 4.0 → cola de seguimiento (D-24), casos de consulta incompleta en espera de cita de seguimiento; 7.0 → entradas de bitácora (solo metadatos) |
| Cajero → 0: credenciales, líneas de venta (solo medicamentos de noche) y pago cobrado, verificación de receta, incidencia de venta, solicitud de anulación | Cajero → 1.0 credenciales; Cajero → 6.0 líneas de venta (solo medicamentos de noche), verificación de receta según la clase de dispensación, pago cobrado, reporte de incidencia, solicitud de anulación |
| 0 → Cajero: acceso por rol, órdenes de pago pendientes (solo datos de venta), precios, existencias, requisito de receta, comprobante, estado de la solicitud de anulación | 1.0 → acceso por rol; 6.0 → órdenes de pago pendientes (solo datos de venta), comprobante, precios, existencias, requisito de receta, estado de la solicitud de anulación |
| Administrador → 0: credenciales, alta, baja y reactivación de cuentas de recepcionista, catálogos, indicadores de servicio, entradas de inventario, consultas de auditoría y de registros del hospital, revisión de incidencias, decisiones de anulación y de reembolso por consulta incompleta | Administrador → 1.0 credenciales, alta, baja y reactivación de cuentas de recepcionista (D-35, D-47); → 2.0 actualizaciones de catálogo, indicadores y asignaciones de servicios, entradas de inventario; → 4.0 decisión de reembolso por consulta incompleta con motivo (D-36, D-42); → 6.0 revisión de incidencias, decisión de anulación (D-38); → 7.0 consulta de auditoría, consulta de registros del hospital (D-35) |
| 0 → Administrador: acceso por rol, estados de cuentas de recepcionista, entradas de bitácora, registros del hospital en solo lectura, cola de revisión | 1.0 → acceso por rol, estados de cuentas de recepcionista (D-35, D-47); 4.0 → solicitudes de reembolso por consulta incompleta para revisión, solo datos administrativos del caso (D-36, D-42); 6.0 → incidencias de venta y solicitudes de anulación para revisión (D-24, D-38); 7.0 → entradas de bitácora, registros del hospital en solo lectura (D-35); 8.0 → incidencias de servicios no pagados, revisiones de servicio personalizado |
| Servicio de pago en línea → 0: notificación de pago, resultado del reembolso | Servicio de pago en línea → 3.0 notificación de pago; → 4.0 resultado del reembolso |
| 0 → Servicio de pago en línea: línea de captura emitida, solicitud de reembolso | 3.0 → línea de captura emitida; 4.0 → solicitud de reembolso |
| 0 → Servicio de entrega de correo: dirección destinataria, PDF de receta definitiva, clave de idempotencia, intentos automáticos | 5.0 → dirección destinataria, PDF de receta definitiva, clave de idempotencia, intentos automáticos a los 0 min, +5 min y +1 h (D-40) |
| Servicio de entrega de correo → 0: resultado de entrega por intento, identificador de mensaje del proveedor | Servicio de entrega de correo → 5.0 resultado de entrega por intento, identificador de mensaje del proveedor (D-40) |

### Proceso 3.0 del nivel 0 y nivel 1

| Flujo del nivel 0 en 3.0 | Flujos del nivel 1 |
| --- | --- |
| Paciente → solicitud de cita, selección de servicios, reserva solo de servicios, propia o de un menor vinculado | Paciente → 3.1 solicitud de cita con servicios opcionales, propia o de un menor vinculado; Paciente → 3.7 reserva solo de servicios, propia o de un menor vinculado |
| Recepcionista → reserva a nombre del paciente; reserva diurna de servicio el mismo día; cita de consulta de seguimiento o de reposición por inasistencia sin costo | Recepcionista → 3.1 reserva a nombre del paciente; Recepcionista → 3.7 reserva solo de servicios a nombre del paciente, reserva diurna de servicio el mismo día; Recepcionista → 3.8 solicitud de cita de consulta de seguimiento o de reposición por inasistencia |
| 3.0 → Recepcionista: agenda general, horarios disponibles, motivos de rechazo, folio de reserva de servicios, confirmación de la cita sin costo | 3.1 → agenda general, horarios disponibles; 3.2 → motivos de rechazo; 3.7 → folio de reserva de servicios, motivos de rechazo; 3.8 → confirmación de la cita sin costo, motivos de rechazo |
| D2 → registro del paciente, vínculos de tutela y edad, registros del cliente sin cuenta y del tutor | D2 → 3.1 menores vinculados y edad; D2 → 3.2 registro del paciente; D2 → 3.7 registro del paciente, vínculos de tutela y edad, registros del cliente sin cuenta y del tutor |
| D3 → especialidades, costos, consultorios, políticas de consulta y de servicios, precios de servicios e indicadores en línea, turnos y rejilla | D3 → 3.1 especialidades, costos, consultorios, servicios reservables en línea, turnos y rejilla; D3 → 3.2 precio de consulta, política de cancelación de consultas, precios de servicios, turnos y rejilla; D3 → 3.7 servicios reservables en línea, indicador de programación, política de cancelación de servicios, turnos y rejilla; D3 → 3.8 turnos y rejilla |
| D4 → horarios laborales, ausencias | D4 → 3.1; D4 → 3.2 (revalidación); D4 → 3.8 |
| D5 → horarios ocupados, citas pendientes, plazos, cita original y caso de seguimiento | D5 → 3.1 horarios ocupados; D5 → 3.2 reservaciones del doctor, citas pendientes del paciente, reverificación (cuatro espacios); D5 → 3.4 reservación y plazo; D5 → 3.5 estado 1 vencido; D5 → 3.8 cita original y caso de seguimiento, reservaciones del doctor |
| 3.0 → D5 reservación (intervalo de dos horas, turno), plazo de pago, estado 1/2/3, cita sin costo vinculada con la original sin línea de captura | 3.2 → D5 estado 1 con datos y turno congelados, intervalo de dos horas; 3.4 → D5 estado 2; 3.5 → D5 estado 3; 3.8 → D5 cita sin costo vinculada con la cita original y el caso, sin línea de captura |
| 3.0 → D6 línea de captura, eventos del proveedor, resultados de conciliación | 3.3 → D6 línea de captura (cuota más servicios, o solo servicios); 3.4 → D6 evento del proveedor; 3.6 → D6 resultado de conciliación y resolución |
| D6 → líneas de captura, eventos previos del proveedor | D6 → 3.4 |
| 3.0 → D7 pago verificado no aplicado para reembolso | 3.6 → D7 |
| 3.0 → D12 reservas de servicios con plazo y política de servicios congelada, reservas de recepción el mismo día, solicitudes de servicio de reservas, marca de prepagado, vencimiento | 3.2 → D12 servicios agregados a la reserva; 3.7 → D12 reserva de servicios con plazo y política de servicios congelada o reserva de recepción el mismo día, y sus solicitudes; 3.4 → D12 marca de prepagado; 3.5 → D12 reserva vencida |
| D12 → 3.0 reservas de servicios con plazo de pago vencido | D12 → 3.5 |
| 3.0 → D11 eventos de estado de cita | 3.2, 3.4, 3.5, 3.8 → D11 |
| 3.0 → Servicio de pago en línea: línea de captura emitida | 3.3 → línea de captura emitida (referencia ficticia, D-38) |
| Servicio de pago en línea → notificación de pago | Servicio de pago en línea → 3.4 |
| 3.0 → Paciente: horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, estado de pago, folio de reserva de servicios, aviso de mayoría de edad, confirmación de la cita sin costo | 3.1 → fechas y horarios de dos horas disponibles, aviso de mayoría de edad; 3.2 → motivos de rechazo; 3.3 → comprobante de cita y línea de captura; 3.4 → estado de pago; 3.7 → folio de reserva de servicios, motivos de rechazo, aviso de mayoría de edad; 3.8 → confirmación de la cita sin costo |

### Proceso 3.2 del nivel 1 y nivel 2

| Flujo del nivel 1 en 3.2 | Flujos del nivel 2 |
| --- | --- |
| 3.1 → 3.2 horario y servicios elegidos | 3.1 → 3.2.1 |
| D2 → registro del paciente | D2 → 3.2.3 |
| D3 → precio de consulta, política de cancelación de consultas, precios de servicios, turnos y rejilla | D3 → 3.2.2 turnos y rejilla de 30 minutos; D3 → 3.2.4 precio de consulta, política de cancelación de consultas; D3 → 3.2.5 precios de servicios |
| D4 → horarios laborales, ausencias (revalidación) | D4 → 3.2.2 |
| D5 → reservaciones del doctor, citas pendientes del paciente, reverificación (cuatro espacios) | D5 → 3.2.2 reservaciones del doctor (traslape en cuatro espacios); D5 → 3.2.3 citas pendientes del paciente; D5 → 3.2.4 reverificación del horario con bloqueo (los cuatro espacios) |
| 3.2 → D5 reservación: estado 1, datos y turno congelados, intervalo de dos horas, plazo de pago | 3.2.4 → D5 |
| 3.2 → D12 solicitudes de servicio agregadas a la reserva | 3.2.5 → D12 |
| 3.2 → D11 evento de estado: creada | 3.2.4 → D11 |
| 3.2 → Paciente: motivos de rechazo | 3.2.6 → Paciente |
| 3.2 → Recepcionista: motivos de rechazo | 3.2.6 → Recepcionista |
| 3.2 → 3.3 cita reservada con servicios | 3.2.5 → 3.3 |

Internos a 3.2: la cadena 3.2.1 → 3.2.2 → 3.2.3 → 3.2.4 → 3.2.5 y los flujos de regla incumplida de 3.2.1–3.2.4 hacia 3.2.6.

## Almacenes de datos y tablas del modelo

Los almacenes agrupan las 58 tablas de `../07-data-model.md`. `medication` aparece en D3 por sus datos de catálogo (incluidos su clase de dispensación y su requisito de receta) y en D9 por su saldo de existencias.

| Almacén | Tablas |
| --- | --- |
| D1 cuentas, empleados y técnicos | `role`, `user_account`, `employee`, `doctor`, `technician`, `technician_qualification` (D-33) |
| D2 pacientes, tutores y clientes sin cuenta | `patient`, `guardian`, `patient_guardian` (D-34), `walk_in_customer` (D-45) |
| D3 catálogos | `specialty`, `consultation_room`, `service`, `specialty_service`, `medication` (datos de catálogo), `cancellation_policy`, `appointment_status`, `hospital_shift` (D-32) |
| D4 jornadas | `schedule_block`, `doctor_unavailability` |
| D5 citas | `appointment`, `cancellation_request`, `consultation_follow_up_case` (D-36), `appointment_replacement` (D-42, D-43) |
| D6 líneas de captura y eventos del proveedor | `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `guardian_access_grant` |
| D7 solicitudes de reembolso | `refund_request` |
| D8 registros clínicos | `medical_record`, `patient_allergy`, `self_reported_health_entry` (D-46), `patient_condition`, `consultation`, `consultation_addendum`, `consultation_prescription_entry`, `prescription`, `prescription_item`, `prescription_email_delivery`, `prescription_email_attempt` (D-40), `service_order`, `service_result` (D-33) |
| D9 medicamentos y movimientos de existencias | `medication` (saldo de existencias), `stock_movement` |
| D10 ventas y órdenes de pago | `payment_order`, `payment_order_item` (D-25; el cajero lee solo estas de la consulta), `sale`, `sale_line`, `sale_incident`, `sale_void_request` (D-38) |
| D11 bitácoras de auditoría | `appointment_status_log`, `consultation_history_log`, `account_event_log` (D-27) |
| D12 solicitudes de servicios e historial de realización | `service_booking`, `service_request`, `service_request_log`, `service_payment_incident` (D-26) |
| D13 registros de llegada | `check_in` (D-33) |
