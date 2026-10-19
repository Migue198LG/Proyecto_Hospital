# Brief: diagrama de contexto y diagramas de flujo de datos (contexto, niveles 0, 1 y 2)

Estado: borrador v0.6, 2026-10-18; actualizado para la entrega de recetas por correo de D-31 y para los flujos del doctor de D-30 (consulta en progreso, cierre explícito, reintento de envío). Productor: Claude Design (tipo de artefacto Design), único productor; el repositorio no genera ningún diagrama. Entrada para Claude Design: este brief en español; la versión en inglés nunca se usa como entrada. Resultado: ver la última sección.

## Propósito

Entregable de flujo de datos de la primera evaluación (S2, 30%; la rúbrica dice "tres diagramas de contexto, niveles 0, 1 y 2"), entregado como cuatro diagramas separados según D-29: diagrama de contexto, nivel 0, nivel 1 y nivel 2, en notación Gane y Sarson y balanceados de padre a hijo. La lectura de la rúbrica se valida con la profesora (IQ-01). Lectores: la profesora y el equipo. El entregable académico se produce intencionalmente solo en español, para el PDF de entrega; no se crea ningún artefacto en inglés.

Fuentes y decisiones: [`../diagrams/context-dfd.md`](../diagrams/context-dfd.md) (tablas textuales canónicas, tablas de balanceo, correspondencia de almacenes con tablas), `../07-data-model.md` (tablas detrás de cada almacén), `../03-business-rules.md` y `../00-context.md`: D-04 (pagos de consultas en línea fuera de caja), D-24 (correcciones de revisión), D-25 y D-26 (consulta, servicios, órdenes de pago, realización), D-27 (identificadores de acceso), D-28 (recepción gestiona cuentas de cajero), D-29 (cuatro diagramas, Gane y Sarson), D-30 (consulta en progreso con autoguardado y cierre explícito), D-31 (entrega por correo de la receta definitiva). Puntos pendientes que aparecen en etiquetas: P-01, P-21, P-22, P-25, PRN-13. Si este brief y `../diagrams/context-dfd.md` llegaran a diferir, prevalece el documento y el brief se corrige antes de encargar.

## Contenido

Cuatro diagramas, cada uno en un tablero. Cada elemento y cada flujo de las tablas siguientes debe aparecer exactamente una vez en su diagrama (salvo los duplicados permitidos de almacenes y entidades, ver la notación), con la etiqueta exactamente como está escrita. No se agrega ningún otro elemento, flujo ni etiqueta. Entidades externas en los diagramas: Paciente, Doctor, Cliente sin registro, Recepcionista, Cajero, Administrador, Servicio de pago en línea (proveedor o simulador rotulado, P-01), Servicio de entrega de correo (proveedor pendiente, P-25), Quien realiza el servicio (empleado; rol pendiente, P-21), cada una donde sus flujos lo requieren. Los almacenes D1–D12 se definen en la tabla del nivel 0.

Balanceo (D-29): cada flujo entre el proceso del contexto y una entidad reaparece en el nivel 0 dividido por proceso; cada flujo del nivel 0 que toca 3.0 reaparece en el nivel 1; cada flujo del nivel 1 que toca 3.2 reaparece en el nivel 2. Las tablas de flujos siguientes ya cumplen esto; dibujarlas exactamente mantiene el conjunto balanceado. El título de cada diagrama inferior nombra su proceso padre.

### Diagrama de contexto (`dfd-context-es`)

Todo el sistema de gestión hospitalaria es un proceso (0); solo aparecen las entidades externas y los flujos principales entre ellas y el sistema. En este nivel no se dibujan almacenes.

Procesos:

| Número | Nombre |
| --- | --- |
| 0 | Sistema de gestión hospitalaria |

**Entidades externas:** Paciente, Doctor, Cliente sin registro, Quien realiza el servicio (empleado; rol pendiente, P-21), Recepcionista, Cajero, Administrador, Servicio de pago en línea (proveedor o simulador rotulado, P-01), Servicio de entrega de correo (proveedor pendiente, P-25).

**Almacenes de datos:** Ninguno en este nivel.

Flujos de datos:

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 0 | datos de registro y credenciales, solicitud de cita, selección de servicios, reserva solo de servicios, cancelación |
| 2 | 0 | Paciente | acceso por rol, horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, estado de pago y de reserva, estado de cancelación y reembolso, orden de pago pendiente (D-25), estado del servicio (D-26) |
| 3 | Doctor | 0 | credenciales, consulta en progreso (autoguardado), entradas para la receta, cierre de consulta, reintento de envío, solicitud de servicio, servicio realizado, corrección clínica, solicitud de cancelación |
| 4 | 0 | Doctor | acceso por rol, agenda propia, datos clínicos dentro de la ventana de acceso, estado de guardado, receta definitiva y estado de envío |
| 5 | Cliente sin registro | 0 | artículos solicitados y pago (a través de caja) |
| 6 | 0 | Cliente sin registro | comprobante de venta |
| 7 | Quien realiza el servicio (empleado; rol pendiente, P-21) | 0 | servicio realizado, inicio y fin, resultado, evidencia |
| 8 | 0 | Quien realiza el servicio (empleado; rol pendiente, P-21) | servicios por realizar |
| 9 | Recepcionista | 0 | credenciales; registros de pacientes, doctores, recepcionistas y cajeros; bajas de cajeros (D-28); bloques de horario; reservas y cancelaciones a nombre de otros; aprobaciones, resoluciones de desenlace, consultas de auditoría |
| 10 | 0 | Recepcionista | acceso por rol, identificadores emitidos y estado de cuentas de cajero (D-28); agenda general, horarios disponibles, motivos de rechazo; cola de seguimiento (D-24); entradas de bitácora (solo metadatos) |
| 11 | Cajero | 0 | credenciales, líneas de venta y pago cobrado, incidencia de venta |
| 12 | 0 | Cajero | acceso por rol, órdenes de pago pendientes (solo datos de venta), precios, existencias, comprobante |
| 13 | Administrador | 0 | credenciales, registros de personal, roles, bajas y reactivaciones, catálogos, indicadores de servicio, entradas de inventario, consultas de auditoría, revisión de incidencias |
| 14 | 0 | Administrador | acceso por rol, identificadores emitidos, estados de cuenta, entradas de bitácora, incidencias de venta, incidencias de servicios no pagados y revisiones de servicio personalizado |
| 15 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | 0 | notificación de pago (referencia, monto, hora de pago del proveedor, id de transacción), resultado del reembolso |
| 16 | 0 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | línea de captura emitida, solicitud de reembolso |
| 17 | 0 | Servicio de entrega de correo (proveedor pendiente, P-25) | dirección destinataria, PDF de receta definitiva, clave de idempotencia (D-31) |
| 18 | Servicio de entrega de correo (proveedor pendiente, P-25) | 0 | resultado de entrega, identificador de mensaje del proveedor (D-31) |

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
| 7.0 | Registrar y consultar bitácoras de auditoría |
| 8.0 | Realizar servicios y registrar historial |

**Entidades externas:** Paciente, Doctor, Cajero, Recepcionista, Administrador, Servicio de pago en línea (proveedor o simulador rotulado, P-01), Servicio de entrega de correo (proveedor pendiente, P-25), Cliente sin registro, Quien realiza el servicio (empleado; rol pendiente, P-21).

Almacenes de datos:

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D1 | Cuentas y empleados | 1.0 |
| D2 | Pacientes | 1.0, 3.0, 5.0, 6.0 |
| D3 | Catálogos | 2.0, 3.0, 5.0, 6.0 |
| D4 | Jornadas | 2.0, 3.0 |
| D5 | Citas | 2.0, 3.0, 4.0, 5.0 |
| D6 | Líneas de captura y eventos del proveedor | 3.0 |
| D7 | Solicitudes de reembolso | 3.0, 4.0 |
| D8 | Registros clínicos | 5.0 |
| D9 | Medicamentos y movimientos de existencias | 2.0, 6.0 |
| D10 | Ventas y órdenes de pago | 5.0, 6.0 |
| D11 | Bitácoras de auditoría | 1.0, 3.0, 4.0, 5.0, 7.0 |
| D12 | Solicitudes de servicios e historial de realización | 3.0, 5.0, 6.0, 8.0 |

Flujos de datos:

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 1.0 | datos de registro, credenciales |
| 2 | Doctor | 1.0 | credenciales |
| 3 | Cajero | 1.0 | credenciales |
| 4 | Recepcionista | 1.0 | credenciales; registros de pacientes, doctores, recepcionistas y cajeros; bajas de cajeros (D-28) |
| 5 | Administrador | 1.0 | credenciales, registros de personal, roles, bajas y reactivaciones |
| 6 | 1.0 | Paciente | acceso por rol |
| 7 | 1.0 | Doctor | acceso por rol |
| 8 | 1.0 | Cajero | acceso por rol |
| 9 | 1.0 | Recepcionista | acceso por rol, identificadores emitidos, estado de cuentas de cajero (D-28) |
| 10 | 1.0 | Administrador | acceso por rol, identificadores emitidos, estados de cuenta |
| 11 | 1.0 | D1 Cuentas y empleados | datos de cuenta y empleado, identificador emitido, estado de cuenta |
| 12 | D1 Cuentas y empleados | 1.0 | identificador de acceso, hash de credencial, rol y estado de cuenta |
| 13 | 1.0 | D2 Pacientes | paciente registrado |
| 14 | 1.0 | D11 Bitácoras de auditoría | eventos de cuenta: alta, emisión de identificador, baja, reactivación, accesos (D-27, D-28) |
| 15 | Administrador | 2.0 | actualizaciones de catálogo, indicadores y asignaciones de servicios, entradas de inventario |
| 16 | Recepcionista | 2.0 | bloques de horario, ausencias |
| 17 | 2.0 | D3 Catálogos | especialidades, consultorios, servicios, precios |
| 18 | 2.0 | D4 Jornadas | bloques de horario |
| 19 | D5 Citas | 2.0 | citas futuras (validación de cambios) |
| 20 | 2.0 | D9 Medicamentos y movimientos de existencias | movimientos de inventario |
| 21 | Paciente | 3.0 | solicitud de cita, selección de servicios, reserva solo de servicios |
| 22 | Recepcionista | 3.0 | reserva a nombre del paciente |
| 23 | 3.0 | Recepcionista | agenda general, horarios disponibles, motivos de rechazo |
| 24 | D2 Pacientes | 3.0 | registro del paciente |
| 25 | D3 Catálogos | 3.0 | especialidades, costos, consultorios, políticas, precios de servicios e indicadores en línea |
| 26 | D4 Jornadas | 3.0 | horarios laborales, ausencias |
| 27 | D5 Citas | 3.0 | horarios ocupados, citas pendientes, plazos |
| 28 | 3.0 | D5 Citas | reservación, plazo de pago, estado 1/2/3 |
| 29 | 3.0 | D6 Líneas de captura y eventos del proveedor | línea de captura, eventos del proveedor, resultados de conciliación |
| 30 | D6 Líneas de captura y eventos del proveedor | 3.0 | líneas de captura, eventos previos del proveedor |
| 31 | 3.0 | D7 Solicitudes de reembolso | pago verificado no aplicado para reembolso (D-24) |
| 32 | 3.0 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | línea de captura emitida |
| 33 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | 3.0 | notificación de pago |
| 34 | 3.0 | Paciente | horarios disponibles, motivos de rechazo, comprobante de cita y línea de captura, estado de pago, folio de reserva de servicios |
| 35 | 3.0 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio de reservas, marca de prepagado (D-26) |
| 36 | 3.0 | D11 Bitácoras de auditoría | eventos de estado de cita |
| 37 | Paciente | 4.0 | cancelación |
| 38 | Doctor | 4.0 | solicitud de cancelación |
| 39 | Recepcionista | 4.0 | aprobación, cancelación a nombre de otro, resolución de desenlace |
| 40 | D5 Citas | 4.0 | cita, inicio congelado, pago |
| 41 | 4.0 | D5 Citas | estado 4/5/7, datos de cancelación |
| 42 | 4.0 | D7 Solicitudes de reembolso | derecho a reembolso |
| 43 | D7 Solicitudes de reembolso | 4.0 | estado del reembolso |
| 44 | 4.0 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | solicitud de reembolso |
| 45 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | 4.0 | resultado del reembolso |
| 46 | 4.0 | Paciente | estado de cancelación y reembolso |
| 47 | 4.0 | Recepcionista | cola de seguimiento (D-24) |
| 48 | 4.0 | D11 Bitácoras de auditoría | eventos de estado de cita |
| 49 | Doctor | 5.0 | consulta en progreso (autoguardado), entradas para la receta, cierre de consulta, reintento de envío, solicitud de servicio, servicio realizado, corrección clínica |
| 50 | D5 Citas | 5.0 | cita pagada, ventana de acceso |
| 51 | D2 Pacientes | 5.0 | datos del paciente |
| 52 | D8 Registros clínicos | 5.0 | expediente clínico, última consulta guardada, envíos pendientes |
| 53 | D3 Catálogos | 5.0 | catálogo de servicios (general y de especialidad) |
| 54 | 5.0 | D8 Registros clínicos | revisión guardada de la consulta, receta definitiva, orden de servicio, registro de envío de receta, versiones clínicas |
| 55 | 5.0 | D5 Citas | estado 6 atendida |
| 56 | 5.0 | Doctor | agenda propia, datos clínicos dentro de la ventana de acceso, estado de guardado, receta definitiva y estado de envío |
| 57 | 5.0 | D11 Bitácoras de auditoría | eventos del historial de consultas |
| 58 | 5.0 | D10 Ventas y órdenes de pago | orden de pago pendiente en hospital (D-25, D-26) |
| 59 | 5.0 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio, servicios realizados |
| 60 | 5.0 | Paciente | orden de pago pendiente (folio, artículos, total) |
| 61 | Cliente sin registro | 6.0 | artículos solicitados y pago (a través de caja) |
| 62 | Cajero | 6.0 | líneas de venta, pago cobrado, reporte de incidencia |
| 63 | Administrador | 6.0 | revisión de incidencias |
| 64 | D10 Ventas y órdenes de pago | 6.0 | orden de pago pendiente (solo datos de venta) |
| 65 | D12 Solicitudes de servicios e historial de realización | 6.0 | líneas de servicio obligatorias, marcas de prepagado, indicador de receta |
| 66 | D3 Catálogos | 6.0 | servicios y precios |
| 67 | D9 Medicamentos y movimientos de existencias | 6.0 | precio y existencias de medicamentos |
| 68 | D2 Pacientes | 6.0 | nombre del paciente registrado |
| 69 | 6.0 | D9 Medicamentos y movimientos de existencias | disminución de existencias |
| 70 | 6.0 | D10 Ventas y órdenes de pago | venta, comprobante, incidencia |
| 71 | 6.0 | D12 Solicitudes de servicios e historial de realización | vínculo de pago en caja, solicitud de servicio sin cita |
| 72 | 6.0 | Cajero | órdenes de pago pendientes (solo datos de venta), comprobante, precios, existencias |
| 73 | 6.0 | Cliente sin registro | comprobante de venta |
| 74 | 6.0 | Administrador | incidencias de venta para revisión (D-24) |
| 75 | Recepcionista | 7.0 | consulta de auditoría |
| 76 | Administrador | 7.0 | consulta de auditoría |
| 77 | D11 Bitácoras de auditoría | 7.0 | entradas de bitácora |
| 78 | 7.0 | Recepcionista | entradas de bitácora (solo metadatos) |
| 79 | 7.0 | Administrador | entradas de bitácora |
| 80 | Quien realiza el servicio (empleado; rol pendiente, P-21) | 8.0 | servicio realizado, inicio y fin, resultado, evidencia |
| 81 | D12 Solicitudes de servicios e historial de realización | 8.0 | servicios pagados, listos o programados |
| 82 | 8.0 | D12 Solicitudes de servicios e historial de realización | estado de realización, correcciones, historial de solo inserción |
| 83 | 8.0 | Quien realiza el servicio (empleado; rol pendiente, P-21) | servicios por realizar |
| 84 | 8.0 | Paciente | estado del servicio |
| 85 | 8.0 | Administrador | incidencias de servicios no pagados, revisiones de servicio personalizado |
| 86 | 5.0 | Servicio de entrega de correo (proveedor pendiente, P-25) | dirección destinataria, PDF de receta definitiva, clave de idempotencia (D-31) |
| 87 | Servicio de entrega de correo (proveedor pendiente, P-25) | 5.0 | resultado de entrega, identificador de mensaje del proveedor (D-31) |

### DFD de nivel 1: descomposición del proceso 3.0 (`dfd-level-1-p3-scheduling-es`)

Padre: proceso 3.0 del nivel 0, "Agendar citas y servicios, verificar prepago en línea". Conserva todas las entradas y salidas externas de 3.0 (segunda tabla de balanceo más abajo) y no introduce ninguna entidad externa ausente de los flujos del padre. El reembolso en sí (solicitud al proveedor, resultado y estado para el paciente) pertenece a 4.0 y no se repite aquí; 3.6 solo registra el derecho a reembolsar un pago no aplicado.

Procesos:

| Número | Nombre |
| --- | --- |
| 3.1 | Seleccionar especialidad, doctor, fecha, horario y servicios |
| 3.2 | Validar reglas y reservar horario |
| 3.3 | Emitir comprobante de cita y línea de captura |
| 3.4 | Recibir y verificar notificación del proveedor |
| 3.5 | Vencer citas no pagadas (por tiempo) |
| 3.6 | Apartar eventos tardíos o sin coincidencia para seguimiento |
| 3.7 | Reservar solo servicios (sin consulta) |

**Entidades externas:** Paciente, Recepcionista, Servicio de pago en línea (proveedor o simulador rotulado, P-01).

Almacenes de datos:

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes | 3.2 |
| D3 | Catálogos | 3.1, 3.2, 3.7 |
| D4 | Jornadas | 3.1, 3.2 |
| D5 | Citas | 3.1, 3.2, 3.4, 3.5 |
| D6 | Líneas de captura y eventos del proveedor | 3.3, 3.4, 3.6 |
| D7 | Solicitudes de reembolso | 3.6 |
| D11 | Bitácoras de auditoría | 3.2, 3.4, 3.5 |
| D12 | Solicitudes de servicios e historial de realización | 3.2, 3.4, 3.7 |

Flujos de datos:

| # | Origen | Destino | Datos (etiqueta exacta) |
| --- | --- | --- | --- |
| 1 | Paciente | 3.1 | solicitud de cita (especialidad, doctor, fecha, horario, servicios opcionales) |
| 2 | Recepcionista | 3.1 | reserva a nombre del paciente |
| 3 | D3 Catálogos | 3.1 | especialidades, costos, consultorios, servicios reservables en línea |
| 4 | D4 Jornadas | 3.1 | horarios laborales, ausencias |
| 5 | D5 Citas | 3.1 | horarios ocupados |
| 6 | 3.1 | Paciente | fechas y horarios disponibles |
| 7 | 3.1 | Recepcionista | agenda general, horarios disponibles |
| 8 | 3.1 | 3.2 | horario y servicios elegidos |
| 9 | D2 Pacientes | 3.2 | registro del paciente |
| 10 | D3 Catálogos | 3.2 | precio de consulta, política de cancelación, precios de servicios |
| 11 | D4 Jornadas | 3.2 | horarios laborales, ausencias (revalidación) |
| 12 | D5 Citas | 3.2 | reservaciones del doctor, citas pendientes del paciente, reverificación |
| 13 | 3.2 | D5 Citas | reservación: estado 1, datos congelados, plazo de pago = created_at + 8 h |
| 14 | 3.2 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio agregadas a la reserva (precios congelados, D-26) |
| 15 | 3.2 | D11 Bitácoras de auditoría | evento de estado: creada |
| 16 | 3.2 | Paciente | motivos de rechazo |
| 17 | 3.2 | Recepcionista | motivos de rechazo |
| 18 | 3.2 | 3.3 | cita reservada con servicios |
| 19 | 3.3 | D6 Líneas de captura y eventos del proveedor | línea de captura emitida (cuota más servicios, o solo servicios) |
| 20 | 3.3 | Paciente | comprobante de cita y línea de captura |
| 21 | 3.3 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | línea de captura emitida (P-01) |
| 22 | Servicio de pago en línea (proveedor o simulador rotulado, P-01) | 3.4 | notificación de pago |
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
| 36 | Paciente | 3.7 | reserva solo de servicios (servicios, fecha y hora) |
| 37 | Recepcionista | 3.7 | reserva solo de servicios a nombre del paciente |
| 38 | D3 Catálogos | 3.7 | servicios reservables en línea, indicador de programación |
| 39 | 3.7 | D12 Solicitudes de servicios e historial de realización | reserva de servicios y solicitudes de servicio (P-22) |
| 40 | 3.7 | Paciente | folio de reserva de servicios |
| 41 | 3.7 | 3.3 | reserva de servicios por cobrar |

### DFD de nivel 2: descomposición del proceso 3.2 (`dfd-level-2-p3-2-reservation-es`)

Padre: proceso 3.2 del nivel 1, "Validar reglas y reservar horario". Los procesos hermanos 3.1 y 3.3 aparecen punteados solo como origen y destino de los flujos que entran y salen de 3.2. Las validaciones se ejecutan en orden; cada una que falla envía la regla incumplida a 3.2.6, que devuelve los motivos de rechazo a quien reservó. RN-03 depende de la definición de pendiente (P-04; PRN-08 propone los estados 1 y 2), y la verificación de dos citas en el mismo instante es la propuesta PRN-13.

Procesos:

| Número | Nombre |
| --- | --- |
| 3.1 | Seleccionar especialidad, doctor, fecha, horario y servicios (proceso hermano del nivel 1, solo referencia) |
| 3.2.1 | Validar ventana de reserva (RN-01) |
| 3.2.2 | Validar disponibilidad del doctor (RN-02, RN-04) |
| 3.2.3 | Validar restricciones del paciente (RN-03; PRN-13 propuesta) |
| 3.2.4 | Reservar horario y congelar datos (PRN-02, PRN-05) |
| 3.2.5 | Agregar servicios elegidos a precio congelado (D-26) |
| 3.2.6 | Informar motivos de rechazo |
| 3.3 | Emitir comprobante de cita y línea de captura (proceso hermano del nivel 1, solo referencia) |

**Entidades externas:** Paciente, Recepcionista.

Almacenes de datos:

| Identificador | Nombre | Usado por |
| --- | --- | --- |
| D2 | Pacientes | 3.2.3 |
| D3 | Catálogos | 3.2.4, 3.2.5 |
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
| 8 | D5 Citas | 3.2.2 | reservaciones del doctor |
| 9 | D2 Pacientes | 3.2.3 | registro del paciente |
| 10 | D5 Citas | 3.2.3 | citas pendientes del paciente |
| 11 | D3 Catálogos | 3.2.4 | precio de consulta, política de cancelación |
| 12 | D5 Citas | 3.2.4 | reverificación del horario con bloqueo |
| 13 | 3.2.4 | D5 Citas | reservación: estado 1, datos congelados, plazo de pago = created_at + 8 h |
| 14 | 3.2.4 | D11 Bitácoras de auditoría | evento de estado: creada |
| 15 | D3 Catálogos | 3.2.5 | precios de servicios |
| 16 | 3.2.5 | D12 Solicitudes de servicios e historial de realización | solicitudes de servicio agregadas a la reserva (precios congelados, D-26) |
| 17 | 3.2.1 | 3.2.6 | fecha fuera de 48 h a tres meses, o pasada |
| 18 | 3.2.2 | 3.2.6 | horario ocupado o fuera del horario laboral |
| 19 | 3.2.3 | 3.2.6 | cita pendiente con el mismo doctor |
| 20 | 3.2.4 | 3.2.6 | horario tomado durante la confirmación |
| 21 | 3.2.6 | Paciente | motivos de rechazo |
| 22 | 3.2.6 | Recepcionista | motivos de rechazo |

## Estilo y notación

Gane y Sarson (D-29):

- **Proceso:** rectángulo redondeado dividido por una línea horizontal en un compartimento de identificación arriba (número del proceso en negritas: `0`, `1.0`–`8.0`, `3.1`–`3.7`, `3.2.1`–`3.2.6`) y un compartimento de descripción abajo (nombre del proceso). Relleno blanco, contorno oscuro.
- **Entidad externa:** rectángulo con relleno gris claro y el nombre de la entidad. Una entidad dibujada más de una vez en el mismo diagrama (para acortar flujos) lleva la marca de duplicado de Gane y Sarson, una línea diagonal corta en su esquina inferior derecha, en cada copia.
- **Almacén de datos:** rectángulo abierto, cerrado a la izquierda y abierto a la derecha, con un compartimento de identificador a la izquierda (`D1`–`D12`) separado por una línea vertical y después el nombre del almacén. Un almacén dibujado más de una vez lleva la marca de duplicado, una línea vertical adicional en su extremo izquierdo, en cada copia.
- **Flujo de datos:** flecha dirigida continua con su etiqueta junto a ella; la etiqueta nombra los datos, nunca la acción. Ninguna flecha sin etiqueta.
- **Referencia a proceso hermano (solo nivel 2):** los procesos 3.1 y 3.3 se dibujan como rectángulos redondeados punteados en gris, marcados "proceso hermano del nivel 1", solo como origen y destino de los flujos que cruzan el límite de 3.2.
- Cada diagrama incluye una pequeña simbología con los símbolos que usa y un subtítulo de una línea que nombra la notación y, en los niveles 1 y 2, el proceso padre.
- Monocromático; sin color decorativo, íconos, degradados ni sombras. Las marcas de decisiones y pendientes (D-24 a D-28, P-01, P-21, P-22, PRN-13) se quedan dentro de las etiquetas exactamente como están escritas.

## Formato

- Artefacto: un lienzo de Claude Design con cuatro tableros llamados exactamente `dfd-context-es`, `dfd-level-0-es`, `dfd-level-1-p3-scheduling-es` y `dfd-level-2-p3-2-reservation-es`.
- Idioma: español en todo texto visible (títulos, subtítulos, nombres de procesos, entidades, almacenes, etiquetas de flujo, simbología, notas). Los identificadores se quedan como están escritos (`D1`, `3.2.1`, `RN-01`, `created_at`).
- Tamaños de lienzo (px CSS al 100 %): contexto de unos 2100 × 1200 (carta horizontal al imprimir); nivel 0 de hasta unos 4600 × 4400 (doble carta horizontal al imprimir); nivel 1 de unos 2400 × 4400 (doble carta vertical); nivel 2 de unos 2400 × 2200 (carta horizontal).
- Disposición: entidades a la izquierda, procesos en medio, almacenes a la derecha; flujos como segmentos rectos horizontales o verticales; en el nivel 0 cada proceso puede formar su propia franja con copias de sus entidades y almacenes; en los niveles 1 y 2 los flujos entre procesos corren verticalmente entre cajas de proceso apiladas.
- Legibilidad al 100 %: etiquetas de flujo de al menos 13 px, nombres de entidades y procesos de al menos 15 px, títulos de al menos 28 px; ninguna etiqueta cruza una línea u otra etiqueta; ninguna flecha cruza una caja; nada recortado en el borde del tablero.
- Exportaciones: ninguna se importa al repositorio salvo que el equipo acepte un artefacto; una exportación aceptada va a `design/context-dfd/`.

## Restricciones

- No agregar, quitar, renombrar, fusionar, dividir ni reinterpretar ningún proceso, entidad, almacén o flujo, ni cambiar ninguna etiqueta, número o identificador. Si algo parece incorrecto, anotarlo en una nota fuera de los diagramas y dibujarlo como está escrito.
- El cajero no tiene flujos hacia los almacenes D6 o D7 ni hacia los procesos 3.0 y 4.0 (D-04); los flujos de cuentas de recepción llegan solo a 1.0 (D-28); quien realiza el servicio se conecta solo con 8.0; el servicio de entrega de correo se conecta solo con 5.0 (D-31).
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
