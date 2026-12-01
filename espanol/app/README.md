# App del hospital: ejecutarla con la base de datos real

> **Estado (punto de control del 2026-11-30, 21:00):** los scripts de la base `001`–`005` (tablas, catálogos, funciones, vistas, procedimientos) están terminados y probados; `006` (los permisos de `app_hospital`) y `007` (datos de prueba) **siguen pendientes**. Mientras no lleguen, `hospital_completo.sql` construye la base sin el inicio de sesión `app_hospital` y sin datos de prueba, así que las secciones 4, 7 y 8 de abajo todavía no funcionan: mantén `USE_MOCKS=true` y espera el aviso del propietario.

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

## 7. Datos de demostración y validaciones

Pacientes para elegir en el selector de la demostración:

| Paciente | Qué mostrar |
| --- | --- |
| Lucía Hernández Ortega | Adulta con cuenta: agenda cualquier especialidad excepto Pediatría. |
| Mateo Hernández Ortega | Menor de 8 años agendado por Lucía, su tutora: ve Pediatría y solo los médicos que atienden menores. |
| Rodrigo Paredes Luna | Paciente inactivo: el agendado falla con "El paciente no está activo." |

Valeria Hernández Ortega (18 años, sin cuenta propia) no está en el selector porque una tutora no puede agendar por ella (D-67).

Agendado sugerido: Cardiología, Dra. Marisol Treviño Cárdenas, un día hábil con al menos 48 horas de anticipación. La confirmación muestra: folio `CIT-AAAA-NNNNNN`, estado "Agendada pendiente de pago", una línea de captura (referencia de pago) de 20 dígitos, el plazo de pago de 8 horas y el precio.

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

## 8. Mostrar las partes de la base en SSMS

Abre una New Query sobre la base `Hospital` y ejecuta cada bloque.

1. Las 4 funciones:

```sql
SELECT dbo.fn_edad_paciente('2018-03-15', CAST(SYSUTCDATETIME() AS date)) AS edad;
SELECT dbo.fn_porcentaje_reembolso(SYSUTCDATETIME(), DATEADD(DAY, 3, SYSUTCDATETIME()), 1) AS porcentaje;
SELECT * FROM dbo.fn_horarios_doctor(1, SYSUTCDATETIME(), DATEADD(DAY, 7, SYSUTCDATETIME()), SYSUTCDATETIME());
SELECT dbo.fn_total_venta(1) AS total;
```

2. Las 4 vistas:

```sql
SELECT TOP 10 * FROM dbo.vw_agenda_doctor;
SELECT TOP 10 * FROM dbo.vw_citas_paciente;
SELECT TOP 10 * FROM dbo.vw_seguimiento_recepcion;
SELECT TOP 10 * FROM dbo.vw_revision_administrador;
```

3. Conteo de filas por tabla. Todas las tablas tienen 10 filas o más, salvo los catálogos fijos `rol`, `turno`, `estado_cita` y `politica_cancelacion` (IQ-06):

```sql
SELECT t.name, SUM(p.rows) AS filas
FROM sys.tables t JOIN sys.partitions p ON p.object_id = t.object_id AND p.index_id IN (0,1)
GROUP BY t.name ORDER BY t.name;
```

4. El modelo normalizado: abre `espanol/DB/normalizacion.md`.
5. Las citas sin pagar vencen a las 8 horas. Antes de la demostración, ejecuta como administrador (el login `sa` o tu usuario de Windows): `EXEC usp_vencer_citas;`. Las vistas ya muestran las vencidas como "Cancelada por falta de pago".

Si un ejemplo de función da error, revisa sus parámetros en `espanol/DB/glosario.md` o en `espanol/DB/003_funciones.sql`.

## 9. Para desarrolladores (mapeo de rutas)

- Los parámetros de los procedimientos están en español; las rutas los pasan mediante las constantes `PARAMS` de `app/server/dbNames.ts`: `patientId` → `@id_paciente`, `doctorId` → `@id_doctor`, `specialtyId` → `@id_especialidad`, `date` → `@fecha`, `startAt` → `@fecha_inicio`.
- `GET /api/doctors` también reenvía un `patientId` opcional.
- Las columnas del resultado ya usan los nombres del contrato (`id`, `code`, `name`, `price`, `shift`, `days`, `startAt`, `endAt`, `folio`, `status`, `paymentReference`, `paymentDeadline`).
- Los instantes llegan de SQL Server como `datetime2` en UTC; las rutas los formatean con `toOffsetIso` (`-06:00`).
- Pruebas de agendado: `espanol/DB/pruebas/prueba_agendar_cita.sql`. Ejecútalo solo en una base reconstruida para el ensayo: agrega filas con el prefijo "Prueba".

## 10. Lista de verificación del ensayo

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

## 11. Solución de problemas

| Mensaje o síntoma | Causa probable y solución |
| --- | --- |
| "Login failed for user app_hospital" | El modo mixto está apagado, la contraseña no está puesta o no se reinició el servicio. Repite las secciones 2 y 4. |
| "ECONNREFUSED" o "Failed to connect" | TCP/IP está apagado, el puerto no es 1433, el servicio de SQL Server está detenido o el firewall bloquea el puerto 1433. |
| "Cannot open database Hospital" | No se ejecutó el script. Ejecuta `hospital_completo.sql`. |
| Msg 1934 (QUOTED_IDENTIFIER) | Ejecuta el script desde SSMS o con `sqlcmd -I`. |
| "La base Hospital ya existe" | Ya existe. Ejecuta antes `000_reiniciar_base.sql` solo si quieres reconstruir (borra los datos). |
| Los acentos se ven mal | Abre el `.sql` en SSMS: está en UTF-8 con BOM. |
