# App del hospital: ejecutarla con la base de datos real

> **Estado (2026-11-30):** los scripts de la base `001`–`007` están completos; constrúyelos con `hospital_completo.sql`.

## 1. Qué es

La aplicación web del hospital (D-85): Node.js + TypeScript + Express + `mssql` en el servidor; HTML + Tailwind CSS + TypeScript en el navegador. Funciona en dos modos: con datos falsos (`USE_MOCKS=true`, sin base de datos) o con la base de datos real de SQL Server (`USE_MOCKS=false`). La base se construye con `espanol/DB/hospital_completo.sql`, que se genera a partir de `001`–`007` con `python3 scripts/db_build_script.py`. Nunca edites `hospital_completo.sql` a mano.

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

## 4. Poner la contraseña del usuario de la app

El script crea el login `app_hospital` con una contraseña aleatoria que nadie conoce. Pon la tuya en SSMS (New Query):

```sql
ALTER LOGIN app_hospital WITH PASSWORD = N'elige-una-contraseña';
```

Nunca la subas al repositorio. Este login solo puede ejecutar los procedimientos almacenados de la app y leer dos vistas (D-51).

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

Abre http://localhost:3000. Revisa http://localhost:3000/api/health: debe mostrar `{"ok":true,"db":"up"}`.

## 7. Demostrar el acceso solo desde la red del hospital

D-03, D-09 y D-41 establecen que la recepcionista, el cajero, el administrador y las funciones de consulta del médico funcionan solo desde la red del hospital, nunca por acceso remoto ni VPN. El servidor revisa la dirección de cada petición en todas las rutas de personal (`/api/staff/...`) antes de leer cualquier dato. Esta revisión complementa las de inicio de sesión y rol, y nunca las sustituye; el inicio de sesión no está implementado en esta versión académica. Las rutas de pacientes no tienen esta restricción.

Se configura en `app/.env`:

```text
HOSPITAL_NETWORK_CIDRS=127.0.0.1/32,::1/128,192.168.50.0/24
TRUSTED_PROXIES=
```

- `HOSPITAL_NETWORK_CIDRS` es una lista separada por comas de las redes que cuentan como "el hospital". `127.0.0.1/32,::1/128` es la propia laptop; agrega la red del salón (aquí `192.168.50.0/24`). Si la lista está vacía, todas las rutas de personal lo niegan todo (falla cerrado).
- Para saber la red de la laptop en Windows, ejecuta `ipconfig` y mira el adaptador Wi-Fi o Ethernet: "Dirección IPv4" (por ejemplo `192.168.50.23`) y "Máscara de subred". Con la máscara `255.255.255.0` la red son los tres primeros números más `/24`, es decir `192.168.50.0/24`.
- Deja `TRUSTED_PROXIES` vacío. Nunca pongas un proxy que no controles, porque el servidor creería el encabezado `X-Forwarded-For` que envíe.
- Reinicia el servidor (`npm start`) después de cada cambio en `app/.env`.
- La primera vez que otros dispositivos se conecten, el firewall de Windows puede pedir permiso para Node.js en redes privadas: permítelo para la demostración.

Usa un `doctorId` que exista (`8` es la Dra. Treviño; mira los ids de demostración en la sección 8) y una fecha `<día-hábil-agendado>` en formato `AAAA-MM-DD` que caiga en un día hábil que agendaste (los médicos atienden de lunes a viernes). Una fecha sin citas devuelve una lista vacía, lo que igualmente prueba el 200. Abajo, `<IP-LAN>` es la dirección IPv4 de la laptop.

| # | Desde | Petición | ¿La LAN está en la lista? | Esperado |
| --- | --- | --- | --- | --- |
| 1 | La laptop | `http://localhost:3000/api/staff/doctor-agenda?doctorId=8&date=<día-hábil-agendado>` | no hace falta (el loopback está en la lista) | 200 con JSON |
| 2 | Un teléfono u otra computadora en el mismo Wi-Fi | `http://<IP-LAN>:3000/api/staff/doctor-agenda?doctorId=8&date=<día-hábil-agendado>` | No | 403 `{"code":"OUTSIDE_HOSPITAL_NETWORK","message":"Disponible solo desde la red del hospital."}` |
| 2b | Igual que 2, después de agregar `192.168.50.0/24` a `HOSPITAL_NETWORK_CIDRS` y reiniciar | la misma URL | Sí | 200 con JSON |
| 3 | La otra computadora, con un encabezado falsificado (abajo) | la misma URL | No | Sigue el 403: el encabezado solo se cree si viene de un proxy de la lista |
| 4 | La otra computadora | `http://<IP-LAN>:3000/api/specialties` | No | 200: las rutas de pacientes no tienen restricción |
| 5 | Los casos 1 a 2b otra vez | `/api/staff/reception-follow-up` | según cada caso | Los mismos resultados que `doctor-agenda` |

Encabezado falsificado del caso 3, en PowerShell de la otra computadora:

```bash
Invoke-WebRequest -Uri "http://<IP-LAN>:3000/api/staff/doctor-agenda?doctorId=8&date=<día-hábil-agendado>" -Headers @{"X-Forwarded-For"="127.0.0.1"}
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
| Paciente inactivo | El paciente no está activo. | Elige a Rodrigo Paredes Luna. |
| Médico o especialidad inactivos | El médico o la especialidad no está disponible. | Solicitud directa con el id de un médico o una especialidad inactivos. |
| Datos inválidos | Los datos enviados no son válidos. | Solicitud directa con un campo faltante o mal formado. |

"Solicitud directa" significa enviar la petición de agendado sin usar la pantalla, por ejemplo desde la consola del navegador o un cliente REST; pide a quien lleva la tarea de la API (tarea 4) que lo muestre.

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

2. Las 4 vistas:

```sql
SELECT TOP 10 * FROM dbo.vw_agenda_doctor;
SELECT TOP 10 * FROM dbo.vw_citas_paciente;
SELECT TOP 10 * FROM dbo.vw_seguimiento_recepcion;
SELECT TOP 10 * FROM dbo.vw_revision_administrador;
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

Si un ejemplo de función da error, revisa sus parámetros en `espanol/DB/glosario.md` o en `espanol/DB/003_funciones.sql`.

## 10. Para desarrolladores (mapeo de rutas)

- Los parámetros de los procedimientos están en español; las rutas los pasan mediante las constantes `PARAMS` de `app/server/dbNames.ts`: `patientId` → `@id_paciente`, `doctorId` → `@id_doctor`, `specialtyId` → `@id_especialidad`, `date` → `@fecha`, `startAt` → `@fecha_inicio`.
- `GET /api/doctors` también reenvía un `patientId` opcional.
- Las columnas del resultado ya usan los nombres del contrato (`id`, `code`, `name`, `price`, `shift`, `days`, `startAt`, `endAt`, `folio`, `status`, `paymentReference`, `paymentDeadline`).
- Los instantes llegan de SQL Server como `datetime2` en UTC; las rutas los formatean con `toOffsetIso` (`-06:00`).
- Códigos de error (`app/server/errors.ts`): `51001`–`51009` vienen de los procedimientos almacenados (las 9 validaciones de la sección 8), más `NOT_FOUND` (404, ruta `/api` desconocida), `OUTSIDE_HOSPITAL_NETWORK` (403), `DB_UNAVAILABLE` (503, base de datos caída), `AGENDA_BUSY` (503, bloqueo de agendado ocupado, SQL 51010) e `INTERNAL_ERROR` (500).
- Endpoints de personal (solo desde la red del hospital, sección 7): `GET /api/staff/doctor-agenda?doctorId=&date=` (vista `vw_agenda_doctor`) y `GET /api/staff/reception-follow-up` (vista `vw_seguimiento_recepcion`).
- Al arrancar, el servidor se niega a iniciar si `USE_MOCKS` no es exactamente `true` o `false`, y avisa si el login de la base es `sysadmin` o `db_owner`.
- Pruebas de agendado: `espanol/DB/pruebas/prueba_agendar_cita.sql`. Ejecútalo solo en una base reconstruida para el ensayo: agrega filas con el prefijo "Prueba".

## 11. Lista de verificación del ensayo

- [ ] La versión de SQL Server es 2019 o posterior.
- [ ] TCP/IP en el puerto 1433 y la autenticación mixta están activos, y el servicio se reinició.
- [ ] `hospital_completo.sql` se ejecutó sin errores.
- [ ] La contraseña de `app_hospital` está puesta.
- [ ] `app/.env` está lleno y nunca se sube al repositorio.
- [ ] `npm install`, `npm run build` y `npm start` funcionan.
- [ ] `/api/health` muestra `db` up.
- [ ] Una cita agendada y visible en "Mis citas".
- [ ] Al menos tres errores de validación provocados.
- [ ] Funciones, vistas, conteo de filas y la nota de normalización mostrados en SSMS.
- [ ] Todos saben reconstruir: ejecutar `000_reiniciar_base.sql` y luego `hospital_completo.sql`.
- [ ] No ejecutes `espanol/DB/pruebas/` en la base desde la que presentas (las pruebas agregan filas "Prueba"); reconstruye después de probar.

## 12. Lo que esta versión académica no implementa

- Autenticación y autorización de pacientes: el selector de la demostración elige un paciente sin inicio de sesión, así que cualquiera puede elegir a cualquier paciente de la lista.
- Protección contra agendados abusivos o repetidos (límite de peticiones).
- Un actor autenticado en el historial de estados de la cita: los agendados desde la app registran automáticamente la cuenta del paciente o del tutor, y `usp_agendar_cita` no recibe ningún actor.
- HTTPS entre el navegador y el servidor, y el cifrado de contraseñas con hash (todavía no hay contraseñas).

Todo esto queda para la entrega final (`docs/09-roadmap.md`, "Deferred to the final submission: security hardening"). `DB_TRUST_SERVER_CERTIFICATE=true` es aceptable solo cuando la base de datos corre en la misma laptop que el servidor.

## 13. Solución de problemas

| Mensaje o síntoma | Causa probable y solución |
| --- | --- |
| "Login failed for user app_hospital" | El modo mixto está apagado, la contraseña no está puesta o no se reinició el servicio. Repite las secciones 2 y 4. |
| "ECONNREFUSED" o "Failed to connect" | TCP/IP está apagado, el puerto no es 1433, el servicio de SQL Server está detenido o el firewall bloquea el puerto 1433. |
| "Cannot open database Hospital" | No se ejecutó el script. Ejecuta `hospital_completo.sql`. |
| Msg 1934 (QUOTED_IDENTIFIER) | Ejecuta el script desde SSMS o con `sqlcmd -I`. |
| "La base Hospital ya existe" | Ya existe. Ejecuta antes `000_reiniciar_base.sql` solo si quieres reconstruir (borra los datos). |
| Los acentos se ven mal | Abre el `.sql` en SSMS: está en UTF-8 con BOM. |
| "Incorrect syntax near '﻿'" | Los `.sql` empiezan con BOM UTF-8 para que SSMS muestre los acentos. Ejecútalos con SSMS o con `sqlcmd -i archivo`, nunca canalizando el archivo hacia `sqlcmd`. |
| Muchas líneas "SqlState 24000, Invalid cursor state" en una segunda ejecución con `sqlcmd` | Inofensivas: la base ya existe, el script omite sus lotes y `sqlcmd` imprime esas líneas (SSMS no muestra errores). Solo importa el mensaje "La base Hospital ya existe…". |
| "Port 3000 is already in use" | Hay otro servidor corriendo. Ciérralo o pon `PORT` en `app/.env`. |
| 403 `OUTSIDE_HOSPITAL_NETWORK` en una URL de personal | Tu dirección no está en `HOSPITAL_NETWORK_CIDRS`. Agrega la red (sección 7) y reinicia el servidor. |
| 503 `DB_UNAVAILABLE` | SQL Server está detenido, TCP/IP está apagado, o el puerto o la contraseña de `app/.env` son incorrectos. |
