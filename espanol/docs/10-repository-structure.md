# Estructura del repositorio

Estado: referencia v0.1, 2026-10-17; actualizado el 2026-10-22 (fuentes XML editables de los diagramas y fecha de M1 del 2026-10-26) el 2026-10-26 (copias de una sola página de los XML del ER de Chen y del ER lógico) y el 2026-10-27 (archivos de agentes versionados en Git), el 2026-11-22 (`espanol/DB/`, D-59) el 2026-11-30 (contenido de `espanol/DB/`) y el 2026-12-07 (excepción de nombre del mapa de la rúbrica). Este documento describe cada carpeta, qué pertenece a ella y las reglas de nombres, para que un archivo nuevo quede en el lugar correcto.

## Árbol

```text
.
├── README.md                      Punto de entrada en inglés; espanol/README.md es su espejo
├── app/                         Aplicación web de la segunda evaluación (D-85): server/ (API de Express), web/ (páginas en HTML, Tailwind CSS y TypeScript), shared/ (contrato de la API)
├── contexto/                      PDFs originales S1–S3; solo lectura
├── docs/                          Documentos de nivel de proyecto, numerados en orden de lectura
│   ├── 00-context.md … 09-roadmap.md, 10-repository-structure.md, 11–13 notas de investigación y propuestas
│   ├── briefs/                    Un brief por diagrama, boceto u otro activo visual; template.md
│   └── diagrams/                  Definición textual de los DFD (tablas), sin fuentes de diagramas
├── specs/                         Especificaciones de funcionalidad SPEC-NNN; template.md
├── plans/                         Planes con fecha; sus propuestas no son decisiones
├── scripts/                       Herramientas versionadas (Python 3, Bash) y su configuración
├── exports/                       Archivos generados por scripts/; nunca se editan a mano
│   ├── en/, es/                   data-dictionary.xlsx, MANIFEST.txt (sin imágenes de diagramas)
│   └── m1-2026-10-26/             Paquete de entrega, creado el día de la entrega (planeado; la fecha cambió desde el 2026-10-20)
├── design/                        Exportaciones traídas de Claude Design, una carpeta por slug de brief (planeado)
├── teammates/                     Trabajo del equipo: submissions/ (originales, ignorados por Git), reviews/ (informes versionados) y tasks/ (instrucciones de las tareas de la segunda evaluación)
├── espanol/                       Espejo en español de todo Markdown fuera de la lista de exclusión, mismas rutas
│   ├── DB/                        Base de datos de SQL Server de la segunda evaluación en español: migraciones, script generado para la entrega, datos de prueba (D-59); aún sin contraparte en inglés
│   └── diagramas/                 Fuentes XML editables de draw.io de los DFD y los diagramas ER (solicitud del propietario, 2026-10-22) y de los diagramas de casos de uso y de secuencia (2026-11-22); sin contraparte en inglés
├── .claude/, .agents/             Configuración compartida de agentes: skills, configuración y hook (worktrees/ y settings.local.json siguen locales)
└── AGENTS.md, CLAUDE.md, SKILLS.md  Instrucciones compartidas de agentes
```

## Qué pertenece a cada lugar

| Ubicación | Pertenece aquí | No pertenece aquí |
| --- | --- | --- |
| `README.md` | Orientación, orden de lectura, tabla de situación, enlaces de entrega | Reglas, requisitos o decisiones (viven en `docs/`) |
| `contexto/` | Los tres PDFs originales | Cualquier otra cosa; los PDFs nunca se editan |
| `docs/NN-*.md` | Documentos de nivel de proyecto: contexto y decisiones (00), problemática (01), requerimientos (02), reglas de negocio (03), mapa de vistas (04), método de trabajo (05), extracción de fuentes (06), modelo y diccionario de datos (07), arquitectura (08, pendiente del stack), hoja de ruta y cobertura de la rúbrica (09), esta estructura (10) y notas de investigación fechadas que informan decisiones sin tomarlas: acceso desde la red del hospital (11), medicamentos que requieren receta (12) y la propuesta de arquitectura de la aplicación (13), más el mapa de la rúbrica sin número `rubric-3p-map.md` (dónde se muestra cada fila de la rúbrica del tercer parcial) | Comportamiento de funcionalidades (`specs/`), planeación con fecha (`plans/`), archivos generados |
| `docs/briefs/` | Un brief en Markdown por activo visual: propósito, contenido, estilo, formato, restricciones, instrucciones para Claude Design, lista de aceptación y el resultado realmente obtenido | Imágenes o fuentes de diagramas (las fuentes XML editables van en `espanol/diagramas/`); el brief apunta al artefacto de Claude Design y a las tablas textuales |
| `docs/diagrams/` | Definiciones textuales de diagramas (tablas de procesos, entidades, almacenes y flujos) que usan los briefs | Fuentes de diagramas en DOT o Mermaid e imágenes generadas; las tablas de relaciones ER viven en `docs/07-data-model.md` |
| `specs/` | Especificaciones `SPEC-NNN` creadas con `scripts/new_spec.sh`, más `template.md` | Reglas o decisiones globales; una spec las cita |
| `plans/` | Planes nombrados `YYYY-MM-DD-<slug>.md` | Definiciones de identificadores; un identificador definido solo aquí es una propuesta |
| `app/` | La aplicación web de la segunda evaluación (D-85): `server/` (rutas de Express que llaman procedimientos almacenados y vistas), `web/` (una página HTML por pantalla con su TypeScript en `web/src/<página>/`; el front final de la tercera entrega vive en `web/final/` con su TypeScript y sus estilos en `web/src/final/`, se construye por rol después de aprobar cada lienzo y usa datos simulados hasta conectar el back end), `shared/contract.ts` (tipos de la API que usan ambos); cada archivo nombra al equipo dueño en su primer comentario | SQL (va en `espanol/DB/`), secretos (`.env` se ignora; `.env.example` lista las variables), `dist/` y `node_modules/` generados |
| `scripts/` | Scripts, su configuración (`mirror-exclusions.txt`) y configuración local opcional de herramientas; ningún script de renderizado de diagramas | Salida generada; documentación más allá de un comentario de uso |
| `exports/<lang>/` | Libros del diccionario y manifiestos regenerados por los scripts; sin imágenes de diagramas | Ediciones a mano; cualquier cambio empieza en el documento fuente |
| `exports/m1-2026-10-26/` | Los archivos realmente entregados, con sus checksums y el commit del que provienen | Borradores |
| `design/<slug>/` | Exportaciones traídas de Claude Design para el brief `<slug>`; las notas van en la sección Resultado del brief | Documentos Markdown (necesitarían espejo) |
| `teammates/submissions/` | Originales exactamente como los entregó un integrante del equipo, una carpeta por entrega con su `request.md`; ignorados por Git hasta que el autor acepte compartirlos | Ediciones de cualquiera que no sea el autor; documentos del proyecto |
| `teammates/reviews/` | Un informe de revisión por entrega, a partir de `template.md`, con espejo en `espanol/teammates/reviews/` | Cambios a la entrega; decisiones (van a los documentos propietarios) |
| `teammates/tasks/` | Un archivo de instrucciones por tarea de la segunda evaluación (entregables, mapa de recursos, flujo de ramas y pull requests de Git), con espejo en `espanol/teammates/tasks/` | El trabajo mismo; va en las rutas que indica cada tarea |
| `espanol/` | Espejos escritos solo mediante `spanish-sync`; rutas relativas y nombres de archivo idénticos | Contenido sin fuente en inglés, salvo `espanol/diagramas/` y `espanol/DB/` |
| `espanol/DB/` | Base de datos de SQL Server de la segunda evaluación construida primero en español (D-59): migraciones SQL numeradas (tablas, catálogos fijos, funciones, vistas, procedimientos almacenados, permisos, datos de prueba) con los nombres de tablas y columnas en español del diccionario de datos entregado y nombres de archivo en español, y el único script `.sql` generado a partir de ellas para la entrega, además del mapa de nombres `mapa-nombres.csv` y el glosario `glosario.md`, la nota de normalización `normalizacion.md`, el script opcional de reinicio `000_reiniciar_base.sql` y las pruebas de reserva en `pruebas/`; la versión en inglés viene después, a petición del propietario | Tablas o columnas ausentes de `docs/07-data-model.md`, ediciones a mano del script generado, datos personales reales, credenciales |
| `espanol/diagramas/` | Fuentes XML editables y sin comprimir de draw.io (diagrams.net) de los diagramas de M1, un archivo por nombre de artefacto (`dfd-context-es.xml`, `dfd-level-1-es.xml`, `dfd-level-2-citas-es.xml`, `er-logical-model-es.xml`, `er-conceptual-chen-es.xml`), conservadas por solicitud del propietario del proyecto del 2026-10-22 como apoyo para editar y para los artefactos de Claude Design; su contenido proviene de las tablas de texto y de los briefs en español, que prevalecen. La subcarpeta `er-conceptual-chen-es/` contiene una copia de una sola página de cada una de las ocho páginas de `er-conceptual-chen-es.xml` (`00-er-conceptual-chen-es.xml` para el índice y luego `01-`…`07-` para los paneles 1–7), separadas sin cambios el 2026-10-26 por solicitud del propietario para que cada panel se abra por sí solo en draw.io; el archivo de varias páginas sigue siendo la fuente y cualquier cambio se hace ahí y se vuelve a separar. Del mismo modo, `er-logical-model-es/` contiene las seis páginas de `er-logical-model-es.xml` (`00-er-logical-model-es.xml` para el índice y luego `01-`…`05-` para los paneles 1–5). Desde el 2026-11-22 (solicitud del propietario), `casos-de-uso-es/` y `secuencia-es/` contienen los diagramas de casos de uso y de secuencia de la segunda entrega, dibujados en draw.io a partir de su brief y de las tablas de texto en `docs/diagrams/`, con Claude Design opcional | Imágenes o exportaciones renderizadas, imágenes incrustadas, contenido comprimido, Markdown o contenido que no esté en las tablas de texto y los briefs |
| `.claude/`, `.agents/`, `AGENTS.md`, `CLAUDE.md`, `SKILLS.md` | Instrucciones, skills y hooks de agentes compartidos con el equipo; `.agents/skills` enlaza a `.claude/skills/` | Configuración personal (`.claude/settings.local.json`, `CLAUDE.local.md`, ignorados); procedimientos que el equipo necesita sin agente, que también van en documentos versionados o en `scripts/` |

## Reglas de nombres

- Documentos: `docs/NN-<slug>.md`; los números nunca se reutilizan y `08` queda reservado para el documento de arquitectura. Excepción de nombre (2026-12-07, el bloque de rúbrica): `docs/rubric-3p-map.md`, el mapa de la rúbrica del tercer parcial (dónde se muestra cada fila), conserva un nombre descriptivo sin número y es el único documento de `docs/` que lo tiene; su espejo en español está en la misma ruta y se enlaza desde `docs/09-roadmap.md`.
- Especificaciones: `specs/NNN-<slug>.md`, asignadas por `scripts/new_spec.sh`; el primer encabezado empieza con `SPEC-NNN`.
- Planes: `plans/YYYY-MM-DD-<slug>.md`.
- Briefs: `docs/briefs/<slug-del-activo>.md`, en minúsculas y con guiones. El slug nombra el artefacto de Claude Design (con el sufijo `-es` para los diagramas de M1) y la futura carpeta `design/<slug>/`.
- Diagramas: nunca se renderizan en el repositorio. Se encargan a Claude Design a partir de `docs/briefs/<slug>.md` (para M1, solo desde el brief en español) y los nombres de sus artefactos llevan el sufijo `-es`; una exportación entra al repositorio en `design/<slug>/` solo cuando se importa y se registra como aceptada en el brief. Las fuentes XML editables solicitadas por el propietario el 2026-10-22 llevan el nombre del artefacto (`espanol/diagramas/<nombre-del-artefacto>.xml`); son una excepción de esta tarea solo para archivos fuente editables, y el repositorio nunca renderiza ni exporta imágenes a partir de ellas.
- Entregas del equipo: `teammates/submissions/AAAA-MM-DD-<autor>-<tema>/`; la revisión toma el mismo nombre base en `teammates/reviews/`, con `-r2` para una segunda ronda (detalles en `teammates/README.md`).
- Los nombres de archivo están en inglés en todas partes, incluso dentro de `espanol/`; el texto de la interfaz y el PDF de entrega están en español.

## Dónde va un archivo nuevo

1. Markdown sobre el proyecto: un documento numerado en `docs/` cuando es de nivel de proyecto; `docs/briefs/` cuando especifica un activo visual; `docs/diagrams/` cuando contiene la definición textual de un diagrama; `specs/` para una funcionalidad; `plans/` para un plan con fecha.
2. Un script: `scripts/`, con comentarios que terminan en la marca del autor, si tiene una ("comment-xd" en `SKILLS.md`), y una fila en la tabla de scripts compartidos de `docs/05-spec-driven-development.md`.
3. Salida generada: `exports/`, producida solo por un script cuyo comando está registrado en la documentación.
4. Una exportación de diseño: `design/<slug>/`, referenciada desde la sección Resultado del brief.
5. Un archivo de un integrante del equipo para revisión: `teammates/submissions/`, siguiendo `teammates/README.md`; su revisión va a `teammates/reviews/`. El Markdown dentro de `submissions/` no se espeja ni se verifica.
6. Después, para cualquier Markdown fuera de la lista de exclusión: actualizar el espejo en español y ejecutar `python3 scripts/trace_check.py` hasta que no reporte errores.

## Propietarios de identificadores

Los identificadores se definen una vez, en su documento propietario, y se citan en todos los demás: `D-*`/`P-*` en `00-context.md`, `RF-*`/`RNF-*` en `02-requirements.md`, `RN-*`/`PRN-*` en `03-business-rules.md`, `UI-*` en `04-view-design.md`, `SPEC-NNN`/`CA-*` en el archivo de la spec. Los briefs, los diagramas, los planes y este documento no definen nada. Las preguntas para la profesora (`IQ-*`) viven en `09-roadmap.md` y quedan fuera de la verificación estructural.
