# SPEC-013 — Cancelación del paciente y seguimiento de reembolsos

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-12-01. Parte del hito M3 de `plans/2026-12-01-post-entrega-plan.md`. Nada de esto está implementado ni probado; describe el trabajo que se construirá sobre los objetos existentes de la base de datos (`espanol/DB/001`–`007`) y de `app/server`. Las propuestas se rotulan como tales y no deciden nada.

## Necesidad y alcance

Un paciente, o el tutor de un menor vinculado, debe poder cancelar en línea una cita de consulta antes de que empiece, ver de antemano cuánto se le reembolsará y después dar seguimiento a cada reembolso desde el derecho hasta su ejecución realizada. Recepción puede cancelar a nombre del paciente. Los resultados observables son una cita en estatus 4 "Cancelada por el paciente", un derecho registrado (incluido un cero explícito), una solicitud de reembolso en `processing` cuando el derecho es mayor que cero, una fila de auditoría y el reembolso visible en UI-P08.

Dentro del alcance: la vista previa de la cancelación (UI-P06), la transacción de cancelación, las bandas de reembolso (RN-07; D-75), el único auxiliar interno de reembolso que reutiliza cada origen (cancelación del paciente aquí, cancelación del médico en SPEC-014, la elección de consulta incompleta en SPEC-006, un pago tardío en SPEC-012), los estados de procesamiento del reembolso (PAC-15), la finalización simulada y las vistas de seguimiento del paciente (UI-P08, "Seguimiento de reembolsos").

Fuera del alcance: la solicitud del médico y la decisión de recepción (SPEC-014); el botón de pago y el vencimiento (SPEC-012); el caso de consulta incompleta en sí (SPEC-006); los servicios, que nunca se cancelan ni se reembolsan (D-78); la cancelación excepcional posterior al inicio por recepción (RN-07, "Exact boundaries"; IQ-08, no se construye); la ejecución real de reembolsos en producción (P-07).

## Referencias

- Requisitos: RF-09, RF-10, RF-28; RNF-* aplicables a transporte y autorización (sin RNF nuevos).
- Reglas: RN-03, RN-05, RN-07 (y su tabla "Exact boundaries"), RN-08, RN-09, RN-17, RN-21, RN-55, RN-59, RN-63.
- Decisiones: D-04, D-24, D-38, D-51, D-75, D-78, D-79, D-80, D-81, D-82, D-85, D-86; abiertas: P-07 (mecanismo y tiempos de reembolso en producción), P-28 (lo que D-79–D-81 dejan abierto), P-10 (política de sesión y de red).
- Elementos del plan de alineación (`plans/2026-11-30-artifact-alignment.md`): PAC-15 (pasos y estado por defecto del reembolso), PAC-40 (no se pide motivo al paciente), REC-32 y REC-33 (recepción cancela solo antes del inicio y no tiene botón para un seguimiento gratuito).
- Pantallas: UI-P05, UI-P06, UI-P08, UI-P13, UI-R05 (lista de solo lectura de cancelaciones de pacientes y cancelación a nombre del paciente), UI-K05 (retirada). Los lienzos "Paciente" P06 y P08 y "Recepción" R05 prevalecen sobre los documentos (D-86).
- Especificaciones relacionadas: SPEC-004 y SPEC-009 (sesión y actor), SPEC-006, SPEC-012, SPEC-014.

## Actores, permisos y datos

- **Paciente, o tutor con cuenta de un menor vinculado (Internet, autenticado, RN-55; D-41):** previsualiza y cancela sus propias citas y las del menor; lista y abre sus propios reembolsos. El actor siempre sale de la sesión, nunca del cuerpo de la petición ni de un id de paciente enviado por quien llama.
- **Recepcionista (red del hospital, presencial, RN-21; D-41):** cancela a nombre del paciente por una ruta separada del personal con el mismo procedimiento, solo antes del inicio y con las bandas del paciente (nota de RN-08 en "Exact boundaries"); nunca ejecuta ni aprueba un reembolso (D-04); no tiene botón para un seguimiento gratuito (REC-33).
- **Médico, cajero, administrador:** sin acción de cancelación ni de reembolso. El cajero nunca ve pagos ni reembolsos de consultas (D-04). El administrador lee el historial de estatus de las citas y los reembolsos solo en lectura mediante las vistas de administración.
- Entradas: folio de la cita; motivo opcional, que nunca se pide al paciente (PAC-40: se guarda NULL o el texto fijo "Cancelada en línea por el paciente"). Salidas: bandas con sus instantes de corte locales, banda actual, monto estimado, estatus resultante, derecho, estado del reembolso.
- Nunca se expone: citas o reembolsos de otro paciente, diagnóstico, contenido de la receta ni detalles internos del proveedor de pagos. La lista de reembolsos muestra folio, especialidad, doctor, monto pagado, porcentaje, monto, etiqueta de origen y los tres pasos.

## Comportamiento

**Vista previa (UI-P06).** Para una cita en estatus 1 o 2 con `now` antes del inicio congelado y un actor autorizado, devuelve las tres bandas (`t ≥ 48 h` 100%, `24 h ≤ t < 48 h` 50%, `0 < t < 24 h` 0%), sus instantes de corte en hora local, la banda actual y la estimación a partir del pago verificado (0 para estatus 1 o una cita gratuita). En otro caso devuelve el motivo por el que no se puede cancelar. El texto indica que la cancelación no se deshace y que las citas no se reprograman (RN-05).

**Cancelación.** Una transacción, después del applock global `agenda_citas`: relee el estatus, exige estatus 1 o 2 y `t > 0` con el reloj de la base de datos al confirmar, autoriza al actor, calcula el porcentaje con `fn_porcentaje_reembolso` desde la política congelada en la cita y calcula el derecho como el pago verificado por el porcentaje, redondeado a dos decimales con empates alejándose de cero (D-24). Fija el estatus 4, la fecha y la cuenta de cancelación, libera al doctor, al paciente y el horario (RN-03), cancela la línea de captura cuando el estatus era 1 e inserta la fila de bitácora de estatus con tipo de actor, política y monto reembolsado, registrando el cero de forma explícita (RN-07; RN-17). Cuando el derecho es mayor que cero, llama al auxiliar de reembolso con origen `patient_cancellation`. El estatus 1 y las citas gratuitas de seguimiento o reposición dan derecho cero y ningún reembolso; cancelar una cita gratuita pierde su beneficio (D-80).

**Auxiliar de reembolso (interno, sin permiso para la aplicación).** Es el único lugar que inserta una solicitud de reembolso: un reembolso por pago en línea verificado (D-82: una cadena reembolsa el pago original una sola vez), monto redondeado como arriba, estado `processing`, hora de solicitud marcada y creador registrado. SPEC-006 (D-79: 100%, sin validación del administrador), SPEC-014 (100% al aprobar) y SPEC-012 (pago tardío) lo llaman, de modo que todos los orígenes siguen los mismos estados.

**Estados de procesamiento (PAC-15).** Un reembolso se crea en `processing`. Un ejecutor simulado pasa a `completed` las solicitudes con más antigüedad que un retardo configurado, fijando fecha de ejecución, id de reembolso del proveedor y referencia de evidencia (D-38). El paciente ve tres pasos: Derecho a reembolso, En proceso, Reembolso realizado. `pending` y `failed` nunca se muestran al paciente; queda abierto si siguen en la restricción CHECK. Los tiempos y la ejecución en producción siguen en P-07.

**Seguimiento (UI-P08).** Lista "Sus reembolsos" del paciente y de los menores vinculados, con el filtro "Origen" (Todos, Cancelada por usted, Cancelada por el médico, Consulta incompleta) y "Ver detalle". Un No acudió no tiene entrada (RN-63).

**Errores.** Estatus no cancelable (terminal o ya cancelada), cancelación en o después del inicio, cita que no pertenece al actor, reembolso ya creado, folio desconocido.

## Criterios de aceptación

- CA-01: Dada una cita pagada 72 h antes de su inicio, cuando su paciente la cancela, entonces el estatus pasa a 4, el derecho es el 100% del pago verificado, existe un reembolso en `processing` y la fila de bitácora registra el porcentaje y el monto.
- CA-02: Dada la cancelación confirmada exactamente 48 h antes del inicio, entonces 100%; 47 h 59 min 59 s antes, entonces 50%; exactamente 24 h antes, entonces 50%; 1 s antes del inicio, entonces 0% y la cancelación se acepta sin solicitud de reembolso y con un cero explícito en la bitácora.
- CA-03: Dada una cancelación en o después del inicio, cuando el paciente lo intenta, entonces se rechaza con CANCEL_AFTER_START y nada cambia; recepción a nombre del paciente se rechaza igual (REC-32).
- CA-04: Dado un pago de monto impar cancelado en la banda del 50%, entonces el derecho se redondea a dos decimales con empates alejándose de cero.
- CA-05: Dada una cita en estatus 1, cuando se cancela, entonces estatus 4, la línea se cancela, el derecho es 0 y no se crea reembolso.
- CA-06: Dada una cita gratuita de seguimiento o reposición (estatus 2, sin pago), cuando el paciente la cancela, entonces estatus 4, derecho 0, sin reembolso y el beneficio se pierde (D-80).
- CA-07: Dada una cita en estatus 3, 4, 5, 6, 7 u 8, cuando se intenta cancelarla, entonces se rechaza con CANCEL_NOT_ALLOWED (RN-09).
- CA-08: Dado un paciente que no es el titular ni el tutor vinculado, cuando previsualiza, cancela o abre un reembolso, entonces se rechaza la petición y no se devuelve ningún dato de la cita; el id del paciente nunca se toma del cuerpo.
- CA-09: Dada una petición a la ruta de cancelación del personal desde fuera de la red del hospital, o de alguien que no es recepcionista, entonces se rechaza antes de ejecutar cualquier procedimiento; la ruta del paciente sigue accesible desde Internet con autenticación (RN-21; D-41).
- CA-10: Dadas dos cancelaciones simultáneas de la misma cita, entonces exactamente una tiene éxito, existe un reembolso y la otra recibe CANCEL_NOT_ALLOWED; lo mismo vale para una cancelación en carrera con la aprobación de una solicitud del médico y para un pago en carrera con una cancelación, todos serializados por el mismo bloqueo.
- CA-11: Dado un reembolso en `processing` con más antigüedad que el retardo configurado, cuando se ejecuta el ejecutor, entonces pasa a `completed` con fecha de ejecución, id del proveedor y evidencia; ejecutarlo dos veces no cambia nada más; `failed` nunca aparece en la lista del paciente.
- CA-12: Dado el auxiliar de reembolso llamado dos veces para el mismo pago, entonces la segunda llamada se rechaza y existe un solo reembolso.
- CA-13: Dado un reembolso creado por la elección de consulta incompleta, entonces aparece en UI-P08 con la etiqueta "Consulta incompleta" y los mismos tres pasos.
- CA-14: Dado un tutor, entonces se listan los reembolsos del menor vinculado; dado el reembolso de un menor no vinculado, entonces no se devuelve.
- CA-15: El inicio de sesión de la aplicación puede ejecutar los envoltorios y consultar las vistas, pero no puede ejecutar el auxiliar interno, las variantes con instante de referencia ni ninguna escritura directa; las filas de auditoría no se pueden actualizar ni eliminar (D-51; RN-17).

## Plan técnico y tareas

Pila: Node.js, TypeScript, Express y `mssql` sobre SQL Server (D-85); acceso SQL-first (D-51). Objetos existentes: tablas `cita`, `solicitud_reembolso`, `pago_en_linea`, `bitacora_estado_cita`, `politica_cancelacion`, `linea_captura`; función `fn_porcentaje_reembolso` (003); vista `vw_citas_paciente` (004); procedimientos y datos de prueba con reembolsos en todos los estados (005, 007); permisos (006); rutas, `errors.ts`, `network.ts` y `mocks.ts` en `app/server`. Todos los nombres siguientes están planeados, no existen.

1. Esquema (migración nueva después de 007, en `espanol/DB/`): el valor por defecto de `solicitud_reembolso.estado` pasa a `processing` (PAC-15) y los datos de prueba se alinean; una restricción única para que un pago verificado se reembolse como máximo una vez (por confirmar frente a D-82); índice opcional en `(id_cita)`.
2. Funciones: `fn_monto_reembolso`, `fn_bandas_cancelacion` (en línea, sin leer el reloj).
3. Procedimientos: `usp_vista_previa_cancelacion`, `usp_cancelar_cita` más `usp_cancelar_cita_con_referencia` (instante de referencia para pruebas), `usp_crear_reembolso` (interno), `usp_procesar_reembolsos` más un envoltorio sin parámetros. Cada uno toma el applock `agenda_citas` y vuelve a verificar el rol y el estado activo del actor, porque la aplicación usa un solo inicio de sesión.
4. Vistas: `vw_reembolsos_paciente`, `vw_cancelaciones_recientes`; ampliar `vw_citas_paciente` con `puedeCancelar`, estimación, banda y datos de la cancelación.
5. Endpoints: `GET /api/appointments/:folio/cancellation`, `POST /api/appointments/:folio/cancel`, `GET /api/me/refunds` (paciente propio más menores con vínculo activo, tomados de la sesión), `GET /api/refunds/:id`, `POST /api/staff/appointments/:folio/cancel` (red del hospital), `GET /api/staff/cancellations/recent` (red del hospital). Los códigos de error continúan después de 51010 y se mapean en `errors.ts`; los tipos del contrato en `shared/contract.ts`; el comportamiento equivalente en `mocks.ts`. Los prefijos de ruta siguen el esquema único elegido en M0. El ejecutor de reembolsos lo llama el programador de M0 (mecanismo abierto, Q-5 del plan), no se expone por HTTP.
6. Pruebas: `espanol/DB/pruebas/prueba_pago_cancelacion.sql` (cada límite de banda, redondeo, estatus 1 y cita gratuita, idempotencia del auxiliar) y casos de concurrencia añadidos a `prueba_concurrencia.sh`.

## Verificación y resultado

No ejecutada. Registrar aquí cada criterio de aceptación con su evidencia, distinguiendo pruebas de base de datos, pruebas de rutas y uso manual de UI-P06/UI-P08, y no marcar nada como verificado mientras un criterio siga sin cumplirse.

Preguntas abiertas para el propietario (aquí no se decide ninguna): (1) conservar `pending` y `failed` como valores internos del estado del reembolso o eliminarlos (PAC-15 lo deja abierto); (2) retardo simulado del reembolso y quién dispara la finalización, con los tiempos de producción en P-07; (3) si el paciente o recepción puede registrar la elección de reembolso a nombre del paciente (P-28); (4) la regla exacta de unicidad de un reembolso por pago frente a D-82; (5) confirmación de los números planeados de los códigos de error.

Notas de implementación (módulo b1, no es una aprobación): los nombres de error son `CANCEL_NOT_ALLOWED` (51017), `CANCEL_AFTER_START` (51018), `APPOINTMENT_NOT_FOUND` (51019), `REFUND_ALREADY_EXISTS` (51020) y `CANCEL_ACCOUNT_UNAUTHORIZED` (51021), registrados en `espanol/DB/glosario.md`; el nombre NOT_CANCELABLE de CA-07 y CA-10 de la especificación es `CANCEL_NOT_ALLOWED`. CA-08 y CA-14 no se cumplen hasta que el inicio de sesión (SPEC-009) entregue al paciente desde la sesión: las rutas de la demostración toman `patientId` de la consulta y del cuerpo, igual que el agendado, y la lista de reembolsos devuelve solo al paciente indicado, no a los menores vinculados; queda en el pendiente de seguridad junto con la ruta de agendado. Recepción no cancela un seguimiento gratuito ni una reposición gratuita por inasistencia (REC-33); lo hace el paciente y pierde el beneficio (D-80).

Preguntas abiertas que agregó la revisión del módulo b1 (para el propietario; aquí no se decide ninguna): (6) si al cancelar se debe cerrar o marcar como obsoleta una solicitud de cancelación del médico (`solicitud_cancelacion`) pendiente en la misma cita, y cómo la aprobación de SPEC-014 vuelve a revisar el estatus de la cita; (7) si una cita aún se puede cancelar después de registrada su llegada (hoy sí se puede y la fila de `llegada` queda en una cita en estatus 4); (8) qué pasa con el reembolso fallido oculto de la semilla (el corredor simulado completa los `pending` y los `processing` y nunca toca los `failed`).
