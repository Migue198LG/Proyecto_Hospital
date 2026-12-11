# Procedimientos y disparadores de la demostración (3a entrega)

Lista de los procedimientos almacenados (SP), funciones y disparadores (triggers) que intervienen en cada paso de la demostración, en el orden en que se hacen desde la página. Este archivo explica **qué se ve involucrado y qué hay que entender**; las consultas que se corren en SSMS para comprobar cada paso están en el `.sql` de la demostración («DEMOSTRACION 3RA ENTREGA.sql»), con los mismos números de punto de la rúbrica. Sirve para estudiarlos: cada paso dice qué hace el usuario en la página, qué llama el servidor y qué tablas cambian. El código de cada objeto está en el archivo `.sql` que se indica (carpeta `espanol/DB/`).

Cómo leerla: el servidor (Express) nunca escribe tablas directamente; llama un SP con `EXECUTE` (D-51). Un SP con sufijo `_con_referencia` es la versión que recibe la fecha de referencia (para las pruebas); la versión sin sufijo la llama con la hora actual.

## Paso 0. Datos de partida

| Objeto | Tipo | Archivo | Contexto |
| --- | --- | --- | --- |
| `007_datos_prueba.sql` | Semilla | `007_datos_prueba.sql` | Personal, médicos con horario (`bloque_horario`), 19 pacientes, citas de historial, ventas y bitácoras. Contraseña de todas las cuentas: `demo-hospital-2026`. |
| `039_datos_rubrica_minimos.sql` | Semilla | `039_datos_rubrica_minimos.sql` | Completa a 10 filas las tablas que quedaban con menos. |
| `042_personal_demo.sql` | Semilla | `042_personal_demo.sql` | Completa 5 cuentas activas por rol: ADM-00001 a 00005, REC-00001, 00002 y 00004 a 00006, CAJ-00001, 00002 y 00004 a 00006. |

## Paso 1. Crear la cuenta de paciente (página «Crear cuenta»)

**En la página:** `http://localhost:5173/final/crear-cuenta.html`. El paciente adulto llena nombre, apellidos, fecha de nacimiento, CURP, correo, teléfono, género y contraseña.

**En el servidor:** `POST /api/auth/register` (`app/server/routes/registration.ts`) valida los datos, calcula el hash Argon2id de la contraseña (la base nunca recibe la contraseña) y llama el SP.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_registrar_paciente_con_cuenta` | SP | `016_registro_personas.sql` | Punto de entrada. Solo llama a la versión `_con_referencia` con la hora actual. |
| `usp_registrar_paciente_con_cuenta_con_referencia` | SP | `016_registro_personas.sql` | Hace el alta. Limpia y valida los datos (CURP de 18 caracteres con su patrón, correo con una sola `@`, hash `$argon2id$`, género válido); si es menor de 18 años lo rechaza (51062). En una transacción toma dos candados (`registro_curp_<CURP>` y `correo_<SHA-256 del correo>`) para que dos registros iguales al mismo tiempo no pasen. Revisa primero la CURP (D-60): si ya tiene cuenta 51060, si fue menor con tutor 51061/51062, si recepción la registró sin cuenta 51063. Luego el correo repetido (51078). Inserta en `cuenta_usuario` (rol `patient`), en `paciente` (ligado a la cuenta) y en `bitacora_evento_cuenta` el evento `account_created`. |
| `fn_texto_limpio` | Función | `011_catalogos_admin.sql` | Quita espacios sobrantes de nombre y apellidos. |
| `fn_hora_local` | Función | `003_funciones.sql` | Pasa la hora UTC a la hora de la Ciudad de México (para saber "hoy"). |
| `fn_edad_paciente` | Función | `003_funciones.sql` | Calcula la edad cumplida a una fecha (regla de mayoría de edad). |

**Cómo se genera el hash de la contraseña (no la contraseña):** la contraseña nunca llega a la base ni se guarda. El servidor la convierte en un hash Argon2id en `app/server/password.ts` (función `hashPassword`, decisión D-88), con la librería `@node-rs/argon2` y los parámetros 19 MiB de memoria, 2 pasadas y 1 hilo. Cada hash lleva una sal aleatoria propia, así que la misma contraseña da hashes distintos. El SP solo recibe ese texto (`$argon2id$v=19$m=19456,t=2,p=1$<sal>$<hash>`) en `@hash_contrasena`, revisa que empiece con `$argon2id$` y lo guarda en `cuenta_usuario.hash_contrasena`. Al iniciar sesión pasa lo contrario: `usp_obtener_credencial` devuelve el hash guardado y el servidor lo compara con lo que se escribió (`verifyPassword`); la base nunca compara contraseñas.

**Disparadores:** ninguno se dispara al crear la cuenta. Los de estas tablas son de `UPDATE`/`DELETE`, no de `INSERT`:

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_cuenta_usuario_identificador_acceso` | `cuenta_usuario` | `001_tablas.sql` (redefinido en `033`) | `INSTEAD OF UPDATE`: aplica el cambio pero nunca deja cambiar el identificador institucional, y registra el intento en la bitácora. |
| `trg_bitacora_evento_cuenta_solo_insercion` | `bitacora_evento_cuenta` | `001_tablas.sql` | `INSTEAD OF UPDATE, DELETE`: la bitácora es de solo inserción; rechaza cualquier cambio o borrado. |

**Tablas que cambian:** `cuenta_usuario` (1 fila), `paciente` (1 fila), `bitacora_evento_cuenta` (1 fila, `account_created`). El expediente (`expediente_medico`) no se crea aquí; se crea la primera vez que se registra algo en él.

## Paso 2. Iniciar sesión como paciente (página «Iniciar sesión»)

**En la página:** `http://localhost:5173/final/iniciar-sesion.html`, con el correo y la contraseña del paso 1.

**En el servidor:** `POST /api/auth/login` (`app/server/routes/auth.ts`) y luego, en cada página, la validación de la sesión.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_clave_candado_acceso` | SP | `013_identidad_sesiones.sql` | Devuelve una llave numérica del correo o identificador, para que los intentos sobre la misma cuenta vayan de uno en uno. |
| `usp_consultar_bloqueo_acceso` | SP | `013_identidad_sesiones.sql` | Cuenta los intentos fallidos recientes; si son demasiados, bloquea un rato (D-103). |
| `usp_obtener_credencial` | SP | `013_identidad_sesiones.sql` | Busca la cuenta por correo o identificador y devuelve su rol, si está activa y el hash, para que el servidor verifique la contraseña. |
| `usp_registrar_intento_fallido` | SP | `013_identidad_sesiones.sql` | Solo si la contraseña está mal: deja el evento `login_failed` en `bitacora_evento_cuenta`. |
| `usp_iniciar_sesion` → `usp_iniciar_sesion_con_referencia` | SP | `013_identidad_sesiones.sql` | Crea la sesión en `sesion_usuario` (solo guarda el hash del token, nunca el token), registra el evento `login_succeeded` en `bitacora_evento_cuenta` y devuelve quién es el usuario (`usp_leer_actor_sesion`). |
| `usp_validar_sesion` → `usp_validar_sesion_con_referencia` | SP | `013_identidad_sesiones.sql` | En cada petición: revisa que la sesión siga viva, la vence por inactividad y actualiza la última actividad. |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_sesion_usuario_inmutable` | `sesion_usuario` | `013_identidad_sesiones.sql` | `AFTER UPDATE`, en cada validación de la sesión: rechaza cambiar dueño, token, inicio, IP o vencimiento, y que una sesión revocada se "des-revoque". |

**Tablas que cambian:** `sesion_usuario` (1 fila nueva, y su última actividad en cada página) y `bitacora_evento_cuenta` (1 fila del inicio de sesión).

## Paso 3. Agendar una cita desde el portal del paciente (página «Agendar cita»)

**En la página:** el paciente elige especialidad, médico, día y hora, y confirma. El calendario solo marca los días con horarios libres, y la lista de horas solo muestra inicios libres.

### 3a. Cómo se calcula lo que muestra el calendario

El navegador pide los datos en este orden; cada petición llama un SP de solo lectura:

| Petición | SP | Archivo | Qué hace |
| --- | --- | --- | --- |
| `GET /api/specialties` | `usp_listar_especialidades` | `005_procedimientos.sql` | Especialidades activas con su precio de consulta. Con un paciente menor, solo las que lo pueden atender. |
| `GET /api/doctors?specialtyId=` | `usp_listar_doctores` | `005_procedimientos.sql` | Médicos activos de la especialidad, con turno y días de trabajo. Aplica la edad: Pediatría solo para menores; otra especialidad atiende a un menor solo si el médico tiene `atiende_menores = 1`. |
| `GET /api/doctors/:id/slots?date=` | `usp_horarios_doctor` | `005_procedimientos.sql` | Horas libres del médico en un día. Si el día está antes de 48 horas o después de 3 meses, devuelve vacío. Si no, llama a `fn_horarios_doctor`. El calendario pide cada día de la semana para pintar cuáles tienen horas. |

Las funciones que hacen el cálculo:

| Función | Archivo | Qué hace |
| --- | --- | --- |
| `fn_horarios_doctor` | `003_funciones.sql` | Genera los inicios candidatos cada 30 minutos entre "ahora + 48 horas" y el límite de 3 meses. Se queda con los que tienen bloque de horario (`fn_bloque_para_inicio`) y con los que no chocan con otra cita activa del mismo médico o del mismo consultorio. Una cita bloquea si está pagada (estado 2) o pendiente de pago con su plazo de 8 horas vigente (estado 1). |
| `fn_bloque_para_inicio` | `043_rejilla_consultas_consecutivas.sql` (versión vigente) | Dice si un inicio cabe en un bloque del médico (`bloque_horario`): mismo día de la semana, vigencia del bloque, los 120 minutos completos dentro del bloque y dentro del turno matutino o vespertino. **Desde 043, el inicio también debe caer en el inicio del bloque o 2, 4, 6... horas después (D-127):** en un bloque de 07:00 a 14:00 solo valen 07:00, 09:00 y 11:00, y en uno de 14:00 a 21:00, 14:00, 16:00 y 18:00. Así las consultas de un médico nunca se traslapan. Antes de 043 cualquier punto de la rejilla de 30 minutos valía (09:30, 10:00...) y se veían horarios encimados. |
| `fn_hora_local`, `fn_utc_desde_local`, `fn_dia_semana_iso`, `fn_limite_tres_meses` | `003_funciones.sql` | Conversión entre hora UTC (como se guarda) y hora de la Ciudad de México, día de la semana (1 = lunes) y el límite de 3 meses (D-74). |

La misma `fn_bloque_para_inicio` se usa al guardar la cita, así que la página no puede mandar una hora que la base no acepte: si alguien manda 09:30 por fuera de la página, la base responde 51002 «El horario está fuera de la agenda del médico».

### 3b. Cuando el paciente confirma la cita

**En el servidor:** `POST /api/appointments` (`app/server/routes/appointments.ts`) llama `usp_agendar_cita`.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_agendar_cita` | SP | `015_corte_identidad.sql` | Punto de entrada. Revisa que la cuenta de la sesión pueda agendar para ese paciente (`fn_cuenta_puede_ver_paciente`: él mismo o el tutor de un menor), convierte la hora a UTC y llama la versión `_con_referencia`. |
| `usp_agendar_cita_con_referencia` | SP | `005_procedimientos.sql` | Hace la reserva en una transacción. Toma candados (`agenda_citas`, del médico, del paciente y luego del consultorio) para que dos personas no ganen la misma hora. Antes de revisar, vence las citas sin pago (`usp_vencer_citas`) y marca inasistencias (`usp_marcar_inasistencias`), para que no estorben retenciones ya vencidas. Valida en orden: datos completos, paciente activo, médico y especialidad activos, edad contra especialidad (51006), que el inicio esté en un bloque (51002), al menos 48 horas antes (51003), no más de 3 meses (51004), que no tenga otra cita pendiente con ese médico (51005) y que la hora no esté ocupada por el médico, el consultorio o el propio paciente (51001). Luego inserta en `cita` (estado 1 «Pendiente de pago», plazo de pago de 8 horas), en `linea_captura` (referencia de pago de 20 dígitos, estado `issued`) y en `bitacora_estado_cita` (de nada al estado 1, con el actor). Devuelve folio, referencia, plazo y precio. |
| `usp_vencer_citas` | SP | `005_procedimientos.sql` | Pasa a «Cancelada por falta de pago» (estado 3) las citas cuyo plazo de 8 horas ya pasó. Lo usa la reserva y el barrido automático cada 60 segundos. |
| `usp_marcar_inasistencias` | SP | `009_cancelaciones.sql` | Pasa a «No acudió» (estado 7) las citas pagadas sin llegada cuando ya pasaron 15 minutos de su inicio (D-131). |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_bitacora_estado_cita_valida_insercion` | `bitacora_estado_cita` | `022_disparador_insercion_bitacora.sql` | `AFTER INSERT`, al guardar la cita: comprueba que la fila nueva de la bitácora describa a su cita (mismo folio, especialidad e inicio que en `cita`). Si no, rechaza todo con 51090. Es el trigger de `INSERT` de la rúbrica. |
| `trg_bitacora_estado_cita_solo_insercion` | `bitacora_estado_cita` | `001_tablas.sql` | `INSTEAD OF UPDATE, DELETE`: la bitácora de estados no se corrige ni se borra. |

**Tablas que cambian:** `cita` (1 fila, estado 1), `linea_captura` (1 fila, `issued`) y `bitacora_estado_cita` (1 fila, de NULL a 1).

## Paso 4. La cita no se paga en 8 horas: cancelada por falta de pago (barrido automático)

**En la demostración:** el paciente agenda y no paga. Cuando pasa el plazo de 8 horas (o se adelanta el reloj de la laptop más de 8 horas), en menos de un minuto la cita aparece como «Cancelada por falta de pago». Nadie hace clic: lo hace el servidor solo. Ensayado el 2026-12-09 con `CIT-2026-000092`: agendada a las 22:42, plazo a las 06:42, cancelada por el barrido a las 10:08 en cuanto se levantó el servidor.

**En el servidor:** `app/server/scheduler.ts` llama cada 60 segundos `usp_ejecutar_barridos`. Si el servidor está apagado no hay barrido, pero la cita vencida igual se trata como vencida: las lecturas usan el estado efectivo, y la reserva y el pago vencen las citas antes de revisar.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_ejecutar_barridos` | SP | `036_retirar_pago_posterior_servicio_personalizado.sql` (versión vigente) | Corre en orden los barridos con la misma hora de referencia: `usp_vencer_citas`, `usp_marcar_inasistencias`, `usp_barrer_ventana_clinica`, `usp_realizar_servicios_con_referencia` y `usp_procesar_reembolsos`. Devuelve cuántas citas venció, cuántas marcó como No acudió y cuántos reembolsos completó. |
| `usp_vencer_citas` | SP | `005_procedimientos.sql` | Busca las citas en estado 1 cuyo `fecha_limite_pago` ya pasó. Las pasa a estado 3 «Cancelada por falta de pago», pasa su `linea_captura` de `issued` a `expired` e inserta en `bitacora_estado_cita` la fila de 1 a 3 con actor `system` y motivo «Vencimiento del plazo de pago de 8 horas.». La hora de la cita queda libre otra vez en el calendario. |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_bitacora_estado_cita_valida_insercion` | `bitacora_estado_cita` | `022_disparador_insercion_bitacora.sql` | `AFTER INSERT`: valida la fila de 1 a 3 contra su cita (folio, especialidad e inicio). |

**Tablas que cambian:** `cita` (estado 1 → 3), `linea_captura` (`issued` → `expired`) y `bitacora_estado_cita` (1 fila, de 1 a 3, actor `system`).

## Paso 5. El paciente cancela una cita pagada (100 %, 50 % o 0 %)

**En la demostración:** en el portal, la cita, «Cancelar». Antes de confirmar, la pantalla muestra el porcentaje y el monto que se devolverían; al confirmar, la cita queda «Cancelada por el paciente». Ensayado el 2026-12-09 con `CIT-2026-000094`: 50 h antes de la cita, 100 %, $500.

**Política vigente** (`politica_cancelacion`, fila 1): 48 horas o más antes del inicio, 100 %; de 24 a 48 horas, 50 %; menos de 24 horas, 0 %; ya iniciada, no se puede cancelar (51018). Cada cita guarda la política con la que se agendó (`cita.id_politica_cancelacion`).

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_vista_previa_cancelacion` | SP | `015_corte_identidad.sql` | Solo lectura, para la pantalla de confirmación: si la cita se puede cancelar, cuánto se pagó, el porcentaje de hoy, el monto estimado y las tres bandas con sus fechas. |
| `usp_cancelar_cita` → `usp_cancelar_cita_con_referencia` | SP | `015_corte_identidad.sql` → `009_cancelaciones.sql` | En una transacción con el candado `agenda_citas`: revisa que la cuenta pueda cancelar (el paciente o el tutor del menor), vence y marca inasistencias pendientes del paciente, revisa que la cita esté en estado 1 o 2 (51017) y que no haya empezado (51018). Pasa la cita a estado 4, cancela la línea de captura si no se había pagado, escribe la bitácora de 2 a 4 con el monto devuelto y, si hubo pago, llama `usp_crear_reembolso`. |
| `fn_porcentaje_reembolso` | Función | `003_funciones.sql` | Calcula el porcentaje comparando en milisegundos la hora de cancelación con el inicio de la cita, según las horas y porcentajes de la política. |
| `usp_crear_reembolso` | SP | `009_cancelaciones.sql` | El único lugar que inserta reembolsos. Crea la fila en `solicitud_reembolso` con el monto (pago × porcentaje), origen `patient_cancellation`, estado `processing`, la hora de la solicitud y una clave de operación única. Si el porcentaje es 0, no crea reembolso. |
| `usp_procesar_reembolsos` | SP | `009_cancelaciones.sql` | Lo corre el barrido cada minuto (`usp_ejecutar_barridos`). Simula al banco (D-38): todo reembolso `processing` con más de 5 minutos pasa a `completed`, con `fecha_ejecucion` y un folio del proveedor `SIM-RFD-<id>`. |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_bitacora_estado_cita_valida_insercion` | `bitacora_estado_cita` | `022_disparador_insercion_bitacora.sql` | `AFTER INSERT`: valida la fila de 2 a 4 contra su cita. |

**Tablas que cambian:** `cita` (2 → 4), `bitacora_estado_cita` (1 fila con `monto_reembolsado`), `solicitud_reembolso` (1 fila si el porcentaje es mayor que 0; a los 5 minutos `processing` → `completed`).

## Paso 6. El médico no puede atender: pide la cancelación y recepción la aprueba (100 %)

**En la demostración:** el médico, desde su agenda, pide cancelar una cita pagada con un motivo obligatorio. Recepción la ve en «Solicitudes de cancelación» y la aprueba antes de la hora de inicio. La rúbrica lo llama «falta de disponibilidad del doctor»; el sistema no registra ausencias del médico (D-132). Ensayado el 2026-12-09 con `CIT-2026-000097`, Dr. Leonel Carrillo: solicitud 14, aprobada por REC-00001, reembolso 17 de $850 con origen `doctor_cancellation`.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_solicitar_cancelacion_doctor` → `_con_referencia` | SP | `010_solicitudes_cancelacion.sql` | Traduce el identificador `DOC-` a su cuenta. Revisa que el motivo no venga vacío y tenga 300 caracteres o menos (51009), que la cita sea de ese médico (51019), que esté pagada y no haya empezado (51023), que no sea gratuita y que no tenga ya una solicitud pendiente (51024; además, un índice único lo impide). Inserta en `solicitud_cancelacion` con estado `pending`. **La cita no cambia**: sigue en estado 2. |
| `usp_resolver_solicitud_cancelacion` → `_con_referencia` | SP | `010_solicitudes_cancelacion.sql` | Traduce el `REC-` a su cuenta y toma el candado de la agenda. Revisa que la solicitud siga `pending` (51025), que la cita siga en 2 y sin receta (51026) y que no haya empezado (51027). Si **rechaza**, exige motivo y solo cambia la solicitud a `rejected`. Si **aprueba**: solicitud `approved` con la cuenta y la hora de recepción; cita de 2 a **5** (libera el horario del médico, del consultorio y del paciente); bitácora de 2 a 5 con actor `receptionist` y el monto completo; y `usp_crear_reembolso` al **100 %**, origen `doctor_cancellation`. |
| `usp_crear_reembolso` / `usp_procesar_reembolsos` | SP | `009_cancelaciones.sql` | Los mismos del paso 5: la fila nace `processing` y a los 5 minutos el barrido la completa. |

| Restricción o disparador | Tabla | Qué cuida |
| --- | --- | --- |
| `ck_solicitud_cancelacion_estado_valido` | `solicitud_cancelacion` | El estado solo puede ser `pending`, `approved` o `rejected`. |
| `ck_solicitud_cancelacion_decision_presente` | `solicitud_cancelacion` | Una solicitud decidida debe tener la cuenta y la fecha de quien decidió. |
| `ck_solicitud_cancelacion_decision_posterior` | `solicitud_cancelacion` | La decisión no puede ser anterior a la solicitud. |
| `ck_solicitud_cancelacion_motivo_rechazo` | `solicitud_cancelacion` | Un rechazo siempre lleva motivo. |
| `trg_bitacora_estado_cita_valida_insercion` | `bitacora_estado_cita` | `AFTER INSERT`: valida la fila de 2 a 5. |

**Tablas que cambian:** `solicitud_cancelacion` (1 fila `pending`, luego `approved`), `cita` (2 → 5), `bitacora_estado_cita` (1 fila con actor `receptionist`), `solicitud_reembolso` (1 fila al 100 %).

**Por qué el actor de la bitácora es recepción:** quien cancela la cita es la recepcionista que aprueba; el médico solo la pide. Por eso la cancelación queda a nombre de recepción.

## Paso 7. Pagar la cita (1 → 2) y no acudir (2 → 7) — rúbrica punto 2

**En la demostración:** el paciente paga en línea con «Pagar en línea» (pago simulado, D-38) y la cita pasa de «Agendada pendiente de pago» a «Pagada pendiente por atender». Luego se adelanta el reloj más de 15 minutos después del inicio sin registrar la llegada: en menos de un minuto la cita queda «No acudió», sin reembolso (D-131). Ensayado con `CIT-2026-000098`.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_pagar_cita_simulado` | SP | `014_pagos_en_linea.sql` | Revisa que la cuenta pueda pagar esa cita y que siga en estado 1 dentro de su plazo de 8 horas. Inserta el pago en `pago_en_linea`, pasa la `linea_captura` a `paid`, la cita de 1 a 2 y escribe la bitácora de 1 a 2. Con la misma clave de operación no cobra dos veces. |
| `usp_marcar_inasistencias` | SP | `009_cancelaciones.sql` | Lo corre el barrido cada minuto. Toda cita en estado 2 sin fila en `llegada` cuyo inicio + 15 minutos ya pasó pasa a 7 «No acudió», con bitácora de 2 a 7, actor `system`. No crea reembolso. |
| `fn_estado_efectivo_cita` | Función | `009_cancelaciones.sql` | Devuelve el estado «real» de una cita aunque el barrido no haya corrido (por ejemplo, una cita en 2 ya vencida sale como 7). La usan todas las lecturas. |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_bitacora_estado_cita_valida_insercion` | `bitacora_estado_cita` | `022_disparador_insercion_bitacora.sql` | `AFTER INSERT`: valida las filas de 1 a 2 y de 2 a 7. |

**Tablas que cambian:** `pago_en_linea` (1 fila), `linea_captura` (`issued` → `paid`), `cita` (1 → 2, luego 2 → 7), `bitacora_estado_cita` (2 filas).

## Paso 8. Alta, horario y baja de un médico — rúbrica punto 3

**En la demostración:** recepción, «Personal», «Registrar personal», «Médico»: llena los datos y el sistema genera el identificador (`DOC-<especialidad>-NNNNN`) y una contraseña temporal que se muestra una sola vez. En «Horarios de médicos» le asigna días, horas (bloques de 2 horas) y consultorio; cada consultorio dice qué otro médico lo ocupa. Para la baja, «Personal», «Desactivar» con motivo: si el médico tiene citas pendientes de pago o pagadas, se rechaza y dice los folios.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_registrar_empleado` | SP | `016_registro_personas.sql` | Con la sesión de recepción, inserta la cuenta (rol `doctor`, identificador generado, `debe_cambiar_contrasena = 1`), el `empleado`, el `doctor` (especialidad, cédula, si atiende menores) y el evento `account_created` en `bitacora_evento_cuenta`. |
| `usp_cambiar_horario_doctor` | SP | `027_personal_horarios.sql` | Cierra los bloques de horario vigentes y crea los nuevos (`bloque_horario`) desde la fecha de vigencia. Rechaza un consultorio ocupado por otro médico en las mismas horas (51191) y un cambio que deje citas fuera de horario (dice los folios). |
| `usp_cambiar_estado_cuenta_personal` | SP | `013_identidad_sesiones.sql` | Desactiva o reactiva la cuenta (nunca la borra), cierra sus sesiones y escribe el evento en `bitacora_evento_cuenta`. Para un médico primero consulta `fn_bloqueos_baja_doctor`. |
| `fn_bloqueos_baja_doctor` | Función | `016_registro_personas.sql` | Lista las citas del médico en estado efectivo 1 o 2. Si hay alguna, la baja se rechaza con 51066 y los folios. |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_cuenta_usuario_identificador_acceso` | `cuenta_usuario` | `001_tablas.sql` (redefinido en `033`) | `INSTEAD OF UPDATE`: al desactivar, aplica el cambio pero nunca deja cambiar el identificador institucional. |
| `trg_bitacora_evento_cuenta_solo_insercion` | `bitacora_evento_cuenta` | `001_tablas.sql` | `INSTEAD OF UPDATE, DELETE`: la bitácora no se modifica. |

**Tablas que cambian:** alta: `cuenta_usuario`, `empleado`, `doctor`, `bitacora_evento_cuenta`; horario: `bloque_horario`; baja: `cuenta_usuario` (`activo = 0`, `fecha_desactivacion`), `doctor.activo`, `sesion_usuario` (revocadas) y `bitacora_evento_cuenta`.

**Pendiente conocido:** la baja no cierra los bloques de horario del médico, así que su consultorio sigue apareciendo como ocupado.

## Paso 9. Mostrar solo las citas del médico — rúbrica punto 4

**En la demostración:** el médico, «Consultas», con las pestañas «Hoy», «Futuras» y «Anteriores» y el filtro por estado (pagadas pendientes y atendidas, entre otras). En SSMS, las citas de un médico por su nombre.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `vw_consultas_doctor` | Vista | `017_listas_llegadas.sql` | Lo que lee la pantalla: las citas del médico de la sesión con paciente, horario, consultorio y estado efectivo, sin datos clínicos. |
| `usp_citas_por_nombre_medico` | SP | `038_rubrica_3p.sql` (original en `017`) | Solo SSMS. Recibe el nombre con o sin «Dr./Dra.», sin distinguir mayúsculas ni acentos, y devuelve sus citas «Pagada pendiente por atender» (2) y «Atendida» (6). Excluye las que ya son atención incompleta. |

**Tablas que cambian:** ninguna (solo lectura).

## Paso 10. Registrar la llegada, atender y generar la receta — rúbrica punto 5

**En la demostración:** recepción, «Llegadas de hoy»: registra la llegada con la identificación del paciente (de 15 minutos antes a 15 después del inicio). El médico, «Consultas», «Iniciar consulta» (solo con la llegada registrada y desde la hora de inicio): escribe peso, estatura, hallazgos, diagnóstico, tratamiento y medicamentos con sus indicaciones; se guarda solo. «Cerrar consulta y emitir receta» genera el folio `RCT-` y la cita queda «Atendida». Ensayado con `CIT-2026-000100` → `RCT-2026-000023`.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_registrar_llegada` | SP | `008_llegadas.sql` | Inserta la fila de `llegada` (documento de identidad y quién la registró). Rechaza fuera de la ventana de ±15 minutos (51014). Una vez registrada es final (D-128). |
| `usp_iniciar_consulta` | SP | `018_consultas.sql` | Revisa con `fn_inicio_consulta_permitido` que haya llegada y que ya sea la hora. Crea la `receta` en estado `in_progress` (es la consulta en curso, no una receta borrador). |
| `usp_guardar_consulta` | SP | `018_consultas.sql` | El autoguardado. Compara la revisión para que una pestaña vieja no sobrescriba (D-30) y reemplaza las líneas de `partida_receta` y `partida_servicio_receta`. |
| `usp_cerrar_consulta` | SP | `018_consultas.sql` | Cierre atómico: congela nombre y cédula del médico y datos del paciente, da el folio `RCT-`, pasa la receta a `issued` y la cita de 2 a 6 con su bitácora. Se puede cerrar hasta 24 horas después del inicio. |
| `fn_inicio_consulta_permitido` | Función | `018_consultas.sql` | Dice si la consulta puede empezar: llegada registrada y hora de inicio alcanzada. |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_partida_receta_inmutable` | `partida_receta` | `018_consultas.sql` | Deja escribir las líneas solo mientras la receta está `in_progress`. |
| `trg_receta_inmutable` | `receta` | `018_consultas.sql` | `AFTER UPDATE, DELETE`: una receta emitida ya no cambia (D-120). |
| `trg_bitacora_estado_cita_valida_insercion` | `bitacora_estado_cita` | `022_disparador_insercion_bitacora.sql` | Valida la fila de 2 a 6. |

**Tablas que cambian:** `llegada` (1 fila), `receta` (`in_progress` → `issued`), `partida_receta` y `partida_servicio_receta`, `cita` (2 → 6), `bitacora_estado_cita` (1 fila).

## Paso 11. Servicios, medicamentos y el ticket — rúbrica punto 6

**En la demostración:**
1. **Servicios.** El paciente los compra en su portal y los paga en línea en el mismo paso. O recepción, «Compra de servicios»: busca a la persona por nombre (paciente, o cliente sin cuenta; si no existe, «Registrar cliente nuevo»), agrega los servicios con día y hora y registra la compra (`SRV-`), que queda «Pendiente de cobro». «Ver ticket» muestra el total a pagar en caja.
2. **Caja.** «Venta»: busca a la persona por nombre; salen sus servicios por cobrar; agrega medicamentos (con el folio de la receta del hospital solo ve los nombres; si uno requiere receta, verifica la del hospital o una externa) y cobra. Se genera el recibo `VTA-`. «Solo nombre» es para alguien sin registro y solo medicamentos.
3. **Ticket.** «Ver ticket» de la compra ya dice «pagado» con el recibo. «Ticket del paciente» (recepción o administrador) busca al paciente o al cliente sin cuenta por nombre y suma lo que ya pagó en servicios y medicamentos. Las consultas no entran: se pagan por adelantado en línea (D-04, D-113).

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_comprar_servicios_en_linea` | SP | `019_servicios.sql` | Compra del portal: crea la `reserva_servicio` (canal `online`), sus `solicitud_servicio` con precio congelado y el `pago_en_linea`. |
| `usp_registrar_cliente_sin_cuenta` | SP | `044_registro_cliente_sin_cuenta.sql` | Recepción registra a un cliente sin cuenta nuevo (un menor, solo con su tutor). No crea cuenta; no duplica a alguien con el mismo nombre y fecha de nacimiento (51286). |
| `usp_registrar_compra_servicios` | SP | `021_d94_servicios_hospital.sql` | Compra en recepción: reserva y solicitudes, sin pago. Revisa horarios y el total que mostró la pantalla. |
| `usp_buscar_receta_caja` | SP | `012_ventas_caja.sql` | Con el folio de una receta emitida, devuelve solo los nombres de sus medicamentos (nunca diagnóstico). |
| `usp_cobrar_venta` | SP | `035_retirar_anulaciones_incidencias_venta.sql` (original en `012`) | En una transacción crea la `venta` finalizada con su folio `VTA-`, sus `linea_venta` (medicamentos y servicios), la `verificacion_receta_venta` si hizo falta, y baja la existencia con su `movimiento_inventario`. Con la misma clave no cobra dos veces. |
| `usp_ticket_compra_servicios` | SP | `045_ticket_cliente_y_compra.sql` | El ticket de una compra `SRV-`: cada servicio con si está pagado y el total a pagar en caja o pagado. |
| `usp_emitir_ticket_paciente` + `fn_ticket_paciente` | SP + función | `038_rubrica_3p.sql` + `035_retirar_anulaciones_incidencias_venta.sql` | El ticket del paciente: servicios pagados y medicamentos de ventas cobradas, con el total. |
| `usp_emitir_ticket_cliente_sin_cuenta` + `fn_ticket_cliente_sin_cuenta` | SP + función | `045_ticket_cliente_y_compra.sql` | Lo mismo para un cliente sin cuenta (D-151). |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_venta_finalizada_inmutable` | `venta` | `012_ventas_caja.sql` | `AFTER UPDATE, DELETE`: una venta cobrada no se cambia ni se borra. |
| `trg_linea_venta_solo_insercion` | `linea_venta` | `012_ventas_caja.sql` | `INSTEAD OF UPDATE, DELETE`: las líneas de venta no se modifican. |
| `trg_movimiento_inventario_solo_insercion` | `movimiento_inventario` | `012_ventas_caja.sql` | `INSTEAD OF UPDATE, DELETE`: los movimientos de inventario no se modifican. |

**Tablas que cambian:** `cliente_sin_cuenta` y `tutor` (cliente nuevo), `reserva_servicio`, `solicitud_servicio`, `pago_en_linea` (portal), `venta`, `linea_venta`, `verificacion_receta_venta`, `medicamento.existencia`, `movimiento_inventario`. Los tickets solo leen.

## Paso 12. Todas las recetas que emitió el médico — rúbrica punto 7

**En la demostración:** el médico, «Recetas»: todas las que emitió, de la más nueva a la más vieja, con «Ver receta» e «Imprimir»; solo ve las suyas. En SSMS, por nombre o cédula de cualquier médico.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_listar_recetas_doctor` | SP | `038_rubrica_3p.sql` | Lo que lee la pantalla: las recetas emitidas del médico de la sesión. |
| `usp_recetas_emitidas_medico` | SP | `038_rubrica_3p.sql` (original en `018`) | Solo SSMS. Por cédula o por nombre (con o sin título, sin acentos ni mayúsculas). Una fila por medicamento; solo recetas `issued`. Usa el nombre y la cédula congelados al emitir. |

**Tablas que cambian:** ninguna.

## Paso 13. La bitácora de citas de los pacientes del médico — rúbrica punto 8

**En la demostración:** el médico, «Bitácora de citas», por nombre completo o número de paciente: todos los cambios de estado de todas las citas de ese paciente, con cualquier médico. El diagnóstico solo aparece en las citas que atendió ese médico (D-114). Un médico sin una cita pagada, cancelada por el doctor, atendida o incompleta con el paciente no ve nada (D-117).

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_listar_bitacora_citas_paciente` | SP | `025_revision_final.sql` (original en `020`) | Revisa que el médico esté activo y su relación con el paciente (estados 2, 5, 6 u 8), y pagina de 25 en 25. |
| `vw_doctor_bitacora_citas` | Vista | `025_revision_final.sql` | Une `bitacora_estado_cita` con la cita, el estado, la especialidad, el paciente y la receta. La aplicación no puede leerla directo: solo ejecutar el SP (D-51). |

| Disparador | Tabla | Archivo | Cuándo se dispara |
| --- | --- | --- | --- |
| `trg_bitacora_estado_cita_solo_insercion` | `bitacora_estado_cita` | `001_tablas.sql` | `INSTEAD OF UPDATE, DELETE`: la bitácora solo se inserta, nunca se modifica (error 51100). |

**Tablas que cambian:** ninguna.

## Paso 14. Los 2 procedimientos y los 2 disparadores — rúbrica puntos 9 y 10

Los eligió el equipo. Se corren en SSMS (también en `11_sps_y_triggers_elegidos.sql`); no dejan cambios. **A un disparador no se le llama:** se dispara solo cuando un `INSERT`, `UPDATE` o `DELETE` toca su tabla. Si hace `THROW`, se deshace el cambio que lo disparó.

| Objeto | Tipo | Archivo | Qué hace | Ejemplo |
| --- | --- | --- | --- | --- |
| `usp_listar_especialidades` | SP | `005_procedimientos.sql` | Especialidades activas; con paciente, un adulto no ve Pediatría y un menor ve Pediatría y solo las que tienen un médico que atiende menores (D-69). | 10 sin paciente, 9 con Pepito (20), 6 con Bruno (2). |
| `usp_registrar_entrada_inventario` | SP | `011_catalogos_admin.sql` | El administrador suma existencia: valida la cuenta y la cantidad, y en una transacción inserta el `movimiento_inventario` y actualiza `medicamento.existencia` (por dentro llama `usp_aplicar_movimiento_inventario`). | Paracetamol 150 → 170 con ROLLBACK; cantidad negativa → 51041. |
| `trg_partida_receta_inmutable` | Disparador `AFTER INSERT, UPDATE, DELETE` | `018_consultas.sql` | Revisa en `inserted` y `deleted` si la línea es de una receta que ya no está `in_progress`; si sí, `THROW 51150`. | `INSERT` de ibuprofeno en `RCT-2026-000023` → 51150. |
| `trg_venta_finalizada_inmutable` | Disparador `AFTER UPDATE, DELETE` | `012_ventas_caja.sql` | Revisa en `deleted` (los valores de antes) si la venta estaba `finalized`; si sí, `THROW 51039`. | `UPDATE` del total de `VTA-2026-000008` → 51039. |

**Sobre el DELETE de la venta:** no se puede demostrar con ese disparador, porque una venta cobrada siempre tiene líneas y antes la frena la llave foránea de `linea_venta` (547) o el disparador `trg_linea_venta_solo_insercion`.

## Paso 15. El historial de citas del paciente — rúbrica punto 11

**En la demostración:** el paciente, «Citas»: todas sus citas con folio, fecha, médico, especialidad y estado. Solo las suyas, o las de un menor ligado si es su tutor.

| Objeto | Tipo | Archivo | Qué hace |
| --- | --- | --- | --- |
| `usp_listar_citas_paciente` | SP | `013_identidad_sesiones.sql` | Lo que lee la pantalla: toma al paciente de la sesión, para que nadie pida las citas de otro. |
| `usp_historial_citas_paciente` | SP | `017_listas_llegadas.sql` | Solo SSMS. Por número de paciente o por nombre completo (uno de los dos; si no, 51009). Folio, estado efectivo, fecha y hora local, médico y especialidad; nada clínico. |

**Tablas que cambian:** ninguna.
