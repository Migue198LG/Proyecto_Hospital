# Sequence diagrams

Status: v1.0, 2026-12-01. Semantic content of the sequence diagrams of the second assessment (rubric: 10%). UML 2 notation: lifelines, synchronous messages (filled arrow), returns (dashed arrow), self messages, and the combined fragments `alt`, `opt`, `loop`, and `break` with their guard in brackets. The brief is [`../briefs/sequence-diagrams.md`](../briefs/sequence-diagrams.md) and the draw.io sources are in `espanol/diagramas/secuencia-es/`. These tables prevail over the XML. Message texts are the Spanish diagram labels. "Agendar cita" follows the real demo code (`app/server`, `app/shared/contract.ts`, `app/server/errors.ts`, and the procedure `usp_agendar_cita`); the other two sequences have no routes or procedures yet, so their messages are in words and marked "(pendiente de definir)".

## Agendar cita

Use case: CU-09. Screens: UI-P03 · Persona, médico y horario; UI-P03 · Revisión; UI-P04 · Comprobante y pago en línea (simulado). Frame `sd Agendar cita`.

| Participant | Kind | Description |
| --- | --- | --- |
| Paciente | Actor | Paciente o tutor; en la demostración elige un paciente de prueba porque aún no hay inicio de sesión |
| Navegador | Object | Páginas index.html, agendar.html y comprobante.html |
| API Express | Object | Rutas /api/... del servidor Node.js (app/server) |
| SQL Server | Object | Base Hospital; la aplicación solo ejecuta procedimientos y lee vistas (D-51) |

| No. | From | To | Message | Kind | Fragment |
| --- | --- | --- | --- | --- | --- |
| 1 | Paciente | Navegador | Abre el inicio (index.html) | call | — |
| 2 | Navegador | API Express | GET /api/demo/patients | call | — |
| 3 | API Express | SQL Server | SELECT de vw_pacientes_demo | call | — |
| 4 | SQL Server | API Express | pacientes de prueba | return | — |
| 5 | API Express | Navegador | 200 [{id, name, birthDate}] | return | — |
| 6 | Paciente | Navegador | Elige un paciente de prueba y abre agendar.html | call | — |
| 7 | Navegador | API Express | GET /api/specialties?patientId=id | call | — |
| 8 | API Express | SQL Server | EXEC usp_listar_especialidades @id_paciente (la fecha de nacimiento filtra por edad, D-69) | call | — |
| 9 | SQL Server | API Express | especialidades permitidas por la edad (D-69) | return | — |
| 10 | API Express | Navegador | 200 [{id, code, name, price}] | return | — |
| 11 | Paciente | Navegador | Elige la especialidad | call | — |
| 12 | Navegador | API Express | GET /api/doctors?specialtyId=id&patientId=id | call | — |
| 13 | API Express | SQL Server | EXEC usp_listar_doctores @id_especialidad, @id_paciente (a un menor solo médicos que atienden menores, D-69) | call | — |
| 14 | SQL Server | API Express | médicos activos de la especialidad (lista) | return | — |
| 15 | API Express | Navegador | 200 [{id, name, shift, days}] | return | — |
| 16 | Paciente | Navegador | Elige el médico y el día | call | — |
| 17 | Navegador | API Express | GET /api/doctors/id/slots?date=AAAA-MM-DD | call | — |
| 18 | API Express | SQL Server | EXEC usp_horarios_doctor @id_doctor, @fecha | call | — |
| 19 | SQL Server | API Express | bloques libres de 2 horas | return | — |
| 20 | API Express | Navegador | 200 [{startAt, endAt}] | return | — |
| 21 | Paciente | Navegador | Elige el horario y pulsa «Continuar a revisión» | call | — |
| 22 | Navegador | Paciente | Muestra «UI-P03 · Revisión» | call | — |
| 23 | Paciente | Navegador | Pulsa «Confirmar cita» | call | — |
| 24 | Navegador | API Express | POST /api/appointments {patientId, doctorId, specialtyId, startAt} | call | — |
| 25 | API Express | API Express | Valida que el cuerpo esté completo y el formato de startAt | self | — |
| 26 | API Express | SQL Server | EXEC usp_agendar_cita @id_paciente, @id_doctor, @id_especialidad, @fecha_inicio | call | alt [datos válidos y reglas cumplidas] |
| 27 | SQL Server | SQL Server | Valida: 48 h a 3 meses, horario del médico libre, edad y especialidad, sin otra cita pendiente con ese médico, paciente y médico activos; si todo se cumple inserta en una transacción la cita, su línea de captura y la bitácora | self | alt [datos válidos y reglas cumplidas] |
| 28 | SQL Server | API Express | folio, estado, línea de captura, fecha límite, precio | return | alt [datos válidos y reglas cumplidas] |
| 29 | API Express | Navegador | 201 {folio, status, paymentReference, paymentDeadline, price} | return | alt [datos válidos y reglas cumplidas] |
| 30 | Navegador | Paciente | Abre comprobante.html con la cita «Agendada pendiente de pago» | call | alt [datos válidos y reglas cumplidas] |
| 31 | API Express | Navegador | 400 {code: "VALIDATION_ERROR", message} | return | alt [VALIDATION_ERROR · 400 · datos faltantes o con formato inválido (lo detecta la API)] |
| 32 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [VALIDATION_ERROR · 400 · datos faltantes o con formato inválido (lo detecta la API)] |
| 33 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [SLOT_TAKEN · 409 · el horario ya está ocupado] |
| 34 | SQL Server | API Express | THROW 51001 | return | alt [SLOT_TAKEN · 409 · el horario ya está ocupado] |
| 35 | API Express | Navegador | 409 {code: "SLOT_TAKEN", message} | return | alt [SLOT_TAKEN · 409 · el horario ya está ocupado] |
| 36 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [SLOT_TAKEN · 409 · el horario ya está ocupado] |
| 37 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [OUTSIDE_DOCTOR_SCHEDULE · 422 · fuera del horario del médico] |
| 38 | SQL Server | API Express | THROW 51002 | return | alt [OUTSIDE_DOCTOR_SCHEDULE · 422 · fuera del horario del médico] |
| 39 | API Express | Navegador | 422 {code: "OUTSIDE_DOCTOR_SCHEDULE", message} | return | alt [OUTSIDE_DOCTOR_SCHEDULE · 422 · fuera del horario del médico] |
| 40 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [OUTSIDE_DOCTOR_SCHEDULE · 422 · fuera del horario del médico] |
| 41 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [TOO_SOON_48H · 422 · menos de 48 horas de anticipación] |
| 42 | SQL Server | API Express | THROW 51003 | return | alt [TOO_SOON_48H · 422 · menos de 48 horas de anticipación] |
| 43 | API Express | Navegador | 422 {code: "TOO_SOON_48H", message} | return | alt [TOO_SOON_48H · 422 · menos de 48 horas de anticipación] |
| 44 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [TOO_SOON_48H · 422 · menos de 48 horas de anticipación] |
| 45 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [TOO_FAR_3_MONTHS · 422 · más de 3 meses de anticipación] |
| 46 | SQL Server | API Express | THROW 51004 | return | alt [TOO_FAR_3_MONTHS · 422 · más de 3 meses de anticipación] |
| 47 | API Express | Navegador | 422 {code: "TOO_FAR_3_MONTHS", message} | return | alt [TOO_FAR_3_MONTHS · 422 · más de 3 meses de anticipación] |
| 48 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [TOO_FAR_3_MONTHS · 422 · más de 3 meses de anticipación] |
| 49 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [PENDING_WITH_SAME_DOCTOR · 409 · ya tiene una cita pendiente con ese médico] |
| 50 | SQL Server | API Express | THROW 51005 | return | alt [PENDING_WITH_SAME_DOCTOR · 409 · ya tiene una cita pendiente con ese médico] |
| 51 | API Express | Navegador | 409 {code: "PENDING_WITH_SAME_DOCTOR", message} | return | alt [PENDING_WITH_SAME_DOCTOR · 409 · ya tiene una cita pendiente con ese médico] |
| 52 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [PENDING_WITH_SAME_DOCTOR · 409 · ya tiene una cita pendiente con ese médico] |
| 53 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [AGE_SPECIALTY_MISMATCH · 422 · la especialidad no corresponde a la edad (D-69)] |
| 54 | SQL Server | API Express | THROW 51006 | return | alt [AGE_SPECIALTY_MISMATCH · 422 · la especialidad no corresponde a la edad (D-69)] |
| 55 | API Express | Navegador | 422 {code: "AGE_SPECIALTY_MISMATCH", message} | return | alt [AGE_SPECIALTY_MISMATCH · 422 · la especialidad no corresponde a la edad (D-69)] |
| 56 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [AGE_SPECIALTY_MISMATCH · 422 · la especialidad no corresponde a la edad (D-69)] |
| 57 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [PATIENT_INACTIVE · 403 · el paciente no está activo] |
| 58 | SQL Server | API Express | THROW 51007 | return | alt [PATIENT_INACTIVE · 403 · el paciente no está activo] |
| 59 | API Express | Navegador | 403 {code: "PATIENT_INACTIVE", message} | return | alt [PATIENT_INACTIVE · 403 · el paciente no está activo] |
| 60 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [PATIENT_INACTIVE · 403 · el paciente no está activo] |
| 61 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [DOCTOR_OR_SPECIALTY_INACTIVE · 422 · médico o especialidad inactivos] |
| 62 | SQL Server | API Express | THROW 51008 | return | alt [DOCTOR_OR_SPECIALTY_INACTIVE · 422 · médico o especialidad inactivos] |
| 63 | API Express | Navegador | 422 {code: "DOCTOR_OR_SPECIALTY_INACTIVE", message} | return | alt [DOCTOR_OR_SPECIALTY_INACTIVE · 422 · médico o especialidad inactivos] |
| 64 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [DOCTOR_OR_SPECIALTY_INACTIVE · 422 · médico o especialidad inactivos] |
| 65 | API Express | SQL Server | EXEC usp_agendar_cita (mismos datos) | call | alt [VALIDATION_ERROR · 400 · datos inválidos detectados por el procedimiento] |
| 66 | SQL Server | API Express | THROW 51009 | return | alt [VALIDATION_ERROR · 400 · datos inválidos detectados por el procedimiento] |
| 67 | API Express | Navegador | 400 {code: "VALIDATION_ERROR", message} | return | alt [VALIDATION_ERROR · 400 · datos inválidos detectados por el procedimiento] |
| 68 | Navegador | Paciente | Muestra el mensaje en el paso 2; no se crea ninguna cita | call | alt [VALIDATION_ERROR · 400 · datos inválidos detectados por el procedimiento] |
| 69 | API Express | Navegador | 503 {code: "DB_UNAVAILABLE", message} | return | alt [DB_UNAVAILABLE · 503 · la base de datos no responde] |
| 70 | Navegador | Paciente | Muestra el mensaje; no se crea ninguna cita | call | alt [DB_UNAVAILABLE · 503 · la base de datos no responde] |
| 71 | API Express | Navegador | 500 {code: "INTERNAL_ERROR", message} | return | alt [INTERNAL_ERROR · 500 · falla inesperada] |
| 72 | Navegador | Paciente | Muestra el mensaje; no se crea ninguna cita | call | alt [INTERNAL_ERROR · 500 · falla inesperada] |

## Registrar la llegada

Use case: CU-38. Screens: UI-R06 · Registro de llegada; UI-R06 · Registrar llegada y asignar técnico. Frame `sd Registrar la llegada`.

| Participant | Kind | Description |
| --- | --- | --- |
| Paciente | Actor | Paciente, cliente sin cuenta o tutor de un menor, presente en recepción |
| Recepcionista | Actor | Solo desde la red del hospital |
| Navegador | Object | Pantallas de recepción |
| API Express | Object | Rutas del personal; primero verifican la red del hospital |
| SQL Server | Object | Procedimiento de registro de llegada (pendiente de definir) |

| No. | From | To | Message | Kind | Fragment |
| --- | --- | --- | --- | --- | --- |
| 1 | Paciente | Recepcionista | Se presenta a su cita o servicio | call | — |
| 2 | Recepcionista | Navegador | Abre «Registro de llegada» y busca por folio o nombre | call | — |
| 3 | Navegador | API Express | Consulta las citas y servicios del día (pendiente de definir) | call | — |
| 4 | API Express | API Express | Verifica que la petición venga de la red del hospital | self | — |
| 5 | API Express | Navegador | 403 «Disponible solo desde la red del hospital»; no lee datos | return | break [fuera de la red del hospital] |
| 6 | API Express | SQL Server | Lee las citas y servicios del día (pendiente de definir) | call | — |
| 7 | SQL Server | API Express | filas con su estado y su ventana de ±15 minutos | return | — |
| 8 | API Express | Navegador | lista del día | return | — |
| 9 | Navegador | Recepcionista | Muestra «Registrar llegada» solo dentro de la ventana | call | — |
| 10 | Recepcionista | Paciente | Pide una identificación oficial | call | — |
| 11 | Paciente | Recepcionista | muestra su INE, pasaporte u otra identificación oficial | return | alt [presenta identificación oficial (y el tutor, si es menor)] |
| 12 | Recepcionista | Paciente | No se registra la llegada; puede volver dentro de la ventana | call | alt [no presenta identificación oficial o el menor viene sin su tutor] |
| 13 | Recepcionista | Navegador | Elige el tipo de documento presentado (INE, pasaporte u otro) y pulsa «Registrar llegada» | call | — |
| 14 | Recepcionista | Navegador | Elige un técnico del laboratorio del servicio | call | opt [es un servicio] |
| 15 | Navegador | API Express | Registra la llegada (pendiente de definir) | call | — |
| 16 | API Express | SQL Server | Ejecuta el procedimiento de registro de llegada (pendiente de definir) | call | — |
| 17 | SQL Server | SQL Server | Valida pago y ventana de ±15 minutos; guarda la llegada con el tipo de documento (llegada.tipo_documento_identidad), el técnico y la bitácora | self | — |
| 18 | SQL Server | API Express | llegada registrada | return | alt [reglas cumplidas] |
| 19 | API Express | Navegador | llegada registrada (pendiente de definir) | return | alt [reglas cumplidas] |
| 20 | Navegador | Recepcionista | Muestra «Llegada registrada»; el médico ya puede iniciar la consulta | call | alt [reglas cumplidas] |
| 21 | SQL Server | API Express | rechazo: ventana no abierta | return | alt [la ventana aún no abre (más de 15 minutos antes del inicio)] |
| 22 | API Express | Navegador | error (pendiente de definir) | return | alt [la ventana aún no abre (más de 15 minutos antes del inicio)] |
| 23 | Navegador | Recepcionista | Muestra «Aún no se puede registrar la llegada» y la hora de apertura | call | alt [la ventana aún no abre (más de 15 minutos antes del inicio)] |
| 24 | SQL Server | API Express | rechazo: ventana cerrada | return | alt [la ventana ya cerró: el sistema marcó «No acudió»] |
| 25 | API Express | Navegador | error (pendiente de definir) | return | alt [la ventana ya cerró: el sistema marcó «No acudió»] |
| 26 | Navegador | Recepcionista | Muestra «No acudió»; puede agendarse la cita sin costo | call | alt [la ventana ya cerró: el sistema marcó «No acudió»] |
| 27 | SQL Server | API Express | rechazo: sin pago vigente | return | alt [la cita no está pagada o ya está cancelada] |
| 28 | API Express | Navegador | error (pendiente de definir) | return | alt [la cita no está pagada o ya está cancelada] |
| 29 | Navegador | Recepcionista | Muestra que la consulta se paga en línea; no se registra nada | call | alt [la cita no está pagada o ya está cancelada] |

## Venta en caja

Use case: CU-48 y CU-50. Screens: UI-K03 · Venta; UI-K04 · Tickets. Frame `sd Venta en caja`.

| Participant | Kind | Description |
| --- | --- | --- |
| Cajero | Actor | Solo desde la red del hospital |
| Navegador | Object | Pantalla de venta |
| API Express | Object | Rutas del personal; primero verifican la red del hospital |
| SQL Server | Object | Procedimiento de venta (pendiente de definir) |

| No. | From | To | Message | Kind | Fragment |
| --- | --- | --- | --- | --- | --- |
| 1 | Cajero | Navegador | Abre «Venta» (UI-K03) | call | — |
| 2 | Cajero | Navegador | Busca al paciente o al cliente sin cuenta por nombre o teléfono | call | alt [hay un cobro pendiente: recepción ya registró una compra de servicios] |
| 3 | Navegador | API Express | Busca la persona y sus servicios por cobrar (pendiente de definir) | call | alt [hay un cobro pendiente: recepción ya registró una compra de servicios] |
| 4 | API Express | SQL Server | Lee la persona y sus compras de servicios sin cobrar (pendiente de definir) | call | alt [hay un cobro pendiente: recepción ya registró una compra de servicios] |
| 5 | SQL Server | API Express | persona y servicios por cobrar | return | alt [hay un cobro pendiente: recepción ya registró una compra de servicios] |
| 6 | API Express | Navegador | persona y servicios por cobrar | return | alt [hay un cobro pendiente: recepción ya registró una compra de servicios] |
| 7 | Cajero | Navegador | Elige los servicios que va a cobrar («Agregar a la venta») | call | alt [hay un cobro pendiente: recepción ya registró una compra de servicios] |
| 8 | Cajero | Navegador | Escribe el nombre del comprador, o lo busca si es paciente registrado | call | alt [venta nueva: el cliente llega directo a comprar medicamentos] |
| 9 | Cajero | Navegador | Escribe el folio de la receta | call | opt [trae una receta del hospital] |
| 10 | Navegador | API Express | Busca la receta por folio (pendiente de definir) | call | opt [trae una receta del hospital] |
| 11 | API Express | SQL Server | Lee solo el folio y los nombres de los medicamentos | call | opt [trae una receta del hospital] |
| 12 | SQL Server | API Express | folio y nombres de medicamentos | return | opt [trae una receta del hospital] |
| 13 | API Express | Navegador | folio y nombres de medicamentos (comprarlos es opcional y puede ser parcial) | return | opt [trae una receta del hospital] |
| 14 | Cajero | Navegador | Busca el medicamento y escribe la cantidad | call | loop [por cada medicamento que el cliente decide llevar] |
| 15 | Navegador | API Express | Consulta el catálogo (pendiente de definir) | call | loop [por cada medicamento que el cliente decide llevar] |
| 16 | API Express | SQL Server | Lee precio, fracción y existencias | call | loop [por cada medicamento que el cliente decide llevar] |
| 17 | SQL Server | API Express | precio, fracción y existencias | return | loop [por cada medicamento que el cliente decide llevar] |
| 18 | API Express | Navegador | renglón de la venta | return | loop [por cada medicamento que el cliente decide llevar] |
| 19 | Cajero | Navegador | Marca «Revisé la receta» (del hospital, o externa en papel que se devuelve) | call | opt [hay un medicamento de fracción IV] |
| 20 | Cajero | Navegador | Pulsa «Cobrar y emitir ticket» | call | — |
| 21 | Navegador | API Express | Registra la venta (pendiente de definir) | call | — |
| 22 | API Express | API Express | Verifica la red del hospital y el formato de la venta | self | — |
| 23 | API Express | Navegador | 403 «Disponible solo desde la red del hospital»; no se cobra nada | return | break [fuera de la red del hospital] |
| 24 | API Express | SQL Server | Ejecuta el procedimiento de venta (pendiente de definir) | call | — |
| 25 | SQL Server | SQL Server | El sistema verifica existencias suficientes y la receta; en una transacción crea la venta y sus renglones, descuenta existencias y deja cada servicio pagado «Por realizar» | self | — |
| 26 | SQL Server | API Express | folio VTA y total | return | alt [reglas cumplidas] |
| 27 | API Express | Navegador | ticket | return | alt [reglas cumplidas] |
| 28 | Navegador | Cajero | Muestra el ticket; la venta queda final | call | alt [reglas cumplidas] |
| 29 | SQL Server | API Express | rechazo: existencias insuficientes | return | alt [existencias insuficientes] |
| 30 | API Express | Navegador | error (pendiente de definir) | return | alt [existencias insuficientes] |
| 31 | Navegador | Cajero | Señala el renglón; no se cobra nada | call | alt [existencias insuficientes] |
| 32 | SQL Server | API Express | rechazo: receta sin verificar | return | alt [falta la verificación de la receta] |
| 33 | API Express | Navegador | error (pendiente de definir) | return | alt [falta la verificación de la receta] |
| 34 | Navegador | Cajero | Pide marcar la verificación; no se cobra nada | call | alt [falta la verificación de la receta] |

One file, one page: `espanol/diagramas/secuencia-es/secuencia-completo-es.xml`, with the three sequences, each in its `sd` frame. Procedure parameters are the real ones: `@id_paciente` goes to `usp_listar_especialidades` and `usp_listar_doctores` because they filter by age with the date of birth (D-69), not to show who views the screen. `vw_pacientes_demo` exists in the database.

## "Agendar cita" error codes

| Code | HTTP | SQL number | Detected by | When |
| --- | --- | --- | --- | --- |
| `VALIDATION_ERROR` | 400 | 51009 | API Express or SQL Server | Missing or invalid data |
| `SLOT_TAKEN` | 409 | 51001 | SQL Server | The slot is already taken |
| `OUTSIDE_DOCTOR_SCHEDULE` | 422 | 51002 | SQL Server | Outside the doctor's schedule |
| `TOO_SOON_48H` | 422 | 51003 | SQL Server | Less than 48 hours ahead (RN-01) |
| `TOO_FAR_3_MONTHS` | 422 | 51004 | SQL Server | More than three months ahead (RN-01) |
| `PENDING_WITH_SAME_DOCTOR` | 409 | 51005 | SQL Server | A pending appointment with that doctor already exists |
| `AGE_SPECIALTY_MISMATCH` | 422 | 51006 | SQL Server | The specialty does not match the patient's age (D-69) |
| `PATIENT_INACTIVE` | 403 | 51007 | SQL Server | The patient is not active |
| `DOCTOR_OR_SPECIALTY_INACTIVE` | 422 | 51008 | SQL Server | Inactive doctor or specialty |
| `DB_UNAVAILABLE` | 503 | — | API Express | The database does not answer |
| `INTERNAL_ERROR` | 500 | — | API Express | Unexpected failure |
