# Instructivo: preparar la laptop para la demo

Este instructivo prepara una laptop con Windows para presentar la app con la base de datos real. Haz cada paso en orden. La guía completa está en [app/README.md](../../app/README.md).

## La forma más rápida: Docker (recomendada)

Solo necesitas **Docker Desktop** (abierto y en ejecución) y **Node.js LTS**; sin SQL Server, SSMS ni pasos manuales de base de datos.

1. Baja el proyecto (sección 2 de la forma manual, más abajo).
2. Escribe: `cd app`
3. Escribe: `npm run demo` (la primera vez descarga SQL Server 2019 y construye todo; tarda unos minutos).
4. Abre http://localhost:3000/api/health. Debe mostrar `"db":"up"`, y luego http://localhost:3000.
5. Inicia sesión con las cuentas y la contraseña pública de demostración de [app/README.md](../../app/README.md), sección «Cuentas de demostración» (por ejemplo `REC-00001`).

`npm run demo:down` lo detiene y `npm run demo:reset` reconstruye la base desde cero. El comando crea `.env` con contraseñas aleatorias de la base; nunca subas `.env`. En Apple Silicon la imagen de SQL Server corre con la emulación de Docker Desktop (Rosetta); actívala en los ajustes de Docker Desktop si la base no arranca. Advertencia: el puerto de la app queda abierto solo en esta computadora (`127.0.0.1`). Dentro de Docker Desktop todo cliente cuenta como red del hospital, así que no pongas `APP_BIND=0.0.0.0` en una Wi-Fi compartida: cualquiera podría entrar como administrador con la contraseña pública de demostración. Para la demostración de la negación por red del hospital usa la forma manual (sección 7) o ve app/README.md, «Inicio rápido con Docker». Si el primer arranque se interrumpe y la siguiente corrida dice que corras `npm run demo:reset`, hazlo. Si la base se construyó antes de esta versión (un volumen anterior no tiene la marca de construcción), corre `npm run demo:reset` una vez. `npm run demo:down` y `npm run demo:reset` deben recibir las mismas `COMPOSE_PROJECT_NAME`, `DB_HOST_PORT` y `APP_HOST_PORT` que el `npm run demo` que arrancó la pila. Si el puerto 1433 está ocupado, `up` falla: fija `DB_HOST_PORT` en un puerto libre (por ejemplo `DB_HOST_PORT=14330 npm run demo`). Si Docker falla, usa la forma manual de abajo.

**Escenarios de demostración para SSMS.** Para mostrar los barridos, las cancelaciones, los cambios de estado y los disparadores de la bitácora con datos preparados, usa `espanol/DB/pruebas/preparar_escenarios_demo.sql` y los guiones de `espanol/DB/pruebas/demo_ssms/`; los pasos, incluido cómo correrlos contra el contenedor de Docker, están en [espanol/DB/pruebas/demo_ssms/README.md](../../DB/pruebas/demo_ssms/README.md). Detén antes la aplicación con `npm run demo -- stop-app`.

## Forma manual (sin Docker)

Las secciones numeradas de abajo son la forma manual: preparan una laptop con Windows para presentar la app con la base de datos real.

## 1. Instala esto (una sola vez)

1. Git: https://git-scm.com/downloads
2. Node.js, versión LTS: https://nodejs.org/
3. SQL Server 2019 o posterior, edición Developer o Express.
4. SQL Server Management Studio (SSMS).

## 2. Baja el proyecto

1. Abre PowerShell.
2. Escribe: `git clone https://github.com/Migue198LG/Proyecto_Hospital.git`
3. Escribe: `cd Proyecto_Hospital`
4. Si ya tienes el proyecto, escribe: `git switch main` y después `git pull`

## 3. Prepara SQL Server (una sola vez)

1. Abre **SQL Server Configuration Manager**.
2. Activa **TCP/IP** en "SQL Server Network Configuration".
3. Abre TCP/IP > "IP Addresses" > "IPAll". Borra "TCP Dynamic Ports". Escribe `1433` en "TCP Port".
4. En SSMS, abre las propiedades del servidor > "Security". Elige **SQL Server and Windows Authentication mode**.
5. Reinicia el servicio de SQL Server.

## 4. Crea la base de datos

1. En SSMS, abre `espanol/DB/000_reiniciar_base.sql` y ejecútalo (F5). Este paso borra la base `Hospital` si ya existe.
2. Abre `espanol/DB/hospital_completo.sql` y ejecútalo (F5).
3. Revisa la pestaña "Messages". No debe haber errores en rojo.
4. En una consulta nueva, escribe y ejecuta: `ALTER LOGIN app_hospital WITH PASSWORD = N'tu-contraseña';`

No ejecutes los archivos de prueba de `espanol/DB/pruebas/` en esta base: cambian los datos de la demo. Los únicos archivos de esa carpeta pensados para ella son `preparar_demo_llegadas.sql`, `preparar_escenarios_demo.sql` y los guiones de `demo_ssms/`.

## 5. Configura la app

1. Copia `app/.env.example` como `app/.env`.
2. En `app/.env`, escribe estos valores:
   - `USE_MOCKS=false`
   - `DB_PASSWORD=tu-contraseña` (la del paso 4)
   - Deja los otros valores igual.
3. Nunca subas el archivo `.env` a GitHub.

## 6. Ejecuta la app

1. Escribe: `cd app`
2. Escribe: `npm install`
3. Escribe: `npm run build`
4. Escribe: `npm start`
5. Abre http://localhost:3000/api/health. Debe decir `"db":"up"`.
6. Abre http://localhost:3000 y elige un paciente de prueba.

Hay dos formas de arrancar. Las dos necesitan `npm install` antes.

| Forma | Comandos | Puerto | Para qué |
| --- | --- | --- | --- |
| Demo | `npm run build` y después `npm start` | 3000 | La presentación. Es la única forma que demuestra el acceso solo desde la red del hospital. |
| Desarrollo | `npm run dev` | 5173 | Editar código. Los cambios se ven solos, sin reiniciar. |

En la forma de desarrollo, Vite envía las peticiones al servidor desde la misma laptop. Por eso el servidor siempre las ve como de la red del hospital, y otra computadora no puede abrir el puerto 5173. Para la presentación usa siempre la forma de demo.

## 7. Demostrar el acceso solo desde la red del hospital

Las pantallas Recepción y Administración, y las funciones de consulta del médico, usan rutas del personal (`/api/staff/...`) que responden solo desde la red del hospital; la agenda, el perfil y las solicitudes de cancelación del médico funcionan desde fuera con sesión (D-99), así que esta demostración usa la pantalla de Recepción. El servidor compara la dirección de quien pide con la lista `HOSPITAL_NETWORK_CIDRS` de `app/.env`. Si la dirección no está en la lista, responde 403 "Disponible solo desde la red del hospital" y no lee ningún dato. Las pantallas del paciente no tienen esta restricción.

**Forma A: con dos laptops (recomendada).**

1. En la laptop que presenta, deja en `app/.env`: `HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128`. Así, solo esta laptop es "la red del hospital".
2. Arranca en la forma de demo: `npm run build` y después `npm start`.
3. Si Windows pregunta por el firewall para Node.js, permite el acceso en redes privadas.
4. Busca la IP de esta laptop: escribe `ipconfig` y copia "Dirección IPv4" (por ejemplo `192.168.1.20`).
5. En esta laptop, abre http://localhost:3000/recepcion.html. La pantalla de recepción funciona.
6. En OTRA laptop conectada a la misma Wi-Fi, abre `http://<IP del paso 4>:3000/recepcion.html`. Debe decir "Disponible solo desde la red del hospital".
7. En esa otra laptop, abre `http://<IP del paso 4>:3000/`. Las pantallas del paciente sí funcionan.

**Forma B: con una sola laptop.**

1. Detén el servidor (Ctrl+C).
2. En `app/.env`, cambia la línea a `HOSPITAL_NETWORK_CIDRS=10.99.99.0/24` (una red que no es la tuya).
3. Escribe `npm start` otra vez y abre http://localhost:3000/recepcion.html. Debe decir "Disponible solo desde la red del hospital".
4. Regresa la línea a `HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128` y vuelve a arrancar.

Qué decir: "Las funciones del personal solo responden desde la red del hospital. El servidor revisa la dirección de quien pide, antes de leer cualquier dato. Una VPN no cuenta como estar en el hospital (decisión D-41)."

## 8. Si algo falla

| Problema | Solución |
| --- | --- |
| `"db":"down"` | Revisa que el servicio de SQL Server está activo, que TCP/IP usa el puerto 1433 y que la contraseña del `.env` es correcta. |
| La página dice "base de datos: mock" | Cambia `USE_MOCKS` a `false` en `app/.env`. |
| `npm` no funciona en PowerShell | Usa "Símbolo del sistema" (cmd) en lugar de PowerShell. |
| Una cita da error | Crea la base otra vez (paso 4). Usa una fecha de 48 horas a 3 meses en el futuro. |

## 9. Qué funciona y qué falta (2026-12-05)

**Funciona (en main, con la base real):**
- Base de datos completa: scripts `001`–`025` (tablas, funciones, vistas, procedimientos de agendado, llegadas, cancelaciones, consultas, servicios, pagos, caja, identidad y administración, permisos de `app_hospital` y datos de prueba).
- Inicio de sesión y sesiones (`/login.html`), el corte de identidad y los módulos restantes, fusionados el 2026-12-05 (PR 24). Entra con las cuentas y la contraseña pública de demostración de [app/README.md](../../app/README.md), sección «Cuentas de demostración».
- Acceso solo desde la red del hospital en las rutas del personal (sección 7).
- Escenarios de demostración para SSMS (`espanol/DB/pruebas/demo_ssms/`).

**Sigue provisional o falta:** el diseño de la red de producción y la integración de pago de producción (el pago en línea es simulado), y los puntos que los documentos del dueño mantienen abiertos (P-* y Q-*). El front final de cada pantalla y la revisión final de seguridad no se dan aquí por hechos: revisa app/README.md, sección 12, antes de decir que una función trabaja.

En la demo, di que una función marcada "Vista provisional" no está conectada a la base si la profesora pregunta.
