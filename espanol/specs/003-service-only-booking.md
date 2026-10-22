# SPEC-003 — Reserva de solo servicios

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-10-18, revisada el 2026-10-21. Documenta el recorrido decidido en D-26. Su ventana de reserva, plazo de pago, límites de cancelación y porcentajes de devolución están decididos por D-32 y D-37 (2026-10-21); la programación de recursos (P-24), el pago de servicios nocturnos (P-26) y los demás puntos de política de P-22 siguen abiertos y no se copian de la política de consultas.

## Necesidad y alcance

Un paciente debe poder reservar en línea servicios adicionales elegibles sin reservar una consulta, para sí mismo o, como tutor con cuenta, para un menor vinculado (D-34), pagarlos mediante una línea de captura y que se realicen físicamente en el hospital después de un registro de llegada presencial, con el técnico y la realización registrados. Los resultados observables son una reserva de servicios con su folio, una solicitud de servicio por servicio con precios congelados, una línea de captura con sus partidas, un pago en línea verificado que marca la reserva como pagada y cada servicio como prepagado, el registro de llegada, la asignación del técnico, el registro de realización con quien lo realizó y las horas, y el resultado simulado.

En alcance: selección de servicios, selección de fecha y hora en la cuadrícula de programación, emisión y verificación de la línea de captura, ciclo de vida de la reserva, comportamiento de cancelación y devolución según lo decidido, registro de llegada y asignación de técnico para los servicios reservados, realización, resultados y la vista de estado del paciente. Fuera de alcance: consultas (el recorrido nunca lo es), ventas en caja, ventas a clientes ocasionales y `Servicio personalizado`, que nunca se ofrece en línea (RN-37).

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 4–5 (servicios adicionales y cobro). La fuente no describe reservas de servicios en línea; se pregunta a la profesora en IQ-09 (`docs/09-roadmap.md`).
- Requerimientos: RF-07, RF-21, RF-22, RF-23, RF-24, RF-25, RF-26, RF-27; RNF-03, RNF-04, RNF-08.
- Reglas: RN-16, RN-17, RN-22, RN-33, RN-35, RN-36, RN-38, RN-39, RN-47, RN-48, RN-49, RN-51, RN-52, RN-53, RN-55, RN-56; propuestas PRN-04 y PRN-09 (mecánica de verificación del pago); PRN-17 y PRN-18 están adoptadas en parte por D-33 y D-32.
- Decisiones: D-04, D-24, D-26, D-32, D-33, D-34, D-37, D-38, D-41; pendientes: P-01, P-05, P-07, P-21, P-22, P-24, P-26, P-30, P-31, P-33.
- Pantallas: UI-P10, UI-P11, UI-P07, UI-P06, UI-P12, UI-R02, UI-R06; brief `docs/briefs/online-service-booking.md` (diseño pendiente).
- Datos: `service_booking` (con `payment_deadline_at` = `created_at` + 8 horas), `service_request`, `service_request_log`, `payment_reference`, `payment_reference_item`, `payment_provider_event`, `online_payment`, `refund_request`, `check_in`, `technician`, `technician_qualification`, `service_result`, `patient_guardian` en `docs/07-data-model.md`.

## Actores, permisos y datos

- **Paciente (público, autenticado):** reserva para sí mismo o, como tutor con cuenta, para un menor vinculado (RN-55); ve solo servicios activos, reservables en línea y no personalizados; elige fecha y hora; paga en línea; ve la reserva y el estado de pago, de registro de llegada, de realización y de resultado de cada servicio (UI-P10, UI-P11). Cuando la persona seleccionada cumplió 18 años sin cuenta propia, se muestra la notificación persistente de RN-56; si la reserva puede continuar está pendiente (P-31).
- **Recepcionista (red del hospital, en sus instalaciones, D-41):** puede reservar en nombre de un paciente registrado; ve folio, estado, programación y servicios; registra la llegada presencial del paciente antes de cada servicio (RN-51) y asigna un técnico disponible y calificado antes de que inicie el servicio (RN-52; momento respecto del registro de llegada pendiente, P-21/P-33); en este recorrido no existe contenido clínico.
- **Sistema:** emite el folio, las solicitudes de servicio con precios congelados y la línea de captura con una partida por servicio y el plazo de ocho horas; verifica la evidencia del pago en el servidor; marca la reserva como pagada y los servicios como prepagados; vence una reserva sin pagar después de su plazo; escribe el historial; genera el resultado simulado del servicio realizado (RN-53; disparador y momento pendientes, P-30).
- **Servicio de pago en línea:** en la versión académica, un botón de pago simulado con una línea de captura ficticia; no se integra ningún proveedor real (D-38); el proveedor de producción sigue en P-01.
- **Técnico (registro de personal sin cuenta, D-33):** realiza el servicio el día correspondiente; la asignación de recepción registra al ejecutor. Quién registra el inicio y el término está pendiente (P-21).
- **Cajero:** sin papel en este recorrido; un servicio prepagado nunca se cobra en caja (RN-33).
- **Datos que no se exponen:** información clínica (aquí no se recaba ninguna); datos de tarjeta o del proveedor; la reserva nunca se etiqueta como consulta.

## Selección de servicios

- Filtro del catálogo: activo, reservable en línea, no personalizado (RN-37; RN-38). Aparecen los servicios generales y los servicios de especialidad que el administrador marcó como reservables; la especialidad se muestra como información, no como consulta.
- Cada línea muestra nombre, descripción y el precio que se congelará; la cantidad predeterminada es 1.
- Los servicios que requieren receta muestran un aviso de que se verifica una receta válida antes de la realización (RN-36); si los servicios relacionados con recetas pueden reservarse en línea es parte de P-22.

## Disponibilidad de fecha, hora y recursos

- Un servicio dura una hora y ocupa dos bloques consecutivos de 30 minutos en la cuadrícula del hospital; puede programarse en cualquier turno, incluido el nocturno (21:00–07:00), en el que puede cruzar la medianoche pero debe terminar a más tardar a las 07:00, por lo que el último inicio nocturno es a las 06:00 (D-32; RN-47). Si un servicio diurno puede abarcar el límite entre dos turnos está pendiente (P-24).
- El inicio del servicio debe quedar entre 24 horas y tres meses después de la reserva (D-37; RN-48); la lectura de meses calendario y el límite exacto de 24 horas son P-05. Los límites de consultas de RN-01 no aplican.
- Qué servicios requieren consultorio o equipo y quién los programa están pendientes (P-24). Los servicios que el catálogo marca como sin programación (RN-38) se realizaban al presentarse con el folio; cómo se aplican a esa reserva la ventana y las bandas de cancelación no lo indica D-37 y queda como pregunta para el equipo.

## Línea de captura y verificación

- Una línea de captura por reserva: una partida por servicio con su monto congelado, el total como su suma, moneda MXN; el plazo es `created_at` + 8 horas, guardado como `service_booking.payment_deadline_at`; un pago verificado se acepta hasta el instante exacto del plazo y la reserva vence solo cuando el plazo ya pasó (D-37; RN-48; D-24).
- La verificación sigue la mecánica de RF-07: evidencia del pago verificada en el servidor, eventos deduplicados, hora del proveedor separada de la hora de verificación (D-24); en la versión académica la evidencia proviene del pago simulado (D-38). Al verificarse, la reserva pasa a pagada, cada solicitud de servicio pasa a pagada por el canal en línea con su instante de pago y la marca de prepagado, y la referencia pasa a pagada.
- Los eventos tardíos, duplicados o sin correspondencia pasan a conciliación como en el recorrido de consultas; un pago verificado después del plazo nunca reactiva una reserva vencida (D-24; RN-48).

## Ciclo de vida de estados

- Reserva: pendiente de pago → pagada; pendiente de pago → cancelada; pendiente de pago → vencida cuando pasa el plazo sin un pago verificado; pagada → cancelada según las bandas de servicios, solo antes de que inicie el servicio.
- Cada solicitud de servicio sigue el ciclo de vida de servicios de `docs/03-business-rules.md` (RN-39): pendiente de pago → pagado → listo → en curso → realizado, o cancelado o fallido con motivo; el estado de la reserva nunca sustituye a los estados por servicio.

## Comportamiento de cancelación y devolución

- Antes del pago, el paciente o recepción pueden cancelar libremente; no hay dinero involucrado.
- Después del pago, el paciente puede cancelar solo antes de que inicie el servicio. Sea `t` el tiempo entre la cancelación confirmada y el inicio congelado del servicio: `t ≥ 24 h` da 100% del pago verificado, `8 h ≤ t < 24 h` da 50%, `0 < t < 8 h` da 0% (la cancelación se permite, no se debe devolución) y con `t ≤ 0` el paciente no puede cancelar (D-37; RN-49). Los derechos se redondean a dos decimales con empates alejándose de cero (D-24). Las bandas de consultas (RN-07) no aplican.
- Una solicitud de reembolso con origen cancelación de reserva de servicios registra el derecho; la ejecución se simula en la versión académica y su mecanismo de producción sigue en P-07. Si las bandas se aplican por servicio o por reserva cuando una reserva contiene servicios a distintas horas, una cancelación por el hospital (por ejemplo, sin técnico calificado disponible) y los reembolsos de servicios pagados en caja están pendientes (P-22).

## Realización

- En la fecha programada el paciente registra su llegada en persona con recepción (RN-51; ventana y correcciones P-33); recepción asigna, antes de que inicie el servicio, un técnico disponible y calificado para el servicio, lo que registra al ejecutor (RN-52; momento respecto del registro de llegada pendiente, P-21/P-33); el servicio se realiza en el hospital y se registran su inicio, término, ubicación y resultado (RF-22; quién los registra P-21); el sistema genera el resultado simulado, visible para el paciente en UI-P11 (RN-53; plantillas y disparador P-30). Las reservas sin pagar no se realizan: en este recorrido el pago siempre precede al servicio.
- Ningún servicio se realiza a través del sitio web; la aplicación solo lo solicita, programa, cobra y registra.

## Criterios de aceptación

- CA-01: Dado un paciente, cuando abre la reserva de solo servicios, entonces aparecen únicamente servicios activos, reservables en línea y no personalizados, y nada en la pantalla nombra una consulta.
- CA-02: Dados dos servicios seleccionados, uno que requiere programación con fecha y hora elegidas, cuando el paciente confirma, entonces existen un folio de reserva, una solicitud de servicio por servicio con precios congelados y una línea de captura con dos partidas y la suma como total, y la reserva está pendiente de pago.
- CA-03: Dado un evento de pago verificado que corresponde a la referencia, cuando la verificación tiene éxito, entonces la reserva está pagada, ambas solicitudes están pagadas por el canal en línea con instante de pago y marca de prepagado, la referencia está pagada y un evento repetido no crea un segundo pago.
- CA-04: Dada una solicitud de servicio prepagada, cuando el cajero la busca para una venta, entonces se muestra como prepagada y no puede agregarse como línea de venta.
- CA-05: Dada una reserva pendiente de pago, cuando el paciente la cancela, entonces la reserva queda cancelada con el motivo registrado y no existe solicitud de reembolso.
- CA-06: Dada una reserva pagada cuyo servicio no ha iniciado, cuando el paciente cancela, entonces el sistema registra la cancelación y una solicitud de reembolso cuyo derecho sigue las bandas de servicios de RN-49 desde el instante confirmado hasta el inicio congelado del servicio, redondeado según D-24 (revisado el 2026-10-21: la política estaba pendiente antes de D-37).
- CA-07: Dado un servicio pagado y programado en su fecha con llegada registrada y técnico asignado, cuando se registra su término, entonces la solicitud está realizada con inicio, término, ubicación, el técnico como ejecutor y una entrada de historial, y la reserva sigue sin mostrarse como consulta.
- CA-08: Dada recepción, cuando abre una reserva de servicios, entonces ve folio, estado, servicios y programación, y en ningún punto del recorrido se solicita ni se muestra un campo clínico.
- CA-09: Dado un inicio de servicio solicitado a menos de 24 horas o a más de tres meses del instante de la reserva, cuando el paciente confirma, entonces el servidor rechaza la reserva y no crea nada (RN-48; límites exactos P-05).
- CA-10: Dada disponibilidad en el turno nocturno, cuando se confirman reservas que inician a las 23:30 y a las 06:00, entonces ambas se aceptan y terminan una hora después (00:30 del día siguiente y 07:00); cuando se intenta un inicio a las 06:30 o fuera de la cuadrícula, como 10:15, entonces el servidor lo rechaza (RN-47).
- CA-11: Dada una reserva pagada con un inicio de servicio congelado, cuando el paciente cancela exactamente 24 horas antes del inicio, entonces el derecho es 100%; justo por debajo de 24 horas y exactamente a 8 horas, 50%; justo por debajo de 8 horas, 0% con la cancelación registrada; y al inicio o después, la cancelación se rechaza y nada cambia (RN-49).
- CA-12: Dada una reserva creada en el instante `c`, cuando llega un pago verificado exactamente en `c` + 8 horas, entonces se acepta; cuando no existe pago verificado después de `c` + 8 horas, entonces la reserva vence, y un pago verificado más tarde pasa a conciliación sin reactivarla (RN-48; D-24).
- CA-13: Dada una reserva pagada cuyo paciente no ha registrado su llegada, cuando se registra el inicio del servicio, entonces el servidor lo rechaza (D-33; RN-51); puede asignarse un técnico disponible y calificado para el servicio antes del inicio, y el momento de esa asignación respecto del registro de llegada no se fija aquí (RN-52; P-21/P-33).
- CA-14: Dado un tutor con cuenta y un menor vinculado, cuando el tutor confirma una reserva para ese menor, entonces la reserva pertenece al registro de paciente del menor y registra al tutor como quien reservó; dada una persona seleccionada que cumplió 18 años sin cuenta propia, se muestra la notificación persistente, y si la reserva continúa no se decide aquí (RN-55; RN-56; P-31).

## Plan técnico y tareas

Pendiente hasta que el stack sea una decisión registrada. Elementos conocidos: reutilización de los procedimientos de emisión y verificación de la línea de captura de SPEC-001 y RF-07 con partidas de referencia y el plazo de ocho horas; una verificación de disponibilidad sobre la cuadrícula de 30 minutos y los turnos fijos, incluido el cruce de medianoche dentro de la ventana nocturna; una consulta de reservas para recepción que no une ninguna tabla clínica; operaciones de registro de llegada y asignación de técnicos compartidas con SPEC-002; actualizaciones de realización que escriben el historial en la misma transacción; y el cálculo del derecho a reembolso por banda de servicios.

## Verificación y resultado

No verificada: no existe boceto, simulación ni implementación. Diseño pendiente en `docs/briefs/online-service-booking.md`. Pendientes antes de implementar: P-22 (bandas por servicio o por reserva, servicios relacionados con recetas, servicios agrupados, cancelación por el hospital, reembolsos de servicios pagados en caja), P-24 (recursos, quién programa, servicios que abarcan dos turnos), P-26 (pago de servicios nocturnos), P-21 (registro de los técnicos), P-30 (resultados), P-31 (reserva para una persona que cumplió 18 años), P-33 (detalles del registro de llegada), P-01/P-05/P-07 (proveedor de producción, límites y ejecución de reembolsos), cómo se aplican la ventana y las bandas a servicios sin programación, e IQ-09 (opinión de la profesora sobre el recorrido).
