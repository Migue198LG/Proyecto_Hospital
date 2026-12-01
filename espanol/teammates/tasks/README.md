# Tareas del equipo para la segunda evaluación

Esta carpeta explica qué hace cada persona del equipo, en qué rama trabaja y cómo se usa Git sin romper el trabajo de los demás. Léela completa una vez. Después abre solo el archivo de tu tarea.

Proyecto: sistema web del Hospital Callejas, curso de Bases de Datos. Entrega de la segunda evaluación: 2026-12-01. Repositorio: https://github.com/Migue198LG/Proyecto_Hospital (rama por defecto: `main`).

## 1. Las tareas

Rúbrica de la segunda evaluación: diagrama de casos de uso 10 %, diagramas de secuencia 10 %, modelo relacional normalizado 10 %, script de estructura `.sql` 10 %, demostración de conexión a la base de datos 10 %, al menos 10 filas por tabla 5 %, 4 vistas 7.5 %, 4 funciones 7.5 % e inserción de una cita desde la aplicación con validaciones 30 %.

| Tarea | Peso en la rúbrica | Rama | Qué hace (una línea) | Archivo |
| --- | --- | --- | --- | --- |
| 1. Diagramas | 20 % (casos de uso 10 % + secuencia 10 %) | `tarea-1-diagramas` | Brief, tablas de contenido y XML de draw.io de los casos de uso y de los diagramas de secuencia. | [task-1-diagrams.md](task-1-diagrams.md) |
| 2. Front: asistente para agendar | Parte del 30 % de la cita desde la aplicación | `tarea-2-front-agendar` | Pantalla `agendar.html`: especialidad, médico, día, horario de 2 horas, revisión y confirmación. | [task-2-front-booking.md](task-2-front-booking.md) |
| 3. Front: comprobante, Mis citas y base visual | Parte del 30 % de la cita desde la aplicación | `tarea-3-front-comprobante` | Tema Tailwind, diseño común, ayudantes de sesión, Inicio, comprobante y Mis citas. | [task-3-front-receipt-appointments.md](task-3-front-receipt-appointments.md) |
| 4. API y conexión | 10 % de conexión + parte del 30 % de la cita | `tarea-4-api` | Rutas de Express, cliente tipado del front y paso de datos falsos a la base real. | [task-4-api.md](task-4-api.md) |
| Dueño del proyecto: servidor y base de datos | 10 % modelo + 10 % script + 5 % filas + 7.5 % vistas + 7.5 % funciones + parte del 30 % | `bd-servidor` | Scripts SQL en `espanol/DB/`, procedimiento `usp_agendar_cita`, 4 funciones, 4 vistas y el núcleo del servidor. | lo lleva el dueño |

Todas las ramas ya existen en GitHub y salen de `main` en el commit `a864adc`.

Lectura obligatoria para las tareas 2 y 3 (todo el que construya una página): [front-quality.md](front-quality.md), la guía de calidad del front (HTML solo como cascarón, interfaz en módulos TypeScript tipados, DOM seguro, accesibilidad, estructura de carpetas y un prompt para tu IA). Se lee junto con tu archivo de tarea y gana sobre él en calidad del código.

Qué construimos: la aplicación está en la carpeta [app/](../../../app/). Ya funciona con datos falsos cuando `USE_MOCKS=true`. Las decisiones que mandan:

- D-85: servidor en Node.js + TypeScript + Express con el paquete `mssql`. Front en HTML simple + Tailwind CSS v4 + TypeScript. No se usa React, Vue, Angular, Bootstrap ni jQuery. No se agregan dependencias de npm sin permiso del dueño. SQL Server es un requisito académico.
- D-86: los seis lienzos de Claude Design por rol son LA FUENTE de lo que se construye. Si un documento dice otra cosa, se sigue el lienzo. Las diferencias están en [plans/2026-11-30-artifact-alignment.md](../../plans/2026-11-30-artifact-alignment.md).
- El texto de la interfaz va en español. El código, los identificadores y los comentarios del código van en inglés. Los mensajes de commit van en español.

Lienzos (cualquiera con el enlace puede abrirlos):

- Acceso al sistema: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs
- Paciente: https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
- Médico: https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK
- Recepción: https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1
- Caja: https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu
- Administración: https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL

## 2. Cronología y dependencias de esta noche

Todas las tareas se entregan antes del ensayo final; el equipo acuerda su fecha y hora por el grupo. Este es el orden:

1. Primera hora: la tarea 3 abre un Pull Request pequeño y temprano con el tema de Tailwind (`style.css`), el encabezado común (`ui/layout.ts`, `renderHeader(root)`), los ayudantes `ui/dom.ts` y `ui/format.ts` de [front-quality.md](front-quality.md) y los ayudantes de sesión (`shared/session.ts`). Así la tarea 2 puede usarlos. Hasta que se fusione, la tarea 2 trabaja con copias temporales de `dom.ts` y `format.ts` dentro de su propia carpeta y sin el encabezado, y después cambia a los archivos compartidos.
2. Las tareas 2, 3 y 4 trabajan con datos falsos (`USE_MOCKS=true`). Nadie necesita SQL Server para avanzar.
3. La tarea 1 es independiente del código: solo toca documentos y XML de diagramas.
4. El dueño termina la base de datos, la fusiona en `main` y lo avisa al equipo.
5. Cuando el dueño avisa, la tarea 4 cambia a `USE_MOCKS=false` y el dueño actualiza `app/server/dbNames.ts`.
6. Ensayo final: todos hacen un ensayo completo en la laptop que se va a presentar, y cada persona presenta su propia parte (sección 8).

## 3. Preparar tu computadora

Necesitas instalar dos programas: Node.js 20 o más nuevo (versión LTS) y Git.

Paso a paso (igual en Windows y macOS, excepto el copiado del archivo `.env`):

1. Instala Node.js LTS desde https://nodejs.org/ y Git desde https://git-scm.com/downloads (en Windows acepta las opciones por defecto del instalador). Cierra y vuelve a abrir la terminal (Windows: PowerShell; macOS: Terminal) y comprueba las versiones:

```bash
node --version
git --version
```

`node --version` debe mostrar `v20` o mayor.

2. Dile a Git tu nombre y el correo de tu cuenta de GitHub (una sola vez por computadora; sin esto `git commit` falla):

```bash
git config --global user.name "Tu Nombre"
git config --global user.email "tu-correo-de-github@example.com"
```

Además debes ser colaborador del repositorio: pide la invitación al dueño y acéptala en https://github.com/notifications o desde el correo que te manda GitHub. El primer `git push` te pide iniciar sesión en GitHub. En Windows se abre una ventana del navegador; inicia sesión ahí. En macOS, si la terminal te pide una contraseña, la contraseña de tu cuenta de GitHub no sirve: crea un token en github.com → tu foto → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token (classic), marca la casilla `repo`, copia el token y pégalo como contraseña.

3. Clona el repositorio y entra a la carpeta:

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
```

4. Cambia a tu rama (sustituye `<tu-rama>` por la de tu tarea, por ejemplo `tarea-2-front-agendar`):

```bash
git switch <tu-rama>
```

5. Entra a la carpeta de la aplicación e instala las dependencias:

```bash
cd app
npm install
```

6. Copia el archivo de ejemplo de variables.

macOS o Linux:

```bash
cp .env.example .env
```

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

Si PowerShell se niega a ejecutar `npm` con un mensaje de que la ejecución de scripts está deshabilitada en este sistema, abre "Símbolo del sistema" (cmd), entra a la misma carpeta `app` con `cd` y ejecuta ahí los mismos comandos; en Símbolo del sistema el comando para copiar es `copy .env.example .env`.

7. Deja `USE_MOCKS=true` en `.env` hasta que la base de datos esté lista. Nunca subas `.env` a Git.

8. Arranca la aplicación:

```bash
npm run dev
```

Esto inicia Express en el puerto 3000 y Vite en su puerto de desarrollo (por defecto 5173). Abre http://localhost:5173/ en el navegador. Si el puerto 5173 está ocupado, Vite usa otro y lo imprime en la terminal (por ejemplo `http://localhost:5174/`): abre la dirección que imprime. Para detener la aplicación pulsa `Ctrl+C` en esa terminal.

Páginas: `/` (`index.html`, Inicio), `/agendar.html`, `/comprobante.html` y `/mis-citas.html`.

Comprobaciones obligatorias antes de cada Pull Request (si fallan, no abras el PR):

```bash
npm run typecheck
npm run build
```

`npm start` sirve la aplicación ya construida en http://localhost:3000 (hay que ejecutar `npm run build` antes).

Datos falsos del servidor (`USE_MOCKS=true`): paciente 1 adulto, paciente 2 menor, paciente 3 inactivo; el médico 1 a las 09:00 responde `SLOT_TAKEN` a propósito; el médico 99 está inactivo.

Conexión a SQL Server en Windows (solo cuando el dueño avise que la base está lista; lo hace la tarea 4):

- Activa TCP/IP en SQL Server Configuration Manager (la edición Express lo trae apagado) y reinicia el servicio.
- Activa la autenticación de SQL Server (modo mixto).
- La aplicación entra como `app_hospital`, que solo tiene `EXECUTE` y `SELECT` (D-51).
- Valores de `.env`: `DB_SERVER`, `DB_PORT=1433`, `DB_NAME=Hospital`, `DB_USER`, `DB_PASSWORD`, `DB_TRUST_SERVER_CERTIFICATE=true`.
- El SQL corre en SQL Server 2019 o más nuevo.

## 4. Git y Pull Requests para principiantes

### Conceptos

- Rama (branch): una copia de trabajo de tu tarea. Lo que haces en tu rama no afecta a los demás.
- Commit: una foto guardada de tus cambios, con un mensaje corto en español.
- Push: subir tus commits de tu computadora a GitHub.
- Pull Request (PR): una petición en GitHub para que tus cambios entren a `main`. Otra persona los revisa antes.
- Merge: unir los cambios de una rama con otra. Un PR aprobado se fusiona en `main`.

### Reglas fijas

- Nunca hagas commit directamente en `main`.
- Trabaja solo en tu rama.
- Haz commits pequeños, con mensaje en español.
- Agrega solo los archivos que son tuyos. No uses `git add -A` ni `git add .` a ciegas.
- Nunca subas `.env`, `node_modules` ni `dist`.
- Si algo se rompe, no fuerces nada: pregunta al dueño.

### El ciclo diario

Ejecuta los comandos de Git de esta guía desde la carpeta del repositorio `Proyecto_Hospital`, no desde `app/`: las rutas de `git add` empiezan con `app/`. Si tu terminal está dentro de `app/`, ejecuta primero `cd ..`. Los comandos `npm` se ejecutan dentro de `app/`.

1. Antes de empezar, baja lo último de tu rama:

```bash
git switch <tu-rama>
git pull
```

2. Trabaja y prueba. Mira qué cambió:

```bash
git status
git diff
```

3. Agrega solo tus archivos (ejemplo con rutas de la tarea 2):

```bash
git add app/web/agendar.html app/web/src/agendar/
```

4. Haz el commit con un mensaje en español:

```bash
git commit -m "Agregar el paso de selección de médico"
```

5. Sube tu rama:

```bash
git push
```

Repite 2 a 5 varias veces al día. Un commit pequeño es más fácil de revisar y de deshacer.

### Traer los cambios de main a tu rama

Hazlo cuando el dueño o otro equipo fusione algo que necesitas (por ejemplo el tema de Tailwind o la base de datos):

```bash
git fetch origin
git merge origin/main
```

Si Git abre un editor de texto pidiendo un mensaje para la fusión, deja el mensaje propuesto, guarda y cierra (en Vim, el editor habitual por defecto de Git: escribe `:wq` y pulsa Enter). Si Git avisa de un conflicto, sigue "Si hay un conflicto al fusionar" más abajo.

Después, dentro de `app/`, ejecuta `npm install` (por si cambiaron las dependencias), `npm run typecheck` y `npm run build`, y sube la fusión con `git push`. No uses `git rebase`.

### Abrir un Pull Request en github.com

1. Asegúrate de que `npm run typecheck` y `npm run build` pasan y de haber hecho `git push`.
2. Abre https://github.com/Migue198LG/Proyecto_Hospital en el navegador.
3. GitHub muestra un aviso amarillo con tu rama y el botón "Compare & pull request". Pulsa ese botón. Si no aparece, ve a la pestaña "Pull requests", pulsa "New pull request" y elige tu rama.
4. Comprueba arriba: base: `main`, compare: tu rama.
5. Escribe un título corto en español, por ejemplo "Agregar asistente para agendar cita".
6. En la descripción pega esta plantilla y llénala:

```markdown
## Qué cambia
(Una o dos frases: qué agrega o corrige este PR.)

## Cómo lo probé
- [ ] npm run typecheck pasa
- [ ] npm run build pasa
- [ ] Lo probé en el navegador con USE_MOCKS=true (pasos: ...)

## Capturas (obligatorias si toca el front)
(Pega una imagen de escritorio y una de 320 px de ancho.)

## Archivos de otro equipo que toca
(Ninguno / lista, y a quién le pregunté.)

## Uso de IA
(No usé / usé ... y revisé todo el código yo mismo.)
```

7. Pulsa "Create pull request".
8. En la columna derecha, en "Reviewers", elige a una persona del equipo y avísale por el grupo.
9. Cuando al menos otra persona del equipo aprobó y `npm run typecheck` y `npm run build` pasan, quien abrió el PR pulsa el botón verde "Merge pull request" (si ofrece opciones, elige "Create a merge commit") y luego "Confirm merge". No pulses "Delete branch" después: sigues trabajando en la misma rama y abres un PR nuevo para los siguientes cambios.

### Revisar el PR de otra persona

1. Abre el PR en GitHub y ve a la pestaña "Files changed".
2. Comprueba que solo toca archivos de su lista (sección 5). Si toca archivos de otro equipo, pregúntale a ese equipo.
3. Baja su rama y pruébala en tu computadora. Primero haz commit y push de tus propios cambios: `git status` debe decir "nothing to commit, working tree clean". Desde la carpeta del repositorio `Proyecto_Hospital`:

```bash
git fetch origin
git switch <rama-de-la-otra-persona>
cd app
npm install
npm run typecheck
npm run build
npm run dev
```

4. Después vuelve a tu rama con `git switch <tu-rama>`.
5. En GitHub pulsa "Review changes", elige "Approve" o "Request changes" y escribe qué viste y qué probaste.
6. Se fusiona solo cuando al menos otra persona aprobó y `npm run typecheck` y `npm run build` pasan.

### Si hay un conflicto al fusionar

Un conflicto pasa cuando dos personas cambiaron las mismas líneas. Git marca el archivo con `<<<<<<<`, `=======` y `>>>>>>>`.

1. Abre el archivo marcado en el editor.
2. Conserva los dos cambios (el tuyo y el que viene de `main`), borra las marcas y deja el código funcionando.
3. Guarda, y luego:

```bash
git add <archivo-resuelto>
git commit -m "Resolver conflicto con main"
```

4. Vuelve a ejecutar `npm run typecheck` y `npm run build`.
5. Si no entiendes el conflicto, no adivines: pregunta al dueño.

### Comandos prohibidos

| No hagas | Por qué |
| --- | --- |
| `git push --force` (o `-f`) | Borra el trabajo de otros en GitHub. |
| `git rebase` | Reescribe la historia y rompe las ramas compartidas. |
| `git reset --hard` en una rama compartida | Destruye commits sin posibilidad de recuperarlos fácilmente. |
| `git add -A` o `git add .` a ciegas | Sube archivos que no son tuyos, `.env`, `node_modules` o `dist`. |
| Subir `.env`, `node_modules` o `dist` | Contiene contraseñas o archivos enormes y generados. |
| `git push origin main` o commit directo en `main` | `main` solo recibe cambios por Pull Request revisado. |

## 5. De quién es cada archivo

La primera línea de comentario de cada archivo de `app/` dice quién es su dueño. Otro equipo cambia un archivo ajeno solo mediante un PR revisado, y solo después de preguntar al equipo dueño.

| Equipo | Archivos |
| --- | --- |
| Servidor y base de datos (dueño del proyecto) | [app/shared/contract.ts](../../../app/shared/contract.ts), [app/server/index.ts](../../../app/server/index.ts), [config.ts](../../../app/server/config.ts), [db.ts](../../../app/server/db.ts), [dbNames.ts](../../../app/server/dbNames.ts), [errors.ts](../../../app/server/errors.ts), [mocks.ts](../../../app/server/mocks.ts), [time.ts](../../../app/server/time.ts), [package.json](../../../app/package.json), [vite.config.ts](../../../app/vite.config.ts), `tsconfig*.json`, [.env.example](../../../app/.env.example) |
| Tarea 4 (API) | [app/server/routes/appointments.ts](../../../app/server/routes/appointments.ts), [catalog.ts](../../../app/server/routes/catalog.ts), [patients.ts](../../../app/server/routes/patients.ts), [app/web/src/api.ts](../../../app/web/src/api.ts) (cliente tipado que usa el front); puede crear `app/server/requests.http` |
| Tarea 2 (front-agendar) | [app/web/agendar.html](../../../app/web/agendar.html), `app/web/src/agendar/**` (puede crear más archivos dentro de esa carpeta) |
| Tarea 3 (front-base) | [app/web/index.html](../../../app/web/index.html), [comprobante.html](../../../app/web/comprobante.html), [mis-citas.html](../../../app/web/mis-citas.html), `app/web/src/inicio/**`, `comprobante/**`, `mis-citas/**`, `app/web/src/ui/**` ([layout.ts](../../../app/web/src/ui/layout.ts) y cualquier ayudante visual compartido), [app/web/src/shared/session.ts](../../../app/web/src/shared/session.ts), [app/web/src/style.css](../../../app/web/src/style.css) (tema Tailwind con `@theme`) |
| Tarea 1 (diagramas) | No toca `app/`. Trabaja en `espanol/docs/briefs/`, `espanol/docs/diagrams/` y `espanol/diagramas/`. |

Contrato de la API: [app/shared/contract.ts](../../../app/shared/contract.ts) es la referencia común de rutas, cuerpos y códigos de error. Si necesitas un cambio en el contrato, pídeselo al dueño.

## 6. Reglas para usar IA

Probablemente trabajarás con un chatbot gratuito. Eso está bien si sigues estas reglas:

1. Pégale el prompt listo de tu archivo de tarea y dale los archivos que debe leer (copia su contenido en la conversación).
2. Nunca aceptes código que toque archivos fuera de tu lista (sección 5) ni que agregue librerías.
3. Prueba todo tú mismo en el navegador. Que la IA diga "funciona" no cuenta.
4. No dejes que la IA invente reglas de negocio. Las reglas salen del lienzo y de los datos de este documento y del contrato.
5. Ejecuta tú `npm run typecheck` y `npm run build` y revisa que pasen antes de cada PR.
6. Tareas de front (2 y 3): dale también a la IA [front-quality.md](front-quality.md) y pégale su prompt (sección 6 de esa guía); rechaza cualquier código que rompa sus reglas (HTML más allá del cascarón, `innerHTML`, `any`, `fetch` fuera de `api.ts`).

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar en tu plan):

- Advisor ([documentación](https://code.claude.com/docs/en/advisor)): `/advisor opus` hace que Claude consulte un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta contra los límites de tu plan.
- Pull Requests con Claude Ship ([anuncio](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` sube los cambios, abre el PR, lo revisa y trabaja sobre los comentarios. Se anunció para Team y Enterprise en GitHub; puede que tu plan no lo incluya. Si no lo tienes, abre el PR a mano como en la sección 4. `/code-review` revisa tu diff actual antes del PR.
- Escaneo del código con Claude Security ([documentación](https://code.claude.com/docs/en/claude-security)): instala con `/plugin install claude-security@claude-plugins-official` y luego ejecuta `/claude-security scan my branch` antes de abrir el PR. Requiere un plan de pago, gasta muchos tokens y nunca aplica parches automáticamente.

## 7. Dónde preguntar

Pregunta al dueño del proyecto por el grupo del equipo. Pregúntale antes de:

- cambiar un archivo que no es tuyo,
- agregar una librería,
- resolver un conflicto que no entiendes,
- cambiar el contrato de la API,
- hacer cualquier cosa que parezca necesitar `--force`.

El dueño termina las versiones en español e inglés de los documentos.

## 8. Ensayo final

Lo hacen todos juntos en la laptop con la que se va a presentar, cuando el dueño ya fusionó la base de datos en `main`.

1. Poner la laptop en la rama `main` actualizada (`git switch main` y luego `git pull`). Abrir en SQL Server Management Studio (SSMS) el script SQL de `espanol/DB/` que el dueño indique al avisar que la base está lista, ejecutarlo con "Execute" (F5) y comprobar en la pestaña "Messages" que la base `Hospital` se crea sin errores.
2. En `app/.env` poner `USE_MOCKS=false`, `DB_SERVER`, `DB_PORT=1433`, `DB_NAME=Hospital`, `DB_USER=app_hospital`, `DB_PASSWORD` (te la da el dueño; nunca la subas) y `DB_TRUST_SERVER_CERTIFICATE=true`. Después, desde la carpeta del repositorio `Proyecto_Hospital`, ejecutar estos comandos uno por uno (Windows PowerShell 5 no acepta `&&`):

```bash
cd app
npm run build
npm start
```

3. Abrir http://localhost:3000/, elegir un paciente de prueba adulto y activo y agendar una cita hasta ver el comprobante con folio.
4. Provocar un error a propósito: agendar otra vez con el mismo paciente y el mismo médico en otro horario libre. La primera cita sigue pendiente de pago, así que la aplicación debe mostrar el mensaje en español de `PENDING_WITH_SAME_DOCTOR`. Comprobar que es claro y que aparece junto a la confirmación.
5. Abrir http://localhost:3000/mis-citas.html (en el comprobante es el botón "Ir a mis citas") y ver la cita nueva arriba.
6. Cada persona presenta su propia parte: diagramas (tarea 1), pasos del asistente (tarea 2), comprobante y Mis citas (tarea 3), API y conexión (tarea 4), base de datos (dueño).
