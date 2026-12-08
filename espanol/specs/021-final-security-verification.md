# SPEC-021 — Verificación final de seguridad

Estado: borrador. Responsable: propietario del proyecto (identidad y seguridad, según `plans/2026-12-01-post-entrega-plan.md`, sección 4). Fecha: 2026-12-01. Nada de esto está construido ni verificado; esta especificación define la compuerta de cierre (módulo M9) que se ejecuta después de SPEC-009, SPEC-019 y SPEC-020 y después de los módulos de producto de las fases 1 a 9 del plan.

## Necesidad y alcance

`docs/09-roadmap.md` («Deferred to the final submission») convierte el trabajo de seguridad en tareas pendientes. Esta especificación lo vuelve una lista verificable: una compuerta de aprobación que la entrega final no puede pasar hasta que cada criterio siguiente se cumpla o quede registrado como una desviación que el dueño aceptó. No construye nada nuevo en el producto; verifica lo que construyen las demás especificaciones.

Dentro del alcance:

- Un escaneo completo del repositorio con Claude Security y la clasificación de sus hallazgos.
- Una auditoría de dependencias de `app/` (`npm audit`) y un escaneo de secretos de los archivos versionados y del historial.
- Volver a ejecutar las pruebas de red del hospital y de autorización en todas las rutas de personal y de pacientes.
- Verificaciones de mínimo privilegio de los inicios de sesión de la aplicación (D-51), incluida la consulta `checkPrivileges`.
- Pruebas negativas que demuestran los criterios de SPEC-009, SPEC-019 y SPEC-020 (identificador de paciente enviado por quien llama, personal fuera de la red, sesión robada o revocada, cuenta desactivada).
- Los criterios de aprobación y el registro del resultado.

Fuera del alcance: construir los controles mismos (SPEC-009, SPEC-019, SPEC-020), una prueba de penetración de terceros, un proveedor de pagos real (P-01; D-38) y cualquier elección que el dueño no haya hecho (véase «Preguntas abiertas»). Pasar esta compuerta demuestra que las verificaciones se ejecutaron y no dejaron nada abierto; no demuestra que el sistema sea seguro.

## Referencias

- Requerimientos: RNF-03, RNF-04, RNF-06, RNF-08, RNF-09, RNF-11.
- Reglas: RN-17, RN-21, RN-40, RN-44.
- Decisiones: D-03, D-09, D-27, D-35, D-38, D-41, D-47, D-51, D-64, D-65, D-85, D-86. Abiertas: P-01, P-10 (sesiones, limitación de intentos, algoritmo de hash, diseño de red de producción); P-08 y P-12 no bloquean esta compuerta.
- Especificaciones relacionadas: SPEC-004, SPEC-009 (sesiones e inicio de sesión), SPEC-019 (transporte y endurecimiento HTTP), SPEC-020 (protección de datos y secretos).
- Pantallas: UI-C01, UI-C03, UI-P05, UI-D05, UI-A02 (los estados de inicio de sesión, pérdida de red y sesión vencida).
- Planes: `plans/2026-12-01-post-entrega-plan.md` (M9, fase 10); `plans/2026-11-30-artifact-alignment.md` (ACC-12, MED-20, PAC-37, ADM-16).
- Datos: `espanol/DB/006_permisos.sql`, `espanol/DB/pruebas/`, `bitacora_evento_cuenta`.

## Actores, permisos y datos

- **Dueño del proyecto:** ejecuta la compuerta, decide cada resultado de la clasificación y aprueba. Las tareas operativas que exponen secretos (rotar la contraseña `sa` de desarrollo, el certificado del host final) son del dueño; Claude nunca lee ni imprime el archivo de secretos que se guarda fuera del repositorio.
- **Colaboradores y sus agentes:** corrigen los hallazgos en los archivos que poseen (un responsable por archivo, `AGENTS.md`); nunca cierran un hallazgo sin la clasificación del dueño.
- **Revisores:** una revisión independiente del diff de cada corrección; una revisión no aprueba nada en nombre del equipo.
- **Datos:** el escaneo se ejecuta sobre el repositorio; su informe y su directorio de ejecución quedan fuera del repositorio salvo que el dueño pida otra cosa, y no contienen valores secretos. Las cuentas y contraseñas de prueba salen de los archivos semilla (`007_datos_prueba.sql`) o se generan para la ejecución de pruebas, y nunca se escriben en esta especificación. Las pruebas negativas que necesitan un rol de personal desde fuera de la red del hospital se ejecutan solo contra un host local o de pruebas.
- **Restricción de red del hospital:** las pruebas la ejercen en cada ruta de `/api/staff` de los cuatro roles del personal, la del médico incluida, sin excepción por rol (D-41, D-122); comprueban también que un identificador de personal desde fuera se rechaza al iniciar sesión antes de la llave de candado, el límite de intentos, la credencial y la verificación de la contraseña, con una sola respuesta para toda cuenta (D-134), y que una sesión de personal usada desde fuera no se renueva ni se revoca, responde 403 `OUTSIDE_HOSPITAL_NETWORK` en una ruta que necesita sesión y la ignora una ruta que no la necesita.

## Comportamiento

Precondiciones: SPEC-009, SPEC-019 y SPEC-020 están implementadas y sus propios criterios pasan; la aplicación corre contra un host SQL Server 2019 o posterior como `app_hospital` (D-85).

1. **Congelar e inventariar.** Fijar el commit bajo prueba. Listar cada ruta de `app/server/routes` con sus guardas requeridas (red, sesión, rol) en una tabla que se conserva con el resultado; una ruta sin fila hace fallar la compuerta.
2. **Escaneo con Claude Security.** Ejecutar el escaneo completo del repositorio (`/claude-security`, «Scan codebase») tras confirmar con el dueño la disponibilidad, el plan y el costo; el escaneo no aplica ningún parche, cada parche va en su propio pull request revisado. Si no está disponible, ejecutar `/security-review` y `/code-review` y registrar que el escaneo no se ejecutó.
3. **Clasificación.** Cada hallazgo recibe un resultado con su razón: corregido (commit y prueba), riesgo aceptado (nombre del dueño y fecha), falso positivo (evidencia) o diferido a una propuesta (P-* o PRN-*). Los hallazgos que contradicen una decisión confirmada se reportan al dueño, no se aplican.
4. **Auditoría de dependencias y secretos.** Ejecutar `npm audit` para las dependencias de producción; una vulnerabilidad alta o crítica sin excepción aceptada hace fallar la compuerta. Ejecutar un escaneo de secretos sobre los archivos versionados y el historial; cualquier secreto real hace fallar la compuerta y debe rotarse, no solo retirarse.
5. **Repetición de autorización.** Ejecutar las pruebas negativas de «Criterios de aceptación» contra el servidor en marcha y después volver a ejecutar las pruebas existentes de `espanol/DB/pruebas/` con la identidad de la aplicación.
6. **Verificación de mínimo privilegio.** Sobre la base de datos final, listar los permisos efectivos de cada inicio de sesión y rol de base de datos de la aplicación.
7. **Aprobación.** Llenar «Verificación y resultado» con el commit, la fecha, la evidencia de cada criterio y la lista de desviaciones aceptadas; el dueño decide si la compuerta se pasa.

Límites: la compuerta se repite completa cuando cambia después del paso 1 cualquier archivo que afecte la seguridad (rutas, middleware, `006_permisos.sql`, procedimientos de sesión, dependencias); un cambio solo de documentación no la repite.

## Criterios de aceptación

- CA-01: Dado el commit bajo prueba, cuando se compara el inventario de rutas con las rutas registradas de Express, entonces cada ruta aparece con sus guardas y ninguna falta.
- CA-02: Dado que el escaneo terminó, cuando se clasifican sus hallazgos, entonces cada hallazgo tiene un resultado, y ninguno calificado alto o crítico queda abierto sin un registro de riesgo aceptado por el dueño.
- CA-03: Dado `npm audit` para las dependencias de producción, cuando se ejecuta, entonces no queda ninguna vulnerabilidad alta o crítica sin una excepción aceptada por el dueño y registrada con su razón.
- CA-04: Dados los archivos versionados y el historial, cuando se ejecuta el escaneo de secretos, entonces no encuentra ninguna contraseña, clave ni token, y el dueño ya rotó la contraseña `sa` de desarrollo (el dueño lo confirma; el valor nunca se registra).
- CA-05: Dado un paciente con sesión iniciada, cuando solicita las citas de otro paciente o agenda con el identificador de otro paciente (que no sea un menor vinculado), entonces el servidor lo rechaza y no devuelve datos del otro paciente (RNF-04).
- CA-06: Dada una solicitud a cualquier ruta de recepción, caja o administración desde fuera de la red del hospital, cuando lleva una sesión válida, entonces se rechaza antes de cualquier verificación de rol o de datos (D-41); lo mismo ocurre con las funciones clínicas de consulta del médico.
- CA-07: Dado un rol con sesión iniciada, cuando llama a una ruta de otro rol desde dentro de la red (por ejemplo, caja en una ruta de administración, recepción en recetas o resultados), entonces el servidor lo rechaza y no expone datos (RNF-04).
- CA-08: Dado un token de sesión revocado, cerrado, vencido o nunca emitido, o la cuenta desactivada después del inicio de sesión, cuando se presenta, entonces toda ruta autenticada lo rechaza (D-65; D-35; D-47).
- CA-09: Dados una contraseña incorrecta, un identificador desconocido y una cuenta desactivada, cuando cada uno inicia sesión, entonces el mensaje visible es el mismo mensaje genérico para los dos primeros, y el estado de la cuenta o la discrepancia de rol se revela solo después de una credencial válida (RNF-11); un identificador con formato inválido se rechaza antes de cualquier búsqueda.
- CA-10: Dado el listado de mínimo privilegio, cuando se revisa, entonces cada inicio de sesión de la aplicación no es miembro de `sysadmin` ni de `db_owner`, tiene solo `EXECUTE` sobre los procedimientos listados y `SELECT` sobre las vistas listadas, no tiene `INSERT`, `UPDATE` ni `DELETE` sobre ninguna tabla y no puede actualizar ni borrar filas de las bitácoras (D-51; RNF-08).
- CA-11: Dada la aplicación iniciada a propósito con un inicio de sesión poderoso, cuando corre `checkPrivileges`, entonces advierte; y dada la aplicación iniciada como `app_hospital`, entonces no advierte.
- CA-12: Dado un procedimiento almacenado llamado con un rol o actor enviado por quien llama que no coincide con la cuenta guardada en la base de datos, cuando se ejecuta, entonces rechaza la llamada y no escribe ningún cambio.
- CA-13: Dado un error provocado en una ruta (cuerpo inválido, error de base de datos), cuando se lee la respuesta, entonces no contiene seguimiento de pila, texto SQL, nombre de objeto ni detalle de conexión.
- CA-14: Dados dos fallos de inicio de sesión simultáneos o dos revocaciones de sesión simultáneas de la misma cuenta, cuando se ejecutan a la vez, entonces los conteos y el estado final son consistentes y ninguna solicitud se acepta con un token revocado.
- CA-15: Dado cualquier criterio de SPEC-009, SPEC-019 o SPEC-020 que no se cumpla, cuando se evalúa la compuerta, entonces la compuerta no se pasa y se lista el criterio, aunque todos los criterios anteriores pasen.

## Plan técnico y tareas

Pila: Node.js, TypeScript, Express y `mssql` (D-85); objetos de base de datos en `espanol/DB/` (existen las migraciones 001-007; las migraciones numeradas posteriores pertenecen a las demás especificaciones). Esta especificación no agrega tabla, procedimiento ni endpoint propios; agrega pruebas y un registro de resultado. Planeado, no construido:

- `espanol/DB/pruebas/prueba_permisos_minimos.sql`: consulta `sys.database_permissions` y la pertenencia a roles de cada inicio de sesión de la aplicación y falla ante cualquier permiso distinto de `EXECUTE` y `SELECT`, ante pertenencia a `sysadmin` o `db_owner` y ante cualquier permiso de escritura sobre las tablas de bitácora.
- `espanol/DB/pruebas/prueba_autorizacion_actor.sql`: llama a los procedimientos críticos con un actor del rol equivocado y con un paciente que no coincide, y espera un `THROW` con un código del registro compartido.
- Un script de pruebas negativas en `app/server` (un ejecutor de pruebas de Node ya disponible en el proyecto; aquí no se elige ningún marco nuevo) que inicia el servidor en modo de base de datos y ejecuta CA-05 a CA-09 y CA-13; simula la posición de red mediante la configuración propia del servidor de rangos de confianza, nunca debilitando la verificación.
- Una tabla de inventario de rutas y la tabla de clasificación, conservadas con el registro del resultado (véase «Verificación y resultado»).
- Orden de las tareas: (1) inventario de rutas; (2) pruebas de permisos; (3) pruebas negativas; (4) auditoría de dependencias y secretos; (5) escaneo y clasificación; (6) correcciones en los archivos de sus responsables; (7) repetición completa; (8) aprobación.

Objetos existentes en los que se apoya: `requireHospitalNetwork` y el marcador de posición del rol de personal en `app/server/network.ts`, `checkPrivileges` en `app/server/index.ts`, `espanol/DB/006_permisos.sql` (`app_hospital`, `EXECUTE`/`SELECT`, `DENY UPDATE/DELETE` sobre las bitácoras), `bitacora_evento_cuenta` (`login_succeeded`, `login_failed`). Planeado por otras especificaciones y verificado aquí: la tabla y los procedimientos de sesión (SPEC-009), los encabezados, límites y TLS (SPEC-019), el cifrado en reposo y los secretos (SPEC-020).

## Verificación y resultado

Pendiente. Registrar aquí: el commit bajo prueba, la fecha, el escaneo ejecutado (o el respaldo usado), la tabla de clasificación, los resultados de las auditorías resumidos sin valores secretos, el resultado de cada criterio anterior con su evidencia, las desviaciones aceptadas con la confirmación del dueño y lo que solo quedó documentado. No marcar la especificación como verificada mientras algún criterio siga sin cumplirse.

### Escaneo de Claude Security sobre main (2026-12-07)

Commit bajo prueba: `bc7189f` (main después de las PR 29 a 33). Alcance: `app/`, `espanol/DB` y `docker/` (223 archivos con seguimiento), esfuerzo medio, 60 de 60 investigadores respondieron, una ronda de verificación, 8309 segundos. El sello dice «unverified» solo porque el hallazgo F15 apunta a un archivo fuera del árbol escaneado (un `.env` de la raíz en la historia), así que el generador lo dejó fuera de los archivos JSONL y SARIF. No hay hallazgos críticos ni altos (CA-02). No se dio seguimiento a correcciones de seguridad pasadas, porque `git log` excedió su tiempo en esta copia. El informe queda fuera del repositorio; su sección de cobertura lista los lugares a los que el escaneo no dio seguimiento. Las correcciones van en sus propias ramas, cada una verificada desde cero: `seg-nombres-indice` (base de datos) y `seg-credenciales` (servidor).

| Hallazgo | Gravedad | Ubicación | Resultado |
| --- | --- | --- | --- |
| F14 | BAJA | `espanol/DB/018_consultas.sql:652` | Corregido en `seg-nombres-indice`: la migración 032 amplía a nvarchar(200) los nombres congelados del doctor y del paciente en la receta y redefine el procedimiento de cierre con ese límite, así que la consulta de un paciente con tres partes de nombre de 60 caracteres (182 en total) puede cerrarse. |
| F7, con F20 | MEDIA | `app/server/routes/auth.ts:70`; `espanol/DB/013_identidad_sesiones.sql:349` | Corregido en parte en `seg-nombres-indice`: dos índices sobre `bitacora_evento_cuenta` atienden la consulta del bloqueo de inicio de sesión, que ya no lee la bitácora entera. Endurecimiento pendiente: un límite por dirección en `POST /api/auth/login` antes del hash. No se aplicó porque el personal detrás de una sola dirección NAT del hospital lo compartiría. |
| F12 | BAJA | `app/server/routes/me.ts:32` | Corregido en `seg-credenciales`: las contraseñas actuales incorrectas cuentan por cuenta y bloquean la comprobación (PROVISIONAL, SPEC-009). |
| F5 | MEDIA | `app/server/routes/me.ts:51` | Corregido en `seg-credenciales`: los cambios de correo que llegan a la comprobación de unicidad cuentan por cuenta; la respuesta distinta se mantiene (D-60). |
| F10 | BAJA | `app/server/identityMock.ts:130` | Corregido en `seg-credenciales`: el almacén simulado de inicios fallidos tiene un tope de llaves. |
| F13 | BAJA | `app/web/src/shared/auth.ts:39` | Mitad de servidor corregida en `seg-credenciales` (el HTML sale con `Cache-Control: no-store`). La mitad de la página, un manejador `pageshow` en `app/web`, queda abierta para el equipo. |
| F1, con F28 | MEDIA; BAJA | `app/server/routes/registration.ts:239`; `app/server/routes/people.ts:111` | Corregido en `seg-contrasenas-personal` (D-150, instrucción del propietario del 2026-12-07): las cuentas que crea el personal nacen marcadas, y el servidor rechaza todo salvo el cambio de contraseña propio hasta que el titular la cambie (migración 033, SPEC-009/CA-21 a SPEC-009/CA-23, pantalla UI-C05). Cómo llega la primera contraseña a su titular sigue abierto con Q-11 y P-02. |
| F3 | MEDIA | `app/server/routes/registration.ts:142` | Corregido en `seg-contrasenas-personal` (D-150): `PATCH /api/staff/me/password` queda abierta a recepción, caja y administración, solo desde la red del hospital (SPEC-009/CA-24). |
| F2, con F18 | MEDIA | `app/server/routes/auth.ts:63` | Decisión del propietario: CA-18 de SPEC-009, bajo D-103, especifica el bloqueo por valor de acceso desde cualquier dirección. Bloquear por valor y dirección, o no contar los intentos desde fuera de la red para los roles que solo entran desde ella, cambiaría esa regla. |
| F4 | MEDIA | `app/server/routes/registration.ts:355` | Decisión del propietario: D-60, D-68 y CA-02 y CA-03 de SPEC-010 conservan las respuestas distintas; no enumerar CURP ni correo sigue siendo una propuesta. |
| F6 | MEDIA | `app/server/routes/registration.ts:335` | Decisión del propietario: D-60 acepta una comprobación de la CURP solo por formato. La corrección en recepción que promete D-64 no está construida, así que una CURP que otra persona reclamó no tiene salida en la aplicación; esta carencia se informa al propietario. |
| F8 | MEDIA | `espanol/DB/005_procedimientos.sql:248` | Decisión del propietario: un tope de citas retenidas o futuras por paciente es una regla de negocio, y no existe ninguno. |
| F9, con F21 | MEDIA | `app/server/auth.ts:60`, `:72` | Endurecimiento pendiente: una lista de valores permitidos de Host construida con `APP_ORIGIN`. No se aplicó porque rompería el acceso por la red local y la demostración cuando `APP_ORIGIN` no lista todos los nombres en uso. |
| F11 | BAJA | `app/server/routes/registration.ts:293` | Endurecimiento pendiente: un límite agregado por IPv6 /48 o /56 y un tope global de altas propias. |
| F15 | BAJA | commit `d48bb07` (historia) | La historia no se reescribe. Las dos contraseñas de ese commit no coinciden con los valores actuales del contenedor de desarrollo (comparados sin imprimirlos), la copia principal no tiene `.env` en la raíz y el repositorio es privado. CA-04 todavía necesita que el propietario confirme la rotación en cada equipo que usó ese archivo. |

### Preguntas abiertas (propietario)

- Disponibilidad de Claude Security: requiere un plan de pago, consume muchos tokens y su CLI de shell no corre en macOS; el dueño lo confirma antes de que la compuerta dependa de él (el respaldo indicado arriba se registra, no se aplica en silencio).
- Qué umbral de severidad y qué responsable de aceptar riesgos aplican a la entrega final; el plan no indica ninguno.
- P-10: las duraciones de sesión, el comportamiento ante la pérdida de red, la limitación de intentos o el bloqueo y el algoritmo de hash están abiertos; CA-08, CA-09 y CA-14 verifican el comportamiento que el dueño decida, no las propuestas del plan del proyecto.
- La edición y el certificado de SQL Server del host del presentador, que determinan si las verificaciones de validación de certificado y de cifrado en reposo pueden ejecutarse contra el host final (SPEC-019, SPEC-020).
- Si la compuerta exige además una revisión independiente (por ejemplo `codex-gate`) antes de la aprobación; nunca aprueba en nombre del equipo.
