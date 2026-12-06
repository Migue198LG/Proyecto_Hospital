# SPEC-011 — Registros de recepción, personal y horarios

Estado: borrador. Responsable: por asignar (módulo M2 de `plans/2026-12-01-post-entrega-plan.md`; equipo de recepción con el propietario del proyecto para SQL y `contract.ts`). Fecha: 2026-12-01. Nada de esto está construido; los criterios son objetivos, no resultados.

## Necesidad y alcance

Recepción es el único rol que crea a las personas que el resto del sistema lee: pacientes con o sin cuenta, personal, técnicos, horarios de doctores y clientes sin cuenta. Hoy los datos de prueba (`espanol/DB/007_datos_prueba.sql`) contienen estos registros y la aplicación no tiene ninguna ruta que los cree o corrija. Esta especificación entrega el lado del servidor de los lienzos de recepción R03 (pacientes, agendar para un paciente) y R04 (personal, técnicos, horario), el registro de cliente sin cuenta de R07 y las ausencias del administrador (ADM-10).

En alcance:

- Recepción registra a un paciente adulto o menor sin cuenta en línea y corrige nombre, fecha de nacimiento y CURP con motivo (REC-03, REC-20, REC-21).
- Recepción desactiva y reactiva pacientes (REC-34).
- Recepción registra doctores, recepcionistas y cajeros (la creación de la cuenta se especifica en SPEC-004, que es dueña de `usp_crear_cuenta_personal`; esta especificación agrega el registro de personal y sus correcciones) y registros de técnicos, cada uno con el laboratorio al que pertenece (D-33, D-35, D-84; REC-38; REC-36).
- Recepción crea y cambia los bloques de horario de un doctor por turno completo, un consultorio por bloque (PAC-08/REC-02; D-73), y un doctor lee su propio horario solo en lectura mediante `vw_horario_doctor` (MED-24).
- El administrador agrega la ausencia de un doctor por días completos (ADM-10), sujeto a confirmación.
- Recepción registra y reutiliza clientes sin cuenta y al tutor de un menor sin cuenta (D-45, D-58, D-72; REC-22).
- Recepción agenda una consulta para un paciente y recibe el folio en conflicto cuando se rechaza (REC-03, REC-44).

Fuera de alcance: inicio de sesión y sesiones (SPEC-009, M1; el procedimiento de creación de cuenta es de SPEC-004); el perfil propio del paciente y los menores en el portal (SPEC-010); pago, cancelación y reembolsos (SPEC-012 a SPEC-014); llegada y asignación de técnico a un servicio (SPEC-005); compra y cobro de servicios (SPEC-007, en espera de decisiones del propietario); catálogos del administrador y terminar un bloque de horario (SPEC-017). Recepción nunca cobra ni reembolsa dinero (D-04, D-56).

## Referencias

- Requisitos: RF-02, RF-03, RF-25, RF-27; RNF-03, RNF-08.
- Reglas: RN-03, RN-04, RN-12, RN-13, RN-14, RN-15, RN-17, RN-21, RN-44, RN-52, RN-55, RN-56, RN-66. PRN-07 (ausencia frente a citas existentes) es una propuesta, no aceptada aquí.
- Decisiones: D-27, D-33, D-35, D-41, D-45, D-47, D-51, D-58, D-60, D-64, D-67, D-68, D-71, D-72, D-73, D-84, D-85, D-86. Preguntas abiertas: P-02 (ausencias, quién edita qué), P-03 (descansos y turnos), P-10 (sesiones), P-31, P-35.
- Lecturas de lienzo de `plans/2026-11-30-artifact-alignment.md` (D-86): REC-02/PAC-08, REC-03, REC-17, REC-20, REC-21, REC-22, REC-34, REC-35, REC-36, REC-38, REC-44, MED-24, ADM-10, ADM-14, ACC-06 a ACC-09.
- Pantallas: UI-R03, UI-R04, UI-R07 (registro de cliente sin cuenta), UI-A03 (ausencias); lienzos R03-Registro-Paciente, R03-Pacientes, R03-Expediente-Paciente, R03-Agendar-Cita, R04-Personal, R04-Registro-Personal, R04-Ficha-Personal, A03-Catalogos.
- Especificaciones relacionadas: SPEC-001, SPEC-004, SPEC-005, SPEC-008, SPEC-009, SPEC-010.

## Actores, permisos y datos

| Actor | Permitido aquí | Nunca |
| --- | --- | --- |
| Recepcionista | Registra pacientes, doctores, recepcionistas, cajeros y técnicos; corrige nombre, fecha de nacimiento y CURP del paciente y nombre, CURP, cédula, número de empleado, especialidad y "Atiende a menores" del doctor (solo de no a sí, RF-03); desactiva y reactiva pacientes, doctores, cajeros y técnicos; crea y cambia bloques de horario; registra clientes sin cuenta; agenda para un paciente | Desactiva o reactiva a un recepcionista o administrador, crea un administrador, cambia un rol (D-35, D-47, D-71); lee recetas o contenido clínico (RN-14); cobra o reembolsa dinero |
| Administrador | Crea, desactiva y reactiva cuentas de recepcionista (SPEC-004, D-47); agrega una ausencia de doctor (ADM-10, sujeto a confirmación) | Registra pacientes o doctores; crea bloques de horario (solo recepción, REC-02) |
| Doctor, cajero, paciente | Nada aquí | Cualquier ruta de esta especificación |

- Toda ruta pasa primero por la verificación de red del hospital y luego por la del rol (D-41, RN-21, RNF-03); una petición desde fuera de la red se rechaza sin contenido. El actor siempre sale de la sesión (SPEC-009); un procedimiento vuelve a comprobar el rol del actor mediante `@id_cuenta_actor`.
- Datos del paciente: CURP (única entre pacientes, en mayúsculas, D-60), tres partes del nombre, fecha de nacimiento, género, teléfono y correo opcionales y, para un menor, el tutor (D-67). Recepción no ve contenido del expediente de salud.
- Datos del personal: nombres, CURP, número de empleado, fecha de contratación, correo de contacto y teléfono y, para un doctor, especialidad, cédula y "Atiende a menores". Técnico: sin cuenta, sin identificador, un laboratorio (una especialidad distinta de Medicina general, o Servicios generales; REC-38).
- Cliente sin cuenta: nombre, género, fecha de nacimiento y un medio de contacto (RN-66); el registro de un menor toma prestado el contacto del tutor (D-72).
- Toda corrección y todo cambio de estado registra actor, hora, campos cambiados y motivo (RN-17, RNF-08; REC-21); las bitácoras son de solo inserción.

## Comportamiento

1. **Registrar un paciente sin cuenta (REC-03).** Recepción captura los datos con la identificación del paciente a la vista. Primero se verifica la CURP y luego el resto (D-60); una CURP ya registrada se rechaza señalando el registro existente. La fila no tiene `id_cuenta_usuario`. Si la CURP pertenece a un antiguo menor vinculado, la respuesta señala ese registro en lugar de crear otro (ACC-07). Más tarde el paciente asocia una cuenta al registrarse; el procedimiento de SPEC-009/SPEC-010 la asocia a esta fila o envía a la persona a recepción, nunca una segunda fila (ACC-08; P-31 sigue abierta sobre el flujo exacto).
2. **Registrar un menor.** Recepción registra al menor (D-67) y al tutor: elegido entre los pacientes existentes, con o sin cuenta (REC-17, RN-55 relajada). Una CURP de alguien de 18 años o más no es de un menor. Un tutor activo por menor.
3. **Corregir un paciente (REC-20, REC-21, D-64).** Recepción cambia nombre, fecha de nacimiento o CURP solo con motivo; la CURP debe seguir siendo única y con formato válido. El cambio y su fila de auditoría forman una sola transacción. El teléfono y el género los edita el paciente (SPEC-010). Recepción puede leer, no cambiar, el correo de acceso (ACC-09).
4. **Desactivar y reactivar un paciente (REC-34, D-35, D-71).** La desactivación necesita motivo y se rechaza mientras el paciente tenga citas en estado 1 o 2, una solicitud de servicio `to_perform` o `arrival_registered`, o sea tutor activo. Un paciente inactivo no puede agendar ni iniciar sesión. Un paciente nunca desactiva su propia cuenta.
5. **Registrar personal.** Un doctor necesita especialidad, cédula y número de empleado; recepción fija "Atiende a menores". El identificador lo emite el procedimiento de cuentas de SPEC-004 y nunca se captura. La desactivación de un doctor se rechaza mientras tenga citas futuras en estado 1 o 2, una consulta en curso o una solicitud de cancelación pendiente (REC-35); lo aplica el procedimiento de estado de cuenta (revisión de SPEC-004), que lee las solicitudes pendientes de `solicitud_cancelacion` de SPEC-014.
6. **Registrar un técnico (D-33, D-84).** El registro no tiene cuenta ni valor de secuencia. El laboratorio es obligatorio; Medicina general se rechaza (REC-38). Cambiar el laboratorio se audita y no toca asignaciones pasadas. La desactivación se rechaza mientras el técnico tenga un servicio `arrival_registered` cuya hora no ha terminado (REC-36); un técnico inactivo nunca se asigna (RN-52).
7. **Bloques de horario (PAC-08/REC-02, D-73).** Un bloque es un turno completo (matutino de 7:00 a 14:00 o vespertino de 14:00 a 21:00), un día de la semana, un consultorio, con fecha de inicio de vigencia; un doctor puede tener ambos turnos. Al crear o cambiar se verifica que ningún otro doctor tenga el consultorio en un intervalo que se traslape (RN-13). Un cambio cierra el bloque abierto (`fecha_vigencia_fin`) e inserta el nuevo; nada se borra. Escribe un evento `schedule_changed` con motivo y no mueve citas existentes: si una cita en estado 1 o 2 quedara fuera del nuevo bloque, el cambio se rechaza señalando los folios (RN-04; la regla de ausencias frente a citas sigue siendo PRN-07, una propuesta). Los descansos siguen abiertos (P-03).
8. **Ausencias (ADM-10, sujeto a confirmación).** El administrador agrega una ausencia de doctor por días locales completos, "Desde" y "Hasta" inclusivos, con motivo opcional; no puede empezar en el pasado ni terminar antes de empezar. La disponibilidad excluye esos días. Citas existentes en el rango: PRN-07 es una propuesta, por lo que la construcción rechaza la ausencia y señala los folios solo si el propietario la acepta. Compuerta: P-02 y la etiqueta "propuesta" del lienzo.
9. **Cliente sin cuenta (D-45, D-58, D-72, REC-22).** Recepción escribe nombre o contacto; tras 3 caracteres de nombre o 4 de contacto el sistema sugiere registros existentes con la última compra; pasar el cursor no cambia nada; elegir uno lo reutiliza y actualiza su contacto si cambió; una coincidencia nunca es automática. No hay sugerencias para menores. El registro de un menor necesita el registro del tutor como cliente sin cuenta y usa su contacto (D-72). No se crea ninguna cuenta.
10. **Agendar para un paciente (REC-03, REC-44).** Recepción agenda una consulta para un paciente presente, adulto o menor, mediante el procedimiento de agenda existente con un actor recepcionista. Un paciente sin cuenta paga la línea de captura en línea (cómo funciona esto sin cuenta está abierto; véanse las preguntas abiertas). En el rechazo de RN-03 la respuesta devuelve el folio, el doctor y el inicio de la cita en conflicto para que la pantalla los muestre. Las reglas de rejilla y ventana siguen siendo las de SPEC-001; la rejilla de 30 minutos frente a los bloques fijos de R03 es la confirmación C-03 del propietario.

Los errores usan códigos estables del registro compartido (M0, desde 51011, sección 1 del plan); los textos están en español y son genéricos donde aplica RNF-11. Los mensajes de registro por CURP o correo existentes son los que D-60 acepta.

## Criterios de aceptación

- CA-01: Dado un recepcionista dentro de la red del hospital, cuando registra a un adulto con una CURP nueva, entonces el paciente existe sin cuenta y con un evento de auditoría, y un segundo registro con la misma CURP (en cualquier caja) se rechaza señalando el registro existente sin crear fila.
- CA-02: Dada una CURP que pertenece a un antiguo menor vinculado, cuando recepción la registra, entonces se rechaza con el código distinto de ACC-07 y no se crea una segunda fila.
- CA-03: Dado un paciente, cuando recepción corrige nombre, fecha de nacimiento o CURP con motivo, entonces el registro y un evento `data_corrected` (valores anterior y nuevo, motivo, actor) se confirman juntos; sin motivo, o con una CURP ya usada, nada cambia.
- CA-04: Dado un paciente con una cita en estado 2, un servicio `to_perform` o un vínculo activo de tutor, cuando recepción lo desactiva, entonces la petición se rechaza; sin nada de eso y con motivo se realiza, y el paciente ya no puede agendar.
- CA-05: Dado un recepcionista, cuando desactiva o reactiva una cuenta de recepcionista o administrador, o intenta crear un administrador o cambiar un rol, entonces se rechaza (D-35, D-47, D-71); las mismas acciones sobre un doctor, cajero o técnico se realizan con motivo.
- CA-06: Dado el administrador, cuando registra un paciente, un doctor o un bloque de horario, entonces se rechaza por su rol; dada una sesión de doctor, cajero o paciente, toda ruta de esta especificación responde prohibido.
- CA-07: Dada una petición desde fuera de la red del hospital (grupo de direcciones de VPN de acceso remoto, `X-Forwarded-For` falsificado), cuando llama a cualquier ruta de personal de esta especificación con credenciales válidas, entonces se rechaza sin contenido (RNF-03).
- CA-08: Dado el registro de un técnico con Medicina general como laboratorio, entonces se rechaza; con un laboratorio válido se realiza sin cuenta, identificador ni sesión; cambiar el laboratorio escribe `technician_laboratory_changed`.
- CA-09: Dado un técnico con un servicio `arrival_registered` cuya hora no ha terminado, cuando recepción lo desactiva, entonces se rechaza; después de que la hora termina se realiza.
- CA-10: Dado un doctor con un bloque matutino en el consultorio 104 el lunes, cuando recepción crea un bloque vespertino de otro doctor en el consultorio 104 el lunes, entonces se realiza; cuando crea un bloque matutino ahí, entonces se rechaza por traslape de consultorio (D-73).
- CA-11: Dado un cambio de bloque que dejaría una cita en estado 2 fuera del nuevo horario, entonces se rechaza señalando el folio y el bloque anterior sigue abierto; un cambio válido cierra el bloque anterior y abre el nuevo con un evento `schedule_changed`.
- CA-12: Dados dos recepcionistas que cambian a la vez el horario del mismo doctor, entonces exactamente uno tiene éxito y el otro recibe el código de ocupado o conflicto, y nunca hay dos bloques abiertos para el mismo doctor, día y turno.
- CA-13: Dada una ausencia cuyo inicio es ayer, o cuyo fin es anterior a su inicio, entonces se rechaza; una ausencia válida deja esos días completos no disponibles en la siguiente consulta de disponibilidad y se incluye el último día.
- CA-14: Dadas las sugerencias de clientes sin cuenta, cuando recepción escribe 2 caracteres de nombre, entonces no se ofrece ninguna; con 3 aparecen; elegir una con un teléfono cambiado actualiza el registro; un menor no recibe sugerencias y toma prestado el contacto del tutor.
- CA-15: Dado un recepcionista que agenda para un paciente que ya tiene una cita pendiente con ese doctor, entonces el rechazo incluye el folio, el doctor y el inicio de la cita en conflicto (REC-44, RN-03); la cita existente no cambia.
- CA-16: Dado cualquier rechazo anterior, entonces no queda ningún dato parcial y ninguna respuesta muestra contenido clínico (RN-14).

## Plan técnico y tareas

Pila de la versión académica (D-85): Node.js, TypeScript, Express y `mssql`; la base de datos SQL Server se construye primero en español en `espanol/DB/` (existen los objetos 001 a 007: `empleado`, `paciente`, `tutor`, `paciente_tutor`, `cliente_sin_cuenta`, `tecnico`, `doctor`, `bloque_horario`, `indisponibilidad_doctor`, `bitacora_evento_cuenta` y `usp_agendar_cita`, que ya acepta una cuenta de recepcionista). El servidor es `app/server`: `routes/staff.ts` tiene la verificación de red y un `requireStaffRole` provisional (pendiente hasta SPEC-009). Todo lo que sigue está planeado, no construido; esta tarea no toca `app/` ni `espanol/DB/`.

SQL planeado (nueva migración numerada después de 007; nombres en español):

- Procedimientos (todos con `SET XACT_ABORT ON`, applock donde haya concurrencia, inserción de auditoría en la misma transacción, solo `EXECUTE` para la identidad de la aplicación, D-51): `usp_registrar_paciente_recepcion`, `usp_corregir_paciente`, `usp_cambiar_estado_paciente`, `usp_registrar_empleado` (comparte la lógica de cuentas de `usp_crear_cuenta_personal` de SPEC-004), `usp_corregir_empleado`, `usp_registrar_tecnico`, `usp_cambiar_laboratorio_tecnico`, `usp_cambiar_estado_tecnico`, `usp_crear_bloque_horario`, `usp_cambiar_horario_doctor`, `usp_agregar_ausencia_doctor` (sujeto a confirmación), `usp_registrar_cliente_sin_cuenta`, y `usp_agendar_cita` ampliado para devolver el folio en conflicto.
- Vistas: `vw_pacientes_recepcion` (búsqueda; lee el correo de acceso pero ningún dato clínico), `vw_personal_recepcion`, `vw_horario_doctor`, `vw_sugerencias_cliente_sin_cuenta`.
- Cambios de esquema propuestos por el plan de alineación, cada uno con la aprobación del propietario antes de construirse: nuevo tipo de evento `data_corrected` en `bitacora_evento_cuenta` (`schedule_changed` ya existe), con motivo obligatorio para `data_corrected` y `schedule_changed` (REC-21); `tutor.id_paciente` nulo y RN-55 relajada (REC-17, P-31); `bloque_horario` ligado a un turno con un único bloque abierto por doctor, día y turno (PAC-08); la restricción CHECK de la CURP admite `[HMX]` donde ACC-05 dice `[HM]` (decisión del propietario, pregunta Q-10 del plan).
- Rutas bajo un solo prefijo de personal (el esquema único se decide en M0): pacientes, personal, técnicos, bloques de horario, sugerencias de clientes sin cuenta y agendar para un paciente; la ruta de ausencias del administrador detrás del rol administrador. Contratos en `app/shared/contract.ts` y `mocks.ts` (a cargo del propietario del proyecto).

Tareas (verificables, en orden): 1) códigos de error y base de folios y bloqueos de M0; 2) procedimientos de registro, corrección y estado de pacientes con pruebas de CA-01 a CA-04; 3) procedimientos de personal y técnicos, CA-05, CA-08, CA-09; 4) procedimientos de horario, CA-10 a CA-12; 5) procedimientos y vista de clientes sin cuenta, CA-14; 6) folio en conflicto al agendar, CA-15; 7) rutas y verificaciones de rol y red, CA-06, CA-07; 8) procedimiento de ausencias tras la respuesta del propietario, CA-13. Las pruebas van en `espanol/DB/pruebas/` más una ejecución de extremo a extremo con la identidad de la aplicación. Archivos con un solo responsable: `006_permisos.sql`, `007_datos_prueba.sql`, `contract.ts`, `mocks.ts`, `mapa-nombres.csv`.

## Verificación y resultado

No iniciada: nada está implementado, así que nada está verificado. Registrar aquí los casos ejecutados contra el servidor y la base de datos reales, separados de los simulados.

Preguntas abiertas para el propietario:

- P-02: quién puede agregar ausencias y cambiar un bloque (solo recepción según REC-02, o también el "Quitar bloque" del administrador de SPEC-017); ADM-10 sigue sujeto a confirmación hasta que se responda.
- P-03: descansos y cómo se alinean los bloques con los turnos; PRN-07 (ausencias frente a citas existentes) es una propuesta y necesita aceptación.
- P-31 y ACC-08: cómo un adulto sin cuenta registrado por recepción asocia después una cuenta; el cambio de la tabla de tutores (REC-17) y la relajación de RN-55.
- P-35 y D-72: cómo recibe un cliente sin cuenta el resultado de un servicio realizado.
- Cómo paga en línea la línea de captura un paciente sin cuenta cuando recepción agenda por él (REC-03), dado que D-04 mantiene el pago en línea.
- C-03: rejilla de 30 minutos o bloques fijos de dos horas de R03.
- La primera contraseña de una cuenta de personal nueva y cómo llega a la persona sin correo (D-76; pregunta Q-11 del plan).
- La restricción CHECK de la CURP `[HMX]` frente a ACC-05 `[HM]` (pregunta Q-10 del plan); los cambios de esquema anteriores; si las reglas de desactivación de doctores esperan a SPEC-014.

## Resultado de la construcción: registro de personas (`016_registro_personas.sql`, carril L2, 2026-12-04)

Alcance firme por orden del dueño: alta y baja de médico. Construidos y probados, pero propuestos para recorte por el dueño: la autoalta del paciente, el registro de pacientes por recepción y el de recepcionistas, cajeros y técnicos.

- **Objetos SQL:** `fn_bloqueos_baja_doctor`, `usp_crear_cuenta_personal` (interno, nunca concedido), `usp_registrar_empleado` (médico, recepcionista, cajero; el administrador solo crea cuentas de recepcionista, D-47), `usp_registrar_tecnico`, `usp_registrar_paciente_con_cuenta`, `usp_registrar_paciente_recepcion` y las vistas `vw_personal_recepcion` y `vw_pacientes_recepcion`. Cada procedimiento público tiene su gemelo `_con_referencia`. Errores 51060 a 51068 (bloque 51060–51074).
- **Objeto redefinido de 013:** `usp_cambiar_estado_cuenta_personal_con_referencia` conserva firma, resultado, permiso y guardas. La baja del médico, que 013 rechazaba siempre con 51079, ahora toma `agenda_citas` y `cita_doctor_<id>` y se rechaza con 51066 (folios en el mensaje) mientras el médico tenga citas en estado efectivo 1 o 2 (`fn_estado_efectivo_cita`, D-91). Si no, desactiva la cuenta, el empleado y el médico y revoca las sesiones. No se borra nada. La regla exacta es **PROVISIONAL** hasta que el dueño la confirme (decisión del dueño del 2026-12-04, cuyo número D se asigna al registrarla en `docs/00-context.md`).
- **Rutas** (`app/server/routes/people.ts`, tras la red del hospital, la sesión y el rol): `POST /api/staff/reception/doctors` (el servidor genera la contraseña inicial, la cifra con Argon2id y la devuelve una sola vez con `Cache-Control: no-store`; lectura PROVISIONAL de Q-11 y P-02) y `GET /api/staff/reception/staff?kind=`. La ruta existente `POST /api/staff/reception/staff/:employeeId/status` ahora responde 409 `DOCTOR_DEACTIVATION_BLOCKED`.
- **Lecturas provisionales:** Q-10 (letra de sexo de la CURP H, M o X), C-04 (nombre en tres campos), P-31 (la CURP de un adulto registrado por recepción sin cuenta se rechaza con 51063, nunca se liga ni se duplica), Q-11/P-02 (contraseña inicial generada), P-10 (la política de contraseñas queda en la aplicación).
- **Sin construir:** menores y tutores (REC-17), los datos de salud del formulario de registro, horarios (P-03), ausencias, correcciones de datos del personal, el cambio de laboratorio de un técnico.
- **Verificación (base temporal, SQL Server real):** `prueba_registro_personas.sql` 196 casos, 0 fallas; `prueba_identidad.sql` 270, 0; `prueba_agendar_cita.sql` 71, 0; `prueba_concurrencia_identidad.sql` 3 rondas, 0. Node: 88 pruebas, 0 fallas (11 nuevas en `people.test.ts`).

## Arreglos de la revisión final (2026-12-05, `025_revision_final.sql`)

- Se revocan de `rol_portal_paciente` las concesiones de `016` para las funciones que el dueño recortó: `usp_registrar_paciente_con_cuenta`, `usp_registrar_paciente_recepcion`, `usp_registrar_tecnico` y `vw_pacientes_recepcion`. Los procedimientos y la vista siguen, corren como `dbo` en las pruebas, y la aplicación conserva `usp_registrar_empleado` y `vw_personal_recepcion` (`GET /api/staff/reception/staff`). `prueba_registro_personas.sql` comprueba los permisos retirados y que llamarlos como el usuario de la aplicación da 229.
- Lista del médico: una consulta sin pagar (estado 1) sale `not_applicable`, no `not_started` (`fn_consultas_doctor`); y `GET /api/staff/doctor/consultations` también devuelve las consultas `to_close` cuyo inicio cayó en las últimas 24 horas cuando el día pedido es hoy en el desfase del hospital (`carryOverSince` en `routes/lists.ts`).
- Verificación (base temporal, `025_revision_final.sql` corrida dos veces sin error): `prueba_corte_identidad` 62, `prueba_listas_llegadas` 54, `prueba_registro_personas` 198, `prueba_administracion_lecturas` 109 casos, 0 fallas (2026-12-05, tras el arreglo de D-117 sobre el estado efectivo; las otras 11 suites también en verde); pruebas de Node 152 en verde.
