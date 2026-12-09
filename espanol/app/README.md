# App del hospital: ejecutarla con la base de datos real

> **Front (2026-12-07):** a petición del dueño se eliminaron las páginas de la segunda entrega y la raíz `/` abre el front final en `/final/index.html`. Iniciar sesión, crear cuenta, cambiar contraseña, el inicio público y el portal del paciente (`/final/paciente/*`) usan el API y la base reales; al iniciar sesión cada rol llega a su inicio (recepción `/recepcion-llegadas.html`, caja `/caja-venta.html`, administración `/admin-recepcionistas.html`, médico `/final/medico/agenda.html`). Las páginas de recepción, caja y administración están construidas sobre el API. El portal del médico (`/final/medico/*`) también usa el API. Todas las páginas siguen `teammates/tasks/front-quality.md` (cascarones HTML, módulos TypeScript por página, datos solo por `web/src/api.ts` y sus módulos `api-<área>.ts`, solo tema claro); `python3 scripts/front_quality_check.py` revisa las reglas mecánicas y debe dar 0 errores. Los catálogos del administrador no están construidos y algunas secciones del médico esperan rutas del servidor («Esta función todavía no está disponible.»).

> **Estado (2026-12-05):** los scripts de la base `001`–`025` están en `main` (`025`, la revisión final, con el PR 27); constrúyelos con `hospital_completo.sql`. El inicio de sesión (`/login.html`), el corte de identidad y los módulos restantes (personas, listas de llegadas, consultas, servicios, cancelaciones, pagos, caja, administración) se fusionaron el 2026-12-05 (PR 24). Las secciones 7 y 8 se escribieron antes y todavía pueden describir el flujo anterior (por ejemplo el selector de pacientes de demostración); donde no coincidan con la pantalla de inicio de sesión, entra con las cuentas de «Cuentas de demostración».

## 1. Qué es

La aplicación web del hospital (D-85): Node.js + TypeScript + Express + `mssql` en el servidor; HTML + Tailwind CSS + TypeScript en el navegador. Funciona en dos modos: con datos falsos (`USE_MOCKS=true`, sin base de datos) o con la base de datos real de SQL Server (`USE_MOCKS=false`). La base se construye con `espanol/DB/hospital_completo.sql`, que se genera a partir de `001`–`009` con `python3 scripts/db_build_script.py`. Nunca edites `hospital_completo.sql` a mano.

## Inicio rápido con Docker (un comando)

Es la forma de correr todo el sistema en otra máquina que solo tiene **Docker Desktop** (encendido) y **Node.js**. SQL Server 2019 corre en un contenedor (D-85), así que no se instala nada más.

```bash
cd app
npm run demo
```

(`node scripts/demo.mjs` desde la raíz del repositorio hace lo mismo.) La primera vez crea `.env` en la raíz del repositorio con contraseñas aleatorias para `sa` y para el login de la aplicación (fuera de Git y nunca se imprimen), construye las imágenes, crea una sola vez la base `Hospital` desde `espanol/DB/hospital_completo.sql` y arranca la aplicación. Después abre http://localhost:3000 y revisa http://localhost:3000/api/health (`{"ok":true,"db":"up"}`).

| Comando | Qué hace |
| --- | --- |
| `npm run demo` | Crea `.env` si falta, luego construye y arranca la pila. Los datos persisten entre ejecuciones. |
| `npm run demo:down` | Detiene la pila y conserva los datos. |
| `npm run demo:reset` | Borra el volumen de la base y la construye de nuevo desde cero (demostración limpia). |
| `npm run demo -- stop-app` / `npm run demo -- start-app` | Detiene o arranca solo el contenedor de la aplicación (la base sigue corriendo), para los escenarios de SSMS de abajo. |
| `npm run demo:scenarios` | Detiene el contenedor de la aplicación, prepara los escenarios de la rúbrica (`preparar_escenarios_demo.sql`) y muestra su tabla; con `-- --start-app` vuelve a arrancar la aplicación al terminar. Cada corrida usa pacientes nuevos. `npm run demo -- recipes` prepara las 4 recetas de DOC-MGE-00014 (una sola vez; `demo:reset` ya lo hace). |
| `npm run demo:local-reset` / `npm run demo:escenarios` | La misma recarga en una laptop sin Docker (D-146), con `scripts/demo-db.mjs`: reconstruye `Hospital` y prepara recetas y escenarios (con `-- --ssms` imprime además el orden de los guiones de SSMS), o solo vuelve a preparar los escenarios. Necesitan `DB_ADMIN_USER` y `DB_ADMIN_PASSWORD` (entorno o `app/.env`) o los piden sin eco, y se niegan a correr mientras la aplicación responde en `/api/health`. |

El archivo `docker-compose.yml` tiene tres servicios: `db` (SQL Server 2019 con verificación de salud), `db-init` (corre una sola vez: construye la base y pone la contraseña del login `app_hospital` desde `.env`) y `app` (la imagen de `app/Dockerfile`). `COMPOSE_PROJECT_NAME`, `DB_HOST_PORT` (1433 por omisión, publicado solo en `127.0.0.1`) y `APP_HOST_PORT` (3000 por omisión), en el entorno o en `.env`, cambian el nombre del proyecto y los puertos del anfitrión. En Apple Silicon la imagen de SQL Server (solo amd64, tanto la 2019 como la 2022) corre con la emulación de Docker Desktop (Rosetta); actívala en los ajustes de Docker Desktop si la base no arranca. `MSSQL_IMAGE` permite elegir otra imagen.

**Las mismas variables en cada comando.** `npm run demo:down` y `npm run demo:reset` deben recibir las mismas `COMPOSE_PROJECT_NAME`, `DB_HOST_PORT` y `APP_HOST_PORT` (en el entorno o en `.env`) que el `npm run demo` que arrancó la pila: con otros valores actúan sobre otro proyecto y dejan el tuyo corriendo o sus datos intactos. Si el puerto 1433 ya está ocupado en la computadora (por ejemplo por un SQL Server local), `up` falla al publicar el puerto de la base; fija `DB_HOST_PORT` en uno libre (por ejemplo `DB_HOST_PORT=14330 npm run demo`) y usa ese mismo valor después. La aplicación llega a la base dentro de Docker, así que solo herramientas del anfitrión como SSMS necesitan ese puerto.

**Advertencia de red.** El puerto de la aplicación se publica solo en `127.0.0.1` (`APP_BIND`, por omisión `127.0.0.1`). Dentro de Docker Desktop todo cliente llega a la aplicación por la puerta de enlace de Docker (por ejemplo 192.168.65.1), y esa dirección está dentro de `HOSPITAL_NETWORK_CIDRS` por omisión, así que todo cliente cuenta como «la red del hospital» (D-41) y las rutas del personal no distinguen equipos. Poner `APP_BIND=0.0.0.0` para mostrar desde otra computadora deja entrar como administrador a cualquiera de la misma Wi-Fi con la contraseña pública de demostración: hazlo solo en una demostración supervisada y quítalo después. La demostración de la negación por red del hospital necesita la forma sin Docker (sección 7) o un `HOSPITAL_NETWORK_CIDRS` reducido.

**Construcción interrumpida.** Si el primer arranque se interrumpe mientras se construye la base, la siguiente corrida se detiene con «corre npm run demo:reset» en lugar de usar la base parcial. Corre `npm run demo:reset` (borra los datos de la demostración y los construye de nuevo). Si la base se construyó antes de esta versión (un volumen anterior no tiene la marca de construcción), corre `npm run demo:reset` una vez.

Nunca publiques ni subas `.env`: las contraseñas de `sa` y de la aplicación viven solo ahí (`.env.example` trae marcadores).

Ajustes de la pila (todos en `.env`; `.env.example` los explica):

| Variable | Significado |
| --- | --- |
| `HOSPITAL_NETWORK_CIDRS` | Direcciones y rangos, separados por comas, que cuentan como «la red del hospital» para las rutas del personal (D-41; vacío niega todo). Dentro de Docker el navegador llega a la aplicación por la puerta de enlace de Docker, así que el valor por omisión lista `127.0.0.1/32`, `::1/128`, `172.16.0.0/12` (Linux y Windows) y `192.168.65.0/24` (Docker Desktop para Mac). Para demostrar la negación, redúcelo a un rango que no sea tuyo (por ejemplo `10.99.99.0/24`) y corre `npm run demo` otra vez. |
| `DB_TRUST_SERVER_CERTIFICATE` | `true` por omisión: la base del contenedor usa un certificado autofirmado, así que la aplicación debe confiar en él. Con una base de certificado real, pon `false`. |

### Cuentas de demostración

Todas las cuentas sembradas comparten una contraseña de demostración pública y ficticia: **`demo-hospital-2026`**. Es la única credencial que puede publicarse; solo sirve en las cuentas sembradas de esta versión académica. Las cuentas están en `espanol/DB/007_datos_prueba.sql`; cada una se guarda como un hash Argon2id (D-88). Una cuenta que recepción o el administrador crean durante la demostración empieza con una contraseña generada que se muestra una sola vez; en su primer inicio de sesión la persona debe cambiarla (pantalla UI-C05, D-150). Una contraseña temporal que recepción o el administrador emiten después para quien la olvidó también se muestra una sola vez y también obliga a ese cambio (D-149). El front final cambia la contraseña en `/final/cambiar-contrasena.html`.

| Rol | Valor de acceso (escríbelo tal cual) | Notas |
| --- | --- | --- |
| Administrador | `ADM-00001` | Rutas del personal: solo desde la red del hospital. |
| Recepcionista | `REC-00001`, `REC-00002` | `REC-00003` está inactiva (para mostrar el estado desactivado). |
| Cajero | `CAJ-00001`, `CAJ-00002` | `CAJ-00003` está inactivo. |
| Médico | `DOC-CAR-00001` a `DOC-CAR-00004` (Cardiología) y los otros 36 médicos activos, con un identificador por código de especialidad (`DOC-PED-...`, `DOC-DER-...`, etcétera) | `DOC-DER-00013` está inactivo. |
| Paciente | `anapaula.ibanez@correo.demo`, `camila.rios@correo.demo`, `diego.salazar@correo.demo`, `emilio.castaneda@correo.demo`, `fernanda.castaneda@correo.demo`, `hugo.barajas@correo.demo`, `javier.ramirez@correo.demo`, `lucia.hernandez@correo.demo`, `sofia.mendoza@correo.demo` | `rodrigo.paredes@correo.demo` está inactivo. Los menores no tienen cuenta propia: reserva por ellos un tutor con cuenta. |

Las personas que crea `espanol/DB/pruebas/preparar_demo_llegadas.sql` («Demo Llegada») usan la misma contraseña. Los hashes de token de `acceso_tutor` en la siembra conservan su marcador porque son tokens, no contraseñas.

Las cuentas de los escenarios de la rúbrica («Demo A Escenario», etc., que crea `preparar_escenarios_demo.sql`) y los pacientes «Demo Recetas» (`preparar_demo_recetas.sql`) también usan esta contraseña pública. La tabla final de los escenarios imprime, de cada uno, `acceso_paciente` (el correo con el que inicia sesión su paciente) y `acceso_medico` (el identificador del médico de la cita). El mapa `docs/rubric-3p-map.md` dice qué ruta muestra cada punto de la rúbrica.

| Escenario | Muestra | Quién inicia sesión |
| --- | --- | --- |
| A, B, I | Cancelación con reembolso del 50 %, 0 % y 100 % | El paciente (`acceso_paciente` de la tabla impresa) |
| C, C2, C3 | Falta de pago a las 8 horas: C y C2 ya están vencidos al preparar y C3 vence unos 5 minutos después, frente al público | El paciente; lo aplica el temporizador |
| D | Pago de una cita sin pagar (estado 1 a 2), también «Simular pago rechazado» | El paciente |
| E, E2 | No acudió (estado 2 a 7), que marca el temporizador | El paciente para mirar; nadie para provocarlo |
| F | Solicitud de cancelación del médico ya pendiente: recepción la aprueba y el reembolso es del 100 % | `REC-00001` en sitio (ruta de la decisión); el médico es `acceso_medico` |
| G | Cita pagada de hoy con su llegada, lista para la receta | El médico `acceso_medico` (en sitio) inicia, escribe y cierra; el paciente recibe la receta impresa al cerrar (D-142) |
| H | Dos citas de dos médicos del mismo paciente, para leer la bitácora | El médico `acceso_medico` de H1 (ruta de la bitácora) |

Los médicos DOC-ONC-00030 (su baja se rechaza: tiene una cita futura pagada) y DOC-ONC-00031 (su baja se acepta) están reservados para el guion de SSMS `07_baja_medico.sql`; ninguna preparación los elige, así que no los uses para otra cosa. Los pacientes 10 y 12 de la semilla dan los tickets de la rúbrica, y DOC-MGE-00014 con el paciente 12 dan la bitácora y la lista de recetas.

Para generar un hash de otra contraseña (por ejemplo en una copia de pruebas), corre `DEMO_PASSWORD='<contraseña>' npx tsx scripts/hash-demo-password.ts` desde `app/`.

## 2. Preparar SQL Server en Windows (una sola vez)

1. Abre **SQL Server Configuration Manager** → SQL Server Network Configuration → Protocols for `<tu instancia>` → clic derecho en **TCP/IP** → Enable.
2. Doble clic en **TCP/IP** → pestaña IP Addresses → baja hasta **IPAll**: borra "TCP Dynamic Ports" (déjalo vacío) y escribe `1433` en "TCP Port" → OK.
3. SQL Server Services → clic derecho en **SQL Server (<tu instancia>)** → Restart.
4. En SSMS: clic derecho en el servidor → Properties → Security → elige **SQL Server and Windows Authentication mode** → OK. Reinicia el servicio otra vez (paso 3). Esto permite que la app entre con un usuario de SQL.
5. Comprueba la versión en una New Query: `SELECT @@VERSION;` Debe decir 2019 o posterior.

SQL Server Express usa el nombre de instancia `SQLEXPRESS`, pero la app se conecta por puerto (`DB_SERVER=localhost`, `DB_PORT=1433`), así que el nombre de instancia no se usa. Con el puerto fijo no hace falta el servicio SQL Server Browser.

## 3. Construir la base de datos

1. En SSMS: File → Open → File → `espanol/DB/hospital_completo.sql` → **Execute (F5)**.
2. La pestaña Messages debe terminar sin errores en rojo. Crea la base `Hospital` con tablas, catálogos, funciones, vistas, procedimientos, permisos y datos de prueba.
3. Si `Hospital` ya existe, el script se detiene al inicio y no cambia nada (mensaje "La base Hospital ya existe…"). Para reconstruir en un ensayo, abre y ejecuta primero `espanol/DB/000_reiniciar_base.sql`. **BORRA la base Hospital y todos sus datos.** Después ejecuta de nuevo `hospital_completo.sql`.

Con `sqlcmd` en lugar de SSMS (`-I` es obligatorio: activa QUOTED_IDENTIFIER):

```bash
sqlcmd -S localhost -E -C -I -i espanol\DB\hospital_completo.sql
```

### Actualizar una base existente

Si `Hospital` se construyó con `001`–`007` y quieres conservarla, vuelve a ejecutar primero `espanol/DB/005_procedimientos.sql` (D-91 cambió el procedimiento de reserva), después ejecuta `espanol/DB/008_llegadas.sql` y después `espanol/DB/009_cancelaciones.sql`, en ese orden y cada uno solo, en SSMS o con `sqlcmd -I -i espanol\DB\008_llegadas.sql` y `sqlcmd -I -i espanol\DB\009_cancelaciones.sql` (agrega `-S`, `-E`, `-C` como arriba). Si la base ya tiene `008` y `009` de antes de D-91, vuelve a ejecutar `005_procedimientos.sql`, `008_llegadas.sql` y `009_cancelaciones.sql`, en ese orden y cada uno solo: D-91 cambió el procedimiento de reserva (005), el de registro de llegada (008) y el barrido, las vistas y el historial (009). Ejecutar cualquiera de los dos de nuevo no cambia nada. El script único `hospital_completo.sql` se niega a tocar una base existente, así que no sirve para actualizar. La otra opción es reconstruir: ejecuta `000_reiniciar_base.sql` (borra la base) y luego `hospital_completo.sql`. `008_llegadas.sql` define sus vistas con la lectura del estado anterior a D-91 y `009_cancelaciones.sql` las redefine, así que nunca se vuelve a correr 008 sin correr 009 justo después, y 005 necesita 009 porque el procedimiento de reserva llama a su `usp_marcar_inasistencias`. Después ejecuta `espanol/DB/010_solicitudes_cancelacion.sql`, solo, después de `009`; ejecutarlo de nuevo no cambia nada. Omitir `010` hace que las rutas de solicitud del médico fallen con un 500 `INTERNAL_ERROR`, porque sus procedimientos almacenados no existen.

### Datos de demostración de llegadas

Ejecuta `espanol/DB/pruebas/preparar_demo_llegadas.sql` solo en la base desde la que presentas, justo antes de mostrar las llegadas: `sqlcmd -b -I -d Hospital -i espanol\DB\pruebas\preparar_demo_llegadas.sql`. Crea a las personas "Demo Llegada" y cuatro citas pagadas para hoy, e imprime el folio, el inicio y la ventana de llegada de cada una en hora local. Si lo ejecutas de nuevo el mismo día, no hace nada.

## 4. Poner la contraseña del usuario de la app

El script crea el login `app_hospital` con una contraseña aleatoria que nadie conoce. Pon la tuya en SSMS (New Query):

```sql
ALTER LOGIN app_hospital WITH PASSWORD = N'elige-una-contraseña';
```

Nunca la subas al repositorio. Este login solo puede ejecutar los procedimientos almacenados de la app y leer las vistas del personal, como `vw_agenda_doctor` y `vw_seguimiento_recepcion`; desde 015 ya no lee `vw_pacientes_demo`, `vw_citas_paciente` ni `vw_reembolsos_paciente` (D-51).

## 5. Configurar la app

Copia el archivo de ejemplo y edítalo (Windows PowerShell):

```bash
Copy-Item app\.env.example app\.env
```

Pon estos valores en `app/.env`:

```text
USE_MOCKS=false
DB_SERVER=localhost
DB_PORT=1433
DB_NAME=Hospital
DB_USER=app_hospital
DB_PASSWORD=<la contraseña del paso 4>
DB_TRUST_SERVER_CERTIFICATE=true
```

## 6. Ejecutar

Desde la carpeta del repositorio, ejecuta estos comandos uno por uno (PowerShell 5 no acepta `&&`):

```bash
cd app
npm install
npm run build
npm start
```

Abre http://localhost:3000 (redirige a `/final/index.html`). Revisa http://localhost:3000/api/health: debe mostrar `{"ok":true,"db":"up"}`.

En modo base de datos el servidor también ejecuta un barrido cada 60 segundos (D-89): vence las citas sin pagar que pasaron su plazo de 8 horas, marca como No acudió las consultas pagadas sin llegada 15 minutos después de su inicio y sin consulta iniciada (D-91; sin reembolso, y recepción no la registra) y completa los reembolsos simulados después de `REFUND_SIMULATED_DELAY_MINUTES` (5 por omisión; el retraso es una pregunta abierta en SPEC-013). Por eso la base cambia sola mientras el servidor corre: un reembolso "en proceso" pasa a "completado" unos minutos después. Las lecturas y las cancelaciones aplican por su cuenta la misma inasistencia, así que una cita que ya rebasó ese punto se lee como No acudió antes de que corra el barrido.

## 7. Demostrar el acceso solo desde la red del hospital

D-03, D-09, D-41 y D-122 establecen que la recepcionista, el cajero, el administrador y toda función del médico funcionan solo desde la red del hospital, nunca por acceso remoto ni VPN, y D-134 establece que un inicio de sesión de personal desde fuera se rechaza antes de revisar la contraseña. El servidor revisa la dirección de cada petición en todas las rutas de personal (`/api/staff/...`) antes de leer cualquier dato. Esta revisión complementa las de inicio de sesión y rol, y nunca las sustituye; el inicio de sesión está implementado (pantalla `/login.html`, sección 10). En modo simulado (`USE_MOCKS=true`) se entra con las cuentas de demostración y su contraseña (apartado «Cuentas de demostración»); con `HOSPITAL_NETWORK_CIDRS` vacío toda ruta del personal rechaza todas las peticiones, así que liste las direcciones que cuentan como red del hospital (por ejemplo `127.0.0.1/32,::1/128` en una sola laptop) antes de mostrar las pantallas del personal. Las rutas de pacientes no tienen restricción de red.

Se configura en `app/.env`:

```text
HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128,192.168.50.0/24
TRUSTED_PROXIES=
```

- `HOSPITAL_NETWORK_CIDRS` es una lista separada por comas de las redes que cuentan como "el hospital". `127.0.0.1/32,::1/128` es la propia laptop; agrega la red del salón (aquí `192.168.50.0/24`). Si la lista está vacía, todas las rutas de personal lo niegan todo (falla cerrado).
- Para saber la red de la laptop en Windows, ejecuta `ipconfig` y mira el adaptador Wi-Fi o Ethernet: "Dirección IPv4" (por ejemplo `192.168.50.23`) y "Máscara de subred". Con la máscara `255.255.255.0` la red son los tres primeros números más `/24`, es decir `192.168.50.0/24`.
- Si hay un proxy inverso delante del servidor y **no** está en `TRUSTED_PROXIES`, todos los clientes comparten la dirección del proxy, así que el límite del alta pública (`POST /api/auth/register`, 20 intentos por dirección en 15 minutos) pasa a ser un solo cubo para todos. Lista solo un proxy que controles. Los clientes IPv6 se agrupan por /64.
- Deja `TRUSTED_PROXIES` vacío. Nunca pongas un proxy que no controles, porque el servidor creería el encabezado `X-Forwarded-For` que envíe.
- Reinicia el servidor (`npm start`) después de cada cambio en `app/.env`.
- La primera vez que otros dispositivos se conecten, el firewall de Windows puede pedir permiso para Node.js en redes privadas: permítelo para la demostración.

Usa un `doctorId` que exista (`8` es la Dra. Treviño; mira los ids de demostración en la sección 8) y una fecha `<día-hábil-agendado>` en formato `AAAA-MM-DD` que caiga en un día hábil que agendaste (los médicos atienden de lunes a viernes). Una fecha sin citas devuelve una lista vacía, lo que igualmente prueba el 200. Abajo, `<IP-LAN>` es la dirección IPv4 de la laptop.

| # | Desde | Petición | ¿La LAN está en la lista? | Esperado |
| --- | --- | --- | --- | --- |
| 1 | La laptop | `http://localhost:3000/api/staff/arrivals` | no hace falta (el loopback está en la lista) | 401 `SESSION_INVALID`: la verificación de red pasó; con sesión de recepción es 200 |
| 2 | Un teléfono u otra computadora en el mismo Wi-Fi | `http://<IP-LAN>:3000/api/staff/arrivals` | No | 403 `{"code":"OUTSIDE_HOSPITAL_NETWORK","message":"Disponible solo desde la red del hospital."}` |
| 3 | La otra computadora, con un encabezado falsificado (abajo), con la LAN todavía sin agregar | la misma URL | No | Sigue el 403: el encabezado solo se cree si viene de un proxy de la lista |
| 4 | Igual que 2, después de agregar `192.168.50.0/24` a `HOSPITAL_NETWORK_CIDRS` y reiniciar | la misma URL | Sí | 200 con JSON |
| 5 | La otra computadora | `http://<IP-LAN>:3000/api/specialties` | Cualquiera | 200: las rutas de pacientes no tienen restricción |
| 6 | Los casos 1 a 4 otra vez | `/api/staff/reception-follow-up` | según cada caso | Los mismos resultados que `arrivals` (la agenda del médico no es una excepción: también es solo en sitio, D-122) |
| 7 | Un teléfono en el Wi-Fi, no incluido | `POST /api/auth/login` con `{"access":"DOC-CAR-00001","password":"<cualquiera>"}` | No | 403 `OUTSIDE_HOSPITAL_NETWORK` antes de revisar la contraseña, igual para todo identificador de personal (D-134) |

Ejecuta el caso 3 antes del caso 4. Encabezado falsificado del caso 3, en PowerShell de la otra computadora:

```bash
Invoke-WebRequest -Uri "http://<IP-LAN>:3000/api/staff/arrivals" -Headers @{"X-Forwarded-For"="127.0.0.1"}
```

PowerShell muestra un 403 como error; el cuerpo de la respuesta trae el código de arriba. Esto muestra que la revisión del servidor funciona en un escenario; no prueba la topología real de un hospital (ver `docs/11-hospital-network-access.md`).

## 8. Datos de demostración y validaciones

Pacientes para elegir en el selector de la demostración:

| Paciente | Qué mostrar |
| --- | --- |
| Lucía Hernández Ortega | Adulta con cuenta: agenda cualquier especialidad excepto Pediatría. |
| Mateo Hernández Ortega | Menor de 8 años agendado por Lucía, su tutora: ve Pediatría y solo los médicos que atienden menores. |
| Rodrigo Paredes Luna | Paciente inactivo: el agendado falla con "El paciente no está activo." |

Ids de demostración (base construida desde cero; los valores de identidad son estables en una construcción desde cero):

| Quién | Id | Notas |
| --- | --- | --- |
| Lucía Hernández Ortega (paciente) | 12 | Adulta con cuenta propia. |
| Mateo Hernández Ortega (paciente) | 13 | Menor de 8 años; tutora Lucía. |
| Rodrigo Paredes Luna (paciente) | 15 | Inactivo. |
| Javier Ramírez Soto (paciente) | ver consulta | Adulto con cuenta. |
| Dra. Marisol Treviño Cárdenas (médica) | 8 | Cardiología, Matutino, lunes a viernes, Consultorio 204. |
| Dr. Ramiro Luna Estrada (médico) | 45 | Pediatría, Matutino y vespertino, lunes a viernes. |

`vw_pacientes_demo` lista 16 pacientes. La persona empleada con id 1 es el administrador, así que `doctorId=1` no existe. La Dra. Elena Prieto Garza es la médica de Cardiología que atiende menores: Mateo solo la ve a ella en Cardiología. Si la base no se construyó desde cero, los ids pueden cambiar; búscalos:

```sql
SELECT id, name FROM dbo.vw_pacientes_demo;
SELECT d.id_doctor, dbo.fn_nombre_doctor(d.id_doctor) AS doctor FROM dbo.doctor d ORDER BY doctor;
```

Horarios: los inicios de consulta son cada 30 minutos (07:00 a 12:00 y 14:00 a 19:00 hora local), cada consulta dura 2 horas y las opciones se traslapan. Después de agendar las 08:00, los inicios traslapados de ese médico desaparecen de la lista.

Valeria Hernández Ortega (18 años, sin cuenta propia) no está en el selector porque una tutora no puede agendar por ella (D-67).

Agendado sugerido: Cardiología, Dra. Marisol Treviño Cárdenas (id 8), un día hábil con al menos 48 horas de anticipación. La confirmación muestra: folio `CIT-AAAA-NNNNNN`, estado "Agendada pendiente de pago", una línea de captura (referencia de pago) de 20 dígitos, el plazo de pago de 8 horas y el precio.

Las 9 validaciones (los mensajes vienen de `app/server/errors.ts`):

| Regla | Mensaje | Cómo provocarla |
| --- | --- | --- |
| Horario ya ocupado | El horario ya fue ocupado. Elige otro horario. | Agenda el mismo horario dos veces (con dos pacientes distintos). |
| Fuera de la agenda del médico | El horario está fuera de la agenda del médico. | Solicitud directa con una hora fuera de los turnos del médico. |
| Menos de 48 h | La cita debe agendarse con al menos 48 horas de anticipación. | Solicitud directa con inicio a menos de 48 horas. |
| Más de 3 meses | La cita no puede agendarse con más de 3 meses de anticipación. | Solicitud directa con inicio a más de 3 meses. |
| Cita pendiente con el mismo médico | Ya existe una cita pendiente con este médico. | Agenda dos veces con el mismo médico y el mismo paciente. |
| Edad frente a especialidad | La especialidad no corresponde a la edad del paciente. | Una adulta elige Pediatría con una solicitud directa, o un menor con un médico que no atiende menores. |
| Paciente inactivo | El paciente no está activo. | Elige a Rodrigo Paredes Luna, o envía `patientId` 15. |
| Médico o especialidad inactivos | El médico o la especialidad no está disponible. | Solicitud directa con el médico inactivo `doctorId` 20 (DOC-DER-00013) y `specialtyId` 2; los datos de prueba no tienen una especialidad inactiva. |
| Datos inválidos | Los datos enviados no son válidos. | Solicitud directa con un campo faltante o mal formado. |

"Solicitud directa" significa enviar la petición sin usar la pantalla; la subsección siguiente da los comandos exactos.

### Demostración sin las pantallas (solicitudes directas)

Úsala cuando las pantallas del paciente aún no estén integradas, o como respaldo. El servidor debe estar corriendo (sección 6). Cambia `2026-12-07` por un día hábil con al menos 2 días de anticipación (los médicos atienden de lunes a viernes) y usa un `startAt` exacto devuelto por el paso 4. La especialidad `1` es Cardiología en una base construida desde cero (es la primera que inserta `espanol/DB/002_catalogos.sql`); Dermatología es la `2`.

Windows PowerShell:

```bash
Invoke-RestMethod http://localhost:3000/api/demo/patients
Invoke-RestMethod "http://localhost:3000/api/specialties?patientId=12"
Invoke-RestMethod "http://localhost:3000/api/doctors?specialtyId=1&patientId=12"
Invoke-RestMethod "http://localhost:3000/api/doctors/8/slots?date=2026-12-07"
Invoke-RestMethod -Method Post -Uri http://localhost:3000/api/appointments -ContentType 'application/json' -Body '{"patientId":12,"doctorId":8,"specialtyId":1,"startAt":"2026-12-07T08:00:00-06:00"}'
Invoke-RestMethod http://localhost:3000/api/patients/12/appointments
```

macOS o Linux (sin `curl`; `node -e` con `fetch`, Node 18 o posterior). Cada comando imprime el estado HTTP y el cuerpo:

```bash
node -e "fetch('http://localhost:3000/api/demo/patients').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/specialties?patientId=12').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/doctors?specialtyId=1&patientId=12').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/doctors/8/slots?date=2026-12-07').then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/appointments',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({patientId:12,doctorId:8,specialtyId:1,startAt:'2026-12-07T08:00:00-06:00'})}).then(async r=>console.log(r.status,await r.text()))"
node -e "fetch('http://localhost:3000/api/patients/12/appointments').then(async r=>console.log(r.status,await r.text()))"
```

> Desde el módulo de identidad (SPEC-009), estas peticiones necesitan un paciente con sesión iniciada (sección 10, «Identidad y sesiones»): `GET /api/demo/patients` ahora responde solo con `USE_MOCKS=true` (404 con base de datos) y un `patientId` debe ser el paciente de la sesión o un menor vinculado.

1. `GET /api/demo/patients`: los 16 pacientes de demostración (solo en modo simulado).
2. `GET /api/specialties?patientId=12`: las especialidades que Lucía puede agendar.
3. `GET /api/doctors?specialtyId=1&patientId=12`: los médicos de Cardiología.
4. `GET /api/doctors/8/slots?date=...`: los horarios libres de la Dra. Treviño ese día.
5. `POST /api/appointments`: el agendado. Esperado: 201 con un `folio`, estado "Agendada pendiente de pago", una `paymentReference` de 20 dígitos, un `paymentDeadline` y precio 850.
6. `GET /api/patients/12/appointments`: aparece la cita nueva.

Para provocar cada validación, repite el paso 5 con los cambios de abajo (las validaciones se ejecutan en este orden). PowerShell muestra una respuesta no 2xx como error; para leer su cuerpo, envuelve la llamada: `try { Invoke-RestMethod ... } catch { $_.ErrorDetails.Message }`. Con `node -e` el cuerpo ya se imprime.

| Validación | Cambio a la solicitud del paso 5 | Esperado |
| --- | --- | --- |
| `PENDING_WITH_SAME_DOCTOR` | Envía la misma solicitud otra vez después del paso 5. | 409 |
| `PATIENT_INACTIVE` | `patientId` 15 (Rodrigo). | 403 |
| `DOCTOR_OR_SPECIALTY_INACTIVE` | `doctorId` 20 y `specialtyId` 2: el médico inactivo DOC-DER-00013 (Dermatología). Los datos de prueba no tienen una especialidad inactiva. | 422 |
| `AGE_SPECIALTY_MISMATCH` | `patientId` 13 (Mateo, menor) con `doctorId` 8, que no atiende menores. | 422 |
| `OUTSIDE_DOCTOR_SCHEDULE` | `startAt` a las `06:00` de un día hábil. | 422 |
| `TOO_SOON_48H` | Un `startAt` con la fecha de mañana a las `08:00` (mañana debe ser día hábil). | 422 |
| `TOO_FAR_3_MONTHS` | Un día hábil dentro de 4 meses a las `08:00`. | 422 |
| `VALIDATION_ERROR` | `startAt` con minutos fuera de la rejilla de 30 minutos, como `T08:15:00-06:00`. | 400 |
| `SLOT_TAKEN` | Después de que Lucía lo agendó en el paso 5, repite la solicitud con `patientId` 10 (Javier) y el mismo `startAt`. Funciona solo si Javier no tiene una cita pendiente con el médico 8 (si la tiene, obtienes `PENDING_WITH_SAME_DOCTOR`); busca su id como en la consulta de arriba. | 409 |

Si un resultado difiere, recuerda que los ids corresponden a una base construida desde cero.

## 9. Mostrar las partes de la base en SSMS

Abre una New Query sobre la base `Hospital` y ejecuta cada bloque.

1. Las 4 funciones (las horas son UTC; hora local = UTC − 6 h):

```sql
SELECT dbo.fn_edad_paciente('2018-03-15', CAST(SYSUTCDATETIME() AS date)) AS edad;
SELECT dbo.fn_porcentaje_reembolso(SYSUTCDATETIME(), DATEADD(DAY, 3, SYSUTCDATETIME()), 1) AS porcentaje;
SELECT TOP 10 * FROM dbo.fn_horarios_doctor(8, SYSUTCDATETIME(), DATEADD(DAY, 7, SYSUTCDATETIME()), SYSUTCDATETIME());
SELECT dbo.fn_total_venta(1) AS total;
```

El lienzo usa además tres funciones: `fn_horarios_especialidad` (horarios por especialidad), `fn_proxima_fecha_doctor` (la próxima fecha disponible de un médico) y `fn_horarios_por_dia` (horarios por día).

2. Las 3 vistas:

```sql
SELECT TOP 10 * FROM dbo.vw_agenda_doctor;
SELECT TOP 10 * FROM dbo.vw_citas_paciente;
SELECT TOP 10 * FROM dbo.vw_seguimiento_recepcion;
```

También existen `vw_bitacora_estado_cita` (la bitácora de estados de la cita) y la vista de demostración `vw_pacientes_demo`.

3. Conteo de filas por tabla. Todas las tablas tienen 10 filas o más, salvo los catálogos fijos `rol`, `turno`, `estado_cita` y `politica_cancelacion` (IQ-06):

```sql
SELECT t.name, SUM(p.rows) AS filas
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name ORDER BY t.name;
```

4. El modelo normalizado: abre `espanol/DB/normalizacion.md`.
5. Las citas sin pagar vencen a las 8 horas. Antes de la demostración, ejecuta como administrador (el login `sa` o tu usuario de Windows): `EXEC usp_vencer_citas;`. Las vistas ya muestran las vencidas como "Cancelada por falta de pago".

**Escenarios de demostración para SSMS.** Para mostrar los barridos, las cancelaciones, los cambios de estado y los disparadores de la bitácora con datos preparados, corre `espanol/DB/pruebas/preparar_escenarios_demo.sql` y después los guiones de `espanol/DB/pruebas/demo_ssms/`; su orden, lo que muestra cada uno y cómo correrlos contra el contenedor de Docker están en [espanol/DB/pruebas/demo_ssms/README.md](../../espanol/DB/pruebas/demo_ssms/README.md). Detén antes la aplicación (`npm run demo -- stop-app`): su temporizador correría los barridos antes que los guiones. Para la rúbrica del tercer parcial, la misma carpeta tiene los guiones 07 a 10 (baja de médico, las lecturas de la rúbrica, el barrido del servidor, el trigger del catálogo) y `preparar_demo_recetas.sql`; `npm run demo:scenarios` (Docker) o `npm run demo:local-reset` (laptop, `scripts/demo-db.mjs`) corren la preparación con un comando. El front corre sobre la API; solo la lista de recetas del médico con todo el historial y la bitácora de pacientes todavía no usan las rutas nuevas, así que esos dos puntos se muestran por la API (`app/server/requests.http`) y SSMS: véase `docs/rubric-3p-map.md`.

Si un ejemplo de función da error, revisa sus parámetros en `espanol/DB/glosario.md` o en `espanol/DB/003_funciones.sql`.

## 10. Para desarrolladores (mapeo de rutas)

- Los parámetros de los procedimientos están en español; las rutas los pasan mediante las constantes `PARAMS` de `app/server/dbNames.ts`: `patientId` → `@id_paciente`, `doctorId` → `@id_doctor`, `specialtyId` → `@id_especialidad`, `date` → `@fecha`, `startAt` → `@fecha_inicio`.
- `GET /api/doctors` también reenvía un `patientId` opcional.
- Las columnas del resultado ya usan los nombres del contrato (`id`, `code`, `name`, `price`, `shift`, `days`, `startAt`, `endAt`, `folio`, `status`, `paymentReference`, `paymentDeadline`).
- Los instantes llegan de SQL Server como `datetime2` en UTC; las rutas los formatean con `toOffsetIso` (`-06:00`).
- Códigos de error (`app/server/errors.ts`): `51001`–`51009` vienen de los procedimientos almacenados (las 9 validaciones de la sección 8), más `NOT_FOUND` (404, ruta `/api` desconocida), `OUTSIDE_HOSPITAL_NETWORK` (403), `DB_UNAVAILABLE` (503, base de datos caída), `AGENDA_BUSY` (503, bloqueo de agendado ocupado, SQL 51010) e `INTERNAL_ERROR` (500).
- Endpoints de personal (solo desde la red del hospital para todo rol, el médico incluido, sección 7: D-122): `GET /api/staff/doctor-agenda?doctorId=&date=` (vista `vw_agenda_doctor`; un médico lee su propia agenda, en sitio) y `GET /api/staff/reception-follow-up` (vista `vw_seguimiento_recepcion`; solo con sesión de recepción, porque lista a los pacientes de todos los médicos; el médico lee su propia agenda).
- Llegadas (módulo M4, script de la base `008_llegadas.sql`): `GET /api/staff/arrivals` y `POST /api/staff/arrivals`, solo desde la red del hospital. Quien llama debe ser una recepcionista con sesión iniciada (sesión y rol, SPEC-009); el actor registrado es el identificador de la sesión. Códigos: `CHECKIN_NOT_PAID` (51011, 422), `CHECKIN_ALREADY_DONE` (51012, 409), `CHECKIN_WRONG_STATUS` (51013, 422), `CHECKIN_OUTSIDE_WINDOW` (51014, 422), `CHECKIN_GUARDIAN_REQUIRED` (51015, 422); un error de formulario es 51009 (400) y una agenda ocupada 51010 (503). Si la cuenta de la sesión deja de ser válida a mitad de la petición, 51016 se responde como 401 `SESSION_INVALID`. Las pantallas de Recepción las construye el bloque 3.
- Bloque 6 (migración `043_administracion_bitacoras_busqueda.sql`; solo administrador, en sitio, actor tomado de la sesión; los ejemplos están en `app/server/requests.http`): catálogos `GET|POST /api/staff/admin/specialties`, `PATCH .../specialties/:id` (nunca el código), `POST .../specialties/:id/status`; `GET|POST /api/staff/admin/rooms`, `GET .../rooms/occupancy?roomId=`, `PATCH .../rooms/:id`, `POST .../rooms/:id/status` (los consultorios y la edición de medicamentos están construidos antes de la decisión del dueño sobre P-02); `GET|POST /api/staff/admin/medications`, `PATCH .../medications/:id`, `POST .../medications/:id/status`, `POST .../medications/:id/stock-entries` (motivo opcional) y `.../stock-adjustments` (motivo obligatorio, D-119 punto 4; un motivo ausente es 422 `STOCK_RULE`), `GET .../stock-movements?medicationId=&page=&pageSize=`; `GET|POST /api/staff/admin/services`, `PATCH .../services/:id` (también activa y desactiva; `requiere_receta` no se expone). Cada escritura responde la fila completa leída de nuevo de su vista (201 al crear). Lecturas: `GET /api/staff/admin/logs/account-events?from=&to=&type=&account=&page=&pageSize=` (nunca el texto tecleado en un inicio de sesión fallido), `GET /api/staff/admin/records/search?q=` (2 a 100 caracteres; pacientes y clientes sin cuenta en dos listas, nunca por el número interno), `GET /api/staff/admin/records/walk-ins/:id` (404 `WALK_IN_RECORD_NOT_FOUND`, 51360) y `guardianLinks` en el expediente del paciente. A12: los campos `*Label` en español viajan junto a los códigos (los fija el servidor, `app/server/adminLabels.ts`). No construido (bloque 7, 51370-51379 reservado): el alta y la reutilización de clientes sin cuenta por recepción, la búsqueda por teléfono en caja y los datos de demostración.
- Bloque de rúbrica (migración `038_rubrica_3p.sql`; todas en sitio, con el actor tomado de la sesión): `GET /api/staff/doctor/patient-log?patientId=` o `?name=` (médico; `page`, `pageSize`), `GET /api/staff/doctor/prescriptions` (médico; todo el historial, `from`, `to`, `q`, `page`, `pageSize`), `GET /api/staff/tickets/patients/:id` (recepción y administrador; `PatientTicket`, 404 `TICKET_PATIENT_NOT_FOUND`), y `POST /api/staff/reception/staff/:employeeId/status` ahora responde 409 `DOCTOR_DEACTIVATION_BLOCKED` con los `folios` que bloquean. `GET /api/patients/:id/refunds` ya no ejecuta el barrido antes de leer: lee el estado efectivo y pide un barrido después, así que no responde 503 mientras se retiene el candado de la agenda. Se ajustó el pool de la conexión a la base (`max` 20, tiempos de espera de 15 segundos) y `DB_UNAVAILABLE` sigue siendo el error de una base que no responde. Ejemplos de cada petición: sección 4d de `app/server/requests.http`. Las citas del médico por nombre siguen en SSMS.
- Bloque 4: rutas del doctor, del paciente y públicas (migración `041_medico_paciente_publico.sql`; errores SQL 51301-51311, bloque de códigos 51300-51319). Doctor, solo desde la red del hospital, con el actor tomado de la sesión: `GET /api/staff/doctor/profile` (`DoctorProfile`), `GET /api/staff/doctor/patient-file/:folio?date=` (`DoctorPatientFile`, el contrato del front de la rama de Diego, leído por el folio de una cita de este doctor; 404 `RECORD_APPOINTMENT_NOT_FOUND` para un folio que no existe o es de otro doctor, 409 `RECORD_NOT_OPEN` para una cita propia fuera de su ventana de D-24), `GET /api/staff/doctor/patients/:patientId/service-results/:requestId` (`PatientServiceResult`; 404 `SERVICE_RESULT_NOT_FOUND`) y `GET /api/staff/doctor/consultations/:folio/incomplete-case` (`IncompleteCaseDetail`; 404 `INCOMPLETE_CASE_NOT_FOUND`); `GET /api/staff/doctor/consultations` también acepta `from` y `to` (sin tope de días) y sus filas llevan `patientId`; guardar una consulta acepta `allergies` (400 `ALLERGY_LINE_DUPLICATED`; el cierre copia las líneas guardadas por última vez y no recibe ninguna) y la receta lleva `patientId`, `outcome` y `allergies`. Paciente: `POST /api/appointments/:folio/incomplete-refund` (`IncompleteRefundResult`; 409 `INCOMPLETE_CASE_NOT_AWAITING`, 409 `INCOMPLETE_CASE_NO_PAYMENT`) y `GET /api/me` (`OwnPatientAccount`, sin caché, cerrada mientras hay un cambio de contraseña pendiente). Públicas, sin sesión: `POST /api/public/appointment-payment/lookup` y `/pay` (folio y referencia de 20 dígitos en el cuerpo; solo regresan monto, moneda, fecha límite y estado; toda pareja fallida es 404 `PUBLIC_PAYMENT_NOT_FOUND`; `/pay` exige `Idempotency-Key`; límites `PUBLIC_PAYMENT_MAX_PER_ADDRESS`, `PUBLIC_PAYMENT_MAX_FAILURES_PER_FOLIO` y `PUBLIC_PAYMENT_WINDOW_MINUTES` en `.env.example`, PROVISIONALES; solo el límite por dirección frena las adivinanzas, el contador de fallos por folio solo cambia el 404 de una pareja incorrecta por un 429 y nunca bloquea la pareja correcta), `POST /api/auth/former-minor/lookup` y `/activate` (D-68; 409 `FORMER_MINOR_NOT_ELIGIBLE`). Recepción: `POST /api/staff/reception/patients/:patientId/portal-access` (`PortalAccessEnabled`, contraseña temporal mostrada una vez, D-150; 409 `PORTAL_ACCESS_NOT_ALLOWED`). El alta propia con la CURP de un registro sin cuenta ahora responde `CURP_RECORD_WITHOUT_ACCOUNT` (51063, D-137). La lista de citas, los beneficios de cita gratuita y los horarios ganaron campos (ver `shared/contract.ts`). Ejemplos: `app/server/requests.http`. Las recetas emitidas del doctor y la bitácora del paciente son del bloque de rúbrica (`doctorRecords.ts`), no de este.
- Bloque 5: recepción (migración `042_recepcion_pacientes_registro_bajas.sql`; errores SQL 51340-51344, bloque de códigos 51340-51349). Todo bajo `/api/staff`, así que primero se aplica la red del hospital y luego sesión y rol de recepcionista; el actor es el token de la sesión (estos procedimientos reciben `@hash_token`; los de recepción más antiguos reciben `@identificador_*`). `GET /reception/patients/search?q=` (de 3 a 100 caracteres; CURP, folio `CIT-`/`SRV-`, correo, teléfono o nombre, nunca el id interno; `ReceptionPatientSearchItem[]`), `GET /reception/patients/:patientId` (`ReceptionPatientRecord`, sin contenido clínico), `POST /reception/patients/:patientId/status` (`{active, reason}`; 409 `PATIENT_DEACTIVATION_PENDING` con `folios` o `PATIENT_DEACTIVATION_GUARDIAN`, D-125; una baja cierra las sesiones de la cuenta), `POST /reception/patients/:patientId/appointments` (`{doctorId, specialtyId, startAt}`; 201 `BookAppointmentResponse`), `POST /reception/minors` (`{guardianPatientId, curp, names, lastName1, lastName2?, birthDate, gender, relationship}`; 201; 422 `GUARDIAN_NOT_ELIGIBLE`, PROVISIONAL), `POST /reception/technicians/:technicianId/status` (`{active, reason}`; 409 `TECHNICIAN_DEACTIVATION_BLOCKED` con `folios`, D-126; 404 `TECHNICIAN_NOT_FOUND`), `GET /reception/appointments/:folio` (`ReceptionAppointmentDetail` con el historial de estados, sin su motivo: lectura PROVISIONAL, pregunta abierta 7.6 de `plans/2026-12-09-block-5-open-questions.md`), `GET /reception/service-requests/:id` (`ReceptionServiceDetail`), `GET /reception/free-replacements` (`ReceptionFreeReplacementItem[]`), `GET /reception/specialties?patientId=` y `GET /reception/doctors?specialtyId=&patientId=`. Cambian: `GET /arrival-registry` recibe `date` o `from`/`to` (máximo 93 días), `kind`, `status` y `q` y ahora incluye servicios; `GET /services/today` agrega `isMinor`, `guardianId`, `guardianName` y `windowOpen` (la ventana de llegada de D-83); `GET /reception/consultations-in-progress` lista también una consulta nunca iniciada (`startedAt` nulo, nuevo `arrivedAt`, D-140) y `POST /reception/consultations/:folio/incomplete` la acepta con `careProvided` `none` (PROVISIONAL); `GET /reception/staff?kind=technician` lista técnicos, también los inactivos. Una baja o un cambio de horario bloqueado (`DOCTOR_DEACTIVATION_BLOCKED`, `SCHEDULE_STRANDS_APPOINTMENTS`, `PATIENT_DEACTIVATION_PENDING`, `TECHNICIAN_DEACTIVATION_BLOCKED`) devuelve `{code, message, folios}`.
- Cancelaciones (script de la base `009_cancelaciones.sql`, SPEC-013). Rutas del paciente, sin verificación de red, que exigen una sesión de paciente y toman al paciente de ella (SPEC-009): `GET /api/appointments/:folio/cancellation` (vista previa del reembolso: `CancellationPreview`), `POST /api/appointments/:folio/cancel` (`CancelAppointmentResponse`) y `GET /api/patients/:id/refunds` (`RefundItem[]`, del más reciente al más antiguo); un `patientId` en la consulta o el cuerpo (o el `:id` de la ruta) es solo un selector y debe ser el paciente de la sesión o un menor vinculado, si no, 403 `PATIENT_ACCESS_DENIED`. Rutas del personal, solo desde la red del hospital, para una recepcionista con sesión: `POST /api/staff/appointments/:folio/cancel` (sin cuerpo; el actor es la recepcionista de la sesión) y `GET /api/staff/cancellations/recent` (`RecentCancellationItem[]`). Bandas de reembolso (RN-07): 48 horas o más antes del inicio, 100%; de 24 a menos de 48 horas, 50%; menos de 24 horas, 0%; en el momento del inicio o después la cita no se puede cancelar. Los seguimientos y reemplazos gratuitos (D-80) no dan reembolso y recepción no puede cancelarlos. Códigos: `CANCEL_NOT_ALLOWED` (51017, 409), `CANCEL_AFTER_START` (51018, 422), `APPOINTMENT_NOT_FOUND` (51019, 404), `REFUND_ALREADY_EXISTS` (51020, 409) y `CANCEL_ACCOUNT_UNAUTHORIZED` (51021, 403).
- Solicitudes de cancelación del médico (script de la base `010_solicitudes_cancelacion.sql`, SPEC-014, D-36): el médico solicita y recepción decide; las rutas del médico y las de recepción funcionan solo desde la red del hospital (D-122). El médico y recepción son las cuentas con sesión iniciada de cada rol (SPEC-009). Rutas: `POST /api/staff/doctor/cancellation-requests` con `{"folio":"CIT-2026-000001","reason":"..."}` (201, de 1 a 300 caracteres), `GET /api/staff/doctor/cancellation-requests` (`DoctorCancellationRequestItem[]`; `isOpen` da la marca de la agenda), `GET /api/staff/reception/cancellation-requests` (`ReceptionCancellationRequestItem[]`, `canDecide`) y `POST /api/staff/reception/cancellation-requests/:id/decision` con `{"decision":"approve"}` o `{"decision":"reject","reason":"..."}` (rechazar exige motivo; aprobar cancela la cita al estatus 5 y crea el reembolso del 100 % en proceso; en una cita gratuita de seguimiento o de reemplazo (D-80) la solicitud se rechaza y aprobar una pendiente responde `CANCEL_REQUEST_NOT_ALLOWED` (51023), así que recepción solo puede rechazarla: lectura de P-34 aceptada por el dueño el 2026-12-05 para fusionar, la pregunta sigue abierta). Códigos: `CANCEL_REQUEST_NOT_ALLOWED` (51023, 422), `CANCEL_REQUEST_ALREADY_PENDING` (51024, 409), `CANCEL_REQUEST_NOT_PENDING` (51025, 409), `CANCEL_REQUEST_APPOINTMENT_CHANGED` (51026, 409) y `CANCEL_REQUEST_TOO_LATE` (51027, 422); un folio o una solicitud desconocidos dan `APPOINTMENT_NOT_FOUND` (51019, 404) con un texto propio del rol. Si la cuenta de la sesión deja de ser válida a mitad de la petición, 51022 se responde como 401 `SESSION_INVALID`; los roles se aplican, así que un médico no puede aprobar y recepción no puede solicitar.
- Identidad y sesiones (módulo M1, script de la base `013_identidad_sesiones.sql`, SPEC-009): `POST /api/auth/login` (cuerpo `{"access":"<correo o identificador del personal>","password":"..."}`), `POST /api/auth/logout`, `GET /api/auth/session`, `PATCH /api/me/email` y `PATCH /api/me/password` (paciente), `PATCH /api/staff/me/contact` y `PATCH /api/staff/me/password` (médico), `GET /api/staff/admin/receptionist-accounts` con `POST .../:accountId/deactivate` y `/reactivate` (administración) y `POST /api/staff/reception/staff/:employeeId/status` (recepción; la baja de un médico se rechaza hasta que el módulo M2 aporte la revisión de las citas futuras, REC-35). Contraseña temporal nueva para una cuenta existente (bloque 3, `040_contrasena_temporal.sql`, D-136, D-149): `POST /api/staff/reception/staff/:employeeId/temporary-password` (doctor o cajero), `POST /api/staff/reception/patients/:patientId/temporary-password` (paciente, o un tutor que es paciente) y `POST /api/staff/admin/receptionist-accounts/:accountId/temporary-password` (administrador, solo recepcionistas); sin cuerpo, la respuesta lleva la contraseña una sola vez con `Cache-Control: no-store`, se revocan las sesiones de la cuenta y su titular debe cambiarla en el siguiente inicio de sesión (D-150); «¿Olvidó su contraseña?» no tiene ruta del servidor. La sesión es un token opaco en una cookie `HttpOnly`; la base solo guarda su SHA-256 y las contraseñas se procesan con Argon2id en el servidor (D-88). Todo POST, PATCH, PUT y DELETE necesita un `Origin` que esté en `APP_ORIGIN` o que sea igual al `Host` de la petición (un navegador de otro dispositivo por HTTP simple no envía `Sec-Fetch-Site`, así que la demostración desde una dirección de la red local funciona sin listarla; el servidor de desarrollo de Vite alcanzado por dirección de la red local sí debe listarse) o `Sec-Fetch-Site: same-origin`, si no, 403 `ORIGIN_REJECTED`. El orden en las rutas del personal es red, sesión y rol. Códigos (los números 51075 a 51083 son un bloque provisional): `SESSION_INVALID` (51075, 401), `ACCOUNT_INACTIVE` (51076, 403), `PASSWORD_STALE` (51077, 409), `EMAIL_TAKEN` (51078, 409), `ACCOUNT_ACTION_NOT_ALLOWED` (51079, 403), `ACCOUNT_STATE_UNCHANGED` (51080, 409), `ACCOUNT_NOT_FOUND` (51081, 404), `PATIENT_ACCESS_DENIED` (51082, 403) y `TEMPORARY_PASSWORD_ACCOUNT_INACTIVE` (51290, 409, PROVISIONAL; bloque 51290–51299 de `040`); solo de la aplicación: `LOGIN_FORMAT_INVALID` (400), `LOGIN_FAILED` (401), `CURRENT_PASSWORD_WRONG` (403), `FORBIDDEN_ROLE` (403), `ORIGIN_REJECTED` (403) y `RATE_LIMITED` (429, el bloqueo de D-103, provisional hasta Q-2).
- Variables de entorno del módulo de identidad (todas en `app/.env.example`): `APP_ORIGIN`, `SESSION_COOKIE_NAME`, `SESSION_COOKIE_SAMESITE`, `SESSION_COOKIE_SECURE`, `SESSION_IDLE_MINUTES_STAFF` (por omisión 15) y `SESSION_IDLE_MINUTES_PATIENT` (por omisión 30) (vencimiento por inactividad según el rol, D-135; vacío lo desactiva para ese grupo, solo para pruebas) y `SESSION_MAX_MINUTES` (vida absoluta desde el inicio de sesión, por omisión 480 minutos = 8 horas, D-103; vacío significa sin límite), `PASSWORD_REVOKE_OTHER_SESSIONS`, `LOGIN_THROTTLE_MAX_ATTEMPTS` y `LOGIN_THROTTLE_WINDOW_MINUTES` (por omisión 5 y 15, D-103: 5 fallos consecutivos (desde el último éxito, sin límite de tiempo) del mismo valor de acceso, desde cualquier dirección, rechazan ese valor durante los 15 minutos completos contados desde el 5.º fallo con `RATE_LIMITED`, y cada 5.º fallo de la racha inicia un bloqueo nuevo; los intentos concurrentes se serializan por valor de acceso dentro del proceso; vacío significa apagado). `STAFF_ROLES_NETWORK_ONLY` y `SESSION_IDLE_MINUTES` ya no existen: todo rol del personal entra solo en sitio (D-122, D-134) y el servidor ignora ambas con un aviso al arrancar si un `app/.env` todavía las trae, así que hay que borrarlas. `DEMO_RECEPTIONIST_LOGIN` y `DEMO_DOCTOR_LOGIN` ya no existen (D-87 terminó). La pantalla de inicio de sesión (UI-C01, `/login.html`) y las funciones de sesión de `api.ts` ya están: cada pantalla muestra el nombre y «Cerrar sesión», un 401 `SESSION_INVALID` lleva al navegador a la pantalla de inicio de sesión y cerrar sesión borra el paciente y la última cita guardados en el navegador. En modo simulado se entra con las cuentas de demostración (por ejemplo `paciente.demo@correo.demo` o `REC-00001`, contraseña `demo-hospital-2026`); los roles del personal también necesitan que `HOSPITAL_NETWORK_CIDRS` incluya la dirección del navegador.
- Cuentas de demostración: con `USE_MOCKS=true` hay cuentas ficticias que siguen las mismas reglas que las de la base: `paciente.demo@correo.demo` (paciente 1 y el menor vinculado 2), `otro.demo@correo.demo` (paciente 3), `REC-00001`, `REC-00002` (destino para la administración), `REC-00003` (inactiva), `DOC-MGE-00001`, `CAJ-00001`, `CAJ-00002` y `ADM-00001`, todas con la contraseña ficticia de demostración `demo-hospital-2026` (no es un secreto). Con la base de datos, las cuentas sembradas llevan el hash Argon2id de la misma contraseña pública de demostración (sección «Cuentas de demostración», arriba). Las cuentas que crean las altas simuladas (un recepcionista, un cajero o un paciente con correo de acceso) también inician sesión, con la contraseña inicial que recibieron y la marca de D-150, y aparecen en las listas.
- Pruebas de Node: `npm test` en `app/` (modo simulado, sin base de datos): hash de contraseñas, formato del acceso, dirección del cliente, la cadena red, sesión y rol, el sujeto tomado de la sesión y las rutas de credenciales propias y estado de cuentas.
- Al arrancar, el servidor se niega a iniciar si `USE_MOCKS` no es exactamente `true` o `false`, y avisa si el login de la base es `sysadmin` o `db_owner`.
- Pruebas de agendado: `espanol/DB/pruebas/prueba_agendar_cita.sql`. Ejecútalo solo en una base reconstruida para el ensayo: agrega filas con el prefijo "Prueba".
- Todos los archivos de `espanol/DB/pruebas/` excepto los de demostración deben ejecutarse en una copia de prueba de la base, con `-d <copia>`, y se niegan a correr en `Hospital`. Las excepciones son para la base desde la que presentas: `preparar_demo_llegadas.sql` (sección 3), `preparar_escenarios_demo.sql` y los guiones de `demo_ssms/` (sección 9), que corren en `Hospital`; los guiones 05 y 06 de `demo_ssms/` deshacen lo que intentan. Los tres scripts de concurrencia, `prueba_concurrencia.sh`, `prueba_concurrencia_cancelacion.sh` y `prueba_concurrencia_solicitud.sh`, reciben el nombre de la base de prueba como primer argumento.

## 11. Lista de verificación del ensayo

- [ ] La versión de SQL Server es 2019 o posterior.
- [ ] TCP/IP en el puerto 1433 y la autenticación mixta están activos, y el servicio se reinició.
- [ ] `hospital_completo.sql` se ejecutó sin errores.
- [ ] La contraseña de `app_hospital` está puesta.
- [ ] `app/.env` está lleno y nunca se sube al repositorio.
- [ ] `npm install`, `npm run build` y `npm start` funcionan.
- [ ] `/api/health` muestra `db` up.
- [ ] Una cita agendada (por la pantalla o con la solicitud directa) y visible en "Mis citas" o en `GET /api/patients/12/appointments`.
- [ ] Al menos tres errores de validación provocados.
- [ ] Funciones, vistas, conteo de filas y la nota de normalización mostrados en SSMS.
- [ ] Todos saben reconstruir: ejecutar `000_reiniciar_base.sql` y luego `hospital_completo.sql`.
- [ ] No ejecutes `espanol/DB/pruebas/` en la base desde la que presentas (las pruebas agregan filas "Prueba"); reconstruye después de probar.

## 12. Lo que esta versión académica no implementa

- La mitad de frontend del corte de identidad: el servidor y `espanol/DB/015_corte_identidad.sql` ya toman la cuenta y al paciente de la sesión (`usp_agendar_cita`, `usp_cancelar_cita` y `usp_vista_previa_cancelacion` exigen `@id_cuenta_actor`, y el inicio de sesión de la aplicación no puede leer `vw_pacientes_demo`, `vw_citas_paciente` ni `vw_reembolsos_paciente`), y las pantallas ya inician sesión con UI-C01 y toman los pacientes de la sesión (SPEC-009, «Verificación y resultado»). Los atributos finales de la cookie están abiertos (Q-2); el vencimiento por inactividad sigue D-135 (15 minutos para el personal, 30 para los pacientes), y el límite de intentos y la vida de 8 horas son provisionales (D-103).
- Protección contra agendados abusivos o repetidos (límite de peticiones).
- Un actor autenticado en el historial de estados de la cita: los agendados desde la app registran la cuenta de la sesión (la del paciente o la del tutor) mediante el `@id_cuenta_actor` obligatorio de `usp_agendar_cita` (015).
- HTTPS entre el navegador y el servidor (`SESSION_COOKIE_SECURE=true` cuando el sitio lo use).
- El endurecimiento que el escaneo de seguridad del 2026-12-07 dejó pendiente (SPEC-021, «Verificación y resultado»): un límite por dirección en `POST /api/auth/login` antes del hash; una lista de valores permitidos de `Host` construida con `APP_ORIGIN` contra el reenlace de DNS; un límite agregado por prefijo IPv6 y un tope global de altas propias; y un manejador `pageshow` en `app/web` para que una página restaurada de la caché de ida y vuelta después de cerrar sesión no muestre datos del paciente.
- Los puntos que el mismo escaneo dejó al propietario (obligar a cambiar una primera contraseña generada y el cambio de contraseña propia de recepción, caja y administración están construidos desde D-150): el bloqueo por valor de acceso desde cualquier dirección, que permite a cualquiera bloquear una cuenta 15 minutos (CA-18 de SPEC-009, D-103); las respuestas distintas de «CURP ya registrada» y «correo ya registrado» (D-60); la corrección en recepción de una CURP reclamada que promete D-64; y un tope de citas retenidas o futuras por paciente.

Todo esto queda para la entrega final (`docs/09-roadmap.md`, "Deferred to the final submission: security hardening"). `DB_TRUST_SERVER_CERTIFICATE=true` es aceptable solo cuando la base de datos corre en la misma laptop que el servidor.

## 13. Solución de problemas

| Mensaje o síntoma | Causa probable y solución |
| --- | --- |
| "Login failed for user app_hospital" | El modo mixto está apagado, la contraseña no está puesta o no se reinició el servicio. Repite las secciones 2 y 4. |
| "ECONNREFUSED" o "Failed to connect" | TCP/IP está apagado, el puerto no es 1433, el servicio de SQL Server está detenido o el firewall bloquea el puerto 1433. |
| `/api/health` responde 503 `{"ok":false,"db":"down"}` y la consola del servidor registra una advertencia "Health check: database down" | La base `Hospital` no existe (no se ejecutó el script) o la conexión falla. Ejecuta `hospital_completo.sql` o revisa las secciones 2, 4 y 5. |
| Msg 1934 (QUOTED_IDENTIFIER) | Ejecuta el script desde SSMS o con `sqlcmd -I`. |
| "La base Hospital ya existe" | Ya existe. Ejecuta antes `000_reiniciar_base.sql` solo si quieres reconstruir (borra los datos). |
| Los acentos se ven mal | Abre el `.sql` en SSMS: está en UTF-8 con BOM. |
| "Incorrect syntax near '﻿'" | Los `.sql` empiezan con BOM UTF-8 para que SSMS muestre los acentos. Ejecútalos con SSMS o con `sqlcmd -i archivo`, nunca canalizando el archivo hacia `sqlcmd`. |
| Muchas líneas "SqlState 24000, Invalid cursor state" en una segunda ejecución con `sqlcmd` | Inofensivas: la base ya existe, el script omite sus lotes y `sqlcmd` imprime esas líneas (SSMS no muestra errores). Solo importa el mensaje "La base Hospital ya existe…". |
| "Port 3000 is already in use" | Hay otro servidor corriendo. Ciérralo o pon `PORT` en `app/.env`. |
| 403 `OUTSIDE_HOSPITAL_NETWORK` en una URL de personal | Tu dirección no está en `HOSPITAL_NETWORK_CIDRS`. Agrega la red (sección 7) y reinicia el servidor. |
| 503 `DB_UNAVAILABLE` | SQL Server está detenido, TCP/IP está apagado, o el puerto o la contraseña de `app/.env` son incorrectos. |
