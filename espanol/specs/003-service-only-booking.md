# SPEC-003 — Reserva de solo servicios

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-10-18. Documenta el recorrido decidido en D-26. Su plazo de pago, límites de cancelación, porcentajes de devolución, vencimiento y programación de recursos están abiertos (P-22, P-24) y deliberadamente no se copian de la política de consultas.

## Necesidad y alcance

Un paciente debe poder reservar en línea servicios adicionales elegibles sin reservar una consulta, pagarlos mediante una línea de captura y que se realicen físicamente en el hospital con su realización registrada. Los resultados observables son una reserva de servicios con su folio, una solicitud de servicio por servicio con precios congelados, una línea de captura con sus partidas, un pago en línea verificado que marca la reserva como pagada y cada servicio como prepagado, y el registro de realización con quien lo realizó y las horas.

En alcance: selección de servicios, selección de fecha y hora cuando un servicio requiere programación, emisión y verificación de la línea de captura, ciclo de vida de la reserva, comportamiento de cancelación y devolución en lo decidido, realización y la vista de estado del paciente. Fuera de alcance: consultas (el recorrido nunca lo es), ventas en caja, ventas a clientes ocasionales y `Servicio personalizado`, que nunca se ofrece en línea (RN-37).

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 4–5 (servicios adicionales y cobro). La fuente no describe reservas de servicios en línea; se pregunta a la profesora en IQ-09 (`docs/09-roadmap.md`).
- Requerimientos: RF-07, RF-21, RF-22, RF-23; RNF-03, RNF-04, RNF-08.
- Reglas: RN-16, RN-17, RN-22, RN-33, RN-35, RN-36, RN-38, RN-39; propuestas PRN-04, PRN-09 (mecánica de verificación del pago), PRN-18 (retícula de programación), PRN-17 (quien realiza).
- Decisiones: D-04, D-24, D-26; pendientes: P-01, P-05, P-07, P-21, P-22, P-24.
- Pantallas: UI-P10, UI-P11, UI-P07, UI-R02; brief `docs/briefs/online-service-booking.md` (diseño pendiente).
- Datos: `service_booking`, `service_request`, `service_request_log`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request` en `docs/07-data-model.md`.

## Actores, permisos y datos

- **Paciente (público, autenticado):** reserva para sí mismo; ve solo servicios activos, reservables en línea y no personalizados; elige fecha y hora cuando se requiere; paga en línea; ve la reserva y el estado de pago y de realización de cada servicio (UI-P10, UI-P11).
- **Recepcionista (VPN):** puede reservar en nombre de un paciente registrado; ve folio, estado, programación y servicios; en este recorrido no existe contenido clínico.
- **Sistema:** emite el folio, las solicitudes de servicio con precios congelados y la línea de captura con una partida por servicio; verifica la evidencia del proveedor en el servidor; marca la reserva como pagada y los servicios como prepagados; escribe el historial.
- **Servicio de pago en línea:** proveedor o simulador etiquetado (P-01).
- **Quien realiza el servicio (rol abierto, P-21):** lo realiza el día correspondiente y registra la realización.
- **Cajero:** sin papel en este recorrido; un servicio prepagado nunca se cobra en caja (RN-33).
- **Datos que no se exponen:** información clínica (aquí no se recaba ninguna); datos de tarjeta o del proveedor; la reserva nunca se etiqueta como consulta.

## Selección de servicios

- Filtro del catálogo: activo, reservable en línea, no personalizado (RN-37; RN-38). Aparecen los servicios generales y los servicios de especialidad que el administrador marcó como reservables; la especialidad se muestra como información, no como consulta.
- Cada línea muestra nombre, descripción y el precio que se congelará; la cantidad predeterminada es 1.
- Los servicios que requieren receta muestran un aviso de que se verifica una receta válida antes de la realización (RN-36); si pueden reservarse en línea sin una es parte de P-22.

## Disponibilidad de fecha, hora y recursos

- Cuando el servicio requiere programación, el paciente elige fecha y hora. Propuesta PRN-18: la retícula de 30 minutos de las citas y un consultorio opcional; qué recursos y duraciones aplican y quién los confirma son P-24. Los servicios sin programación se realizan al presentarse con el folio.
- La anticipación mínima y el horizonte máximo no están decididos (P-22); no se asumen los límites de 48 horas y tres meses de RN-01.

## Línea de captura y verificación

- Una línea de captura por reserva: una partida por servicio con su monto congelado, el total como su suma, moneda MXN; el vencimiento está abierto (P-22) y permanece nulo hasta decidirse.
- La verificación sigue la mecánica de RF-07: evidencia del proveedor verificada en el servidor, eventos deduplicados, hora del proveedor separada de la hora de verificación (D-24). Al verificarse, la reserva pasa a pagada, cada solicitud de servicio pasa a pagada por el canal en línea con su instante de pago y la marca de prepagado, y la referencia pasa a pagada.
- Los eventos tardíos, duplicados o sin correspondencia pasan a conciliación como en el recorrido de consultas; si un pago tardío puede reactivar una reserva vencida es P-22 y no se asume.

## Ciclo de vida de estados

- Reserva: pendiente de pago → pagada; pendiente de pago → cancelada; pendiente de pago → vencida cuando P-22 defina un plazo; pagada → cancelada bajo la política de devolución de P-22.
- Cada solicitud de servicio sigue el ciclo de vida de servicios de `docs/03-business-rules.md` (RN-39): pendiente de pago → pagado → listo → en curso → realizado, o cancelado o fallido con motivo; el estado de la reserva nunca sustituye a los estados por servicio.

## Comportamiento de cancelación y devolución

- Antes del pago, el paciente o recepción pueden cancelar libremente; no hay dinero involucrado.
- Después del pago, el derecho a devolución y los porcentajes no están definidos (P-22); la política de consultas (RN-07) no aplica. Una solicitud de reembolso con origen cancelación de reserva de servicios registra el derecho solo cuando P-22 lo decida; la ejecución sigue en P-07. Ninguna pantalla muestra un monto de devolución para reservas de servicios hasta entonces.

## Realización

- En la fecha programada, o al presentarse, quien realiza localiza la reserva pagada, realiza el servicio en el hospital y registra inicio, término, ubicación y resultado (RF-22). Las reservas sin pagar no se realizan: en este recorrido el pago siempre precede al servicio.
- Ningún servicio se realiza a través del sitio web; la aplicación solo lo solicita, programa, cobra y registra.

## Criterios de aceptación

- CA-01: Dado un paciente, cuando abre la reserva de solo servicios, entonces aparecen únicamente servicios activos, reservables en línea y no personalizados, y nada en la pantalla nombra una consulta.
- CA-02: Dados dos servicios seleccionados, uno que requiere programación con fecha y hora elegidas, cuando el paciente confirma, entonces existen un folio de reserva, una solicitud de servicio por servicio con precios congelados y una línea de captura con dos partidas y la suma como total, y la reserva está pendiente de pago.
- CA-03: Dado un evento del proveedor verificado que corresponde a la referencia, cuando la verificación tiene éxito, entonces la reserva está pagada, ambas solicitudes están pagadas por el canal en línea con instante de pago y marca de prepagado, la referencia está pagada y un evento repetido no crea un segundo pago.
- CA-04: Dada una solicitud de servicio prepagada, cuando el cajero la busca para una venta, entonces se muestra como prepagada y no puede agregarse como línea de venta.
- CA-05: Dada una reserva pendiente de pago, cuando el paciente la cancela, entonces la reserva queda cancelada con el motivo registrado y no existe solicitud de reembolso.
- CA-06: Dada una reserva pagada, cuando el paciente solicita la cancelación, entonces el sistema registra la solicitud y muestra que la política de devolución está pendiente (P-22) sin calcular un monto.
- CA-07: Dado un servicio pagado y programado en su fecha, cuando quien realiza registra el término, entonces la solicitud está realizada con inicio, término, ubicación, quien realizó y una entrada de historial, y la reserva sigue sin mostrarse como consulta.
- CA-08: Dada recepción, cuando abre una reserva de servicios, entonces ve folio, estado, servicios y programación, y en ningún punto del recorrido se solicita ni se muestra un campo clínico.

## Plan técnico y tareas

Pendiente hasta que el stack sea una decisión registrada. Elementos conocidos: reutilización de los procedimientos de emisión y verificación de la línea de captura de SPEC-001 y RF-07 con partidas de referencia; una consulta de reservas para recepción que no une ninguna tabla clínica; actualizaciones de realización que escriben el historial en la misma transacción.

## Verificación y resultado

No verificada: no existe boceto, simulación ni implementación. Diseño pendiente en `docs/briefs/online-service-booking.md`. Pendientes antes de implementar: P-22 (plazo, cancelación, devolución, vencimiento), P-24 (recursos), P-21 (quien realiza), P-01/P-05/P-07 (proveedor y ejecución de reembolsos) e IQ-09 (opinión de la profesora sobre el recorrido).
