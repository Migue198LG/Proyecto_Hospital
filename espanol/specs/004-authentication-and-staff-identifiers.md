# SPEC-004 — Autenticación e identificadores institucionales del personal

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-10-18. Documenta el comportamiento de inicio de sesión y el alta de cuentas de personal decididos en D-27, con la gestión de cuentas de cajero por recepción decidida en D-28 (2026-10-18); nada de esto está implementado ni probado en seguridad.

## Necesidad y alcance

Toda persona que usa el sistema debe iniciar sesión con el identificador que corresponde a su rol: los pacientes con su correo electrónico registrado, y doctores, administradores, recepcionistas y cajeros con un identificador institucional generado por el sistema. Los identificadores del personal se emiten al crear la cuenta, son únicos e inmutables, sobreviven a la desactivación y nunca reemplazan la llave interna de la cuenta. Los resultados observables son un inicio de sesión exitoso que lleva a la navegación del rol, un inicio de sesión rechazado con un mensaje genérico, una cuenta de personal cuyo identificador se generó automáticamente y un rastro de bitácora de solo inserción de los eventos de cuenta.

En alcance: la pantalla de inicio de sesión (UI-C01), validación de formato y normalización, verificación de credenciales, estado de la cuenta, verificaciones de VPN y rol, alta de cuentas de personal con emisión del identificador (UI-R04, UI-A02), desactivación y reactivación, cambios de especialidad del doctor y los eventos de bitácora. Fuera de alcance: recuperación de contraseña, gestión de sesiones y cierre de sesión (P-10), cuentas con varios roles (P-02) y la elección de la tecnología de hash o de VPN.

## Referencias

- Fuente: `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, p. 1 (módulo de login) y p. 3 (doctores dados de alta por recepción).
- Requerimientos: RF-01, RF-02, RF-03; RNF-03, RNF-04, RNF-06, RNF-08, RNF-11.
- Reglas: RN-11, RN-12, RN-13, RN-15, RN-17, RN-20, RN-21, RN-40, RN-41, RN-42, RN-43, RN-44; los formatos y códigos de especialidad de la sección "Identificadores de inicio de sesión del personal" de `docs/03-business-rules.md`.
- Decisiones: D-01, D-03, D-09, D-27, D-28; pendientes: P-02 (varios roles), P-09 (campos de identidad restantes), P-10 (sesiones, limitación, política de VPN).
- Pantallas: UI-C01, UI-C02, UI-C03, UI-D05, UI-R04, UI-A02.
- Datos: `role`, `user_account`, `employee`, `doctor`, `specialty`, `account_event_log` y la sección 7 de `docs/07-data-model.md` (secuencias).

## Actores, permisos y datos

- **Paciente (público):** inicia sesión con el correo registrado y la contraseña; nunca tiene identificador institucional.
- **Doctor, administrador, recepcionista, cajero (red privada según RN-21; alcance no clínico del doctor P-10):** inician sesión con el identificador institucional y la contraseña; el identificador se ve de solo lectura en su perfil.
- **Recepcionista que da de alta personal:** crea cuentas de doctor, recepcionista y cajero (RN-11/RN-15; D-28); el sistema emite el identificador y lo muestra; nadie lo captura ni lo edita. Consulta cuentas de cajero y las desactiva con un motivo (D-28). Nunca crea, desactiva ni reactiva una cuenta de administrador, nunca reactiva ninguna cuenta y nunca cambia un rol.
- **Administrador:** da de alta personal, incluidos cajeros y administradores; desactiva y reactiva cuentas, incluidas las cuentas de cajero (D-28); cambia roles o la especialidad actual de un doctor; cada acción se audita.
- **Sistema:** asigna números de secuencia, construye el identificador, valida formato, prefijo del rol y código de especialidad, escribe los eventos de bitácora y responde a los intentos fallidos con mensajes genéricos.
- **Datos que no se exponen:** si una cuenta existe (más allá de lo que el usuario capturó), especialidad, permisos y cualquier dato médico en las respuestas de inicio de sesión; contraseñas en ningún lugar (solo hash, RNF-06).

## Comportamiento

1. **Pantalla de inicio de sesión.** Dos accesos: "Acceso de pacientes" con "Correo electrónico", y "Acceso de personal" con "Identificador institucional" y una ayuda de formato. Ambos piden contraseña.
2. **Validación de formato antes de la búsqueda.** La entrada del paciente debe ser un correo sintácticamente válido, normalizado (sin espacios, en minúsculas). La entrada del personal se recorta y se normaliza a mayúsculas y debe coincidir con uno de los cuatro patrones; de lo contrario la pantalla muestra "formato inválido" sin consultar la base de datos.
3. **Verificación de credenciales.** El servidor busca la cuenta por `login_email` o `institutional_login_id`, verifica el hash de la contraseña y, solo si coincide, evalúa el estado de la cuenta, el requisito de red del rol y la autorización del rol para el área solicitada. Un identificador válido con contraseña incorrecta recibe el mismo mensaje genérico que un identificador desconocido.
4. **Resultados.** El éxito lleva a la navegación del rol y escribe un evento `login_succeeded`. La falla escribe un evento `login_failed` con la llave interna cuando una cuenta coincidió, o con el valor capturado normalizado cuando ninguna lo hizo, y muestra uno de: falla genérica, cuenta inactiva, rol no autorizado o acceso por VPN requerido; los tres últimos solo después de verificar la credencial.
5. **Alta de cuentas de personal.** Quien registra captura los datos del empleado, el rol y, para doctores, la especialidad principal. En una sola transacción el sistema inserta la cuenta, toma el siguiente valor de la secuencia del rol, construye el identificador (`DOC-<código>-<00000>`, `ADM-<00000>`, `REC-<00000>`, `CAJ-<00000>`), lo guarda con su instante de emisión, guarda la especialidad de emisión en la fila del doctor y escribe los eventos `account_created` e `identifier_issued`. Una especialidad sin código o inactiva, o un prefijo que no coincide con el rol, aborta toda la transacción.
6. **Inmutabilidad.** Ninguna pantalla ofrece editar el identificador; una actualización directa la rechaza la base de datos y se registra como `identifier_change_rejected`.
7. **Desactivación y reactivación.** La desactivación marca la cuenta inactiva, mantiene el identificador reservado, revoca sesiones y escribe `deactivated` con motivo; la reactivación la vuelve a activar con el mismo identificador y escribe `reactivated`. Los números nunca se liberan y las cuentas nunca se eliminan, por lo que un cajero referido por ventas, incidencias o registros de bitácora conserva todas sus referencias. El servidor verifica al actor antes de cualquier cambio: un administrador puede desactivar o reactivar cualquier cuenta; una recepcionista puede desactivar solo una cuenta cuyo rol sea cajero y no puede reactivar ninguna (D-28); cualquier otro intento se rechaza y nada cambia.
8. **Autoridad de alta.** El servidor verifica el rol de quien registra frente al rol que se crea: una recepcionista puede crear cuentas de doctor, recepcionista y cajero; un administrador puede crear cualquier cuenta de personal; una solicitud de recepción para una cuenta de administrador se rechaza antes de tomar cualquier valor de secuencia.
9. **Cambios de rol y de especialidad.** Un cambio de rol se audita y no vuelve a emitir el identificador (el prefijo documenta entonces el rol al emitir; el rol autoritativo es `role_id`). Un cambio de especialidad del doctor actualiza `doctor.specialty_id`, deja intactos `identifier_specialty_id` y el identificador, y escribe `specialty_changed` con valores anterior y nuevo; los registros históricos y los eventos de bitácora nunca se reescriben.
10. **Concurrencia.** Dos altas en el mismo instante obtienen números distintos porque la secuencia es atómica; el índice único filtrado es la última barrera.

## Criterios de aceptación

- CA-01: Dado un paciente con correo registrado, cuando envía ese correo y la contraseña correcta, entonces inicia sesión y llega a la navegación del paciente.
- CA-02: Dado un doctor cuyo identificador es `DOC-CAR-00027`, cuando lo envía con la contraseña correcta mediante la VPN de la red del hospital, entonces inicia sesión y llega a la navegación del doctor.
- CA-03: Dado un administrador con `ADM-00003`, cuando lo envía con la contraseña correcta mediante la VPN, entonces inicia sesión.
- CA-04: Dada una recepcionista con `REC-00018`, cuando lo envía con la contraseña correcta mediante la VPN, entonces inicia sesión.
- CA-05: Dado un cajero con `CAJ-00007`, cuando lo envía con la contraseña correcta mediante la VPN, entonces inicia sesión.
- CA-06: Dada una entrada del personal capturada en minúsculas como `doc-car-00027`, cuando se envía, entonces se normaliza a mayúsculas antes de comparar y se trata como el identificador canónico.
- CA-07: Dada una entrada con prefijo inválido como `XYZ-00001`, cuando se envía, entonces se rechaza como formato inválido antes de cualquier búsqueda de cuenta.
- CA-08: Dada un alta de personal para un doctor cuya especialidad no tiene código institucional o cuyo código no está en el catálogo, cuando se crea la cuenta, entonces la transacción se rechaza y no existe cuenta ni identificador.
- CA-09: Dada una entrada cuya secuencia tiene menos o más de cinco dígitos, cuando se envía, entonces se rechaza como formato inválido.
- CA-10: Dada una cuenta existente con cierto identificador, cuando cualquier proceso intenta guardar el mismo identificador en otra cuenta, entonces la base de datos lo rechaza y ninguna segunda cuenta lo tiene.
- CA-11: Dada una cuenta de personal desactivada, cuando se crea una cuenta de personal nueva, entonces recibe un número nuevo y el identificador desactivado nunca se asigna a la nueva persona.
- CA-12: Dada una cuenta desactivada, cuando un administrador la reactiva, entonces la cuenta vuelve a iniciar sesión con el mismo identificador y existe un evento `reactivated`.
- CA-13: Dado un doctor cuyo identificador es `DOC-CAR-00027`, cuando su especialidad actual cambia a pediatría, entonces el identificador e `identifier_specialty_id` no cambian, `specialty_id` es pediatría, existe un evento `specialty_changed` y las filas anteriores de bitácora quedan intactas.
- CA-14: Dado un identificador válido, cuando se envía con una contraseña incorrecta o vacía, entonces el acceso se niega con el mensaje genérico y no se llega a ninguna navegación.
- CA-15: Dados un identificador y una contraseña válidos desde fuera de la red del hospital, cuando se solicitan funciones de cajero, recepcionista, administrador o las funciones clínicas del doctor, entonces el acceso se niega como VPN requerida, y un usuario con sesión que solicita un área fuera de su rol es rechazado por el servidor.
- CA-16: Dada cualquier fila de bitácora escrita por este flujo, entonces hace referencia a la cuenta por `user_account_id` y nunca guarda el identificador como llave.
- CA-17: Dada una cuenta de paciente, entonces `institutional_login_id` es nulo y ningún proceso le asigna uno.
- CA-18: Dadas dos altas de personal iniciadas de forma concurrente, cuando ambas confirman, entonces tienen dos identificadores distintos y no existe ningún duplicado.
- CA-19: Dada una recepcionista con sesión iniciada en la red del hospital, cuando registra un cajero, entonces la cuenta se crea con un identificador `CAJ-` emitido por el sistema y mostrado de solo lectura, y los eventos `account_created` e `identifier_issued` refieren la llave interna de la cuenta de la recepcionista como actor.
- CA-20: Dado un cajero activo con ventas registradas, cuando una recepcionista desactiva la cuenta con un motivo, entonces la cuenta queda inactiva, el cajero ya no puede iniciar sesión, el identificador permanece reservado, las ventas siguen refiriendo la cuenta y existe un evento `deactivated` con la recepcionista como actor y el motivo.
- CA-21: Dada una recepcionista, cuando intenta crear una cuenta de administrador, desactivar a un administrador, reactivar cualquier cuenta o cambiar el rol de cualquier cuenta (incluido promover a un cajero, recepcionista, doctor o paciente a administrador), entonces el servidor rechaza la solicitud y no cambia ninguna cuenta, identificador ni rol.
- CA-22: Dada una recepcionista, cuando intenta desactivar una cuenta de doctor o de recepcionista, entonces el servidor lo rechaza; solo las cuentas de cajero están dentro del permiso de desactivación de recepción.
- CA-23: Dada una recepcionista que gestiona cuentas de cajero, cuando abre la pantalla de personal, entonces ve solo datos del empleado, identificador institucional y estado, y ninguna venta, ticket, pago de consulta, reembolso, receta, historial médico ni diagnóstico.
- CA-24: Dado un cajero desactivado, cuando un administrador reactiva la cuenta, entonces vuelve a iniciar sesión con el mismo identificador y existe un evento `reactivated` con el administrador como actor.
- CA-25: Dada cualquier cuenta referida por una venta o un registro de bitácora, cuando cualquier rol solicita su eliminación física, entonces no existe ninguna vía de eliminación y la cuenta solo puede desactivarse.

## Plan técnico y tareas

Pendiente hasta que el stack sea una decisión registrada. Elementos conocidos: el procedimiento de alta de cuentas, que verifica el rol de quien registra frente al rol que se crea (D-28), con las secuencias por rol de la sección 7 del modelo de datos; el `CHECK`, el índice único filtrado y el trigger que rechaza actualizaciones sobre `user_account.institutional_login_id`; un procedimiento de inicio de sesión que normaliza la entrada, verifica el hash y escribe el evento; procedimientos de desactivación, reactivación, cambio de rol y cambio de especialidad que escriben sus eventos en la misma transacción.

## Verificación y resultado

No verificada: no existe implementación ni prueba de seguridad. Pendientes antes de implementar: P-02 (varios roles), P-09 (campos de identidad restantes), P-10 (sesiones, limitación, política de VPN) y el algoritmo de hash de RNF-06.
