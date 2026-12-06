# Tarea 4: API y conexión a la base de datos

> **Actualización 2026-12-01 (para la presentación):** esta tarea ya está fusionada en main (PR #2). Para correr la demo y demostrar el acceso solo desde la red del hospital, sigue [setup-demo.md](setup-demo.md), secciones 6 y 7. Usa `npm run build` y `npm start` (puerto 3000), no `npm run dev`: a través de Vite en el puerto 5173 cada petición llega al servidor desde la misma laptop, así que la revisión de red siempre la deja pasar. La nota para quien presenta está en la descripción del PR #2. Qué funciona y qué falta: [setup-demo.md](setup-demo.md), sección 9.

## 1. Resumen

- Qué: haces que las rutas de la API sean seguras y estén probadas, y conectas la app con la base de datos real de SQL Server cuando esté lista.
- Peso en la rúbrica: apoya "demo de conexión a la BD" (10%) e "insertar una cita desde la app con validaciones" (30%). Sin una API que funcione no hay demo.
- Rama: `tarea-4-api`.
- Dependes de: el dueño del proyecto (rama `bd-servidor`: scripts SQL en `espanol/DB/` y los archivos centrales del servidor). La parte de la base real empieza solo cuando el dueño avisa que la base ya está integrada en `main`.
- Dependen de ti: las tareas 2 y 3 (las páginas llaman a tus rutas y a tu cliente `app/web/src/api.ts`).
- Entrega: antes del ensayo final que acuerde el equipo. El trabajo en modo mock (pasos 1 a 7 de la sección 5) debe estar listo mucho antes de que llegue la base.

Proyecto: sistema web Hospital Callejas, materia de Bases de Datos, segunda evaluación para el 2026-12-01. Decisiones que debes respetar: D-85 (Node.js + TypeScript + Express con el paquete `mssql`; SQL Server es el requisito académico) y D-86 (los lienzos de Claude Design son la fuente de lo que se construye). No agregues paquetes de npm sin el visto bueno del dueño.

## 2. Qué entregas

- [ ] Cada ruta valida sus entradas y responde `VALIDATION_ERROR` (HTTP 400) ante datos malos: los ids son enteros positivos, `date` es `YYYY-MM-DD` y una fecha real, `startAt` es ISO 8601 con desfase `-06:00`, y todos los campos del cuerpo de `POST /api/appointments` existen y son del tipo correcto.
- [ ] Existe `app/server/requests.http`, con una petición por endpoint y una por cada caso de error, y funciona en modo mock y en modo base de datos.
- [ ] `app/web/src/api.ts` sigue compilando y coincide con [el contrato](../../../app/shared/contract.ts).
- [ ] Cuando el dueño avisó que la base está integrada: hiciste merge de `origin/main`, pusiste `USE_MOCKS=false`, ajustaste el código que mapea entradas y salidas a los nombres reales, y ejecutaste todas las peticiones de `requests.http` contra la base real. Los resultados están escritos en el PR.
- [ ] La descripción del PR tiene la lista de conexión en Windows (paso 9), probada en una laptop Windows real con SQL Server.
- [ ] `npm run typecheck` y `npm run build` pasan.
- [ ] Lideras la parte técnica del ensayo final.

## 3. Mapa de recursos

Leyenda: LEES = solo lo lees; EDITAS = el archivo ya existe y lo cambias; CREAS = tú lo creas.

```text
Proyecto_Hospital/
├── README.md                                  LEES  (reglas generales de git)
├── plans/2026-11-30-artifact-alignment.md     LEES  (diferencias entre documentos y lienzos, D-86)
├── espanol/DB/                                LEES  (scripts SQL del dueño, nombres en español; la carpeta aparece solo cuando el dueño integre la base en main)
├── app/
│   ├── .env.example                           LEES  (cópialo a .env, nunca subas .env)
│   ├── shared/contract.ts                     LEES  (tipos, códigos de error; no lo edites)
│   ├── server/
│   │   ├── index.ts                           LEES  (monta las rutas, manejador final de errores)
│   │   ├── config.ts                          LEES  (variables USE_MOCKS y DB_*)
│   │   ├── db.ts                              LEES  (execProc y query)
│   │   ├── dbNames.ts                         LEES  (el dueño pone los nombres reales)
│   │   ├── errors.ts                          LEES  (números THROW a códigos)
│   │   ├── mocks.ts                           LEES  (datos falsos y sus reglas)
│   │   ├── time.ts                            LEES  (toOffsetIso: convierte un Date en texto con desfase -06:00)
│   │   ├── requests.http                      CREAS
│   │   └── routes/
│   │       ├── appointments.ts                EDITAS
│   │       ├── catalog.ts                     EDITAS
│   │       └── patients.ts                    EDITAS
│   └── web/src/api.ts                         EDITAS
```

Lienzos de diseño (Claude Design; cualquiera con el enlace puede abrirlos). Solo los necesitas para entender el flujo; las pantallas a mirar están en el lienzo Paciente.

| Lienzo | Enlace | Páginas relevantes para esta tarea |
| --- | --- | --- |
| Paciente | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW | "UI-P03 · Persona, médico y horario" (paso 1 de agendar), "UI-P03 · Revisión" (paso 2 de agendar), "UI-P04 · Comprobante y pago en línea (simulado)" (comprobante), "UI-P05 · Citas y detalle" (Mis citas) |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs | no se necesita |
| Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK | no se necesita |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 | no se necesita |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu | no se necesita |
| Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL | no se necesita |

Referencias a documentos: D-85, D-86, D-51 (la app entra con un usuario que solo tiene `EXECUTE` y `SELECT`), D-59 (identificadores de la base en español), D-69 (regla de edad para las especialidades).

## 4. Archivos que puedes tocar y los que NO

Solo puedes editar o crear:

- `app/server/routes/appointments.ts`
- `app/server/routes/catalog.ts`
- `app/server/routes/patients.ts`
- `app/web/src/api.ts`
- `app/server/requests.http` (nuevo)

NO puedes tocar:

- Los archivos del dueño (él los cambia mediante un PR revisado): `app/shared/contract.ts`, `app/server/index.ts`, `app/server/config.ts`, `app/server/db.ts`, `app/server/dbNames.ts`, `app/server/errors.ts`, `app/server/mocks.ts`, `app/server/time.ts`, `app/package.json`, `app/vite.config.ts`, `app/tsconfig*.json`, `app/.env.example`.
- Los archivos de front de la tarea 2: `app/web/agendar.html`, `app/web/src/agendar/**`.
- Los archivos de front de la tarea 3: `app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`, `app/web/src/inicio/**`, `app/web/src/comprobante/**`, `app/web/src/mis-citas/**`, `app/web/src/ui/**`, `app/web/src/shared/session.ts`, `app/web/src/style.css`.
- Nada fuera de `app/`.

Tu `app/.env` local no lo sigue Git; lo editas libremente pero nunca lo subes. Si necesitas un cambio en un archivo que no es tuyo, avisa al dueño o al equipo responsable y pídelo.

La primera línea de comentario de cada archivo dice quién es su dueño. Conserva esa línea.

## 5. Paso a paso

1. Instala Node.js 20 o superior (LTS) y Git. Luego prepara el proyecto:

   ```bash
   git clone https://github.com/Migue198LG/Proyecto_Hospital.git
   cd Proyecto_Hospital
   git switch tarea-4-api
   cd app
   npm install
   ```

   Copia el archivo de entorno. macOS o Linux:

   ```bash
   cp .env.example .env
   ```

   Windows PowerShell:

   ```powershell
   Copy-Item .env.example .env
   ```

   Deja `USE_MOCKS=true` por ahora.

2. Lee el código en este orden: [contract.ts](../../../app/shared/contract.ts), [errors.ts](../../../app/server/errors.ts), [db.ts](../../../app/server/db.ts), [dbNames.ts](../../../app/server/dbNames.ts), luego tus tres rutas y [api.ts](../../../app/web/src/api.ts).

3. Entiende cómo una ruta llega a la base de datos. Así funciona hoy:
   - `execProc(name, inputs)` en `db.ts` llama a un procedimiento almacenado. Cada entrada es `{ type: sql.Int, value: 5 }` y la clave es el nombre del parámetro sin `@`. Devuelve la lista de conjuntos de resultados, así que `const [rows] = await execProc(...)` da el primero.
   - `query(text)` ejecuta un `SELECT` sobre una vista y no recibe parámetros, así que úsala solo cuando nada del texto SQL venga del usuario (como hace `catalog.ts` con los pacientes de demo). Nunca armes el texto SQL con datos del usuario. Cuando filtres por un valor del usuario, haz lo que hace `patients.ts`: `(await getPool()).request().input('patient_id', sql.Int, id).query(...)`, con `@patient_id` dentro del texto SQL.
   - Los nombres de procedimientos y vistas viven solo en `dbNames.ts`. No los escribas dentro de las rutas.
   - Con el modo mock activo (`config.useMocks`), la ruta devuelve datos de `mocks.ts` y nunca toca la base.
   - Una ruta lanza `new AppError('CODE')` ante datos malos. El manejador final de `index.ts` llama a `toApiError` y responde con el estado HTTP correcto y un mensaje seguro en español.
   - Cuando el procedimiento falla con `THROW 51001` a `51009`, SQL Server envía un error con `number`. `errors.ts` busca el código cuyo `sqlNumber` coincide: 51001 SLOT_TAKEN, 51002 OUTSIDE_DOCTOR_SCHEDULE, 51003 TOO_SOON_48H, 51004 TOO_FAR_3_MONTHS, 51005 PENDING_WITH_SAME_DOCTOR, 51006 AGE_SPECIALTY_MISMATCH, 51007 PATIENT_INACTIVE, 51008 DOCTOR_OR_SPECIALTY_INACTIVE, 51009 VALIDATION_ERROR. Un cuerpo que no es JSON válido (Express lo reporta como `entity.parse.failed`) también pasa ahí a VALIDATION_ERROR. Cualquier otro error pasa a INTERNAL_ERROR (HTTP 500) y se registra solo en el servidor.
   - Las rutas son `async` y Express 5 envía el error lanzado al manejador final, así que no necesitas `try/catch` para eso.

4. Revisa y refuerza la validación (modo mock). Compara cada ruta con esta tabla y corrige lo que falte. El error siempre es `VALIDATION_ERROR`.

   | Ruta | Entrada válida | Ejemplos inválidos a probar |
   | --- | --- | --- |
   | `GET /api/specialties?patientId=` | `patientId` opcional, entero positivo | `abc`, `0`, `-1`, `1.5`, vacío |
   | `GET /api/doctors?specialtyId=` | `specialtyId` obligatorio, entero positivo | falta, `abc`, `0` |
   | `GET /api/doctors/:id/slots?date=` | `:id` entero positivo, `date` fecha real `YYYY-MM-DD` | `:id` = `abc`, falta `date`, `2026-13-40`, `2026-02-30`, `30-11-2026` |
   | `POST /api/appointments` | los cuatro campos; ids enteros positivos; `startAt` como `2026-12-09T13:00:00-06:00` con una fecha real | falta un campo, id como texto (`"1"`), `startAt` sin desfase, `startAt` con `Z`, `startAt` con fecha falsa (`2026-02-30T09:00:00-06:00`), JSON inválido |
   | `GET /api/patients/:id/appointments` | `:id` entero positivo | `abc`, `0`, `1.5` |

   Nota: en Node, `Date.parse('2026-02-30')` devuelve un número (se recorre al 2 de marzo), así que la verificación actual `Number.isNaN(Date.parse(date))` de `catalog.ts` acepta esa fecha falsa. Arma la fecha a partir del texto y compara su año, mes y día con los números del texto recibido; aplica la misma verificación a la parte de fecha de `startAt`.

5. Crea `app/server/requests.http` (formato de la extensión de VS Code "REST Client"). Empiézalo así y sigue hasta cubrir cada endpoint y cada caso de error:

   ```http
   @base = http://localhost:3000/api

   ### Health
   GET {{base}}/health

   ### Especialidades de un adulto (paciente 1)
   GET {{base}}/specialties?patientId=1

   ### Agendar: OK
   POST {{base}}/appointments
   Content-Type: application/json

   {"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T13:00:00-06:00"}
   ```

   Después agrega una petición por cada fila de esta tabla, en este orden, cada una con una línea de comentario encima (por ejemplo `# Esperado: 409 SLOT_TAKEN`). Los cuerpos funcionan en modo mock (datos mock: paciente 1 adulto, paciente 2 menor, paciente 3 inactivo; el médico 2 atiende lunes, miércoles y viernes a la 1:00, 3:00 y 5:00 p. m.; el médico 1 atiende de lunes a viernes a las 7:00, 9:00 y 11:00 a. m.; el médico 99 está inactivo). Reinicia el servidor (`Ctrl+C` y luego `npm run dev`) antes de ejecutar la lista, porque las citas mock se guardan en memoria.

   | Esperado | Cuerpo de `POST {{base}}/appointments` | Por qué |
   | --- | --- | --- |
   | 201 | `{"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T13:00:00-06:00"}` | miércoles 1:00 p. m., dentro del horario |
   | 409 PENDING_WITH_SAME_DOCTOR | `{"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-11T15:00:00-06:00"}` | el paciente 1 ya tiene una cita pendiente con el médico 2 (ejecútala después del 201) |
   | 409 SLOT_TAKEN | `{"patientId":1,"doctorId":1,"specialtyId":1,"startAt":"2026-12-08T09:00:00-06:00"}` | regla mock: el médico 1 a las 9:00 a. m. siempre está ocupado |
   | 422 OUTSIDE_DOCTOR_SCHEDULE | `{"patientId":1,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T09:00:00-06:00"}` | el médico 2 no atiende a las 9:00 a. m. |
   | 422 TOO_SOON_48H | `{"patientId":1,"doctorId":1,"specialtyId":1,"startAt":"2026-12-01T07:00:00-06:00"}` | menos de 48 horas de anticipación (cualquier fecha pasada también da esto) |
   | 422 TOO_FAR_3_MONTHS | `{"patientId":1,"doctorId":1,"specialtyId":1,"startAt":"2027-03-10T07:00:00-06:00"}` | más de 3 meses de anticipación |
   | 422 AGE_SPECIALTY_MISMATCH | `{"patientId":2,"doctorId":4,"specialtyId":3,"startAt":"2026-12-09T13:00:00-06:00"}` | el paciente 2 es menor y la especialidad 3 es Ginecología |
   | 422 DOCTOR_OR_SPECIALTY_INACTIVE | `{"patientId":1,"doctorId":99,"specialtyId":1,"startAt":"2026-12-09T13:00:00-06:00"}` | el médico 99 está inactivo |
   | 403 PATIENT_INACTIVE | `{"patientId":3,"doctorId":2,"specialtyId":1,"startAt":"2026-12-09T15:00:00-06:00"}` | el paciente 3 está inactivo |
   | 400 VALIDATION_ERROR | una petición por cada ejemplo inválido de la tabla del paso 4 | datos malos |

   Agrega también una petición por cada endpoint `GET` del contrato: `/health`, `/specialties` (con `patientId=1` y con `patientId=2`), `/doctors?specialtyId=1`, `/doctors/2/slots?date=2026-12-09`, `/demo/patients`, `/patients/1/appointments`. Estas fechas se eligieron el 2026-11-30: la fila 201 funciona hasta el 2026-12-07; después, mueve las fechas de las filas 201, 409 y 422 a un día posterior con el mismo día de la semana y a menos de 3 meses. En modo base de datos los ids son los reales: tómalos de las respuestas de `GET /api/demo/patients`, `GET /api/specialties?patientId=...` y `GET /api/doctors?specialtyId=...`, pregunta al dueño qué filas de prueba están inactivas, y provoca SLOT_TAKEN agendando dos veces el mismo médico y horario con dos pacientes distintos.

6. Revisa `app/web/src/api.ts`: cada función debe corresponder a una ruta del contrato, los parámetros de la URL deben codificarse de forma segura (usa `encodeURIComponent` o números), y los errores deben llegar como `ApiClientError` con el `code` y el `message` del servidor. No cambies los nombres exportados (`api.health`, `api.specialties`, `api.doctors`, `api.slots`, `api.demoPatients`, `api.patientAppointments`, `api.bookAppointment`, `ApiClientError`): las tareas 2 y 3 los usan. Si debes cambiar alguno, avisa antes a esos equipos.

7. Ejecuta las verificaciones y abre un primer PR con el trabajo en modo mock (ver sección 7).

8. Espera el aviso del dueño de que la base está integrada en `main`. Entonces:

   ```bash
   git fetch origin
   git merge origin/main
   ```

   Lee los scripts `.sql` de la carpeta `espanol/DB/` (existe solo después de ese merge) y compáralos con lo que las rutas envían y leen. El dueño actualiza `dbNames.ts` con los nombres reales de los objetos. Tú actualizas el código de las rutas: los nombres de parámetros de los procedimientos (hoy `patient_id`, `specialty_id`, `doctor_id`, `date` y `start_at`), los nombres de las columnas que regresan (el front espera exactamente los nombres de `contract.ts`; renombra las columnas en el mapeo de la ruta cuando sean distintas), las columnas `id, name, birthDate` que `catalog.ts` lee para los pacientes de demo, y el TODO de `patients.ts` sobre la columna del id del paciente (`id_paciente`) y el `ORDER BY startAt`. Después, en `app/.env`, pon `USE_MOCKS=false`, llena los valores `DB_*` (paso 9) y reinicia `npm run dev`. Si un nombre real exige un cambio en un archivo que no es tuyo, pídeselo al dueño.

9. Lista de conexión en Windows (cópiala a la descripción del PR y marca cada punto solo cuando de verdad lo hiciste en una laptop Windows con SQL Server):

   - [ ] SQL Server 2019 o superior y SQL Server Management Studio (SSMS) están instalados.
   - [ ] En SQL Server Configuration Manager, "SQL Server Network Configuration" > "Protocols for SQLEXPRESS" (o "Protocols for MSSQLSERVER" si instalaste la edición completa): "TCP/IP" está Enabled (Express lo trae apagado).
   - [ ] En las propiedades de TCP/IP, pestaña "IP Addresses", sección "IPAll": "TCP Dynamic Ports" está vacío y "TCP Port" es `1433`.
   - [ ] Se reinició el servicio de SQL Server después de ese cambio: SQL Server Configuration Manager > "SQL Server Services" > clic derecho en "SQL Server (SQLEXPRESS)" > Restart.
   - [ ] La autenticación de SQL Server está habilitada (modo mixto): en SSMS, clic derecho al servidor, Properties, Security, "SQL Server and Windows Authentication mode", OK; luego reinicia el servicio como en el punto anterior.
   - [ ] En SSMS ejecutaste el o los scripts `.sql` del dueño de `espanol/DB/` en el orden que él indique, sin errores, y existe la base `Hospital`.
   - [ ] El login `app_hospital` existe con solo `EXECUTE` y `SELECT` (D-51); revísalo en SSMS en Security > Logins. Viene de los scripts del dueño; si falta, pregunta al dueño y no lo crees tú ni le des más permisos. Pregunta al dueño en privado cómo se pone su contraseña.
   - [ ] `app/.env` tiene: `USE_MOCKS=false`, `DB_SERVER=localhost` (la app y SQL Server en la misma laptop; no agregues `\SQLEXPRESS`, basta el puerto), `DB_PORT=1433`, `DB_NAME=Hospital`, `DB_USER=app_hospital`, `DB_PASSWORD=` seguido de la contraseña, `DB_TRUST_SERVER_CERTIFICATE=true`. La contraseña está solo en tu `.env` local.
   - [ ] Con `npm run dev` corriendo, `GET http://localhost:3000/api/health` responde `{"ok":true,"db":"up"}` (si responde HTTP 503 `{"ok":false,"db":"down"}`, revisa de nuevo los puntos anteriores).
   - [ ] Ejecutaste todas las peticiones de `requests.http` y el resultado (código y estado HTTP) está escrito en el PR.
   - [ ] Solo si SQL Server corre en otra computadora distinta de la app: el Firewall de Windows Defender de esa computadora permite la entrada por el puerto TCP 1433, y `DB_SERVER` es la dirección IP de esa computadora.

10. Lidera la parte técnica del ensayo final en la laptop que presentará, en este orden: (a) en SQL Server Configuration Manager > "SQL Server Services", "SQL Server (SQLEXPRESS)" aparece como Running (si no, clic derecho > Start); (b) `app/.env` tiene los valores del paso 9; (c) dentro de `app/`, ejecuta `npm run build` y luego `npm start`; (d) abre http://localhost:3000/api/health y verifica `"db":"up"`; (e) abre http://localhost:3000/ y haz el flujo completo: elegir un paciente de prueba, agendar, ver el comprobante, abrir "Mis citas". El equipo acuerda la fecha. Cada persona presenta su propia parte.

## 6. Cómo probar

Ejecuta la app en modo mock:

Desde la carpeta del repositorio `Proyecto_Hospital`:

```bash
cd app
npm run dev
```

Abre http://localhost:5173/ para las páginas (si ese puerto está ocupado, Vite muestra otra dirección; usa esa) y http://localhost:3000/api/health para la API. Pruebas rápidas desde una terminal (bash, macOS, Linux o Git Bash):

```bash
curl -i http://localhost:3000/api/health
curl -i "http://localhost:3000/api/specialties?patientId=abc"
curl -i "http://localhost:3000/api/doctors/1/slots?date=2026-02-30"
curl -i -X POST http://localhost:3000/api/appointments -H "Content-Type: application/json" -d '{"patientId":"1"}'
```

Después de tu corrección, las últimas tres deben responder HTTP 400 con `{"code":"VALIDATION_ERROR", ...}` (hoy la petición de horarios con `2026-02-30` se acepta; es uno de los errores del paso 4). La forma principal de probar es `requests.http` (instala la extensión de VS Code "REST Client" y haz clic en "Send Request" sobre cada petición). Prueba también el mismo flujo en el navegador: elegir un paciente de prueba, agendar, ver el comprobante, abrir "Mis citas".

Antes de cada PR, dentro de `app/`:

```bash
npm run typecheck
npm run build
```

Ambos deben terminar sin errores. Para probar la app compilada: `npm start` y abre http://localhost:3000/.

## 7. Git para tu rama

Las reglas generales están en el [README](../../README.md). Comandos para esta rama:

```bash
git switch tarea-4-api
git pull
```

Trabaja y haz commits pequeños con mensajes en español. Ejecuta estos comandos desde la carpeta del repositorio `Proyecto_Hospital`, no desde `app/` (si estás en `app/`, ejecuta antes `cd ..`). Agrega solo tus archivos, nunca `git add -A`:

```bash
git status
git add app/server/routes/appointments.ts app/server/routes/catalog.ts app/server/routes/patients.ts app/web/src/api.ts app/server/requests.http
git commit -m "Validar entradas de las rutas y agregar requests.http"
git push
```

Para traer novedades de `main`:

```bash
git fetch origin
git merge origin/main
```

Nunca uses rebase ni `--force`. Nunca subas `.env`, `node_modules` ni `dist`. Nunca hagas commit en `main`. Después abre un Pull Request en GitHub de `tarea-4-api` hacia `main`, con una descripción: qué cambiaste, cómo lo probaste (comandos y resultados) y, para la parte de la base, la lista del paso 9. Al menos otra persona del equipo lo revisa. Haz merge solo cuando `npm run typecheck` y `npm run build` pasen. Si aparece un conflicto, conserva ambos cambios y vuelve a ejecutar las verificaciones. Si algo se rompe, no fuerces nada: pregunta al dueño.

## 8. Si usas IA

Reglas: pega el prompt de abajo en el chatbot, dale los archivos que debe leer, y nunca aceptes código que toque archivos fuera de tu lista o agregue librerías. Prueba todo tú mismo en el navegador y con `requests.http`. No dejes que la IA invente reglas de negocio: las reglas vienen del lienzo y de este archivo.

```text
Trabajo en la app Node.js + TypeScript + Express de la carpeta app/ del repositorio Proyecto_Hospital (agendado de citas de un hospital, SQL Server, paquete mssql).
Lee primero completos estos archivos: app/shared/contract.ts, app/server/errors.ts, app/server/db.ts, app/server/dbNames.ts, app/server/mocks.ts, app/server/routes/appointments.ts, app/server/routes/catalog.ts, app/server/routes/patients.ts, app/web/src/api.ts.
Mi tarea: volver estricta la validación de entradas de cada ruta. Cualquier entrada inválida debe lanzar new AppError('VALIDATION_ERROR'): los ids son enteros positivos, date es una fecha real de calendario en YYYY-MM-DD, startAt es ISO 8601 con desfase -06:00, y el cuerpo de POST /api/appointments necesita patientId, doctorId, specialtyId y startAt. Después crea app/server/requests.http (formato REST Client de VS Code) con una petición por endpoint y una por cada código de error de contract.ts, cada una con un comentario del código y estado HTTP esperados.
Puedes modificar SOLO: app/server/routes/appointments.ts, app/server/routes/catalog.ts, app/server/routes/patients.ts, app/web/src/api.ts y crear app/server/requests.http.
Prohibido: editar cualquier otro archivo, agregar paquetes de npm, cambiar contract.ts o los códigos de error, escribir nombres de procedimientos o vistas dentro de las rutas (viven en dbNames.ts), armar texto SQL con datos del usuario, poner contraseñas en archivos, inventar reglas de negocio, usar React, Vue, Angular, Bootstrap o jQuery.
Código y comentarios en inglés, textos para el usuario en español. Conserva la primera línea de comentario de cada archivo.
Al terminar, ejecuta npm run typecheck y npm run build dentro de app/ y muéstrame la salida completa. Si alguno falla, corrígelo y vuelve a ejecutarlo.
```

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; algunas pueden no estar en tu plan):

- Advisor ([documentación](https://code.claude.com/docs/en/advisor)): `/advisor opus` hace que Claude consulte a un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta contra los límites de tu plan.
- Pull requests con Claude Ship ([artículo](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` hace push, abre el PR, lo revisa y trabaja sobre los comentarios. Se anunció para Team y Enterprise en GitHub y puede no estar en tu plan; si no está, abre el PR a mano como en la sección 7. `/code-review` revisa el diff actual antes del PR.
- Escaneo del código con Claude Security ([documentación](https://code.claude.com/docs/en/claude-security)): instala con `/plugin install claude-security@claude-plugins-official` y luego ejecuta `/claude-security scan my branch` antes de abrir el PR. Requiere un plan de pago, gasta muchos tokens y nunca aplica parches automáticamente. Esta tarea es importante para este escaneo: maneja validación de entradas y acceso a la base de datos.

## 9. Errores comunes

- Editar un archivo que no es tuyo (`errors.ts`, `contract.ts`, `dbNames.ts`, `mocks.ts`): el PR será rechazado. Pregunta al dueño.
- Escribir el nombre de un procedimiento o vista dentro de una ruta en lugar de importarlo de `dbNames.ts`.
- Armar texto SQL uniendo datos del usuario. Usa siempre parámetros.
- Aceptar `Number('')` o `Number(null)` como id (dan 0 o números que parecen válidos). Valida primero el texto y después conviértelo.
- Aceptar una fecha falsa como `2026-02-30` o un `startAt` con `Z` en lugar de `-06:00`.
- Olvidar que hay que reiniciar el servidor para limpiar las citas mock: la segunda cita del mismo paciente con el mismo médico da PENDING_WITH_SAME_DOCTOR.
- En Windows, olvidar reiniciar el servicio de SQL Server después de habilitar TCP/IP o el modo mixto, o usar un puerto equivocado: la comprobación de salud muestra `"db":"down"`.
- Subir `.env` con la contraseña, o pegar la contraseña en el PR o en un chat con la IA.

## 10. Nota para quien presenta: rutas nuevas

La nota base para quien presenta está en la descripción del PR #2. Esta sección agrega las rutas que llegaron después. Cada ruta tiene peticiones en `app/server/requests.http`; el número de sección va entre paréntesis.

Rutas del personal (sección 4 de `requests.http`). Funcionan solo desde la red del hospital (D-03, D-09, D-41). Excepción: una sesión de médico también llega desde fuera a la agenda, el perfil y las solicitudes de cancelación del médico (D-99). Cada ruta del personal necesita una sesión del rol correcto (SPEC-009); las cuentas y la contraseña de demostración están en `app/README.md`, "Demo accounts". Inicie sesión antes de cada fila: como recepción (`REC-00001`) para la agenda del médico y la lista de seguimiento, y como administrador (`ADM-00001`) para la lista de revisión. "Booking OK" necesita una sesión de paciente (`paciente.demo@correo.demo` en modo mock, `lucia.hernandez@correo.demo` en modo base de datos). No envíe "Sign out" de la sección 3b antes de estas filas. El servidor revisa la red, la sesión y el rol antes de leer datos.

| Ruta | Qué hace | Cómo mostrarla | Respuesta esperada |
| --- | --- | --- | --- |
| `GET /api/staff/doctor-agenda?doctorId=8&date=2026-12-16` | Muestra las citas de un médico en un día. | Primero envíe "Booking OK" (sección 2). Después envíe "Doctor agenda for one day". | 200 y una lista. La lista tiene el folio de la cita, la paciente Lucía Hernández Ortega, 08:00, Consultorio 204. |
| `GET /api/staff/reception-follow-up` | Muestra las citas pagadas sin desenlace que recepción debe seguir. Desde D-91, una cita pagada sin llegada 15 minutos después del inicio es una inasistencia automática. | Envíe "Reception follow-up list". | 200 y una lista. |
| `GET /api/staff/admin-review` | Muestra lo que espera al administrador: solicitudes de anulación de venta, incidencias de venta y servicios personalizados repetidos. | Envíe "Administrator review list". | 200 y una lista. |
| Cualquier ruta del personal con datos inválidos | Revisa los datos. | Envíe "doctor-agenda: doctorId is text". | 400 `VALIDATION_ERROR`. |
| Cualquier ruta del personal desde fuera de la red del hospital | Rechaza la petición antes de leer datos. | Detenga el servidor. Inícielo con `HOSPITAL_NETWORK_CIDRS=10.0.0.0/8`. Envíe "Staff route from outside the hospital network". Ponga otra vez el valor anterior. O use un teléfono en la misma red Wi-Fi (`app/README.md`, sección 7). | 403 `OUTSIDE_HOSPITAL_NETWORK`, "Disponible solo desde la red del hospital." |

Qué decir: "Las rutas del paciente funcionan desde cualquier red. Las rutas del personal funcionan solo desde la red del hospital. El servidor revisa la dirección de cada petición antes de leer datos."

Si en la laptop todas las peticiones del personal responden 403, `app/.env` no tiene la línea `HOSPITAL_NETWORK_CIDRS`. Copie la línea de `app/.env.example` y reinicie el servidor.

### Llegadas de recepción (sección 4b de `requests.http`)

Rutas del personal: solo desde la red del hospital. Primero envíe "Sign in as reception" (`REC-00001`). La recepcionista que registra la llegada es la cuenta de la sesión.

Prepare (modo base de datos): cree la base otra vez. Después ejecute `espanol/DB/pruebas/preparar_demo_llegadas.sql` (`app/README.md`, "Demo data for arrivals"). Hágalo justo antes de mostrar las llegadas: el script corre solo una vez al día, y la ventana de la cita del menor se cierra 15 minutos después de su inicio. El script crea hasta cuatro citas pagadas para hoy e imprime la ventana de llegada de cada una. En modo mock omita esto: el menor es "Paciente Demo Menor" (id 6, tutor 1) y las variables ya tienen esos valores.

| Ruta | Qué hace | Cómo mostrarla | Respuesta esperada |
| --- | --- | --- | --- |
| `GET /api/staff/arrivals` | Muestra las citas de hoy para el mostrador de llegadas: paciente, tutor de un menor, médico, consultorio, pagada o no, ventana abierta o no. | Envíe "Arrivals of today". Busque "Demo Llegada Menor". Ponga su `appointmentId` en `@arrivalMinor` y su `guardianId` en `@arrivalGuardian`. Revise que su `windowOpen` es `true`. Si es `false` y el inicio todavía no llega, espere (10 minutos como máximo). | 200 y una lista con las citas "Demo Llegada". |
| `POST /api/staff/arrivals` | Registra la llegada. El procedimiento revisa el pago, el estado, la ventana (de 15 minutos antes a 15 minutos después del inicio, D-43) y el tutor de un menor (D-70). | Envíe "Minor without the guardian". Después envíe "Arrival OK: minor with the guardian present". Después envíe "Same arrival again". | 422 `CHECKIN_GUARDIAN_REQUIRED`. Después 201 con el folio, el paciente, el médico, el consultorio y la hora de llegada. Después 409 `CHECKIN_ALREADY_DONE`. |

Qué decir: "Recepción registra una llegada solo para una cita pagada y solo dentro de la ventana. Un menor llega solo con el tutor del vínculo. Las reglas están en el procedimiento almacenado."

### Cancelaciones y reembolsos (sección 4c de `requests.http`)

Las rutas del paciente funcionan desde cualquier red. Primero envíe "Sign in as the patient" (`lucia.hernandez@correo.demo` en modo base de datos). El paciente sale de la sesión (SPEC-009); un paciente que no está en la sesión responde 403 `PATIENT_ACCESS_DENIED`. Las rutas de recepción son rutas del personal: envíe "Sign in as reception again" antes de ellas. Los valores de modo base de datos de abajo son correctos durante las primeras 20 horas después de crear la base.

| Ruta | Qué hace | Cómo mostrarla | Respuesta esperada |
| --- | --- | --- | --- |
| `GET /api/appointments/:folio/cancellation` | Muestra si el paciente puede cancelar, las bandas de reembolso (RN-07) y el reembolso de este momento. No cambia nada. | Envíe "Cancellation preview: refund bands and estimate". | 200. `cancelable` es `true`. Para CIT-2026-000075: `currentPercent` 100, `estimatedRefund` 500. |
| `POST /api/appointments/:folio/cancel` con `{}` (el paciente de la sesión) | Cancela la cita y crea el reembolso. | Envíe "Patient cancels the paid appointment". Después envíe "Cancel the same appointment again". | 200: "Cancelada por el paciente", `refundPercent` 100, `refundAmount` 500, `refundState` "processing". Después 409 `CANCEL_NOT_ALLOWED`. |
| `GET /api/patients/:id/refunds` | Muestra los reembolsos del paciente. El reembolso es simulado (D-38). | Envíe "Refunds of the patient". Envíela otra vez después de 5 minutos, antes de "Sign in as reception again" (con una sesión de recepción responde 403 `FORBIDDEN_ROLE`). | 200. Primero `state` es "processing". Después de `REFUND_SIMULATED_DELAY_MINUTES` (5 por omisión) es "completed". |
| `POST /api/staff/appointments/:folio/cancel` | Recepción cancela a nombre del paciente. Recepción no puede cancelar un seguimiento ni una reposición gratuitos (D-80). | Envíe "Reception cancels on the patient's behalf". Después envíe "Reception cancels a free replacement (database) or a canceled appointment (mock)". | 200 con el reembolso (CIT-2026-000064: 700). Después 409 `CANCEL_NOT_ALLOWED`. |
| `GET /api/staff/cancellations/recent` | Muestra las cancelaciones de los últimos 30 días, sin datos clínicos. | Envíe "Reception: cancellations of the last 30 days". | 200 y una lista. Los dos primeros elementos son las dos cancelaciones de arriba. |

Qué decir: "El reembolso depende del tiempo antes del inicio: 48 horas o más, 100 %; de 24 a 48 horas, 50 %; menos de 24 horas, 0 %. Después del inicio, el paciente no puede cancelar. El procedimiento cancela, escribe la bitácora y crea el reembolso en una sola transacción."

En modo base de datos el servidor ejecuta un barrido cada 60 segundos (D-89). El barrido vence las citas sin pagar después de su plazo de 8 horas, marca la inasistencia automática 15 minutos después del inicio (D-91), marca una consulta como incompleta al terminar la ventana clínica de 24 horas (D-57) y completa los reembolsos simulados. Así, los datos cambian mientras el servidor funciona.
