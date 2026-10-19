# Brief: selección de servicios en línea y reserva de solo servicios

Estado: borrador v0.2, 2026-10-19; se agregaron el nombre del hospital `Por definir`, el caso de rechazo de RF-05 y RNF-07. Productor: Claude Design. Resultado: pendiente; no se ha producido ningún diseño.

## Propósito

Diseñar las pantallas del paciente para los dos recorridos públicos de servicios decididos en D-26: agregar servicios a la reserva de una consulta (RF-20) y reservar solo servicios (RF-21, SPEC-003), más la vista de recepción de servicios programados. Lectores: el equipo, para revisar los recorridos antes de cualquier implementación. No es entregable de la primera entrega académica.

## Contenido

1. UI-P03 Agendar cita, paso nuevo "Servicios adicionales" entre el horario y la revisión: servicios generales y de especialidad reservables en línea con descripción y precio, cantidad y el total combinado acumulado; `Servicio personalizado` nunca aparece. La revisión muestra el costo de la consulta, cada servicio y el total; UI-P04 y UI-P07 muestran el mismo desglose en el comprobante y en la pantalla de pago, con el plazo de ocho horas (RN-06) y, una vez verificado, una marca de "prepagado" por servicio.
2. UI-P10 Reservar solo servicios: selección de servicios con el mismo filtro; selección de fecha y hora cuando un servicio requiere programación (retícula como propuesta, PRN-18); revisión con el total; folio de la reserva y línea de captura; un aviso de que las reglas de plazo, cancelación y devolución están pendientes (P-22), mostradas como "por definir", nunca como la política de consultas. El título de la pantalla nunca dice "consulta".
3. UI-P07 Pago en línea de una referencia: importe, partidas, plazo (o "por definir" para reservas de servicios), instrucciones de pago, estado verificado, marcas de prepagado.
4. UI-P11 Mis servicios: cada servicio con origen (consulta, reserva, reserva de solo servicios), estado y canal de pago, marca de prepagado, fecha y lugar programados y estado de realización (solicitado, pendiente de pago, pagado, listo, en curso, realizado, cancelado, fallido).
5. UI-R02 Agenda general: servicios programados y reservas de solo servicios por fecha y consultorio, solo folio y estado, sin indicación clínica.
6. Estados: reserva rechazada por una regla de validación (se muestra el motivo; no se crea la cita ni se reserva el horario, RF-05), sin servicios reservables en línea, servicio que requiere receta (aviso), fecha u hora no disponible, referencia vencida o política pendiente, reserva pendiente de pago, pagada, cancelada, cancelación de una reserva pagada con devolución "por definir", servicio realizado.

## Estilo y notación

Bocetos de baja fidelidad en español, consistentes con `role-navigation-map.md` y `consultation-workflow.md`. Vistas del paciente para móvil y computadora; recepción para computadora. Datos ficticios; el nombre del hospital se muestra como `Por definir` (P-09).

## Formato

Artefacto de Claude Design, o su exportación HTML o de imagen en `design/online-service-booking/` cuando se incorpore al repositorio; decisiones y preguntas registradas en la sección Resultado y después en los documentos propietarios.

## Restricciones

Confirmado: D-04, D-24, D-26; RF-05 (una reserva rechazada no crea nada); RN-06 (plazo de ocho horas para la reserva de consulta), RN-33, RN-35, RN-36, RN-37, RN-38. Propuestas: PRN-18 (retícula de programación). Pendientes: P-22 (plazo, cancelación, devolución y vencimiento de solo servicios), P-24 (recursos), P-01 (proveedor). Una reserva de solo servicios nunca se representa como consulta médica; en estos recorridos no existe ningún campo clínico; ningún servicio se realiza a través del sitio web; los servicios prepagados nunca se vuelven a cobrar; `Servicio personalizado` nunca se ofrece en línea. No se inventa ningún monto ni porcentaje para las preguntas abiertas. Nada en el diseño implica implementación ni una integración de pagos real.

## Instrucciones para Claude Design

Adjuntar `docs/00-context.md`, `docs/03-business-rules.md` (ciclo de vida de servicios y catálogo), `docs/04-view-design.md`, `specs/003-service-only-booking.md` y este brief. Cuando el diseño se crea desde una sesión de Claude Code, Claude lee esos archivos directamente. Prompt:

```text
Diseña bocetos de baja fidelidad en español para dos recorridos públicos de servicios de un sistema hospitalario académico (decisión D-26, SPEC-003). Lee los documentos adjuntos; distingue decisiones confirmadas de propuestas y pendientes, y conserva los identificadores UI.

Recorrido A, servicios agregados a la reserva de una consulta: en UI-P03 agrega un paso "Servicios adicionales" después de la selección del horario con los servicios reservables en línea (nombre, descripción, precio, cantidad) y un total combinado; la revisión, el comprobante (UI-P04) y la pantalla de pago en línea (UI-P07) muestran costo de la consulta, servicios y total bajo un plazo de ocho horas, y tras la verificación cada servicio lleva una marca de "prepagado".

Recorrido B, UI-P10 Reservar servicios: el mismo filtro de servicios, selección de fecha y hora cuando un servicio requiere programación (etiqueta la retícula de 30 minutos como "propuesta"), revisión con el total, folio de la reserva y línea de captura, y un aviso de que las reglas de plazo, cancelación y devolución están "por definir"; la pantalla nunca debe leerse como una consulta.

También UI-P11 Mis servicios para el paciente (origen, estado y canal de pago, marca de prepagado, fecha y lugar, estado de realización) y la vista de recepción en UI-R02 de servicios programados y reservas por fecha y consultorio solo con folio y estado.

Reglas duras: ningún campo clínico en ninguna parte; Servicio personalizado nunca aparece en línea; un servicio prepagado nunca se vuelve a cobrar; no se muestra ningún monto ni porcentaje para preguntas abiertas, escribe "por definir"; sin conexión real de pagos. Usa datos ficticios en español y muestra el nombre del hospital como "Por definir". Los estatus de cita usan sus nombres de la fuente, los importes muestran dos decimales y un folio se ve igual en cada pantalla. Incluye los estados vacíos y de error listados en el brief. Entrega los bocetos, una lista breve de decisiones de diseño y una lista aparte de preguntas para el equipo. No elijas el stack de producción.
```

## Lista de aceptación

- [ ] UI-P03 muestra el paso de servicios y un total combinado; el plazo es de ocho horas solo para la reserva de consulta.
- [ ] UI-P10 nunca se lee como consulta y marca plazo, cancelación y devolución como "por definir".
- [ ] `Servicio personalizado` está ausente de toda lista en línea.
- [ ] Los servicios prepagados están marcados en UI-P07 y UI-P11 y descritos como no cobrables en caja.
- [ ] UI-R02 muestra los servicios por fecha y consultorio solo con folio y estado.
- [ ] Las propuestas están etiquetadas; los montos abiertos nunca se inventan; las preguntas nuevas se listan aparte.
- [ ] Una reserva rechazada muestra su motivo y ninguna cita ni reserva (RF-05); el nombre del hospital dice `Por definir`; estatus, importes y folios siguen RNF-07.

## Resultado

Pendiente al 2026-10-18: no existe artefacto ni exportación. No se ha usado Claude Design para este brief.

2026-10-19: brief actualizado a las decisiones vigentes (caso de rechazo de RF-05, nombre del hospital `Por definir`, RNF-07). No existe artefacto de Claude Design para este brief, así que no se actualizó ninguno; tampoco se encargó, porque esta pasada solo actualiza artefactos existentes y la regla del proyecto prohíbe encargar briefs ajenos a M1 sin una solicitud. Estado: brief listo; artefacto pendiente de que el propietario del proyecto lo encargue.
