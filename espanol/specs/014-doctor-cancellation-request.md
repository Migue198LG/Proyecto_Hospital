# SPEC-014 — Solicitud de cancelación del médico

Estado: borrador. Responsable: por asignar.

## Necesidad y alcance

Un médico que no puede atender una cita pagada no debe cancelarla directamente (D-36; RN-08). Esta funcionalidad permite que el médico asignado envíe una solicitud de cancelación con un motivo, que recepción la apruebe o rechace antes de que la cita comience y que, al aprobarla, la cita quede cancelada con estatus 5 y se cree el reembolso del 100 % del pago verificado de la consulta. Resultado observable: una fila de solicitud, una cita sin cambios (rechazada) o en estatus 5 (aprobada), una solicitud de reembolso en proceso y filas de bitácora por cada cambio de estado.

Dentro del alcance: la pantalla de solicitud del médico y su seguimiento (UI-D06), la decisión de recepción (UI-R05, solo solicitudes de médicos), la transición al estatus 5, la creación de la solicitud de reembolso y la pista de auditoría. Fuera del alcance: la cancelación del paciente y las bandas de reembolso (SPEC-013); las pantallas de seguimiento de reembolsos y el procesamiento simulado del reembolso (SPEC-013); las consultas incompletas, que el médico declara en lugar de solicitar cancelación (SPEC-006); los servicios, que no se cancelan (D-78); y cualquier cancelación excepcional posterior al inicio por recepción (REC-32: el lienzo no la usa). Es el módulo M3 de `plans/2026-12-01-post-entrega-plan.md`, y esta especificación es la única responsable de los procedimientos de la solicitud del médico; el módulo del médico solo los consume.

## Referencias

- Requisitos: RF-09, RF-10, RF-15, RNF-03, RNF-04, RNF-08.
- Reglas: RN-08, RN-09, RN-17, RN-58; las filas «Request cancellation as doctor» y «Approve or reject a doctor's cancellation request» de la matriz de permisos de `docs/03-business-rules.md`. No se acepta ninguna propuesta PRN para esta funcionalidad.
- Decisiones: D-04, D-24, D-36, D-38, D-41, D-47, D-54, D-51, D-85, D-86. Preguntas abiertas: P-10 (funciones no clínicas del médico y red), P-07 (ejecución real del reembolso en producción).
- Elementos de alineación (`plans/2026-11-30-artifact-alignment.md`): MED-18 y REC-31 (rechazar exige un motivo), MED-19 (solicitud solo antes del inicio; una solicitud enviada no se retira; el caso de una solicitud aún pendiente al inicio está abierto), MED-20 (toda función del médico solo desde la red del hospital), PAC-15 (el reembolso nace en proceso), REC-32. Una etiqueta numerada del lienzo para la regla de no retiro no es una decisión registrada y no se cita como tal.
- Pantallas: UI-D06 (Médico D06 Solicitudes de cancelación y Solicitud), UI-R05 (Recepción R05 Cancelaciones), UI-D01 y UI-D02 (marca «Cancelación solicitada»), UI-P08 (el reembolso resultante, «Cancelada por el médico»).

## Actores, permisos y datos

- Médico: crea una solicitud solo para sus propias citas; lee sus solicitudes y decisiones. Nunca cancela, nunca ve datos de reembolso y nunca cobra (D-54). Solo desde la red del hospital (D-41; MED-20; la extensión más allá de las funciones clínicas sigue ligada a P-10).
- Recepcionista: lista las solicitudes pendientes, las aprueba o las rechaza. Rechazar exige un motivo; aprobar no. Solo desde la red del hospital (D-41; RNF-03). Recepción no gana acceso a pagos, reembolsos ni datos clínicos (D-04; D-35).
- Paciente y tutor: no actúan aquí; ven la cita como «Cancelada por el doctor» y el reembolso en su seguimiento (UI-P05, UI-P08). Cajero y administrador: sin acción; el administrador lee las filas de bitácora (RN-58) y no valida esta cancelación (D-47).
- Entradas: solicitud: folio o id de la cita y un motivo (hasta 300 caracteres, como `solicitud_cancelacion.motivo`); decisión: id de la solicitud, decisión (aprobar o rechazar) y un motivo al rechazar (hasta 300 caracteres). El actor siempre sale de la sesión (SPEC-009), nunca del cuerpo de la petición, y cada procedimiento vuelve a comprobar el rol y el estado activo.
- Salidas: la solicitud con su estado (pendiente, aprobada, rechazada), fecha de decisión, nombre del recepcionista y motivo de rechazo; al aprobar, la cita en estatus 5 y una solicitud de reembolso.
- Nunca se expone: datos clínicos de ningún tipo, referencias de pago ni el monto del reembolso al médico.

## Comportamiento

Precondiciones de una solicitud: el actor es un médico activo; la cita pertenece a ese médico; su estatus es 2 (pagada, MED-19); no existe receta para ella (la consulta no ha comenzado); el reloj de la base de datos es anterior al inicio de la cita; no hay otra solicitud pendiente para ella.

1. Solicitar: el procedimiento toma el candado global `agenda_citas` (como los procedimientos existentes de agendado y vencimiento), valida las precondiciones e inserta una solicitud pendiente. La cita sigue en estatus 2 y en la agenda del médico, con la marca «Cancelación solicitada». Una solicitud enviada no se puede retirar (MED-19).
2. Rechazar: exige una solicitud pendiente, el reloj anterior al inicio y un motivo no vacío (MED-18; REC-31). La solicitud pasa a rechazada con recepcionista, fecha y motivo; la cita no cambia.
3. Aprobar: exige las mismas comprobaciones y vuelve a leer la cita bajo el candado. En una sola transacción: la solicitud pasa a aprobada; la cita pasa de 2 a 5, con la fecha de cancelación y el derecho de reembolso igual al precio pagado (100 %, RN-08; D-36, sin importar las bandas del paciente); se inserta una fila de `bitacora_estado_cita` con tipo de actor recepcionista, la política y el monto reembolsado (RN-17); el reembolso se crea llamando a `usp_crear_reembolso` (SPEC-013) con origen `doctor_cancellation` para el pago verificado, en estado processing (PAC-15), simulado en línea (D-38). El horario, el médico y el paciente quedan libres (RN-03). Nada sale del estatus 5 (RN-09).
4. Errores: una solicitud inexistente, ajena o no pendiente; una cita que ya no está en estatus 2 (por ejemplo, porque el paciente canceló antes); un inicio ya alcanzado; una segunda solicitud pendiente; un motivo de rechazo ausente. Cada uno se traduce a un código de error documentado sin filtrar detalles de SQL.
5. Solicitud aún pendiente a la hora de inicio: abierto (MED-19; véanse las preguntas abiertas). Mientras el propietario no decida, el procedimiento de decisión rechaza cualquier decisión una vez que el reloj alcanza el inicio, y nada más modifica la cita automáticamente.

Límites: «antes del inicio» es una comparación estricta contra el inicio congelado, `now < start_at`, con el reloj leído después de los candados. Una cita de seguimiento o de reemplazo (estatus 2, sin pago, D-80) no tiene pago que reembolsar; D-80 no decide cómo se comporta una solicitud del médico sobre ella (abierto, surgido de D-80 bajo P-34). Comportamiento provisional del código actual, no una regla: la solicitud se acepta y su aprobación deja el estatus 5 con derecho 0, no crea reembolso y no restituye el beneficio de la cita gratuita, de modo que el paciente se queda sin consulta y sin reembolso.

## Criterios de aceptación

- CA-01: Dado un médico activo con una cita propia en estatus 2 antes de su inicio y sin solicitud pendiente, cuando el médico envía una solicitud con un motivo, entonces existe una solicitud pendiente, la cita sigue en estatus 2 y la agenda muestra «Cancelación solicitada».
- CA-02: Dada una solicitud sin motivo, o con un motivo de más de 300 caracteres, cuando se envía, entonces se rechaza con un error de validación y no se guarda nada.
- CA-03: Dada una cita en estatus 1, 3, 4, 5, 6, 7 u 8, o una con receta, o una cuyo inicio ya se alcanzó, cuando el médico solicita su cancelación, entonces la solicitud se rechaza y no se guarda nada.
- CA-04: Dada una solicitud pendiente, cuando el médico envía otra para la misma cita, entonces se rechaza, y el índice único de pendientes no se viola ante dos solicitudes simultáneas (exactamente una tiene éxito).
- CA-05: Dada una cita de otro médico, cuando un médico solicita su cancelación, entonces se rechaza como no encontrada o prohibida y no revela nada sobre la cita.
- CA-06: Dada una solicitud pendiente y el reloj anterior al inicio, cuando recepción aprueba, entonces la cita queda en estatus 5, el derecho de reembolso es igual al precio pagado, una fila de `bitacora_estado_cita` registra el cambio con recepcionista como tipo de actor, existe una solicitud de reembolso con origen `doctor_cancellation` en processing y el horario vuelve a poder agendarse.
- CA-07: Dada una solicitud pendiente, cuando recepción rechaza con un motivo, entonces la solicitud queda rechazada con ese motivo y recepcionista, la cita sigue en estatus 2 y no existe solicitud de reembolso. Rechazar sin motivo se niega y la solicitud sigue pendiente.
- CA-08: Dada una solicitud pendiente cuya cita el paciente canceló antes (estatus 4), cuando recepción aprueba, entonces la aprobación falla con un conflicto de estado, no existe un segundo reembolso y la bitácora de estados no tiene una fila adicional.
- CA-09: Dados dos recepcionistas que deciden la misma solicitud al mismo tiempo, cuando ambos envían, entonces se guarda exactamente una decisión y el otro recibe un conflicto; una aprobación nunca crea dos solicitudes de reembolso.
- CA-10: Dado el reloj exactamente igual al inicio, cuando cualquiera decide una solicitud pendiente, entonces la decisión se rechaza (estricto `now < start_at`); un instante antes tiene éxito.
- CA-11: Dada una petición desde fuera de la red del hospital, o con sesión de paciente, cajero o administrador, o una llamada anónima, cuando se invoca cualquier ruta de solicitud o decisión, entonces se rechaza antes de llegar a la base de datos con `OUTSIDE_HOSPITAL_NETWORK` o un error de rol, y el inicio de sesión de la aplicación no puede actualizar `solicitud_cancelacion` ni `cita` directamente.
- CA-12: Dadas las tablas de bitácora, cuando se ha ejecutado cualquier aprobación, entonces no es posible actualizar ni eliminar la fila insertada en `bitacora_estado_cita` (RN-17; RNF-08).
- CA-13: Dada una sesión de médico, cuando lee las solicitudes, entonces solo aparecen las propias y no se devuelve ningún monto de reembolso, referencia de pago ni campo clínico.

## Plan técnico y tareas

Pila según D-85: Node.js, TypeScript, Express y `mssql`; SQL Server en un contenedor Docker local para el desarrollo. Objetos existentes (`espanol/DB/001`–`007`, `app/server`): tablas `solicitud_cancelacion` (con el índice único `uq_solicitud_cancelacion_pendiente`), `cita`, `bitacora_estado_cita`, `solicitud_reembolso`, `pago_en_linea`; la función `fn_porcentaje_reembolso`; el patrón de candado de aplicación y la convención de envoltorio más `_con_referencia` de `usp_agendar_cita`; `requireHospitalNetwork` y `requireStaffRole` en `app/server/network.ts`; la tabla de errores de `app/server/errors.ts`. Construido en la migración `espanol/DB/010_solicitudes_cancelacion.sql` (módulo b2); los puntos que difieren del plan original se anotan abajo.

Cambios de esquema (como migración en `espanol/DB/`, según D-51 y el plan de alineación): un CHECK que exija `nota_decision` cuando `estado = 'rejected'` (MED-18; renombrarlo a motivo de rechazo es opcional); `solicitud_reembolso.estado` con valor predeterminado processing (PAC-15, compartido con SPEC-013; un solo responsable del cambio). No hay estado de retiro (MED-19).

Procedimientos (nombres en español, cada uno con `EXECUTE` únicamente para la identidad de la aplicación; el envoltorio lee el reloj y `_con_referencia` recibe el instante de referencia para las pruebas):
- `usp_solicitar_cancelacion_doctor` (y `_con_referencia`): cuenta actora, cita, motivo.
- `usp_resolver_solicitud_cancelacion` (y `_con_referencia`): cuenta actora, solicitud, decisión, motivo. Este único nombre sustituye a las variantes de las notas de investigación.

Vistas (solo `SELECT`): `vw_solicitudes_cancelacion_doctor` (solicitudes propias, sin columnas clínicas ni de pago) y `vw_solicitudes_cancelacion_recepcion` (pendientes y decididas, con nombre del paciente, folio, médico e inicio). `vw_agenda_doctor` no cambia: la marca sale de `isOpen` de `vw_solicitudes_cancelacion_doctor` (una solicitud pendiente de la cita). También se rechaza la decisión de una solicitud cuando la cita ya tiene receta (la consulta empezó, 51026).

Endpoints (Express, con sesión, todos detrás de `requireHospitalNetwork`): `POST /api/doctor/cancellation-requests`, `GET /api/doctor/cancellation-requests`, `GET /api/reception/cancellation-requests`, `POST /api/reception/cancellation-requests/:id/decision`, todos bajo el prefijo de personal que se elija en M0 (las rutas de aquí solo nombran los recursos). Los nuevos códigos de error (no pendiente, conflicto de estado, motivo requerido, ya solicitada) se agregan a `errors.ts`; códigos asignados: 51022 (médico de la demostración mal configurado), 51023 (solicitud no permitida), 51024 (ya pendiente), 51025 (no pendiente), 51026 (la cita cambió, incluida una receta), 51027 (ya comenzó).

Tareas: (1) migración y permisos; (2) los dos procedimientos con una prueba SQL en `espanol/DB/pruebas/` que cubra CA-01 a CA-10, incluido un script de concurrencia como `prueba_concurrencia.sh`; (3) vistas y permisos; (4) rutas, contrato y traducción de errores; (5) conexión de UI-D06 y UI-R05. Un solo responsable para estos archivos; SPEC-013 es responsable del procedimiento de cancelación del paciente y de los estados del reembolso.

## Verificación y resultado

Construido, con pruebas SQL (`espanol/DB/pruebas/prueba_solicitudes_cancelacion.sql`) y un script de concurrencia (`prueba_concurrencia_solicitud.sh`); sus resultados se registran aquí cuando se ejecuten en una copia de pruebas. Siguen pendientes: la conexión de UI-D06/UI-R05, la comprobación de rol de CA-11 (hasta que exista el inicio de sesión, D-87) y la revisión. Plan original: las pruebas SQL y el script de concurrencia contra el SQL Server en Docker, y después pruebas de rutas para CA-11 y CA-13. El procesamiento del reembolso es simulado (D-38); nada de esto demuestra la aplicación de la red del hospital en producción ni la integración real de pagos (P-07).

Preguntas abiertas para el propietario:
- Una solicitud aún pendiente a la hora de inicio (MED-19): ¿rechazar la decisión tardía y dejar que la cita siga su camino normal, rechazar la solicitud automáticamente al inicio, o permitir que recepción todavía apruebe? Aquí no se decide.
- ¿La cancelación del propio paciente cierra una solicitud pendiente del médico (queda sin objeto) o la deja pendiente hasta que recepción responda (CA-08 supone lo segundo)?
- Una solicitud del médico sobre una cita de seguimiento o de reemplazo gratuita (D-80; surgida bajo P-34, aún abierta): ¿se permite y qué recibe el paciente cuando recepción la aprueba? El código actual la permite, y la aprobación deja el estatus 5 con derecho 0, no crea reembolso y no restituye el derecho al seguimiento o reemplazo, de modo que el paciente se queda sin consulta y sin dinero, y RN-09 impide deshacerlo. Opciones para el propietario: rechazar la solicitud sobre una cita gratuita, restituir el derecho gratuito o reembolsar el pago original. No se decide aquí.
- Las solicitudes y los rechazos del médico no cambian el estatus de la cita, por lo que no producen fila en `bitacora_estado_cita`; ¿la propia fila de la solicitud es el registro de auditoría o se quiere un evento aparte (RN-17; RF-15)?
- MED-20 extiende la restricción de red del hospital a toda función del médico, mientras que D-41 cubre solo las funciones clínicas y P-10 deja abierto el resto; ¿se confirma para las pantallas de solicitud?
- Llegada registrada antes de la decisión: el paciente puede registrar su llegada desde 15 minutos antes del inicio y recepción aún puede aprobar entonces, cancelando la cita de un paciente que ya está en el hospital. ¿Un registro de llegada debe impedir la decisión o pedir una confirmación? El código actual lo permite.
- Una solicitud pendiente cuya cita canceló el paciente o recepción queda pendiente: recepción no puede aprobarla ni rechazarla (51026) y la lista del médico la conserva como pendiente aunque `isOpen` sea falso. ¿Recepción debe poder rechazarla (cerrarla) o debe cerrarse sola? Se relaciona con la segunda pregunta.
- ¿Recepción ve el monto resultante de una aprobación (`refundAmount`, `refundState`), como ya lo ve en sus propias cancelaciones (SPEC-013), o solo el estado, el folio y el estatus de la cita (D-04; D-35)?
- Mientras no exista el inicio de sesión (D-87), las rutas del personal no aplican la comprobación de rol, así que cualquier cliente de la red del hospital, incluida la pantalla del propio médico, puede llamar a la ruta de decisión. El rechazo por rol de SPEC-014/CA-11 queda pendiente del trabajo de inicio de sesión de `docs/09-roadmap.md`.
