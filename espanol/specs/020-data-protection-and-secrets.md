# SPEC-020 — Protección de datos y secretos

Estado: **borrador**. Responsable: propietario del proyecto con Claude/Codex. Fecha: 2026-12-01. Parte del hito M9 (endurecimiento de seguridad, entrega final) de `plans/2026-12-01-post-entrega-plan.md`. Nada de esto está implementado, y cada mecanismo mencionado es una opción para el dueño, no una decisión.

## Necesidad y alcance

Los datos sensibles (la CURP, el contenido clínico de las consultas, las credenciales y los secretos de conexión) deben protegerse donde se almacenan y donde viven sus secretos, para que un archivo de base de datos, una copia de respaldo o un repositorio robados no los expongan. Esta especificación define qué se protege, las opciones para protegerlo, las reglas de los secretos y las comprobaciones que lo demuestran.

Dentro del alcance: opciones de cifrado en reposo para la CURP y las columnas clínicas; la postura sobre los datos de pago; la política de secretos para los archivos `.env` y las contraseñas de la base de datos; la rotación de la contraseña `sa` de desarrollo expuesta el 2026-11-30; la división del rol único de base de datos `rol_portal_paciente` en roles por perfil (pregunta abierta Q-6 del plan); la política de contraseñas de los inicios de sesión de la base de datos; la protección de los respaldos. Fuera del alcance: sesiones, inicio de sesión y hash de contraseñas (SPEC-009); TLS, cabeceras y límites de tasa (SPEC-019); el escaneo de cierre y las pruebas negativas (SPEC-021); un servicio de gestión de llaves de producción o el diseño de red (abierto, P-10); la integración real de pagos (P-01).

## Referencias

- Requisitos: RNF-06 (transporte protegido, sin contraseñas en texto claro, respuestas coherentes con los permisos), RNF-04, RNF-08 (bitácoras de solo inserción), RNF-09 (respaldo y restauración), RF-01.
- Reglas: RN-12 (los doctores no editan su CURP), RN-14 (recepción no ve recetas ni expedientes médicos), RN-17 (las bitácoras solo se leen e insertan), RN-54 (el registro de adultos guarda la CURP).
- Decisiones: D-38 (pagos simulados, sin proveedor real), D-51 (SQL primero, identidades con `EXECUTE`/`SELECT`), D-85 (pila y host de la base de datos), D-86 (los lienzos prevalecen), D-76 (el sistema no envía correo). Preguntas abiertas: P-01 (proveedor de pagos de producción), P-10 (diseño y proveedor de la red de producción, custodia de llaves), Q-6 y Q-10 de `plans/2026-12-01-post-entrega-plan.md` (división de roles; la restricción CHECK de la CURP acepta `[HMX]` donde ACC-05 dice `[HM]`). Propuestas, no decisiones: los puntos de cifrado y endurecimiento de `docs/09-roadmap.md` (sección «Deferred to the final submission») y de `docs/13-architecture-proposal.md`.
- Especificaciones relacionadas: SPEC-009 (almacenamiento del hash y procedimientos de credenciales), SPEC-019, SPEC-021, SPEC-002 (el contenido de la consulta).
- Pantallas: ninguna; este trabajo no agrega pantallas.
- Datos: `paciente.curp`, `empleado.curp`, `receta` (`hallazgos`, `diagnostico`), `partida_receta`, `resultado_servicio`, `cuenta_usuario.hash_contrasena` y los inicios de sesión de `espanol/DB/006_permisos.sql`.

## Actores, permisos y datos

- **Dueño del proyecto:** elige la opción de cifrado, es responsable de cada secreto real, realiza las rotaciones de contraseña y decide la división de roles. Claude y Codex nunca leen, imprimen ni guardan una contraseña, llave o token reales (véase «Política de secretos» más abajo).
- **Identidad de la aplicación (`app_hospital`):** tiene `EXECUTE` y `SELECT` solo sobre los objetos listados, y nunca lee un hash ni una columna descifrada fuera del procedimiento que lo necesita (D-51).
- **Administrador de la base de datos y operador de respaldos:** custodian llaves y certificados; separados de la identidad de la aplicación.
- **Personal y pacientes:** nunca ven nada de esto; lo que cada rol ve no cambia (RN-14: recepción no lee recetas ni resultados).
- **Inventario de datos sensibles:** CURP (`paciente`, `empleado`); contenido clínico (`receta.hallazgos`, `receta.diagnostico`, `partida_receta.instrucciones`, `resultado_servicio`); credenciales (`cuenta_usuario.hash_contrasena`, solo el hash según RNF-06); datos de salud autorreportados. Datos de pago: nunca se guarda número de tarjeta, código de seguridad ni número de cuenta (D-38).
- **No se expone:** secretos, cadenas de conexión, hashes ni material de llaves en ninguna respuesta, bitácora, error, registro de auditoría o commit.

## Comportamiento

1. **Cifrado en reposo (opciones para el dueño).** Opción A, Cifrado de Datos Transparente (TDE): toda la base de datos, su bitácora y sus respaldos se cifran con una llave de base de datos protegida por un certificado; requiere SQL Server Standard 2019 o posterior, o Enterprise, y no está en Express, así que depende de la edición del servidor del presentador (D-85). Opción B, Always Encrypted en columnas elegidas: protege la CURP y las columnas clínicas incluso frente al administrador de la base de datos, pero el texto cifrado no puede verificarse con la expresión de la restricción CHECK de la CURP (ACC-05), ni con `fn_titulo_personal` (que lee la letra del sexo en SQL), ni con el índice único filtrado, salvo con cifrado determinista, y requiere acceso a la llave del lado del cliente; choca con las verificaciones SQL primero de D-51 y con las reglas de los lienzos. Opción C, sin cifrado en reposo en la versión académica, registrando el riesgo. Claude no elige una.
2. **Gestión de llaves.** Sea cual sea la opción, el certificado o la llave se respalda fuera de la base de datos y fuera del repositorio, y se demuestra una restauración en otro servidor (RNF-09). Perder la llave vuelve irrecuperables los datos; esto se advierte antes de activar nada.
3. **Respaldos.** Los respaldos de una base de datos con datos sensibles se guardan fuera del repositorio, están cifrados (respaldos con TDE o `BACKUP ... WITH ENCRYPTION`) y en la demostración solo se restauran con datos de prueba (RNF-09).
4. **Datos de pago.** Mientras los pagos sean simulados (D-38), el sistema guarda solo la referencia de pago ficticia y el estado simulado. La tokenización o delegación es una tarea solo si un proveedor real sustituye la simulación (P-01), y entonces se especifica con ese proveedor.
5. **Política de secretos.** Los valores reales viven solo en archivos fuera del repositorio (`app/.env` está ignorado por `app/.gitignore`; la contraseña `sa` de Docker está en un archivo privado en el directorio personal del dueño). Los archivos versionados contienen solo marcadores (`app/.env.example` con `DB_PASSWORD` vacío; `006_permisos.sql` genera una contraseña aleatoria y no contiene ninguna real). Un secreto que aparece en un chat, una salida de terminal, una bitácora o un commit se considera expuesto y se rota.
6. **Rotación de la contraseña `sa` de desarrollo.** La contraseña del inicio de sesión `sa` del contenedor local quedó expuesta por la salida de una herramienta el 2026-11-30 (solo contenedor local). El dueño la cambia con `ALTER LOGIN sa WITH PASSWORD = ...` (o recrea el contenedor), actualiza el archivo privado y confirma que el valor anterior ya no conecta. Lo mismo aplica a `app_hospital` cada vez que su contraseña se muestre. Claude no lee el archivo privado ni realiza la rotación.
7. **Inicios de sesión y política.** `006_permisos.sql` crea `app_hospital` con `CHECK_POLICY = OFF` para la demostración. Opciones para el propietario en la versión final: `ON` (o una excepción explícita registrada) y una identidad de ejecución separada de una identidad de migración que el servidor en marcha nunca usa; en cualquier caso la aplicación se conecta con el menor privilegio que funcione.
8. **División de roles (Q-6, abierta).** Hoy todas las vistas y procedimientos se otorgan a un solo rol, `rol_portal_paciente`, incluidas las vistas del personal. Opciones para el dueño: conservar un rol en la versión académica, o crear un rol de base de datos por perfil (paciente, doctor, recepción, caja, administrador) con `EXECUTE`/`SELECT` solo sobre lo que ese perfil necesita. Los nombres y la agrupación de los roles son decisión del dueño. La división nunca reemplaza la verificación de rol del lado del servidor (RNF-04) ni la verificación de red del hospital (D-41).
9. **Columna del hash.** La identidad de la aplicación no debe leer `hash_contrasena` por una tabla o vista; solo el procedimiento de credenciales lo devuelve (SPEC-009). Opción para el propietario: un `DENY SELECT` sobre esa columna.
10. **Errores y bitácoras.** Los fallos de llaves, certificados o credenciales devuelven un error genérico al cliente; el detalle va solo a la bitácora del servidor sin valores secretos (RNF-06).

## Criterios de aceptación

- CA-01: Dado el repositorio en el commit de la entrega final, cuando se ejecuta un escaneo de secretos sobre los archivos versionados y el historial, entonces no encuentra contraseña, llave, token ni cadena de conexión reales; `app/.env` y los archivos privados de contraseñas no están versionados (RNF-06).
- CA-02: Dada la contraseña `sa` de desarrollo anterior, cuando se usa para conectar tras la rotación, entonces el inicio de sesión es rechazado; la contraseña nueva conecta y existe solo en un archivo fuera del repositorio.
- CA-03: Dados `app/.env.example` y `006_permisos.sql`, cuando se leen, entonces `DB_PASSWORD` está vacío y no aparece ninguna contraseña real de inicio de sesión.
- CA-04: Dada la opción de cifrado en reposo elegida por el dueño, cuando los archivos de la base de datos o un respaldo se leen fuera de SQL Server, entonces la CURP y el texto clínico no son legibles (TDE: archivos y respaldos; Always Encrypted: las columnas); si no se eligió ninguna opción, el riesgo queda registrado en la sección de verificación.
- CA-05: Dado un respaldo hecho con la protección elegida, cuando se restaura en otro servidor con el certificado o la llave guardados, entonces los datos se leen correctamente; sin la llave, la restauración falla (RNF-09).
- CA-06: Dado que se hubiera elegido Always Encrypted, cuando se inserta o busca una CURP, entonces el formato de la CURP y la unicidad de la CURP de pacientes y empleados se siguen cumpliendo o se documenta un reemplazo explícito; si no es posible, la opción se rechaza para esa columna.
- CA-07: Dada la identidad de la aplicación, cuando ejecuta `SELECT` sobre `cuenta_usuario`, `receta` o cualquier tabla, entonces la base de datos devuelve un error de permiso (error 229); cuando lee `hash_contrasena` por cualquier vista, entonces se le niega; y `IS_MEMBER('db_owner')` e `IS_SRVROLEMEMBER('sysadmin')` devuelven ambos 0.
- CA-08: Dada una sesión de recepcionista, cuando solicita una receta, un diagnóstico o un resultado de servicio por cualquier ruta, entonces se rechaza tras la verificación de red y no se devuelve texto clínico (RN-14).
- CA-09: Dada la división de roles elegida por el dueño, cuando la identidad de cada perfil llama a un procedimiento de otro perfil, entonces la base de datos lo niega; y la actualización o el borrado de cualquier bitácora de auditoría se niega a todos los roles (RN-17).
- CA-10: Dado un fallo causado por una llave, certificado o contraseña de inicio de sesión incorrectos, cuando el servidor responde, entonces la respuesta no contiene cadena de conexión, contraseña, nombre de llave ni traza de pila.
- CA-11: Dada la simulación de pagos, cuando se registra un pago, entonces no se guarda número de tarjeta, código de seguridad ni número de cuenta en ninguna columna ni bitácora (D-38).
- CA-12: Dado que `CHECK_POLICY` está activo en un inicio de sesión de la base de datos, cuando se fija una contraseña nueva demasiado débil, entonces SQL Server rechaza el cambio; si el dueño la mantiene desactivada para la demostración, la excepción se escribe en la sección de verificación.

## Plan técnico y tareas

Pila: Node.js, TypeScript, Express y `mssql` sobre SQL Server (D-85). Objetos existentes: `espanol/DB/001`–`007` (tablas con `curp`, `receta`, `resultado_servicio`; `006_permisos.sql` con el inicio de sesión `app_hospital`, el rol `rol_portal_paciente` y los `DENY UPDATE, DELETE` sobre bitácoras), `app/server/config.ts` y `db.ts` (conexión con `encrypt: true`; `DB_TRUST_SERVER_CERTIFICATE`), `app/.env.example`, `app/.gitignore` y la advertencia `checkPrivileges` al arrancar. Todo lo siguiente es planeado y requiere antes las respuestas del dueño; esta especificación no toca `app/` ni `espanol/DB/`.

- **Migraciones (nombres en español, planeadas):** un script numerado nuevo posterior a `007` para la opción de cifrado elegida (para TDE: llave maestra de la base de datos, certificado, `CREATE DATABASE ENCRYPTION KEY`, `ALTER DATABASE ... SET ENCRYPTION ON`; para Always Encrypted: llave maestra de columna, llave de cifrado de columna, cambios de columnas); una revisión de `006_permisos.sql` para la división de roles, `CHECK_POLICY`, la identidad de migración y el `DENY SELECT` sobre la columna del hash. Cada una con guardas para poder repetirse y sin secretos reales.
- **Procedimientos y vistas:** ningún procedimiento de negocio nuevo. Si la CURP se cifra de forma determinista, se revisan los procedimientos que buscan por CURP (los de SPEC-010 y SPEC-011) y `fn_titulo_personal`.
- **Servidor:** los secretos solo en variables de entorno; una verificación al arrancar que rechace un `DB_PASSWORD` vacío cuando `USE_MOCKS=false`; el ajuste de producción `DB_TRUST_SERVER_CERTIFICATE=false` documentado (compartido con SPEC-019); respuestas de error sin detalle secreto.
- **Documentos y procedimientos:** una guía breve de secretos y rotación, una guía de respaldo y restauración de llaves (RNF-09) y actualizaciones de `docs/07-data-model.md` si cambia una columna; cada una con su espejo en español, `trace_check.py` y los scripts del diccionario cuando este cambie.
- **Tareas:** (1) el dueño elige la opción de cifrado y la división de roles; (2) el dueño rota las contraseñas de `sa` y `app_hospital`; (3) migraciones y permisos; (4) escaneo de secretos, verificación de privilegios y demostración de restauración; (5) registrar los resultados en esta especificación y entregar la evidencia a SPEC-021.

## Verificación y resultado

No ejecutada. Previsto: las consultas de privilegios de `006_permisos.sql`, un escaneo de secretos del árbol y del historial, un respaldo y restauración con la llave guardada en un segundo servidor, una lectura de los archivos fuera de SQL Server y pruebas de permiso denegado por rol. Nada está implementado ni verificado; el cifrado en reposo, la división de roles y la rotación solo están documentados.

### Preguntas abiertas (dueño)

- Cifrado en reposo: ninguno, TDE o Always Encrypted para la CURP y las columnas clínicas; qué edición y versión de SQL Server ejecuta el host del presentador (TDE no está en Express); quién custodia el certificado y dónde vive su respaldo (P-10).
- División de roles (Q-6): un rol o uno por perfil, y los nombres.
- `CHECK_POLICY` en los inicios de sesión de la aplicación y de migración, y una identidad de migración separada.
- Q-10: la restricción CHECK de la CURP acepta `[HMX]` en la posición 11 mientras la lectura del lienzo ACC-05 dice `[HM]`; relevante si la CURP se cifra o se revalida.
- Si los respaldos se exigen en la demostración (RNF-09: frecuencia, RPO y RTO siguen sin definir).
- La disponibilidad de Claude Security para el escaneo de cierre se confirma en SPEC-021, no aquí.
