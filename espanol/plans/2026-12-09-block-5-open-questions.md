# Preguntas abiertas del bloque 5 (recepción: expedientes, registro de llegada y bajas)

Estado: preguntas abiertas para el dueño del proyecto, 2026-12-09. Nada de esto es una decisión; cada pregunta indica la lectura PROVISIONAL que usa la construcción del bloque 5 (migración `espanol/DB/042_recepcion_pacientes_registro_bajas.sql`, SPEC-011, SPEC-006/CA-19, SPEC-005/CA-19) hasta que el dueño responda. Los números siguen la numeración de la nota de diseño del bloque (sección 7); las especificaciones, el glosario de errores y el código las citan como "pregunta abierta 7.N". No son identificadores del proyecto y no crean ninguna decisión.

| N.º | Pregunta | Lectura PROVISIONAL de la construcción |
| --- | --- | --- |
| 7.1 | Tutor sin cuenta de un menor registrado por recepción. SPEC-011 comportamiento 2 dice "elegido entre los pacientes existentes, con o sin cuenta" (REC-17), pero el modelo liga `tutor` a un paciente solo por su cuenta. Una fila `tutor` suelta o una columna nueva `tutor.id_paciente` sería una decisión de esquema. | El tutor debe ser un paciente adulto y activo con cuenta activa (`51344`); sin cambios de tablas. |
| 7.2 | D-140: ¿desde cuándo y con qué atención puede recepción declarar una consulta que el médico nunca inició? | Desde la hora de inicio de la cita y solo con atención `none`; una consulta iniciada conserva la regla del mismo día de D-92. |
| 7.3 | D-125 y "Pendiente de cobro": D-125 nombra solo Por realizar y Llegada registrada. ¿Una compra en `pending_collection` debe bloquear la baja del paciente? | No bloquea. |
| 7.4 | Baja de un menor: ¿se debe terminar el vínculo o avisar al tutor? | Se aplican las mismas guardas y el vínculo no se toca. |
| 7.5 | ¿Quién construye el alta y la reutilización de un cliente sin cuenta por recepción (D-58, D-129)? | No se construye en el bloque 5. |
| 7.6 | Motivo en el historial de estados. D-120 deja que recepción lea la bitácora de estados de la cita; D-126 mantiene interno el motivo de una baja y la bitácora puede traer motivos de cancelación. ¿Se muestra el motivo? | El detalle muestra estado, instante y actor, nunca el motivo. |
| 7.7 | Paginación del registro de llegada. | Hasta 500 filas y hasta 93 días por consulta; sin paginación. |
| 7.8 | Inicios del médico (R4): inicios cada 30 minutos que se traslapan dentro de un bloque de 2 horas, descontando los ocupados (D-32, RN-47, D-127). Inicios alineados a 2 horas serían una decisión nueva. | Sin cambios. |
| 7.9 | `vw_servicios_recepcion` queda sin lector en la app tras el bloque 5. ¿Se revoca su `SELECT` o se deja? | Se deja. |
| 7.10 | El ticket de recepción (D-147) está en la sección opcional del bloque 2 y en el bloque 5 del plan. | Se construye solo en la migración 038; el bloque 5 no lo toca. |
| 7.11 | Una inasistencia efectiva (D-91) que el barrido aún no escribió no sale en el historial aunque `statusCode` ya diga 7. ¿Basta o el detalle debe agregar una fila calculada? | El historial lee solo la bitácora. |
| 7.12 | SPEC-011/CA-15 pide folio, médico e inicio de la cita pendiente; el error 51005 solo lleva el folio. | La ruta devuelve `folios`; el front lee el resto del detalle de la cita. |

No se construye en el bloque 5 (crítica B1): la corrección de datos sensibles de un médico por recepción, el cambio de "atiende menores" tras el alta y el cambio de laboratorio de un técnico.
