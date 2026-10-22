# Brief: selección de servicios en línea y reserva de solo servicios

Estado: borrador v0.3, 2026-10-21; se agregaron el nombre del hospital `Por definir`, el caso de rechazo de RF-05 y RNF-07 el 2026-10-19; actualizado a D-32–D-41 el 2026-10-21 (turnos y cuadrícula, ventana de reserva, plazo, bandas de cancelación, registro de llegada, menores, pago simulado). Productor: Claude Design. Resultado: pendiente; no se ha producido ningún diseño.

## Propósito

Diseñar las pantallas del paciente para los dos recorridos públicos de servicios decididos en D-26, con la política de programación y cancelación de D-32 y D-37: agregar servicios a la reserva de una consulta (RF-20) y reservar solo servicios (RF-21, SPEC-003), para el paciente o un menor vinculado (D-34), más la vista de recepción de servicios programados y el registro de llegada que precede a todo servicio (D-33). Lectores: el equipo, para revisar los recorridos antes de cualquier implementación. No es entregable de la primera entrega académica.

## Contenido

1. UI-P03 Agendar cita: un selector de persona (el paciente o un menor vinculado) y, cuando la persona seleccionada cumplió 18 años sin cuenta propia, la notificación persistente al agregar servicios (RN-56; si también aparece en la reserva de la consulta misma y si la reserva puede continuar quedan "por definir", P-31); paso nuevo "Servicios adicionales" entre el horario y la revisión: servicios generales y de especialidad reservables en línea con descripción y precio, cantidad y el total combinado acumulado; `Servicio personalizado` nunca aparece. La revisión muestra el costo de la consulta, cada servicio y el total; UI-P04 y UI-P07 muestran el mismo desglose en el comprobante y en la pantalla de pago, con el plazo de ocho horas (RN-06), la línea de captura ficticia y el botón de pago simulado (D-38) presentados con una de las dos alternativas de `../04-view-design.md` marcada como "propuesta" y, una vez verificado, una marca de "prepagado" por servicio. Cuándo se realizan los servicios agregados y quién los programa queda "por definir" (P-24).
2. UI-P10 Reservar solo servicios: el mismo selector de persona y la misma notificación; selección de servicios con el mismo filtro; fecha y horario de una hora (dos bloques de 30 minutos) en cualquier turno, incluido el nocturno, en el que un servicio puede cruzar la medianoche pero termina a más tardar a las 07:00 (D-32); fechas desde 24 horas hasta tres meses de anticipación (D-37); revisión con el total y las bandas de cancelación (100% con 24 horas o más, 50% desde 8 hasta menos de 24 horas, 0% con menos de 8 horas; sin cancelación al inicio o después); folio de la reserva y línea de captura con el plazo de ocho horas. Siguen "por definir": consultorios y equipo y si un servicio diurno puede abarcar dos turnos (P-24), pago de servicios nocturnos (P-26), bandas por servicio o por reserva, servicios relacionados con recetas, servicios agrupados con una consulta cancelada y cancelación por el hospital (P-22). El título de la pantalla nunca dice "consulta".
3. UI-P07 Pago en línea de una referencia: importe, partidas, el plazo de ocho horas tanto para reservas de consulta como de servicios, instrucciones de pago, el botón de pago simulado, estado verificado, marcas de prepagado.
4. UI-P11 Mis servicios: cada servicio con origen (consulta, reserva, reserva de solo servicios), estado y canal de pago, marca de prepagado, fecha y lugar programados, estado del registro de llegada, estado de realización (solicitado, pendiente de pago, pagado, listo, en curso, realizado, cancelado, fallido) y, una vez realizado, el resultado con el marcador "Plantilla por definir" (P-30); cancelación según las bandas de servicios.
5. UI-R02 Agenda general: servicios programados y reservas de solo servicios por fecha, turno y consultorio, incluidos los servicios nocturnos, solo con folio, estado, estado del registro de llegada y nombre del técnico asignado, sin indicación clínica; todo servicio va precedido del registro de llegada presencial del paciente en recepción (UI-R06).
6. Estados: reserva rechazada por una regla de validación (se muestra el motivo; no se crea la cita ni se reserva el horario, RF-05), sin servicios reservables en línea, servicio que requiere receta (aviso), fecha fuera de la ventana de 24 horas a tres meses, hora fuera de la cuadrícula de 30 minutos o servicio nocturno que termina después de las 07:00, fecha u hora no disponible, referencia vencida, reserva pendiente de pago, pagada, vencida, cancelada, cancelación de una reserva pagada con 100/50/0% según la banda, cancelación rechazada al inicio o después, reserva para un menor vinculado, notificación de una persona que cumplió 18 años, pendiente de registro de llegada, servicio realizado con su resultado.

## Estilo y notación

Bocetos de baja fidelidad en español, consistentes con `role-navigation-map.md` y `consultation-workflow.md`. Vistas del paciente para móvil y computadora; recepción para computadora. Datos ficticios; el nombre del hospital se muestra como `Por definir` (P-09).

## Formato

Artefacto de Claude Design, o su exportación HTML o de imagen en `design/online-service-booking/` cuando se incorpore al repositorio; decisiones y preguntas registradas en la sección Resultado y después en los documentos propietarios.

## Restricciones

Confirmado: D-04, D-24, D-26, D-32 (turnos, cuadrícula de 30 minutos, servicios de una hora en cualquier turno), D-33 (registro de llegada antes de todo servicio, técnicos, resultados), D-34 (reservas para menores vinculados), D-37 (ventana de servicios, plazo y bandas de cancelación), D-38 (pago simulado con referencia ficticia) y D-39 (precio de `Servicio personalizado`, que sigue sin ofrecerse en línea); RF-05 (una reserva rechazada no crea nada); RN-06 y RN-48 (plazo de ocho horas para reservas de consulta y de servicios), RN-33, RN-35, RN-36, RN-37, RN-38, RN-47, RN-49, RN-51, RN-53, RN-55, RN-56. Propuestas: las dos alternativas de presentación del pago simulado, que elegirá el responsable del proyecto. Pendientes: P-22 (bandas por servicio o por reserva, servicios relacionados con recetas, servicios agrupados, cancelación por el hospital, reembolsos de servicios pagados en caja), P-24 (recursos, quién programa, servicios que abarcan dos turnos), P-26 (pago de servicios nocturnos), P-30 (plantillas de resultados), P-31 (reserva para una persona que cumplió 18 años sin cuenta), P-01 (proveedor de producción). Una reserva de solo servicios nunca se representa como consulta médica; en estos recorridos no existe ningún campo clínico; ningún servicio se realiza a través del sitio web; los servicios prepagados nunca se vuelven a cobrar; `Servicio personalizado` nunca se ofrece en línea. No se inventa ningún monto ni porcentaje para las preguntas abiertas. Nada en el diseño implica implementación ni una integración de pagos real.

## Instrucciones para Claude Design

Adjuntar `docs/00-context.md`, `docs/03-business-rules.md` (ciclo de vida de servicios y catálogo), `docs/04-view-design.md`, `specs/003-service-only-booking.md` y este brief. Cuando el diseño se crea desde una sesión de Claude Code, Claude lee esos archivos directamente. Prompt:

```text
Diseña bocetos de baja fidelidad en español para dos recorridos públicos de servicios de un sistema hospitalario académico (decisiones D-26, D-32 y D-37, SPEC-003). Lee los documentos adjuntos; distingue decisiones confirmadas de propuestas y pendientes, y conserva los identificadores UI.

Ambos recorridos empiezan con un selector de persona (el paciente o un menor vinculado). Cuando la persona seleccionada cumplió 18 años sin cuenta propia, muestra una notificación persistente de que debe crear su propia cuenta en el recorrido de solo servicios y al agregar servicios; si también aparece en una reserva de consulta sin servicios y si la reserva puede continuar quedan "por definir".

Recorrido A, servicios agregados a la reserva de una consulta: en UI-P03 agrega un paso "Servicios adicionales" después de la selección del horario con los servicios reservables en línea (nombre, descripción, precio, cantidad) y un total combinado; la revisión, el comprobante (UI-P04) y la pantalla de pago en línea (UI-P07) muestran costo de la consulta, servicios y total bajo un plazo de ocho horas, con una línea de captura ficticia y un botón de pago simulado presentados con una de las dos alternativas de 04-view-design.md marcada como "propuesta"; tras la verificación cada servicio lleva una marca de "prepagado".

Recorrido B, UI-P10 Reservar servicios: el mismo filtro de servicios; fecha y horario de una hora en la cuadrícula de 30 minutos en cualquier turno, incluido el nocturno, en el que un servicio puede cruzar la medianoche pero termina a más tardar a las 07:00; fechas desde 24 horas hasta tres meses de anticipación; revisión con el total y las bandas de cancelación (100% con 24 horas o más, 50% de 8 a menos de 24 horas, 0% con menos de 8 horas, sin cancelación al inicio o después); folio de la reserva y línea de captura con plazo de ocho horas; la pantalla nunca debe leerse como una consulta. Consultorios y equipo, servicios que abarcan dos turnos, pago de servicios nocturnos, bandas por servicio o por reserva y servicios relacionados con recetas quedan "por definir".

También UI-P11 Mis servicios para el paciente (origen, estado y canal de pago, marca de prepagado, fecha y lugar, estado del registro de llegada, estado de realización y el resultado con el marcador "Plantilla por definir") y la vista de recepción en UI-R02 de servicios programados y reservas por fecha, turno y consultorio solo con folio, estado, estado del registro de llegada y nombre del técnico; todo servicio requiere primero el registro de llegada presencial del paciente en recepción.

Reglas duras: ningún campo clínico en ninguna parte; Servicio personalizado nunca aparece en línea; un servicio prepagado nunca se vuelve a cobrar; no se muestra ningún monto ni porcentaje para preguntas abiertas, escribe "por definir"; sin conexión real de pagos y sin marca de proveedor ni formulario de tarjeta. Usa datos ficticios en español y muestra el nombre del hospital como "Por definir". Los estatus de cita usan sus nombres de la fuente, los importes muestran dos decimales y un folio se ve igual en cada pantalla. Incluye los estados vacíos y de error listados en el brief. Entrega los bocetos, una lista breve de decisiones de diseño y una lista aparte de preguntas para el equipo. No elijas el stack de producción.
```

## Lista de aceptación

- [ ] UI-P03 muestra el selector de persona, el paso de servicios y un total combinado; el plazo es de ocho horas tanto para reservas de consulta como de servicios.
- [ ] UI-P10 nunca se lee como consulta, ofrece horarios de una hora en cualquier turno desde 24 horas hasta tres meses de anticipación y muestra las bandas de cancelación decididas; los puntos abiertos restantes dicen "por definir".
- [ ] `Servicio personalizado` está ausente de toda lista en línea.
- [ ] Los servicios prepagados están marcados en UI-P07 y UI-P11 y descritos como no cobrables en caja.
- [ ] UI-R02 muestra los servicios por fecha, turno y consultorio solo con folio, estado, estado del registro de llegada y nombre del técnico.
- [ ] El pago simulado sigue una de las dos alternativas de `../04-view-design.md`, marcada como propuesta, sin marca de proveedor ni formulario de tarjeta.
- [ ] Las propuestas están etiquetadas; los montos abiertos nunca se inventan; las preguntas nuevas se listan aparte.
- [ ] Una reserva rechazada muestra su motivo y ninguna cita ni reserva (RF-05); el nombre del hospital dice `Por definir`; estatus, importes y folios siguen RNF-07.

## Resultado

Pendiente al 2026-10-18: no existe artefacto ni exportación. No se ha usado Claude Design para este brief.

2026-10-19: brief actualizado a las decisiones vigentes (caso de rechazo de RF-05, nombre del hospital `Por definir`, RNF-07). No existe artefacto de Claude Design para este brief, así que no se actualizó ninguno; tampoco se encargó, porque esta pasada solo actualiza artefactos existentes y la regla del proyecto prohíbe encargar briefs ajenos a M1 sin una solicitud. Estado: brief listo; artefacto pendiente de que el propietario del proyecto lo encargue.

2026-10-21: brief actualizado a D-32–D-41. No existe artefacto de Claude Design para este brief, así que no se actualizó ni se volvió a encargar nada; un encargo futuro debe usar esta versión. Estado: brief listo; artefacto pendiente de que el propietario del proyecto lo encargue.
