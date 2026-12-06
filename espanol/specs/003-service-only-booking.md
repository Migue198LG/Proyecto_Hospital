# SPEC-003 — Reserva de solo servicios

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-10-18, revisada el 2026-10-21, el 2026-10-22, el 2026-11-29 (dos veces) y el 2026-11-30. Documenta el recorrido decidido en D-26. Desde D-83 (2026-11-29) comprar un servicio funciona como comprar un medicamento: el paciente elige los servicios, la fecha y la hora, revisa y paga en el mismo paso, sin línea de captura, plazo ni vencimiento, desde el siguiente espacio de 30 minutos hasta tres meses después en cualquier turno, y cada servicio se realiza en el laboratorio de su especialidad o en el Laboratorio de Servicios generales. Desde D-78 (2026-11-29) los servicios no son cancelables. Desde D-84 (2026-11-29) cada técnico pertenece a un laboratorio, que registra recepción y que es la habilitación que se comprueba en el registro de llegada. Esta revisión sustituye la ventana de reserva y el plazo de pago de D-32/D-37 y la regla nocturna de D-44 descritos en versiones anteriores. Desde D-123 (2026-11-30) no existe `Servicio personalizado`; desde D-128 un registro de llegada exige una identificación oficial y es definitivo, en todos los turnos; desde D-129 un cliente sin cuenta recibe el resultado impreso en papel; y desde D-130 recepción ve los servicios en "Registro de llegada" (UI-R06) y su detalle (UI-R09), sin una vista de agenda separada.

## Necesidad y alcance

Un paciente debe poder reservar en línea servicios adicionales elegibles sin reservar una consulta, para sí mismo o, como tutor con cuenta, para un menor vinculado (D-34), pagarlos en el mismo paso mediante el pago en línea simulado, y recibirlos físicamente en el hospital, en el laboratorio que muestra el comprobante, después de registrar su llegada en persona, con el técnico y la realización registrados. Los resultados observables son una reserva de servicios con su folio, creada solo junto con su pago en línea verificado, una solicitud de servicio por servicio con precio y laboratorio congelados, el registro de llegada con la asignación del técnico, el estado de realización y el resultado simulado.

Dentro del alcance: la selección de servicios, la selección de fecha y hora en la retícula de agenda, la revisión con el pago simulado, el comprobante, la regla de que una reserva no es cancelable ni reembolsable (D-78; D-83), el registro de llegada y la asignación de técnico para los servicios reservados, los estados de realización, los resultados y la vista del paciente. Fuera del alcance: las consultas (el recorrido nunca es una), la compra en el hospital que registra recepción y cobra caja y los registros de clientes sin cuenta que necesita (D-45; D-83; SPEC-007; UI-R07); no existe `Servicio personalizado` (D-123).

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, pp. 4–5 (servicios adicionales y cobro). La fuente no describe reservas de servicios en línea; se consulta al profesor en IQ-09 (`docs/09-roadmap.md`).
- Requisitos: RF-07, RF-21, RF-22, RF-23, RF-24, RF-25, RF-26, RF-27; RNF-03, RNF-04, RNF-08.
- Reglas: RN-16, RN-17, RN-22, RN-33, RN-35, RN-36, RN-38, RN-39, RN-47, RN-48, RN-51, RN-52, RN-53, RN-55, RN-56; RN-64 solo para el límite de que reagendar sin costo nunca aplica a servicios; propuesta PRN-04 (mecánica de verificación del pago); PRN-17 y PRN-18 están adoptadas en parte por D-33 y D-32.
- Decisiones: D-04, D-24, D-26, D-32, D-33, D-34, D-38, D-41, D-43, D-45, D-48, D-67, D-74, D-78, D-83, D-84, D-122, D-123, D-127, D-128, D-129, D-130; preguntas pendientes: P-01, P-05, P-24; D-122 y D-129 resuelven P-30 y P-35, D-127 resuelve P-21 y D-128 resuelve P-33.
- Pantallas: UI-P10, UI-P11, UI-P12, UI-R06, UI-R09 (UI-R02 está retirada, D-130); UI-P07 está retirada (D-83); brief `docs/briefs/online-service-booking.md` (diseño pendiente; es anterior a D-83).
- Datos: `service_booking` (canal en línea, creada con su pago), `service_request`, `service_request_log`, `payment_provider_event`, `online_payment` (`service_booking_id`), `check_in`, `technician` (`specialty_id`, el laboratorio del técnico, D-84), `service_result`, `patient_guardian` en `docs/07-data-model.md`.

## Actores, permisos y datos

- **Paciente (público, autenticado):** reserva para sí mismo o, como tutor con cuenta, para un menor vinculado (RN-55); ve solo servicios activos y reservables en línea, cada uno con su laboratorio; elige fecha y hora; paga en el mismo paso; ve el estado, el laboratorio, el técnico y el resultado de cada servicio en "Servicios" (UI-P10, UI-P11). Cuando la persona elegida cumplió 18 años sin cuenta propia, se muestra el aviso persistente de los 18 años, como en las reservas de consulta (D-45; RN-56), y el tutor no puede reservar para esa persona (D-67).
- **Recepcionista (red del hospital, en sitio, D-41):** ve folio, estado, horario, laboratorio y servicios en "Registro de llegada" y el detalle de cada servicio (UI-R06; UI-R09; D-130); registra la llegada en persona del paciente dentro de la ventana, con una identificación oficial y de forma definitiva una vez registrada (D-128), y, en el mismo paso, asigna un técnico disponible del laboratorio del servicio (RN-51; RN-52); en este recorrido no existe contenido clínico. Reservar en el hospital a nombre de una persona es la compra en el hospital de SPEC-007.
- **Sistema:** crea el folio, la reserva, las solicitudes de servicio con precios y laboratorios congelados y el pago en línea en una transacción a partir del evento de pago verificado; escribe el historial; pone Realizado cuando termina la hora del servicio con la llegada registrada y genera entonces el resultado simulado, o No acudió al pasar el inicio + 15 minutos sin registro de llegada (D-48; D-83; RN-53; una sola plantilla genérica, que nunca se corrige, D-122).
- **Servicio de pago en línea:** en la versión académica, un botón de pago simulado; no se integra ningún proveedor real (D-38); el proveedor de producción sigue en P-01.
- **Técnico (registro de personal sin cuenta, D-33):** realiza el servicio en su laboratorio; la asignación por recepción registra a quien lo realiza. Todo horario está disponible porque cada laboratorio tiene varios técnicos (D-83).
- **Cajero:** sin papel en este recorrido; un servicio pagado en línea nunca se cobra en caja (RN-33).
- **Datos no expuestos:** información clínica (aquí no se recaba ninguna); datos de tarjeta o del proveedor; la reserva nunca se etiqueta como consulta.

## Selección de servicios

- Filtro del catálogo: activos y reservables en línea (RN-38); no existe servicio personalizado (D-123). Aparecen los servicios generales y los de especialidad que el administrador marcó como reservables; cada uno muestra su laboratorio, el de su especialidad o el Laboratorio de Servicios generales, derivado del catálogo (D-83), y la especialidad es información, no una consulta.
- Cada línea muestra nombre, descripción, laboratorio y el precio que se congelará; la cantidad es 1 por omisión.
- Los servicios que requieren receta muestran un aviso de que se verifica una receta válida antes de realizar el servicio (RN-36); los servicios relacionados con una receta se reservan como cualquier otro (D-83).

## Disponibilidad de fecha, hora y recursos

- Un servicio dura una hora y ocupa dos espacios consecutivos de 30 minutos en la retícula del hospital; puede programarse en cualquier turno, incluida la noche (21:00–07:00), donde puede cruzar la medianoche pero debe terminar a más tardar a las 07:00, así que el último inicio nocturno es a las 06:00 (D-32; RN-47). Si un servicio puede abarcar el límite entre dos turnos está pendiente (P-24).
- El inicio del servicio debe quedar desde el siguiente espacio de 30 minutos después del instante de la reserva hasta tres meses después (RN-48; D-83); los tres meses terminan el mismo día del mes tres meses después, o el último día de ese mes cuando ese día no existe (D-74). Los límites de consulta de RN-01 no aplican.
- No hay límites de capacidad ni consultorio o equipo que reservar: se ofrecen todos los horarios, porque cada laboratorio tiene varios técnicos y equipo en funcionamiento (D-83).

## Pago en el paso de revisión

- La revisión muestra a la persona, los servicios con fechas, horas y laboratorios, el total y el aviso de que los servicios no son cancelables ni reembolsables (D-78; D-83), con el botón de pago simulado en la misma pantalla (D-38).
- La verificación sigue la mecánica de RF-07: evidencia de pago verificada en el servidor y eventos deduplicados, con la hora del proveedor separada de la hora de verificación (D-24); en la versión académica la evidencia proviene del pago simulado (D-38). No hay línea de captura, plazo, estado pendiente de pago, paso de confirmar la reserva ni vencimiento (D-83).
- Con un pago verificado, la reserva, sus solicitudes de servicio y su pago en línea se crean en una transacción y se muestra el comprobante; con un pago fallido o no verificado no se crea nada y el paciente puede intentar de nuevo; un evento repetido no crea una segunda reserva ni un segundo pago (PRN-04).

## Ciclo de vida de estados

- Una reserva se crea ya pagada y no tiene estado propio; nunca la cancela el paciente, un tutor ni recepción y no tiene reembolso (D-78; D-83).
- Cada solicitud de servicio sigue los estados de realización de `docs/03-business-rules.md` (RN-39): Por realizar al pagarse → Llegada registrada en el registro de llegada → Realizado al terminar su hora, o No acudió al pasar el inicio + 15 minutos sin registro de llegada; no hay estado cancelado, fallido ni sin pagar (D-83).

## Comportamiento de cancelación y devolución

- **Retirado por D-78 (2026-11-29):** los servicios no son cancelables. Ni el paciente, ni un tutor, ni recepción cancelan una reserva o uno de sus servicios, así que los tramos de D-37 (100/50/0% con 24 y 8 horas) ya no aplican y cancelar un servicio no crea ninguna solicitud de reembolso.
- Desde D-83 ningún servicio tiene reembolso, ni siquiera después de un No acudió, y no hay cancelación por parte del hospital, que siempre tiene técnicos y equipo en funcionamiento; P-22 queda resuelta.

## Realización

- En la fecha programada el paciente registra su llegada en persona con recepción desde 15 minutos antes hasta 15 minutos después del inicio (RN-51; D-83); el mismo paso asigna un técnico disponible del laboratorio del servicio, lo que registra a quien lo realiza y pone Llegada registrada (RN-52); el servicio se realiza en ese laboratorio; cuando termina su hora el sistema pone Realizado y genera el resultado simulado, visible para el paciente en UI-P11 con "Descargar PDF", de la única plantilla genérica y sin corregirse nunca (D-48; RN-53; D-122). Sin registro de llegada al pasar el inicio + 15 minutos, el sistema pone No acudió, sin reembolso; un servicio al que no se acudió nunca recibe una nueva reserva sin costo, que aplica solo a consultas (D-43; RN-64).
- Ningún servicio se realiza por el sitio web; la aplicación solo lo reserva, lo cobra y lo registra.

## Criterios de aceptación

- CA-01: Dado un paciente, cuando abre la reserva de solo servicios, entonces aparecen solo servicios activos y reservables en línea, cada uno con su laboratorio, y nada en la pantalla menciona una consulta.
- CA-02: Dados dos servicios seleccionados con una fecha y una hora elegidas para cada uno, cuando se verifica el pago simulado en el paso de revisión, entonces existen un folio de reserva, una solicitud de servicio por servicio con precio y laboratorio congelados en Por realizar y un pago en línea por el total, creados en una transacción, y se muestra el comprobante (D-83).
- CA-03: Dado el paso de revisión, cuando el pago simulado falla o no se verifica, entonces no existe ninguna reserva, solicitud de servicio ni pago en línea y el paciente puede intentar de nuevo; cuando se repite un evento verificado, entonces no se crea una segunda reserva ni un segundo pago (D-83; PRN-04).
- CA-04: Dada una solicitud de servicio pagada en línea, cuando el cajero la busca para una venta, entonces se muestra como pagada y no puede agregarse como línea de venta.
- CA-05: **Retirado por D-78 (2026-11-29):** los servicios no son cancelables; un intento de cancelación se rechaza (CA-19).
- CA-06: **Retirado por D-78 (2026-11-29):** los servicios no son cancelables, así que ninguna cancelación crea una solicitud de reembolso (CA-19).
- CA-07: Dado un servicio en Llegada registrada con su técnico, cuando termina su hora programada, entonces el sistema lo pone en Realizado con el instante del resultado final y una entrada en el historial, y la reserva sigue sin mostrarse como consulta (D-83).
- CA-08: Dada recepción, cuando abre una reserva de servicios, entonces ve folio, servicios, horario, laboratorios y estados, y ningún campo clínico se solicita ni se muestra en el recorrido.
- CA-09: Dado un inicio de servicio solicitado antes del siguiente espacio de 30 minutos después del instante de la reserva, o más de tres meses después, cuando el paciente llega a la revisión, entonces el servidor lo rechaza y no crea nada; un inicio en el siguiente espacio de 30 minutos se acepta (RN-48; D-83; tres meses según D-74).
- CA-10: Dada disponibilidad en el turno nocturno, cuando se pagan reservas que inician a las 23:30 y a las 06:00, entonces ambas se aceptan y terminan una hora después (00:30 del día siguiente y 07:00); cuando se intenta un inicio a las 06:30 o fuera de la retícula como 10:15, entonces el servidor lo rechaza (RN-47).
- CA-11: **Retirado por D-78 (2026-11-29):** no hay tramos de cancelación de servicios; un intento de cancelación se rechaza en cualquier momento (CA-19).
- CA-12: **Retirado por D-83 (2026-11-29):** los servicios no tienen plazo de pago ni vencimiento; el pago ocurre en el paso de revisión (CA-02; CA-03).
- CA-13: Dado un servicio pagado con inicio programado `s`, cuando recepción registra la llegada exactamente en `s` − 15 minutos o `s` + 15 minutos, entonces se acepta y asigna un técnico activo del laboratorio del servicio, lo que pone Llegada registrada; cuando lo intenta justo fuera de cualquiera de los límites o con un técnico de otro laboratorio, entonces el servidor lo rechaza (RN-51; RN-52; D-83).
- CA-14: Dado un tutor con cuenta y un menor vinculado, cuando el tutor paga una reserva para ese menor, entonces la reserva pertenece al expediente del menor y registra al tutor como quien hizo la reserva; dada una persona elegida que cumplió 18 años sin cuenta propia, se muestra el aviso persistente y el servidor rechaza la reserva sin crear nada (RN-55; RN-56; D-67). (Anotado el 2026-10-22: D-45 confirma el aviso en reservas de servicios y de consultas. Anotado el 2026-11-26: D-67 decide que el tutor no reserva nada para esa persona.)
- CA-15: **Retirado por D-83 (2026-11-29):** un servicio nocturno se reserva y se paga como cualquier otro, en línea o en el hospital (CA-10).
- CA-16: Dado un servicio en Llegada registrada, cuando termina su hora, entonces se genera el resultado simulado y se muestra en UI-P11 al paciente, o al tutor de un menor vinculado hasta que exista la cuenta de adulto del menor, y nunca a recepción ni al cajero; un servicio en No acudió no tiene resultado (D-45; D-48; D-83; RN-53).
- CA-17: **Retirado por D-83 (2026-11-29):** no hay mínimo de 24 horas; el siguiente espacio de 30 minutos es reservable (CA-09).
- CA-18: Dado un servicio pagado sin registro de llegada cuando pasa su inicio + 15 minutos, entonces el sistema lo pone en No acudió sin reembolso, y una solicitud de cualquier rol de reagendarlo sin costo se rechaza, porque reagendar sin costo aplica solo a consultas (D-43; D-83; RN-64).
- CA-19: Dada una reserva de servicios pagada, cuando el paciente, un tutor de un menor vinculado o una recepcionista intenta cancelarla o cancelar uno de sus servicios, entonces el servidor lo rechaza, la reserva y sus solicitudes de servicio no cambian y no se crea ninguna solicitud de reembolso (D-78).
- CA-20: Dados un servicio de especialidad y un servicio general, cuando se reservan, entonces cada solicitud congela su laboratorio, el de la especialidad del servicio o el Laboratorio de Servicios generales, y el comprobante y UI-P11 lo muestran (D-83).

## Plan técnico y tareas

Pendiente hasta que el stack sea una decisión registrada. Elementos conocidos: un procedimiento de reserva que recibe el evento de pago simulado verificado y, en una transacción, verifica la retícula, la ventana desde el siguiente espacio de 30 minutos hasta tres meses y los intervalos traslapados del paciente, congela precios y laboratorios, y escribe la reserva, sus solicitudes, el pago en línea y el historial; una lectura de disponibilidad sin límite de capacidad; una consulta de reservas para recepción que no une ninguna tabla clínica; operaciones de registro de llegada y de asignación de técnico compartidas con SPEC-002 y SPEC-007; y una operación programada que pone Realizado con el resultado al terminar la hora de cada servicio y No acudió al pasar el inicio + 15 minutos sin registro de llegada. No hay línea de captura, plazo, vencimiento, cancelación ni reembolso de servicios (D-78; D-83).

## Verificación y resultado

No verificado: no existe boceto, simulación ni implementación. Diseño pendiente en `docs/briefs/online-service-booking.md`, que es anterior a D-83 y no está actualizado. Pendiente antes de implementar: P-24 (servicios que abarcan dos turnos), P-01/P-05 (proveedor de producción y límites) e IQ-09 (opinión del profesor sobre el recorrido).
