# Propuesta de arquitectura de la aplicación

Estado: propuesta para decisión del dueño del proyecto, 2026-10-21. No es una decisión: aquí no se define ningún identificador, el stack, el proveedor y la topología de producción siguen abiertos en P-10, y nada de lo descrito está implementado ni probado. Cuando el dueño decida, los puntos aceptados se convierten en entradas D-* de `00-context.md` y a partir de ellas se redacta el documento de arquitectura `08-architecture.md`. Aquí no se dibujan diagramas: un brief en `briefs/` los encargaría a Claude Design.

El proyecto es académico, pero el equipo pidió el 2026-10-21 que se diseñe como una primera versión para un hospital real, con la seguridad y el aislamiento de la información hospitalaria como objetivos principales. Esa prioridad es una declaración del equipo en conversación, todavía no una decisión registrada; esta nota la asume.

## Recomendación

Construir **un núcleo monolítico modular con fachadas separadas por zona de confianza**. El núcleo es un solo código, una sola versión y una sola base de datos SQL Server. Se despliega en varios roles de proceso: una API de pacientes, la aplicación hospitalaria y los trabajadores en segundo plano. Un portal público separado se coloca delante de la API de pacientes y no tiene credenciales de base de datos. Cada proceso recibe su propio login de base de datos con privilegios mínimos. Toda operación crítica sigue siendo una sola transacción de base de datos dentro del núcleo.

Se descartan los microservicios para esta versión. También se descarta un solo desplegable que verifique la red ruta por ruta, porque la prioridad de seguridad exige una frontera más fuerte. El principal punto abierto es dónde corre el núcleo en una instalación real (P-10). Esa elección cambia la disponibilidad, el costo y quién opera el sistema, no la forma de la arquitectura.

## Factores de decisión

| Factor | Fuente | Consecuencia para la arquitectura |
| --- | --- | --- |
| Las funciones del personal solo se alcanzan en sitio, dentro de la red del hospital, nunca por acceso remoto ni por una VPN de acceso remoto; las funciones del paciente siguen en Internet | D-03, D-09, D-41; RNF-03; RN-21 | Dos entradas en zonas de confianza distintas; la aplicación del personal no es enrutable desde Internet ni desde la zona pública |
| La autenticación y la autorización se aplican en el servidor en cada petición, aunque se conozca el identificador | RNF-04 | El núcleo autoriza por sí mismo cada petición del paciente; el portal es un cliente no confiable |
| El cierre de consulta es una transacción atómica que abarca expediente clínico, agenda, servicios, orden de pago, envío de correo e historial | D-30; RN-45; SPEC-002/CA-15, SPEC-002/CA-16 | Una base de datos y un núcleo transaccional; sin saga para el cierre |
| La venta, la verificación del pago frente a la expiración, la reserva y la creación de cuentas del personal también cruzan módulos | SPEC-002 paso 7; D-24; RN-02/RN-03; D-27 | Lo mismo: casos de uso de una sola transacción dentro del núcleo |
| El correo de la receta se envía después del commit, con tres intentos automáticos | D-31, D-40; RN-46 | Tabla outbox más un proceso trabajador; sin ruta de reintento para el doctor |
| Un pago cuenta solo con evidencia verificada en el servidor; el pago académico es simulado | RF-07; D-24; D-38 | La verificación del pago vive en el núcleo; el simulador se comporta como un tercero externo |
| Los alcances de datos cambian según el público: sin contenido clínico para la caja, sin resultados para recepción, lectura total salvo la consulta en curso para el administrador | RN-14; RN-31; RN-53; RN-58 | La autorización y las proyecciones de datos se aplican en el núcleo, nunca solo en una interfaz |
| Las bitácoras de auditoría son de solo inserción | RN-17; RN-44 | Permisos y triggers de base de datos, escritos en la misma transacción |
| SQL Server es obligatorio; la segunda rúbrica califica scripts, vistas, funciones, conexión e inserción de citas | RNF-01; `06-source-requirements.md` | Las invariantes que necesitan atomicidad viven en la base de datos; un solo esquema relacional |
| Equipo de máximo cuatro estudiantes | `06-source-requirements.md` | Operable con un repositorio, un pipeline por zona y herramientas de contenedores |
| Se desconocen la carga, los objetivos de disponibilidad y los de recuperación | RNF-09, RNF-10 | Diseñar para crecer con seguridad; no optimizar para una escala inventada |
| Interfaces en español, interfaz del paciente usable en móvil, la del personal en computadora | RNF-02; RNF-07 | Páginas renderizadas en el servidor con mejora progresiva; los estados de guardado automático de D-30 necesitan script en el cliente |

## Opciones evaluadas

| Opción | Descripción | Veredicto | Razón principal |
| --- | --- | --- | --- |
| Un solo desplegable con verificación de red por ruta | Una aplicación atiende a pacientes y personal; cada ruta se clasifica (opción D de `11-hospital-network-access.md`) | Descartada | El código del personal y un login amplio de base de datos quedan en un proceso expuesto a Internet; una ruta mal clasificada filtra una función protegida |
| Dos aplicaciones, con el portal conectado a SQL Server con un login restringido | Portal y aplicación hospitalaria comparten la base, cada uno con su login | Descartada | La base de datos no puede verificar qué paciente pregunta, así que un portal comprometido lee los resultados de todos los pacientes; además pone una credencial de base de datos y una ruta TDS en la zona pública |
| **Núcleo modular con fachadas por zona de confianza** | Portal público → API privada de pacientes → base de datos; la aplicación hospitalaria y los trabajadores sobre el mismo núcleo | **Recomendada** | Conserva ACID y una sola fuente de verdad, y limita el compromiso del portal a las sesiones activas durante el ataque |
| API de pacientes expuesta directamente tras un proxy inverso, sin portal separado | El proceso de pacientes del núcleo renderiza él mismo el portal | Solo como respaldo | Más barata, pero la mayor superficie de ataque (renderizado de páginas, cargas de archivos, dependencias de interfaz) corre entonces en un proceso que tiene login de base de datos |
| Microservicios por dominio | Un servicio y una base de datos por capacidad | Descartada | Convierte el cierre de D-30, las ventas y la verificación de pagos en sagas; pierde claves foráneas y vistas entre dominios; desproporcionada para el equipo |
| Dos sistemas con un almacén replicado en el portal | El portal guarda su propia copia de los datos del paciente, sincronizada por mensajes | En reserva | Solo si la topología real prohíbe toda conexión hacia la zona del núcleo; añade sincronización y datos desactualizados |

## Arquitectura recomendada

### Componentes y responsabilidades

| Componente | Zona | Responsabilidad | Nunca hace | Acceso a base de datos |
| --- | --- | --- | --- | --- |
| Borde público | Pública | TLS, límites de tamaño, límite de tasa y filtrado de bots delante del portal | Lógica de negocio | Ninguno |
| `portal-web` | Pública (DMZ) | Interfaz en español para pacientes y tutores, primero móvil; guarda solo una referencia opaca de sesión en una cookie de host; llama a `patient-api` con TLS mutuo; reenvía sin modificar las notificaciones de pago al núcleo | Tener credenciales de base de datos, código del personal, hashes de contraseña o datos duraderos de pacientes; decidir quién es el paciente | Ninguno |
| `patient-api` | Aplicación (privada) | Solo casos de uso de pacientes y tutores; inicio de sesión de pacientes y sesiones en el servidor; deriva al sujeto de la sesión; autoriza los datos propios y de menores vinculados (RN-55); una transacción por llamada; verifica eventos de pago; transmite los PDF | Atender casos de uso del personal; aceptar del llamador un identificador de paciente como autoridad; decidir la posición de red | `EXECUTE` solo sobre procedimientos de paciente y vistas de su público |
| `hospital-web` | Aplicación (privada), alcanzable solo desde segmentos del personal | Interfaces y casos de uso de doctores, recepción, caja y administración; inicio de sesión del personal con identificador institucional (D-27); verificación de red en cada petición (RNF-03); guardado automático y cierre de consulta (D-30) | Aceptar direcciones reenviadas por el portal o la zona pública; ser alcanzable desde Internet | `EXECUTE` sobre procedimientos y vistas del personal |
| `worker-scheduling` | Aplicación (privada), sin salida a Internet | Expiración (RN-06, RN-48), cola de citas sin resolver (D-24), incidentes de pago de servicios al fin de la visita (RN-32), ejecución simulada de reembolsos (D-38) | Leer contenido clínico | Login propio, procedimientos de agenda y pagos |
| `worker-documents` | Aplicación (privada), salida solo al proveedor de correo | PDF de la receta y envío por correo con los intentos de D-40; generación simulada de resultados (RN-53, P-30) | Ofrecer a una persona una acción de reintento; poner texto clínico en el cuerpo de un correo | Login propio: leer recetas finales, escribir filas de envío y de resultados |
| Simulador de pago | Fuera de las zonas de confianza (solo académico) | Representa al proveedor externo: muestra la página de pago simulado y envía una notificación firmada (D-38) | Escribir en la base de datos | Ninguno |
| SQL Server | Datos (privada) | Fuente única de verdad: esquema, procedimientos, vistas, funciones y auditoría | Aceptar conexiones desde la zona pública o desde Internet | Logins separados por proceso; una identidad de migración aparte |

Un tutor es una cuenta con rol de paciente (D-34), así que su acceso también pasa por `patient-api`. Los técnicos no tienen cuenta (D-33) y solo aparecen dentro de `hospital-web`.

### Organización del código

- Un repositorio y una versión del núcleo. El núcleo contiene los ocho módulos sugeridos en el análisis del 2026-10-21: catálogos, cuentas y personas, agenda, clínico, servicios, admisión, caja y farmacia, y pagos en línea. Su grafo de dependencias no tiene ciclos.
- Tres puntos de entrada componen el núcleo: `patient-api`, `hospital-web` y los trabajadores. Cada uno monta solo los casos de uso de su rol, así que un caso de uso no montado no existe en ese proceso.
- `portal-web` depende únicamente del contrato publicado de `patient-api` (esquemas y un cliente generado). Una verificación en integración continua rechaza cualquier importación de módulos del núcleo desde el portal.
- Las reglas de negocio existen una sola vez, en el núcleo: precios, franjas válidas, bandas de reembolso, ventanas clínicas y autorización. El portal solo valida formatos y oculta las acciones que el usuario no puede realizar; decide el núcleo.

### Zonas de confianza y flujos permitidos

| Desde | Hacia | Permitido | Notas |
| --- | --- | --- | --- |
| Internet | Borde público → `portal-web` | HTTPS | La única entrada desde Internet |
| `portal-web` | `patient-api` | HTTPS con TLS mutuo, un solo puerto | Solo las direcciones autorizadas del portal; sin nombre DNS público |
| Segmentos del personal en la red del hospital | Borde interno → `hospital-web` | HTTPS | Se excluyen la Wi-Fi de invitados, los pools de acceso remoto y la zona pública (D-41) |
| `patient-api`, `hospital-web`, trabajadores | SQL Server | TDS cifrado, un login cada uno | Nada más llega a la base de datos |
| `worker-documents` | Proveedor de correo | Solo salida | Proveedor aún abierto (P-25) |
| Proveedor de pago o simulador | Borde público → reenvío → bandeja de entrada del núcleo | HTTPS | El núcleo verifica la firma; el reenvío solo transmite |
| Cualquiera | Cualquier otro destino | Denegado | Denegación por defecto en ambos sentidos, incluido el tráfico saliente del portal |

El portal nunca es un proxy de confianza para `hospital-web`, y la zona pública nunca cuenta como red del hospital. De lo contrario, un portal comprometido podría reenviar peticiones que parecen hechas en sitio, lo que anularía RNF-03 y D-41.

### Identidad, sesiones y autorización

- **Pacientes y tutores** inician sesión en el portal con su correo registrado (D-27). `patient-api` verifica la contraseña y crea una sesión en el servidor (la tabla diferida `user_session` de `07-data-model.md`). El portal guarda solo el identificador opaco de la sesión, así que no puede crear ni extender sesiones. Un segundo factor opcional para pacientes y la recuperación de contraseña necesitan especificación; SPEC-004 deja la recuperación fuera de alcance.
- **El personal** inicia sesión solo en `hospital-web`, con identificador institucional y contraseña, desde un segmento del personal (D-27; D-41). El portal no tiene inicio de sesión del personal. Eso divide UI-C01 en dos pantallas y vuelve innecesaria la pregunta de P-10 sobre probar contraseñas del personal desde fuera.
- **Administrador**: lee todos los datos del hospital salvo la consulta en curso (D-35; RN-58), así que es la cuenta de mayor valor. Se propone un segundo factor obligatorio para él; el registro de sus lecturas es P-12.
- **Doctores, recepción y caja**: se propone evaluar un segundo factor frente a la usabilidad en equipos compartidos. Tiempos de inactividad cortos con reautenticación rápida protegen tanto la seguridad como el flujo clínico; los valores de sesión del plan del proyecto son propuestas.
- **Sin inicio de sesión único entre zonas**: cookies, almacenes de sesión y audiencias separados. Una persona que es personal y también paciente conserva dos cuentas; si una cuenta puede tener varios roles es P-02.
- **La autorización vive solo en el núcleo**: rol más alcance de datos (la ventana clínica de D-24, el doctor asignado, RN-14, RN-31, RN-55, RN-58), aplicada en `patient-api` y `hospital-web` y respaldada por los permisos de la base de datos.

### Datos y transacciones

- **Una base de datos por entorno**, un esquema de SQL Server por módulo del núcleo y permisos concedidos por esquema. Los logins de aplicación reciben `EXECUTE` sobre procedimientos y `SELECT` sobre vistas de su público, nunca acceso directo a tablas. Esto cambia `07-data-model.md`, que hoy nombra las tablas sin esquema.
- **Cada caso de uso es una transacción**, en una sola llamada. Reserva, verificación de pago, expiración, cancelación con derecho a reembolso, guardado automático con verificación de revisión, cierre de consulta, finalización de venta y creación de cuentas del personal son cada uno una llamada a procedimiento con `SET XACT_ABORT ON`, un orden canónico de bloqueos y la inserción de auditoría en la misma transacción (RN-17). Usan una sola lectura del reloj de la base de datos después de tomar los bloqueos, y los reintentos por interbloqueo son acotados.
- **La idempotencia** se vuelve obligatoria en la frontera entre portal y núcleo: una clave de operación por reserva, pago, reembolso y venta, para que un reintento tras una respuesta perdida devuelva el resultado original. Esto promueve la tabla diferida `operation_request`.
- **Bandejas de entrada y salida**: `payment_provider_event` es la bandeja de entrada, y `prescription_email_delivery`, `refund_request` y la generación de resultados son bandejas de salida. Los trabajadores reclaman filas con sugerencias de bloqueo que saltan las filas que otros trabajadores ya tienen, y cada manejador es idempotente. Después de una caída del trabajador, los intentos perdidos de D-40 necesitan una regla de recuperación que ninguna decisión establece todavía.
- **PDF** (recetas, resultados): se propone guardarlos dentro de SQL Server en esta versión, para tener un solo respaldo y consistencia transaccional con sus filas; la alternativa es un almacén de objetos privado. Siempre se transmiten a través del núcleo y nunca se exponen mediante enlaces públicos de almacenamiento.
- **Cifrado**: TLS en todos los tramos, conexiones cifradas a SQL Server, y almacenamiento y respaldos cifrados. Qué funciones aplican depende de la edición y versión de SQL Server, aún abiertas.

### Operaciones entre zonas

| Operación | Flujo |
| --- | --- |
| Disponibilidad | El portal pide a `patient-api` las franjas libres por especialidad, doctor y rango; las calcula el núcleo (`fn_doctor_slots`, propuesta). El portal puede guardarlas en caché unos segundos; la comprobación final ocurre al confirmar. Con límite de tasa por sesión y por dirección |
| Reserva | Un comando con clave de operación: cita, referencia de pago con sus partidas y auditoría en una transacción (RN-02, RN-03, RN-47; RF-05, RF-06); la respuesta trae el folio y la referencia. Recepción reserva con el mismo caso de uso a través de `hospital-web` |
| Pago simulado | El paciente pasa al simulador, que envía un evento firmado a la bandeja de entrada del núcleo a través del reenvío. El núcleo verifica la firma y aplica el estado 1 → 2 dentro del plazo de D-24. El portal solo consulta el estado (RF-07; D-38) |
| Resultados y servicios propios | El núcleo toma al paciente de la sesión, comprueba la propiedad o el vínculo del tutor y transmite el PDF sin caché. La visibilidad de los resultados de un menor para el tutor queda cerrada hasta que P-31 la decida |
| Estado de la receta | El portal muestra pendiente, enviada o fallida (D-40; UI-P05) y nunca el contenido de la receta mientras P-04 siga abierto |
| Cancelación y reembolsos | El núcleo calcula el derecho a reembolso (RN-07, RN-49, RN-59); el portal lo muestra. La ejecución del reembolso pasa por el outbox, simulada (D-38) |
| Elección ante una consulta incompleta | La elección del paciente es un comando de `patient-api`; el administrador valida en `hospital-web` (D-36) |

### Controles de seguridad por capa

| Capa | Controles | Amenaza que atiende |
| --- | --- | --- |
| Borde público | TLS, límites de tamaño de petición, límites de tasa, protección contra bots y relleno de credenciales | Automatización, denegación de servicio, adivinación de contraseñas |
| `portal-web` | Sin código del núcleo, sin credenciales de base de datos, protección CSRF, escape de salida, política de seguridad de contenido, `no-store` en páginas personales, análisis de dependencias | Que una ejecución de código o una inyección en el portal alcance datos del hospital |
| Enlace portal ↔ núcleo | TLS mutuo, direcciones autorizadas, lista cerrada de casos de uso, validación de esquema, límites de tasa por sesión | Movimiento lateral desde un portal comprometido |
| `patient-api` | Sujeto derivado de la sesión del servidor, verificación de propiedad en cada objeto, identificadores opacos en las respuestas, verificación de la firma del pago | Referencias directas inseguras a objetos, pagos falsificados, sesiones falsificadas |
| `hospital-web` | Verificación de red en cada petición con la dirección de la conexión y solo proxies internos de confianza; políticas de rol y alcance; sesiones cortas; segundo factor para el administrador | Uso remoto de funciones del personal, abuso de privilegios, sesiones robadas |
| Trabajadores | Logins separados por sensibilidad, salida restringida a destinos autorizados, sin puertos de entrada | Que el compromiso de un trabajador se extienda o filtre datos |
| SQL Server | Sin acceso de red público, logins por proceso con solo `EXECUTE`, auditoría de solo inserción con triggers de bloqueo, sin SQL dinámico concatenado, encadenamiento de propiedad entre bases y `TRUSTWORTHY` desactivados, identidad de migración aparte, respaldos cifrados | Robo de datos, escalamiento de privilegios, alteración de la auditoría |
| Operación | Pipelines, secretos e identidades de administración separados por zona; rotación de secretos; separación de hosts en producción | Que una sola credencial robada permita desplegar o leer todo |
| Monitoreo | Logs sin contenido clínico, identificadores de correlación, alertas por enumeración, por fallos de autorización, por peticiones del personal desde fuera y por lecturas masivas del administrador (P-10, P-12) | Abuso no detectado |

Casos de abuso que el diseño debe resistir, para convertirlos en pruebas:

| Escenario | Resultado en esta arquitectura |
| --- | --- |
| Ejecución remota de código en `portal-web` | El atacante ve el tráfico de las sesiones activas durante el ataque y las contraseñas que se escriban en ese tiempo; no alcanza la base de datos, las funciones del personal ni los datos de otros pacientes |
| Un paciente con sesión cambia un identificador en la petición | Rechazado por la verificación de propiedad en el núcleo (RNF-04) |
| Notificación de pago falsificada | Rechazada por la verificación de firma en el núcleo; sin cambio de estado |
| `X-Forwarded-For` falsificado hacia `hospital-web` desde fuera | No hay ruta desde fuera; si la hubiera, decide la dirección de la conexión (RNF-03) |
| Estación del personal comprometida o abuso interno | Limitado por rol y alcance, y auditado (RN-17); la lectura total del administrador es el mayor riesgo residual (P-12) |
| Robo de un respaldo | Respaldos cifrados; la custodia de las llaves está por decidir |
| Avalancha de consultas de disponibilidad | Límites en el borde y por sesión; caché breve; la base de datos queda protegida para el trabajo clínico |

### Usabilidad

- **Portal**: en español, primero móvil (RNF-02), renderizado en el servidor para que funcione en teléfonos modestos y conexiones lentas, con accesibilidad propuesta en WCAG 2.2 AA. Enviar dos veces una reserva o un pago no causa daño gracias a las claves de operación. Si el núcleo no responde, el portal lo dice con claridad sin prometer nada sobre el estado de la operación, y el paciente puede consultarlo después.
- **Aplicación hospitalaria**: primero escritorio y teclado, con los estados de guardado automático y el manejo de conflictos de D-30 y la pantalla de red requerida UI-C03. Los tiempos de sesión se ajustan a las computadoras compartidas de consultorio y recepción.
- **Dos pantallas de inicio de sesión** sustituyen a la única UI-C01: los pacientes nunca ven un acceso del personal y el personal nunca escribe contraseñas en una página expuesta a Internet.

### Escalabilidad y disponibilidad

| Parte | ¿Escala por separado? | Nota |
| --- | --- | --- |
| `portal-web` | Sí, sin estado | Más instancias solo ayudan mientras el núcleo y la base de datos respondan |
| `patient-api`, `hospital-web` | Sí, sin estado (sesiones en la base de datos) | El mismo cuello de botella en la base de datos |
| Trabajadores | Sí, por tipo de trabajo | Reclamar filas con bloqueos permite que varias instancias compartan un outbox |
| SQL Server | No: un solo primario de escritura | Primero escalar verticalmente; índices, la tabla diferida `slot_reservation` y una réplica secundaria de lectura para reportes del administrador cuando la edición lo permita |
| Filas calientes (bloqueos de doctor y franja), secuencias, esquema, contrato | No | Siguen acopladas por diseño; es el costo de ACID |

No se sabe qué componente llevará más carga. El guardado automático escribe cada 3 a 30 segundos por consulta abierta (RN-45) y las lecturas del administrador pueden ser pesadas (RN-58), así que el lado hospitalario podría superar al portal en trabajo de base de datos. El portal recibe sobre todo tráfico hostil, que absorbe el borde.

| Fallo | Efecto | Respuesta |
| --- | --- | --- |
| `portal-web` o `patient-api` caídos | No hay reservas ni pagos en línea; el trabajo hospitalario continúa y recepción puede reservar a nombre del paciente | Mensaje claro; redundancia donde haga falta |
| `hospital-web` caída | Se detiene el trabajo clínico y de recepción | Instancias redundantes; un procedimiento escrito de contingencia para la atención clínica (aún no está en los documentos) |
| SQL Server caído | Todo se detiene | Alta disponibilidad según la edición; objetivos de recuperación RNF-09 |
| `worker-scheduling` caído | La expiración se sigue aplicando al reservar y al leer disponibilidad (`03-business-rules.md`) | Ponerse al día al reiniciar |
| `worker-documents` caído | Se retrasan correos y resultados; el cierre no se ve afectado (D-31) | Regla de recuperación para los intentos perdidos de D-40 |
| Se pierde el enlace portal-núcleo | Las peticiones expiran; algunas pudieron confirmarse | Claves de operación y consultas de estado |

Ruta de crecimiento, solo cuando se activen los disparadores de revisión de abajo: un almacén de reportes alimentado desde la base de datos para la analítica del administrador; un trabajador de integración para sistemas de laboratorio, imagenología o aseguradoras; un almacén de objetos para documentos; y una decisión de multiinquilino si se suman varios hospitales. Agenda, clínico, servicios y caja permanecen juntos mientras sus transacciones sigan siendo atómicas.

### Observabilidad y operación

- Un identificador de correlación viaja del borde al portal, al núcleo y a la llamada al procedimiento.
- Los logs son estructurados y nunca llevan contenido clínico, contraseñas ni tokens; las tablas de auditoría no son logs.
- Métricas: latencia por caso de uso, esperas de bloqueo e interbloqueos, retraso del outbox y de la expiración, intentos de correo fallidos, fallos de autorización y verificaciones de red rechazadas.
- Verificaciones de salud por proceso; respaldos con prueba de restauración antes de dar RNF-09 por verificado.
- Los cambios de esquema se aplican en pasos de expandir y luego contraer, para que portal, núcleo y trabajadores nunca necesiten liberarse al mismo tiempo.

## Topologías

### Demostración académica

- Un host x86-64, porque SQL Server no tiene soporte bajo emulación en Apple Silicon, como señala el plan del proyecto. El host corre contenedores en tres redes: `dmz` (borde, `portal-web`, simulador de pago), `app` (`patient-api`, `hospital-web`, trabajadores) y `data` (SQL Server Developer).
- `hospital-web` se publica solo en la interfaz de la red del laboratorio, que hace de red del hospital como en `11-hospital-network-access.md`. El portal se publica en una segunda interfaz o subred.
- Cinco logins de base de datos y una identidad de migración, creados por los scripts de migración.
- Demostraciones, además del guion de pruebas de red de `11-hospital-network-access.md`:
    - desde el contenedor del portal, SQL Server y `hospital-web` son inalcanzables;
    - `patient-api` sin sesión responde 401, y el paciente A pidiendo datos del paciente B responde 403;
    - un evento de pago sin firma se rechaza;
    - el cierre sigue funcionando con el trabajador de correo detenido, y el envío aparece como pendiente.
- Límite: contenedores que comparten un kernel no son aislamiento de producción; hay que decirlo al presentar.

### Instalación real

| Ubicación | Descripción | Fortalezas | Debilidades |
| --- | --- | --- | --- |
| Núcleo en el hospital (opción A de `11-hospital-network-access.md`) | Núcleo, trabajadores y SQL Server en el centro de datos del hospital; portal en la DMZ del hospital, publicado por sus enlaces a Internet; respaldos cifrados fuera del sitio | El trabajo clínico sobrevive a una caída de Internet; los datos quedan en sitio; la aplicación de D-41 más fuerte | El hospital opera servidores, energía, parches y respaldos las 24 horas; el portal depende de los enlaces del hospital |
| Núcleo en la nube (opciones B o C) | Tres subredes privadas en una red en la nube; el personal llega a `hospital-web` por un túnel de sitio a sitio o por una lista de direcciones de salida | Infraestructura administrada y redundancia más sencilla | Una caída de Internet del hospital detiene el trabajo clínico, salvo que haya enlaces redundantes y un procedimiento de contingencia |
| Dividida (núcleo en el hospital, portal en la nube) | El portal llega al núcleo por un conector saliente abierto desde dentro | Sin aperturas de entrada hacia el hospital | La más compleja; solo se justifica si la política prohíbe las otras dos |

Inclinación: núcleo en el hospital cuando este tiene o contratará operación de TI las 24 horas, porque la continuidad clínica pesa más que la disponibilidad del portal. Si no, núcleo en la nube con enlaces redundantes y un procedimiento de contingencia escrito. Esta elección corresponde al dueño en P-10.

## Matriz de separación

| Separación | Estado recomendado |
| --- | --- |
| Código | Un núcleo y una versión; el portal es un paquete aparte que solo puede importar el contrato de la API de pacientes |
| Procesos | `portal-web`, `patient-api`, `hospital-web`, `worker-scheduling`, `worker-documents` |
| Red | Zonas pública, de aplicación y de datos, más los segmentos del personal; denegación por defecto; flujos como en la tabla de arriba |
| Credenciales | Sin login de base de datos para el portal; un login por proceso del núcleo; certificados, secretos, cookies y almacenes de sesión separados por zona |
| Datos | Una base de datos y una fuente de verdad; el portal no guarda datos de dominio |
| Despliegue | Portal y núcleo se liberan por separado mediante un contrato compatible hacia atrás; los procesos del núcleo se liberan juntos |
| Fallos | Separados entre procesos y zonas; la base de datos y la conectividad del hospital siguen siendo puntos de falla compartidos |

## Qué es y qué no es esta arquitectura

- Es un **núcleo monolítico modular con fachadas por zona de confianza**: descompuesto por frontera de confianza, no por dominio de negocio, con una sola fuente de verdad. "Híbrida" es demasiado vago; "macroservicios" y "monolito modular distribuido" implican una división por dominio que aquí no ocurre.
- No es de microservicios. Un trabajador sigue siendo parte del monolito mientras comparta código, versión y base de datos con el núcleo y no posea datos propios. Se volvería un microservicio, o una pieza de un monolito distribuido, si tuviera su propio repositorio o ciclo de liberación y siguiera escribiendo tablas del núcleo.
- El núcleo sigue siendo transaccional mientras se cumplan cuatro condiciones: una llamada es una transacción; los procesos no se llaman entre sí, salvo portal → `patient-api`; el núcleo es una sola versión; y nada fuera del núcleo escribe en la base de datos.

## Consecuencias

### Para los documentos existentes

- `00-context.md`: los puntos aceptados se convierten en decisiones D-*, y las subpreguntas de P-10 que responden se marcan resueltas; el resto de P-10 sigue abierto.
- `02-requirements.md`: RNF-03 incorpora la regla de que la zona pública nunca cuenta como en sitio y de que el portal nunca es proxy de confianza. La propuesta de la nota de investigación de que la base de datos nunca sea alcanzable desde Internet se vuelve requisito si se acepta.
- `04-view-design.md` y SPEC-004: UI-C01 se divide en un acceso de pacientes en el portal y un acceso del personal en la aplicación hospitalaria.
- `03-business-rules.md`: la columna de red de la matriz de permisos conserva "Público" para las funciones del paciente, ahora atendidas por el portal y `patient-api`.
- `07-data-model.md`: un esquema por módulo; `user_session` y `operation_request` pasan de diferidas a requeridas; se decide el almacenamiento de los PDF.
- `09-roadmap.md`: `08-architecture.md` deja de esperar al stack; se redacta a partir de las decisiones aceptadas, y el stack viene después.
- Un brief en `briefs/` encarga a Claude Design los diagramas de arquitectura y de topología.

### Costos y riesgos

- Más piezas para un equipo de máximo cuatro personas: cinco procesos, cinco logins, certificados y dos pipelines. Las herramientas de contenedores lo hacen manejable; no se necesitan Kubernetes, un broker de mensajes ni una malla de servicios.
- Calendario: la segunda evaluación califica la inserción de citas desde la aplicación (30%). Primero debe existir un esqueleto funcional que atraviese todas las zonas, para que la arquitectura no retrase ese entregable.
- Costo de producción: licencias de SQL Server (la edición Developer no es para producción), hospedaje o hardware, y personal de operación; nada de esto está cotizado aquí.
- Desfase de contrato entre portal y núcleo; se mitiga con un cliente generado y pruebas de contrato.

## Disparadores de revisión

| Señal | Umbral propuesto, a acordar | Acción |
| --- | --- | --- |
| Varios equipos con backlog propio | Más de un equipo, o pull requests bloqueados por otro equipo más del 20% de las veces | Considerar extraer el módulo con menos dependencias entrantes |
| Saturación de la base de datos | CPU sostenida arriba de 70%, o interbloqueos arriba de 1% de las reservas | Índices, `slot_reservation`, réplica secundaria de lectura; no microservicios |
| El tráfico del portal degrada el trabajo del personal | Latencia p95 del personal 50% mayor durante los picos del portal | Límites más estrictos, una ruta de lectura para la disponibilidad, recursos por proceso |
| Obligación legal de separar físicamente los datos clínicos | Cualquier regulación confirmada | Dos sistemas con un contrato |
| Integraciones externas con niveles de servicio propios | Dos o más sistemas reales (laboratorio, imagenología, aseguradoras, un proveedor de pago real) | Un trabajador o pasarela de integración |
| El dueño relaja D-30 hacia consistencia eventual | Una decisión registrada | Reevaluar la separación de caja y servicios |
| Varios hospitales | Una decisión registrada | Diseño multiinquilino |

## Decisiones para el dueño del proyecto

1. Adoptar el núcleo monolítico modular con fachadas por zona de confianza. Recomendación: sí.
2. Acceso del portal a los datos solo a través de `patient-api`, sin login de base de datos. Recomendación: sí.
3. Inicio de sesión y sesiones de pacientes en el núcleo, considerando más adelante un proveedor de identidad externo. Recomendación: sí.
4. `patient-api` como proceso separado de `hospital-web`. Recomendación: sí.
5. Trabajadores separados por sensibilidad de datos (agenda y documentos). Recomendación: sí.
6. Verificación del pago en el núcleo, con el simulador como tercero externo. Recomendación: sí.
7. Almacenamiento de PDF: SQL Server en esta versión, o un almacén de objetos privado. Recomendación: SQL Server.
8. Ubicación real según P-10: núcleo en el hospital o en la nube. Recomendación: en el hospital si existe operación de TI las 24 horas.
9. Segundo factor: obligatorio para el administrador; evaluado para el resto del personal frente a la usabilidad. Recomendación: sí.
10. Las funciones no clínicas del doctor atendidas por `hospital-web` hasta que P-10 decida otra cosa. Recomendación: sí.
11. Pipelines, secretos e identidades de administración separados por zona. Recomendación: sí.
12. Edición de SQL Server, alta disponibilidad y objetivos de recuperación (RNF-09). Requiere cifras del dueño.
13. Un procedimiento escrito de contingencia para la atención clínica. Requiere al dueño.
14. Stack, elegido después con estos criterios: un controlador maduro de SQL Server con transacciones y control de versiones de fila, sesiones en el servidor, TLS mutuo, compilaciones separadas por desplegable desde un repositorio, renderizado en el servidor con script ligero en el cliente, pruebas contra un SQL Server real y las habilidades del equipo. Node con TypeScript y ASP.NET Core encajan ambos; la elección sigue en P-10.

## Siguientes pasos

1. El dueño revisa esta nota y responde las decisiones de arriba; las respuestas aceptadas se registran como D-* en `00-context.md`, cerrando las subpreguntas correspondientes de P-10.
2. Un modelo de amenazas y una clasificación de datos por zona, que convierten los casos de abuso de arriba en criterios de aceptación.
3. `08-architecture.md` redactado a partir de las decisiones aceptadas, junto con los cambios de documentos listados en Consecuencias y sus espejos en español, seguido de un brief para el diagrama de arquitectura.
4. Stack y servidor de base de datos elegidos con los criterios de la decisión 14.
5. Un esqueleto funcional: el repositorio con sus cuatro desplegables y la regla de dependencias en integración continua, tres redes de contenedores, cinco logins y migraciones, inicio de sesión de pacientes más disponibilidad a través del portal, inicio de sesión del personal más la verificación de red, y las demostraciones de seguridad listadas arriba.
6. SPEC-001 de punta a punta a través de ambas fachadas; después el pago simulado, SPEC-004 y SPEC-002, cada uno con sus criterios de aceptación como pruebas.

## Fuentes del repositorio

`00-context.md` (D-03, D-09, D-24, D-27, D-30, D-31, D-33, D-34, D-35, D-36, D-38, D-40, D-41; P-02, P-04, P-10, P-12, P-25, P-30, P-31), `02-requirements.md` (RF-05, RF-06, RF-07; RNF-01–RNF-04, RNF-07, RNF-09, RNF-10), `03-business-rules.md` (RN-02, RN-03, RN-06, RN-07, RN-14, RN-17, RN-21, RN-31, RN-32, RN-44, RN-45, RN-46, RN-47, RN-48, RN-49, RN-53, RN-55, RN-58, RN-59), `04-view-design.md` (UI-C01, UI-C03, UI-P05), `07-data-model.md`, `11-hospital-network-access.md`, `06-source-requirements.md`, las especificaciones SPEC-001, SPEC-002 y SPEC-004, y `../plans/2026-10-16-project-plan.md` para las propuestas que cita como propuestas.
