# SPEC-019 — Endurecimiento del transporte y HTTP

Estado: borrador. Responsable: por asignar.

## Necesidad y alcance

La segunda evaluación construye solo la conexión cifrada a la base de datos, el acceso de mínimo privilegio (D-51) y la verificación de red hospitalaria en las rutas del personal (D-41). El propietario difirió el resto de la protección del transporte y de HTTP a la entrega final (M9; `docs/09-roadmap.md`, "Deferred to the final submission"). Esta especificación lo define para que, en la entrega final, el canal navegador-servidor esté cifrado, el servidor verifique el certificado de SQL Server, las respuestas lleven un conjunto completo de encabezados de seguridad, se rechacen las solicitudes demasiado grandes o abusivas y ninguna respuesta revele detalles internos.

Dentro del alcance:

- HTTPS entre el navegador y el servidor (el mecanismo de terminación es una decisión abierta, véase "Preguntas abiertas").
- Validación del certificado de SQL Server (`DB_TRUST_SERVER_CERTIFICATE=false`).
- Encabezados de seguridad (algunos ya existen en `app/server/index.ts`).
- Límites de tamaño de solicitud y tiempos de espera para solicitudes lentas.
- Limitación de tasa en el agendado y un limitador genérico por dirección; la limitación del inicio de sesión es de SPEC-009 y esta especificación solo aplica su resultado como 429 `RATE_LIMITED`.
- La política de detalle de errores.

Fuera del alcance: las banderas de la cookie de sesión, la duración de las sesiones, el hash de contraseñas y los procedimientos de inicio de sesión (SPEC-009 y P-10); el cifrado en reposo y los secretos (SPEC-020); el escaneo y la auditoría de cierre (SPEC-021); el diseño y proveedor de la red de producción y un proveedor de pagos real (P-10, P-01). Esta especificación no decide ninguna opción abierta; cuando se necesita un valor, aparece como pregunta abierta.

## Referencias

- Requerimientos: RNF-03 (posición de red; dirección del cliente tomada de la conexión o de la entrada más a la derecha no agregada por un proxy confiable), RNF-04 (autorización en el servidor), RNF-06 (transporte protegido), RNF-11 (fallas de autenticación genéricas; la limitación o el bloqueo "sigue el diseño técnico").
- Reglas: RN-17 (las bitácoras solo permiten lectura e inserción; no se exige registrar los rechazos por límite de tasa, véase la pregunta abierta OQ-5). Esta especificación no acepta ninguna PRN-*.
- Decisiones: D-41 (red hospitalaria; una VPN no prueba presencia), D-51 (SQL primero; identidades limitadas a `EXECUTE`/`SELECT`), D-85 (pila y host de base de datos: Docker local para desarrollo, SQL Server 2019 o posterior propio de quien presenta para la demostración), D-38 (los pagos se simulan).
- Preguntas abiertas: P-10 (diseño de la red de producción, terminación TLS, proxies confiables, comportamiento de la sesión), P-01 (integración de pagos en producción).
- Especificaciones relacionadas: SPEC-009 (sesiones e inicio de sesión; banderas de cookie y duración de sesiones), SPEC-020 (protección de datos y secretos), SPEC-021 (verificación final).
- Pantallas: sin pantallas nuevas; se reutilizan los mensajes de error en español de `app/server/errors.ts`. Los rechazos por límite de tasa requieren un mensaje en español y una indicación de reintento en las pantallas de inicio de sesión y agendado (la referencia UI-* se agregará con SPEC-009).

## Actores, permisos y datos

- Todo cliente de la aplicación web resulta afectado, paciente o personal; los controles son del nivel de transporte y no otorgan ningún permiso por sí mismos. Las rutas del personal conservan primero la verificación de red hospitalaria (D-41; RNF-03) y después las verificaciones de SPEC-009.
- La dirección del cliente usada para limitar la tasa se obtiene exactamente igual que para la verificación de red (dirección de la conexión, o la entrada más a la derecha no agregada por un proxy confiable configurado), nunca leyendo `X-Forwarded-For` directamente.
- Datos que jamás deben aparecer en una respuesta ni en un registro: texto de errores de SQL, trazas de pila, cadenas de conexión, contraseñas, tokens, hashes y el nombre del inicio de sesión de la base de datos.
- Entradas de configuración (variables de entorno, nunca versionadas): `PORT`, `DB_TRUST_SERVER_CERTIFICATE`, `HOSPITAL_NETWORK_CIDRS`, `TRUSTED_PROXIES` (existentes); los nombres planeados para los ajustes de TLS y de límites se listan en el plan técnico.

## Comportamiento

1. **HTTPS.** En la configuración de la entrega final el servidor solo es accesible por HTTPS. HTTP simple no escucha o responde con una redirección a HTTPS; nunca sirve la API ni la aplicación web. Cuando HTTPS termina antes de Node, `TRUSTED_PROXIES` debe nombrar al terminador para que la dirección del cliente siga siendo correcta (RNF-03). El encabezado `Strict-Transport-Security` se envía solo en respuestas HTTPS.
2. **Certificado de SQL Server.** En la configuración de la entrega final la aplicación se conecta con `encrypt: true` y `trustServerCertificate: false`, de modo que un certificado que no valida detiene la conexión (se manifiesta como la respuesta existente `DB_UNAVAILABLE`, nunca como un error detallado). `DB_TRUST_SERVER_CERTIFICATE` se interpreta de forma estricta: solo se aceptan los valores exactos `true` y `false` y cualquier otro detiene el arranque (hoy cualquier valor distinto de `false` significa confiar). El contenedor de desarrollo y el SQL Server de quien presenta pueden usar un certificado autofirmado; el ajuste validado es una opción documentada de la entrega final, no el valor por omisión de la demostración (véase OQ-2).
3. **Encabezados.** Toda respuesta conserva `X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`, `Referrer-Policy: no-referrer` y no incluye `X-Powered-By` (ya construido). Por agregar: `Strict-Transport-Security` (solo HTTPS), `Content-Security-Policy` compatible con el front end de Tailwind y TypeScript, `Cross-Origin-Opener-Policy`, `Permissions-Policy` que desactive funciones del navegador no usadas y `Cache-Control: no-store` en las respuestas de la API. No hay CORS: la aplicación es solo del mismo origen.
4. **Límites de tamaño y de tiempo.** El límite del cuerpo JSON se fija de forma explícita (un valor pequeño adecuado a la solicitud legítima más grande; el número está abierto, OQ-3). Un cuerpo mayor se rechaza con 413 convertido en el `VALIDATION_ERROR` genérico; los tipos de contenido no admitidos y el JSON mal formado se rechazan igual (ya mapeado en `errors.ts`). Los tiempos de encabezados y de solicitud se mantienen como están construidos (`headersTimeout`, `requestTimeout`) y se cubren con una prueba.
5. **Limitación de tasa.** Dos limitadores se ejecutan antes de cualquier llamada a procedimientos y guardan sus contadores en la memoria del servidor (despliegue académico de un solo proceso):
   - un limitador genérico por dirección de cliente sobre las solicitudes de la API (máximo abierto); la limitación del inicio de sesión (intentos, ventana, por cuenta o por dirección) es de SPEC-009, y esta especificación solo responde su resultado de limitación como 429 con el único código de error `RATE_LIMITED`;
   - solicitudes de agendado (`POST /api/appointments`), contadas por sujeto autenticado cuando exista SPEC-009 y por dirección del cliente antes de eso.
   Una solicitud limitada responde 429 con el encabezado `Retry-After` y un mensaje genérico en español que no revela si una cuenta existe (RNF-11). Las ventanas, los máximos y si los fallos repetidos también bloquean una cuenta están abiertos (OQ-4; la limitación y el bloqueo del inicio de sesión son de SPEC-009; RNF-11 y P-10 dejan abierto el bloqueo, y el bloqueo puede usarse para negar el servicio a un paciente concreto). Un límite nunca sustituye las validaciones del servidor para agendar (SPEC-001) ni los bloqueos de la base de datos (RNF-05).
6. **Política de detalle de errores.** Los clientes reciben solo un código y un mensaje en español de `ERROR_TABLE`. Los errores desconocidos se convierten en `INTERNAL_ERROR` (500); las fallas de base de datos, en `DB_UNAVAILABLE` (503); las rutas de API desconocidas responden JSON `NOT_FOUND`. El error real se registra en el servidor sin credenciales ni tokens. `GET /api/health` sigue siendo público y devuelve solo el estado `ok` y `db`. Nunca se envía una traza de pila, en ningún entorno.

## Criterios de aceptación

- CA-01: Dada la configuración de la entrega final, cuando un cliente solicita cualquier ruta por HTTP simple, entonces el servidor no sirve el contenido (conexión rechazada o redirección a HTTPS) y no se devuelve ninguna respuesta de la API por HTTP.
- CA-02: Dada una respuesta HTTPS, entonces incluye `Strict-Transport-Security`; dada una ejecución de desarrollo con HTTP simple, entonces ese encabezado no aparece.
- CA-03: Dado `DB_TRUST_SERVER_CERTIFICATE=false` y un SQL Server cuyo certificado no valida, cuando el servidor se conecta, entonces la conexión falla, `/api/health` responde 503 con `db: "down"` y ningún detalle del certificado ni de la conexión llega al cliente.
- CA-04: Dado `DB_TRUST_SERVER_CERTIFICATE=false` y un certificado que valida, cuando el servidor se conecta, entonces health responde 200 con `db: "up"`.
- CA-05: Dado `DB_TRUST_SERVER_CERTIFICATE` con cualquier valor distinto de `true` o `false` (por ejemplo `False ` o `0`), cuando el servidor arranca, entonces el arranque se detiene con un mensaje que nombra la variable.
- CA-06: Dada cualquier respuesta, entonces incluye los encabezados del comportamiento 3 y no incluye `X-Powered-By`; las respuestas de la API incluyen `Cache-Control: no-store`.
- CA-07: Dada una solicitud cuyo cuerpo excede el límite JSON configurado, cuando llega al servidor, entonces se rechaza con semántica 413 convertida en `VALIDATION_ERROR`, no se llama a ningún procedimiento y el cuerpo no se devuelve.
- CA-08: Dado un cuerpo JSON mal formado o un tipo de contenido no admitido, entonces la respuesta es el `VALIDATION_ERROR` genérico y no contiene ningún mensaje del analizador.
- CA-09: Dado un resultado de limitación de la limitación de inicio de sesión de la especificación de sesiones e inicio de sesión, cuando la ruta de inicio de sesión responde, entonces es 429 con `Retry-After` y el código `RATE_LIMITED`, con el mismo mensaje genérico exista o no la cuenta (RNF-11).
- CA-10: Dadas más solicitudes de la API que el máximo genérico desde una misma dirección de cliente dentro de la ventana, entonces las solicitudes siguientes desde esa dirección responden 429 `RATE_LIMITED` y las de otra dirección no se limitan.
- CA-11: Dado un encabezado `X-Forwarded-For` falsificado por un cliente que no es un proxy confiable configurado, cuando envía solicitudes repetidas, entonces el limitador cuenta la dirección de la conexión y no el valor falsificado (RNF-03).
- CA-12: Dado un sujeto que excede el límite de solicitudes de agendado, cuando envía otro agendado, entonces la respuesta es 429, no se crea ninguna cita y, pasada la ventana, un agendado válido tiene éxito; dados dos agendados simultáneos del mismo horario por debajo del límite, entonces exactamente uno tiene éxito como antes (`SLOT_TAKEN`, RNF-05).
- CA-13: Dada una ruta del personal llamada desde fuera de la red hospitalaria, entonces la verificación de red responde `OUTSIDE_HOSPITAL_NETWORK` antes del limitador, del analizador de cuerpo o de cualquier consulta de sesión, y ni TLS ni un límite cambian ese resultado (D-41; RNF-03).
- CA-14: Dado un procedimiento almacenado que lanza un error SQL no mapeado, un tiempo de espera del grupo de conexiones o una excepción inesperada, entonces la respuesta contiene solo el código y el mensaje de `ERROR_TABLE` (500 o 503); el cuerpo no contiene texto SQL, nombre de objeto, traza de pila, nombre de servidor ni nombre de inicio de sesión.
- CA-15: Dada una solicitud a una ruta `/api` desconocida, entonces responde JSON `NOT_FOUND` y no la aplicación estática ni una página de error HTML.
- CA-16: Dados el archivo de registro o la salida de consola de un inicio de sesión fallido, una conexión fallida a la base de datos y un cuerpo grande rechazado, entonces ninguno contiene una contraseña, token, hash o cadena de conexión.
- CA-17: Dada una solicitud que permanece abierta más allá del tiempo de espera de solicitud, entonces el servidor la cierra y libera sus recursos.

## Plan técnico y tareas

Pila (D-85): Node.js, TypeScript, Express y `mssql`. Objetos existentes: `app/server/index.ts` (middleware de encabezados, `express.json()`, health, manejador final de errores, tiempos de espera, `checkPrivileges`), `app/server/config.ts` (`DB_TRUST_SERVER_CERTIFICATE` leído como `!== 'false'`), `app/server/db.ts` (`encrypt: true`, `trustServerCertificate` desde la configuración), `app/server/errors.ts` (`ERROR_TABLE`, `toApiError`) y `app/server/network.ts`. Los objetos de base de datos `espanol/DB/001`–`007` no requieren cambios en esta especificación. Esta especificación no edita `app/` ni `espanol/DB/`; las tareas siguientes son trabajo planeado.

Tareas planeadas (los nombres son propuestas):

1. TLS: terminar HTTPS con el servidor `https` de Node o con un proxy inverso delante de Node (abierto, OQ-1); agregar `TLS_CERT_FILE` y `TLS_KEY_FILE` (rutas, nunca contenidos) o la configuración del proxy; redirección de HTTP simple o sin escucha; ampliar `config.ts` y `.env.example` solo con marcadores.
2. Intérprete booleano estricto para `DB_TRUST_SERVER_CERTIFICATE` en `config.ts`, como `parseUseMocks`; `DB_CA_FILE` opcional para confiar explícitamente en el certificado autofirmado de quien presenta en lugar de desactivar la validación (opción, OQ-2); un mensaje de arranque que indique si la validación está activa.
3. Middleware de encabezados ampliado en `index.ts` o en un nuevo `app/server/security.ts`; con una biblioteca mantenida de encabezados o con código propio (decisión del propietario, OQ-6).
4. `express.json({ limit })` y un límite para cuerpos URL-encoded; conservar los mapeos existentes de `entity.too.large` y de fallos de análisis.
5. Middleware de límite de tasa `app/server/rateLimit.ts` con almacén en memoria, aplicado a `POST /api/appointments` y como limitador genérico por dirección (la ruta de inicio de sesión devuelve el resultado de limitación de SPEC-009 como 429 `RATE_LIMITED`); reutilizar la función de dirección del cliente de `network.ts`; límites desde variables de entorno con valores por omisión documentados una vez decididos.
6. Política de errores: conservar `toApiError`; agregar una entrada `429`, como `RATE_LIMITED`, a `ERROR_TABLE` y al contrato compartido; agregar pruebas que alimenten errores no mapeados y verifiquen el cuerpo.
7. Pruebas en la configuración de pruebas del servidor: una por cada criterio CA-01 a CA-17 que pueda ejecutarse sin un certificado real; CA-03 y CA-04 se verifican manualmente contra un SQL Server real y se registran en la sección de verificación.
8. Documentación: una sección "Final-submission configuration" en el README del servidor; sin secretos, sin certificados y sin `.env` en el repositorio (SPEC-020).

No se requiere cambio de esquema. Los rechazos por límite de tasa se cuentan en memoria y, salvo que el propietario decida otra cosa (OQ-5), no se escriben en las bitácoras de auditoría, porque la inserción de eventos mediante operaciones del sistema es una propuesta (RN-17).

Preguntas abiertas para el propietario (ninguna se decide aquí):

- OQ-1: Terminación de TLS, `https` de Node o proxy inverso; el diseño de la red de producción sigue en P-10.
- OQ-2: Si la demostración final valida el certificado autofirmado del SQL Server de quien presenta (con un archivo de CA confiable) o sigue confiando en él como está documentado; el valor por omisión de la demostración sigue siendo `true`.
- OQ-3: El límite del cuerpo JSON.
- OQ-4: Ventanas y máximos del límite de tasa genérico y del agendado (la limitación y el bloqueo del inicio de sesión son pregunta abierta de SPEC-009; RNF-11; P-10).
- OQ-5: Si los rechazos por límite de tasa se auditan.
- OQ-6: Biblioteca de encabezados o código propio, y la Content-Security-Policy exacta.

## Verificación y resultado

Pendiente. Al implementarse, registrar cada criterio con su evidencia (prueba automática, verificación manual con un certificado real o captura de encabezados), distinguir lo que se ejecutó contra el servidor real de lo simulado y anotar cualquier desviación. La especificación sigue en "borrador" hasta que el propietario acuerde las preguntas abiertas; no se marca como verificada mientras algún criterio no se cumpla.
