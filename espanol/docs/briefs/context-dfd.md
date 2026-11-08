# Brief: diagrama de contexto y diagramas de flujo de datos (contexto, niveles 0, 1 y 2)

Estado: borrador v0.9, 2026-11-02 (los flujos 2 y 60 agregan la receta definitiva y su PDF según D-52); v0.8, 2026-10-22; actualizado para D-42–D-49 (proceso 3.8 del nivel 1 para las citas de consulta de seguimiento y de reposición sin costo, la ventana de registro de llegada a una consulta y la inasistencia, la validación del reembolso por el administrador sin contenido clínico, las reservas diurnas de servicio el mismo día de recepción y los registros del cliente sin cuenta y del tutor, los servicios nocturnos reservados y pagados solo en línea, la vinculación automática de la cuenta adulta a los 18 años, los datos de salud reportados por el paciente, la reactivación de recepcionistas por el administrador, la generación de resultados y la verificación de receta según la clase de dispensación; el almacén D2 se renombró para incluir a los clientes sin cuenta, y la etiqueta en español de la entidad del cliente pasó de `Cliente sin registro` a `Cliente sin cuenta`); la actualización del 2026-10-21 cubrió D-32–D-41 (proceso 9.0 y almacén D13 para el registro de llegada y la asignación de técnico, el técnico como entidad externa, tutores y menores, la asignación de cuentas de D-35, el seguimiento de consultas incompletas y la revisión del administrador, la cancelación de servicios y el vencimiento de reservas, la verificación de recetas y las anulaciones de venta, el servicio de pago simulado, los intentos automáticos de correo sin reintento del doctor, y los turnos y la rejilla de espacios); actualizaciones anteriores cubrieron D-30 y D-31. Productor: Claude Design (tipo de artefacto Design), único productor; el repositorio no genera ningún diagrama. Entrada para Claude Design: este brief en español; la versión en inglés nunca se usa como entrada. Resultado: ver la última sección.

## Propósito

Entregable de flujo de datos de la primera evaluación (S2, 30%; la rúbrica dice "tres diagramas de contexto, niveles 0, 1 y 2"), entregado como cuatro diagramas separados según D-29: diagrama de contexto, nivel 0, nivel 1 y nivel 2, en notación Gane y Sarson y balanceados de padre a hijo. La lectura de la rúbrica se valida con la profesora (IQ-01). Sustituido el 2026-11-07 por D-53: tres diagramas, el diagrama de contexto como nivel 0, el nivel 1 con los ocho procesos principales y el nivel 2 del proceso 3.0; las tablas vigentes están en `../diagrams/context-dfd.md`. Lectores: la profesora y el equipo. El entregable académico se produce intencionalmente solo en español, para el PDF de entrega; no se crea ningún artefacto en inglés.

Fuentes y decisiones: [`../diagrams/context-dfd.md`](../diagrams/context-dfd.md) (tablas textuales canónicas, tablas de balanceo, correspondencia de almacenes con tablas), `../07-data-model.md` (tablas detrás de cada almacén), `../03-business-rules.md` y `../00-context.md`: D-04 (pagos de consultas en línea fuera de caja), D-24 (correcciones de revisión), D-25 y D-26 (consulta, servicios, órdenes de pago, realización), D-27 (identificadores de acceso), D-28 (recepción gestiona cuentas de cajero), D-29 (cuatro diagramas, Gane y Sarson), D-30 (consulta en progreso con autoguardado y cierre explícito), D-31 (entrega por correo de la receta definitiva), D-32 (turnos y rejilla de espacios), D-33 (registro de llegada, técnicos, resultados simulados), D-34 (menores y tutores), D-35 (permisos de cuentas y lectura del administrador), D-36 (consultas incompletas y revisión del administrador), D-37 (cancelación y reembolso de servicios), D-38 (pago simulado, verificación de recetas, anulaciones de venta), D-40 (intentos automáticos de correo), D-42 (seguimiento de consultas incompletas y validación del reembolso), D-43 (ventana de registro de llegada a una consulta, inasistencia y reposición sin costo), D-44 (servicios nocturnos y reservas de servicio el mismo día de recepción), D-45 (cuenta adulta a los 18 años, registros del cliente sin cuenta y del tutor), D-46 (datos de salud reportados por el paciente), D-47 (reactivación de recepcionistas y alcance de la revisión), D-48 (generación de resultados), D-49 (clasificación de recetas). Puntos pendientes que aparecen en etiquetas: P-09, P-21, P-24, P-25, P-28, P-30, P-32, P-33, P-34, PRN-13. Si este brief y `../diagrams/context-dfd.md` llegaran a diferir, prevalece el documento y el brief se corrige antes de encargar.

## Contenido

**Sustituido el 2026-11-07:** tras la primera revisión de la profesora, las tablas de texto de [`../diagrams/context-dfd.md`](../diagrams/context-dfd.md) pasaron a la v2.0 (ocho procesos en el nivel 0, nivel 1 de 3.0 Gestionar citas, nivel 2 con cinco subprocesos, sin la entidad cliente sin cuenta, etiquetas cortas sin referencias D-/P-/RN-). El contenido de abajo todavía describe la v1.1 y debe regenerarse a partir de esas tablas antes de volver a encargar a Claude Design; mientras tanto prevalecen las tablas de texto.

Cuatro diagramas, cada uno en un tablero. Cada elemento y cada flujo de las tablas siguientes debe aparecer exactamente una vez en su diagrama (salvo los duplicados permitidos de almacenes y entidades, ver la notación), con la etiqueta exactamente como está escrita. No se agrega ningún otro elemento, flujo ni etiqueta. Entidades externas en los diagramas: Paciente, Doctor, Cliente sin cuenta, Recepcionista, Cajero, Administrador, Servicio de pago en línea (simulado, D-38), Servicio de entrega de correo (proveedor pendiente, P-25), Técnico (registro de personal sin cuenta, D-33), cada una donde sus flujos lo requieren. La entidad Paciente también representa a un tutor con cuenta que actúa por los menores vinculados (D-34); el técnico no es usuario de la aplicación. Los almacenes D1–D13 se definen en la tabla del nivel 0.

Balanceo (D-29): cada flujo entre el proceso del contexto y una entidad reaparece en el nivel 0 dividido por proceso; cada flujo del nivel 0 que toca 3.0 reaparece en el nivel 1; cada flujo del nivel 1 que toca 3.2 reaparece en el nivel 2. Las tablas de flujos siguientes ya cumplen esto; dibujarlas exactamente mantiene el conjunto balanceado. El título de cada diagrama inferior nombra su proceso padre.

### Diagrama de contexto (`dfd-context-es`)

Todo el sistema de gestión hospitalaria es un proceso (0); solo aparecen las entidades externas y los flujos principales entre ellas y el sistema. En este nivel no se dibujan almacenes.

Procesos:

| Número | Nombre |
| --- | --- |
| 0 | Sistema de gestión hospitalaria |

**Entidades externas:** Paciente, Doctor, Cliente sin cuenta, Técnico (registro de personal sin cuenta, D-33), Recepcionista, Cajero, Administrador, Servicio de pago en línea (simulado, D-38), Servicio de entrega de correo (proveedor pendiente, P-25).

**Almacenes de datos:** Ninguno en este nivel.

Flujos de datos:

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 0 | datos de registro y credenciales, cuenta adulta de quien fue menor (D-45), menores vinculados (tutor, D-34), actualizaciones de alergias, estatura y peso reportados por el paciente (D-46), solicitud de cita, selección de servicios, reserva solo de servicios, cancelación, elección de seguimiento o reembolso (D-36) |
| 2 | 0 | Paciente | acceso por rol, menores vinculados y aviso de mayoría de edad (D-34, D-45), datos de salud reportados por el paciente (D-46), horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, confirmación de la cita sin costo (D-42, D-43), estado de pago y de reserva, estado de cancelación y reembolso, estado del caso de seguimiento (D-36), orden de pago pendiente (D-25), estado del servicio y resultados simulados (D-26, D-33), estado de envío de la receta (D-40), receta definitiva y su PDF (D-52) |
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

### DFD de nivel 0: procesos principales y almacenes de datos (`dfd-level-0-es`)

Descompone el proceso 0 del diagrama de contexto. Cada flujo externo del diagrama de contexto reaparece aquí dividido por proceso (primera tabla de balanceo más abajo). Los almacenes se dibujan junto a cada proceso que los usa; un almacén dibujado más de una vez lleva la marca de duplicado.

Procesos:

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

Almacenes de datos:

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

Flujos de datos:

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
| 60 | 5.0 | Paciente | orden de pago pendiente (folio, artículos, total), estado de envío de la receta (D-40), receta definitiva y su PDF (D-52) |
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

### DFD de nivel 1: descomposición del proceso 3.0 (`dfd-level-1-p3-scheduling-es`)

Padre: proceso 3.0 del nivel 0, "Agendar citas y servicios, verificar prepago en línea". Conserva todas las entradas y salidas externas de 3.0 (segunda tabla de balanceo más abajo) y no introduce ninguna entidad externa ausente de los flujos del padre. El reembolso en sí (solicitud al servicio de pago, resultado y estado para el paciente) pertenece a 4.0 y no se repite aquí; 3.6 solo registra el derecho a reembolsar un pago no aplicado. Las consultas ocupan cuatro espacios de 30 minutos dentro del turno matutino o vespertino y los servicios dos espacios en cualquier turno (D-32); las reservas de servicios siguen la ventana de 24 horas a tres meses, el plazo `created_at` + 8 horas y la política de servicios congelada (D-37). El proceso 3.8 reserva, a solicitud de recepción, la cita de seguimiento sin costo de una consulta incompleta (D-42) y la cita de reposición sin costo después de una inasistencia a consulta (D-43): se vincula con la cita original y su caso, no lleva línea de captura y no pasa por 3.2 ni por 3.3, así que para ella no se dibujan la ventana de RN-01, RN-03 ni el plazo de pago de ocho horas; si aplican, quién reserva una reposición por inasistencia y su estado siguen pendientes (P-34). La reserva diurna de servicio el mismo día de recepción (D-44) para un paciente o un registro de cliente sin cuenta (D-45) pasa por 3.7, y el aviso de mayoría de edad aparece al reservar una consulta (3.1) o un servicio (3.7) (D-45).

Procesos:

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

Almacenes de datos:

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

Flujos de datos:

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

### DFD de nivel 2: descomposición del proceso 3.2 (`dfd-level-2-p3-2-reservation-es`)

Padre: proceso 3.2 del nivel 1, "Validar reglas y reservar horario". Los procesos hermanos 3.1 y 3.3 aparecen punteados solo como origen y destino de los flujos que entran y salen de 3.2. Las validaciones se ejecutan en orden; cada una que falla envía la regla incumplida a 3.2.6, que devuelve los motivos de rechazo a quien reservó. 3.2.2 también verifica que los cuatro espacios quepan en un turno matutino o vespertino (D-32). RN-03 depende de la definición de pendiente (P-04; PRN-08 propone los estados 1 y 2), y la verificación de dos citas en el mismo instante es la propuesta PRN-13; el procedimiento de reserva rechaza intervalos traslapados bajo el bloqueo del recurso (propuesto). Las citas de seguimiento y de reposición sin costo las reserva el proceso 3.8 del nivel 1 y nunca pasan por 3.2; si la ventana de RN-01 les aplica sigue pendiente (P-34).

Procesos:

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

Almacenes de datos:

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes, tutores y clientes sin cuenta | 3.2.3 |
| D3 | Catálogos | 3.2.2, 3.2.4, 3.2.5 |
| D4 | Jornadas | 3.2.2 |
| D5 | Citas | 3.2.2, 3.2.3, 3.2.4 |
| D11 | Bitácoras de auditoría | 3.2.4 |
| D12 | Solicitudes de servicios e historial de realización | 3.2.5 |

Flujos de datos:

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

## Estilo y notación

Gane y Sarson (D-29):

- **Proceso:** rectángulo redondeado dividido por una línea horizontal en un compartimento de identificación arriba (número del proceso en negritas: `0`, `1.0`–`9.0`, `3.1`–`3.8`, `3.2.1`–`3.2.6`) y un compartimento de descripción abajo (nombre del proceso). Relleno blanco, contorno oscuro.
- **Entidad externa:** rectángulo con relleno gris claro y el nombre de la entidad. Una entidad dibujada más de una vez en el mismo diagrama (para acortar flujos) lleva la marca de duplicado de Gane y Sarson, una línea diagonal corta en su esquina inferior derecha, en cada copia.
- **Almacén de datos:** rectángulo abierto, cerrado a la izquierda y abierto a la derecha, con un compartimento de identificador a la izquierda (`D1`–`D13`) separado por una línea vertical y después el nombre del almacén. Un almacén dibujado más de una vez lleva la marca de duplicado, una línea vertical adicional en su extremo izquierdo, en cada copia.
- **Flujo de datos:** flecha dirigida continua con su etiqueta junto a ella; la etiqueta nombra los datos, nunca la acción. Ninguna flecha sin etiqueta.
- **Referencia a proceso hermano (solo nivel 2):** los procesos 3.1 y 3.3 se dibujan como rectángulos redondeados punteados en gris, marcados "proceso hermano del nivel 1", solo como origen y destino de los flujos que cruzan el límite de 3.2.
- Cada diagrama incluye una pequeña simbología con los símbolos que usa y un subtítulo de una línea que nombra la notación y, en los niveles 1 y 2, el proceso padre.
- Monocromático; sin color decorativo, íconos, degradados ni sombras. Las marcas de decisiones y pendientes (D-24 a D-49, P-09, P-21, P-24, P-25, P-28, P-30, P-32, P-33, P-34, PRN-13) se quedan dentro de las etiquetas exactamente como están escritas.

## Formato

- Artefacto: un lienzo de Claude Design con cuatro tableros llamados exactamente `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es` y `dfd-level-2-p3-2-reservation-es`.
- Idioma: español en todo texto visible (títulos, subtítulos, nombres de procesos, entidades, almacenes, etiquetas de flujo, simbología, notas). Los identificadores se quedan como están escritos (`D1`, `3.2.1`, `RN-01`, `created_at`).
- Tamaños de lienzo (px CSS al 100 %): contexto de unos 2500 × 1250 (carta horizontal al imprimir); nivel 0 de hasta unos 4600 × 4400 (doble carta horizontal al imprimir); nivel 1 de unos 2500 × 3450 (doble carta vertical); nivel 2 de unos 3000 × 2300 (carta horizontal).
- Disposición: entidades a la izquierda, procesos en medio, almacenes a la derecha; flujos como segmentos rectos horizontales o verticales; en el nivel 0 cada proceso puede formar su propia franja con copias de sus entidades y almacenes; en los niveles 1 y 2 los flujos entre procesos corren verticalmente entre cajas de proceso apiladas.
- Legibilidad al 100 %: etiquetas de flujo de al menos 13 px, nombres de entidades y procesos de al menos 15 px, títulos de al menos 28 px; ninguna etiqueta cruza una línea u otra etiqueta; ninguna flecha cruza una caja; nada recortado en el borde del tablero.
- Exportaciones: ninguna se importa al repositorio salvo que el equipo acepte un artefacto; una exportación aceptada va a `design/context-dfd/`.
- Fuentes editables: los archivos XML de draw.io de los cuatro diagramas se guardan en `espanol/diagramas/` (`dfd-context-es.xml`, `dfd-level-0-es.xml`, `dfd-level-1-p3-scheduling-es.xml`, `dfd-level-2-p3-2-reservation-es.xml`) como apoyo editable derivado de las tablas en español (petición del propietario del proyecto del 2026-10-22); el repositorio no genera ninguna imagen a partir de ellos y, donde difieran, prevalecen este brief y `../diagrams/context-dfd.md`.

## Restricciones

- No agregar, quitar, renombrar, fusionar, dividir ni reinterpretar ningún proceso, entidad, almacén o flujo, ni cambiar ninguna etiqueta, número o identificador. Si algo parece incorrecto, anotarlo en una nota fuera de los diagramas y dibujarlo como está escrito.
- El cajero no tiene flujos hacia los almacenes D6 o D7 ni hacia los procesos 3.0 y 4.0 (D-04); los flujos de cuentas de recepción llegan solo a 1.0 (D-35); recepción no tiene flujos desde D8 (D-33); el técnico se conecta solo con 8.0 (D-33); el servicio de entrega de correo se conecta solo con 5.0, y ningún flujo del doctor inicia ni reintenta una entrega (D-40); la entidad Cliente sin cuenta se conecta solo con 6.0, y el registro de un cliente sin cuenta entra mediante la Recepcionista (D-45); recepción no recibe resultados, contenido clínico ni reembolsos, y la revisión del reembolso por el administrador lleva solo datos administrativos del caso, mientras que la conversación en persona con el doctor no es un flujo y no se dibuja (D-42); las citas de seguimiento y de reposición sin costo nunca llegan a 3.3 ni al servicio de pago en línea (D-42, D-43).
- Sistema ficticio; nada se presenta como implementado.

## Instrucciones para Claude Design

Entrada: solo este brief en español. Prompt: crea un lienzo en español con cuatro tableros, `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es` y `dfd-level-2-p3-2-reservation-es`, y dibuja cada diagrama a partir de sus tablas en este brief, en notación Gane y Sarson, con los símbolos, tamaños y reglas de legibilidad anteriores; dibuja cada proceso, entidad, almacén y flujo exactamente como se lista, con las etiquetas exactas en español; indica el proceso padre en el título de los niveles 1 y 2; no agregues, no quites, no renombres nada; registra cualquier inconsistencia encontrada en las fuentes como una nota en el lienzo.

## Lista de aceptación

- [ ] Existen cuatro tableros con los nombres exactos, creados a partir del brief en español y totalmente en español.
- [ ] Cada proceso, entidad, almacén y flujo de cada tabla aparece con su etiqueta exacta; ningún elemento adicional.
- [ ] Símbolos Gane y Sarson como se especifican, incluidas las marcas de duplicado en cada almacén o entidad repetidos.
- [ ] El balanceo se cumple contra las tres tablas de balanceo de `../diagrams/context-dfd.md`.
- [ ] Reglas de legibilidad cumplidas al 100 %; sin etiquetas recortadas ni superpuestas; ninguna flecha cruza una caja.
- [ ] Revisado visual y semánticamente por el equipo (pendiente; un artefacto es candidato a revisión hasta entonces).
- [ ] Legible dentro del PDF de entrega en español (se comprueba cuando exista el PDF).

## Resultado

2026-10-18, sustituido: el retirado `scripts/export_diagrams.py` generó referencias PNG con Graphviz, que se eliminaron el mismo día cuando el repositorio dejó de generar diagramas (las versionadas se recuperan del historial de Git). Un primer lienzo de diseño, https://claude.ai/artifact/FsbRe28N5F9Cf342FwZsap, contenía un diagrama de contexto en español dibujado a partir de la antigua fuente DOT y no a partir del brief en español; no es el candidato de M1.

2026-10-18, candidato actual a revisión: artefacto de Claude Design "Diagramas de flujo de datos (Gane y Sarson)", https://claude.ai/artifact/AmpFXj7CsyhaYv2js4MpUA, creado desde la sesión de Claude Code con el tipo Design de la herramienta Artifact y solo este brief en español como entrada. Idioma: español; el entregable académico se produce intencionalmente en español y no existe artefacto en inglés. Tableros: `dfd-context-es` (2128 × 1380 px), `dfd-level-0-es` (3728 × 3360 px; cada proceso se dibuja como una franja con copias marcadas de sus entidades y almacenes), `dfd-level-1-p3-scheduling-es` (1848 × 3960 px), `dfd-level-2-p3-2-reservation-es` (2408 × 2840 px) y un tablero índice. Incluye el servicio de entrega de correo de D-31 y sus flujos. Una comparación de texto de los tableros contra este brief encontró cada etiqueta de flujo exactamente una vez (18, 87, 41 y 22 flujos) con una flecha por flujo; eso comprueba el contenido, no la apariencia. En esta sesión "Claude Design" es el tipo de artefacto Design, que Claude organizó a partir del brief y no un diseñador independiente. Estado: no aceptado; revisión visual y semántica del equipo pendiente (notación, balanceo, legibilidad, tamaño de impresión de los niveles 0 y 1); ninguna exportación importada al repositorio. El artefacto es privado hasta que se comparta desde su menú Share.

2026-10-18, actualización del mismo artefacto (identificador de versión 1792388176-8288): los flujos del doctor 3 y 4 en `dfd-context-es` y 49, 52, 54 y 56 en `dfd-level-0-es` se reetiquetaron a partir del brief en español para D-30 (consulta en progreso con autoguardado, entradas para la receta, cierre explícito, reintento de envío, estados de guardado y de envío); no cambió ningún elemento, flecha ni otra etiqueta. La comparación de texto contra el brief en español volvió a encontrar cada etiqueta de flujo exactamente una vez (18, 87, 41 y 22). Las nuevas etiquetas no se inspeccionaron visualmente. Estado sin cambios: no aceptado; revisión del equipo pendiente; ninguna exportación importada.

2026-10-19, verificación sin cambios (versión en vivo 1792388176-8288): ninguna decisión registrada desde la última actualización cambia el contenido de este diagrama, así que no se editó ninguna mesa de trabajo. Se comprobó: los archivos en vivo son iguales a las fuentes publicadas; las tablas canónicas de flujos de `../diagrams/context-dfd.md` son iguales a las de este brief (168 filas); cada etiqueta de flujo aparece una vez con una flecha en cada mesa (18, 87, 41, 22); ningún flujo de caja toca pagos ni reembolsos de consultas; los flujos de recepción sobre cuentas de cajero llegan solo a 1.0 y D1; están el servicio de entrega de correo y los flujos del doctor de D-30. Legibilidad, comprobada geométricamente a partir de las fuentes de las mesas porque la extensión del navegador no estaba conectada: ningún texto se superpone a otra etiqueta o caja, ninguna línea de etiqueta parece desbordar su caja y la fuente más pequeña es de 13 px. Limitación conocida: las mesas miden de 2128 × 1380 px (contexto) a 3728 × 3360 px (nivel 0); colocadas en una sola página vertical, su texto se reduciría a unos 2–4 pt, así que el informe necesita una disposición horizontal o de varias páginas, o recortes exportados. No se inspeccionó visualmente. Estado: actualizado, pendiente de la revisión visual del propietario del proyecto; no aceptado; ninguna exportación importada.

2026-10-21, desactualizado (no se volvió a encargar): las tablas de texto anteriores se actualizaron para D-32–D-41 (los 18 flujos del contexto se reetiquetaron; el nivel 0 tiene ahora 109 flujos, con el proceso 9.0 y el almacén D13; el nivel 1 tiene ahora 44 flujos; el nivel 2 tiene ahora 23 flujos; se quitó el flujo de reintento de envío del doctor). El artefacto https://claude.ai/artifact/AmpFXj7CsyhaYv2js4MpUA (versión 1792388176-8288) es anterior a D-32–D-41 y ya no coincide con este brief. Volver a encargarlo a partir del brief en español actualizado está pendiente y no se hizo en esta actualización; no se creó ni se editó ningún artefacto. Estado: desactualizado; no aceptado; ninguna exportación importada.

2026-10-22, actualizado en el mismo lienzo (versión 16, identificador de versión 1792693057-966f): antes de esta actualización el lienzo en vivo era la versión 1792691716-ee2a (el coordinador había leído 1792651053-b60b ese mismo día; ninguna se registró arriba, donde la última registrada es 1792388176-8288), y sus tableros aún mostraban contenido anterior a D-32–D-41 (procesos 1.0–8.0, almacenes D1–D12, etiquetas abreviadas). Los cuatro tableros de DFD de https://claude.ai/artifact/AmpFXj7CsyhaYv2js4MpUA se reconstruyeron en el mismo lienzo a partir de las tablas de este brief en español mediante un script de diagramación guardado fuera del repositorio (Claude los organizó mediante el tipo de artefacto Design; no intervino un diseñador independiente), y se actualizaron el tablero índice y los marcos de los tableros en el índice del lienzo; no se creó ningún lienzo nuevo ni se generó ninguna imagen en el repositorio. Tableros: `dfd-context-es` de 2528 × 1228 px (proceso 0, 9 entidades, 18 flujos, sin almacenes); `dfd-level-0-es` de 4608 × 3096 px (procesos 1.0–9.0 como franjas en dos columnas, almacenes D1–D13, 9 entidades, 111 flujos, con cada entidad y almacén repetido marcado como copia); `dfd-level-1-p3-scheduling-es` de 2528 × 3430 px (3.1–3.8, 8 almacenes, 3 entidades, 54 flujos); `dfd-level-2-p3-2-reservation-es` de 2988 × 2274 px (3.2.1–3.2.6 con los procesos hermanos punteados 3.1 y 3.3, 6 almacenes, 2 entidades, 23 flujos); tablero índice de 1400 × 1040 px con los nuevos conteos y notas. Cada flujo es una sola flecha recta con su etiqueta exacta; las etiquetas de flujo miden 13 px, los nombres de entidades, almacenes y procesos 15–16 px, y los títulos 30 px. Se comprobó por script sobre los archivos en vivo después de publicar: los archivos en vivo son iguales a los enviados; cada tablero tiene exactamente una flecha y una etiqueta por fila de flujo de este brief (18, 111, 54, 23), y cada etiqueta es igual al texto del brief; cada flecha sale de un borde de su elemento de origen y se detiene a 1 px de su destino como indica la tabla; están todos los procesos, entidades y almacenes de las tablas y ningún otro; las entidades y los almacenes repetidos llevan la marca de copia en cada copia y los únicos no la llevan; el balanceo tomado de los extremos dibujados se cumple (18 pares de entidad y sentido entre el contexto y el nivel 0, 17 pares de frontera en 3.0 y 11 en 3.2); ninguna caja se superpone a otra, ninguna flecha cruza una caja, una etiqueta u otra flecha, todo queda a 64 px dentro de su tablero y ningún texto excede su caja según una estimación conservadora del ancho de los caracteres. Estas comprobaciones son geométricas, a partir de las fuentes, no una visualización. La inspección visual no fue posible: la extensión Claude in Chrome no estaba conectada después de tres intentos, así que los tableros no se han revisado en un navegador. Las fuentes XML editables de draw.io se guardan por separado en `espanol/diagramas/` (las produce otro agente y no se comprobaron aquí); prevalecen este brief y `../diagrams/context-dfd.md`. Después, la versión en vivo pasó a 1792694678-bd9e con los mismos archivos de tableros de `project/` (solo cambiaron los archivos de ejecución del tipo Design), así que 1792693057-966f sigue siendo la versión de contenido. Estado: actualizado en el mismo lienzo; revisión visual y semántica del equipo pendiente; no aceptado; ninguna exportación importada; aún no incluido en ningún PDF entregado.

2026-11-02, desactualizado (no se volvió a encargar): las tablas de arriba agregan la receta definitiva y su PDF a los flujos 2 y 60 según D-52, y las mismas etiquetas se editaron en `../../diagramas/dfd-context-es.xml` y `dfd-level-0-es.xml`. El artefacto de Claude Design no se actualizó y sigue mostrando las etiquetas anteriores de esos flujos.

2026-11-07, desactualizado (no se volvió a encargar): tras la primera revisión de la profesora, las tablas de texto de `../diagrams/context-dfd.md` pasaron a la v2.0 y las cuatro fuentes draw.io de `../../diagramas/` se regeneraron a partir de ellas (contexto: 8 entidades, 16 flujos; nivel 0: 8 procesos, 102 flujos; nivel 1: 8 subprocesos, 51 flujos; nivel 2: 5 subprocesos más los hermanos 3.1 y 3.3, 20 flujos), comprobadas por script en balanceo, solapes, flujos sobre figuras, tramos diagonales y cruces entre flujos (ninguno). El artefacto de Claude Design y la sección Contenido de este brief no se actualizaron y siguen mostrando la v1.1.

2026-11-07, desactualizado (no se volvió a encargar), cambio de estructura según D-53: las tablas de texto de `../diagrams/context-dfd.md` pasaron a la v2.1 con tres diagramas (contexto como nivel 0, nivel 1 con los procesos 1.0–8.0, nivel 2 del proceso 3.0); las fuentes draw.io se renombraron `../../diagramas/dfd-level-1-es.xml` (antes nivel 0) y `../../diagramas/dfd-level-2-citas-es.xml` (antes nivel 1 de 3.0), con sus títulos y los nombres de los procesos 2.0 (Mantener catálogos y horarios) y 8.0 (Gestionar bitácoras y registros) actualizados y todos los identificadores de celda conservados; `dfd-level-2-p3-2-reservation-es.xml` se eliminó y las validaciones del proceso 3.2 pasaron a la tabla de reglas de validación de la reserva. Comprobación por script de las tres fuentes: XML válido, sin identificadores duplicados ni referencias rotas, sin figuras encimadas, flujos sobre figuras ajenas, tramos diagonales, cruces de flujos ni referencias D-/P-/RN- en las etiquetas. La sección Contenido de este brief aún describe el conjunto anterior de cuatro diagramas y el artefacto de Claude Design no se actualizó.

2026-11-07, desactualizado (no se volvió a encargar), D-54–D-57: las tablas de texto de `../diagrams/context-dfd.md` pasaron a la v2.2 y las fuentes draw.io `../../diagramas/dfd-context-es.xml`, `dfd-level-1-es.xml` y `dfd-level-2-citas-es.xml` se regeneraron a partir de ellas, conservando los identificadores de celda: los servicios se reservan solo mediante 4.0, recepción verifica la identidad en el registro de llegada, 5.0 registra la consulta como la receta y emite la orden de servicio opcional, se retiran los flujos 47 y 66 del nivel 1, el flujo 87 lee ahora de D8 el folio y los nombres de los medicamentos de la receta y D10 pasa a llamarse Ventas. Comprobación por script: XML válido, sin identificadores duplicados ni referencias rotas, sin figuras encimadas, flujos sobre figuras ajenas, tramos diagonales ni cruces de flujos, y balanceo completo en ambos idiomas. El artefacto de Claude Design no se actualizó.
