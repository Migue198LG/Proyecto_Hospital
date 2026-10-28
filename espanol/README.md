# Sistema hospitalario — documentación inicial

> Versión en español para el equipo. Las versiones en inglés permanecen fuera de esta carpeta. Los enlaces a los PDFs apuntan a `../contexto/`; las rutas de archivos en las instrucciones y los prompts se refieren a la raíz del proyecto. Esta copia se actualiza con la skill `spanish-sync` de `SKILLS.md`, automática en Claude Code.

Estado: borrador v0.1. Fecha: 2026-10-12.

Proyecto académico para gestionar citas, consultas, recetas, medicamentos, servicios y pagos con Microsoft SQL Server. Las cinco experiencias serán web: paciente, doctor, recepcionista, cajero y administrador. Las funciones de recepcionista, cajero y administrador, y las funciones de consultorio del doctor, están disponibles solo mientras se está conectado físicamente dentro de la red del hospital, nunca mediante acceso remoto ni una VPN de acceso remoto (D-03/D-09/D-41).

Alcance de pagos (D-04, aclarada el 2026-10-16): las consultas se pagan por anticipado en línea mediante línea de captura y sus cancelaciones/reembolsos se gestionan en línea. El cajero cobra únicamente medicamentos y servicios adicionales del hospital. En la versión académica el pago en línea se simula con una línea de captura ficticia y un botón de pago simulado (D-38); un proveedor de producción sigue por definir (P-01).

## Empezar aquí

1. [Contexto, acuerdos y pendientes](docs/00-context.md).
2. [Problemática y objetivos](docs/01-problem-statement.md).
3. [Requerimientos funcionales y no funcionales](docs/02-requirements.md).
4. [Reglas de negocio](docs/03-business-rules.md).
5. [Mapa de vistas y acuerdos de diseño](docs/04-view-design.md); su encargo de diseño es el [brief del mapa de navegación por rol](docs/briefs/role-navigation-map.md), uno de los briefs de `docs/briefs/`.
6. [Modelo de datos y diccionario de datos](docs/07-data-model.md), [diagrama de contexto y diagramas de flujo de datos](docs/diagrams/context-dfd.md) y [hoja de ruta, cobertura de la rúbrica y preguntas para la profesora](docs/09-roadmap.md). Los libros del diccionario generados viven en `exports/`; los diagramas son artefactos de Claude Design listados en sus briefs, y sus fuentes XML editables de draw.io (solicitud del propietario del 2026-10-22) viven en `espanol/diagramas/`.
7. [Guía práctica para desarrollar con especificaciones](docs/05-spec-driven-development.md) y [primer ejemplo de funcionalidad](specs/001-schedule-appointment.md).
8. [Estructura del repositorio](docs/10-repository-structure.md): qué pertenece a cada carpeta y cómo se nombran los archivos.
9. Notas de investigación del 2026-10-21, que informan decisiones sin tomarlas: [opciones de acceso desde la red del hospital](docs/11-hospital-network-access.md) (D-41, P-10) y [medicamentos que requieren receta en México](docs/12-prescription-medicines-mexico.md) (D-38, P-08). La [propuesta de arquitectura de la aplicación](docs/13-architecture-proposal.md) (P-10) espera la decisión del dueño.

Los PDFs originales se conservan en `contexto/`. [Requisitos del proyecto extraídos de las fuentes originales](../docs/06-source-requirements.md) reúne su alcance, requisitos, reglas, datos y entregables de evaluación en inglés, con una [versión en español](docs/06-source-requirements.md). Omite encabezados institucionales y pies de página; usar también `docs/00-context.md` para las decisiones posteriores del equipo. Los documentos redactados aquí son una base para revisión del equipo, no una aprobación automática de las propuestas.

Los nombres de los documentos Markdown están en inglés en ambas versiones de idioma. La documentación principal está en inglés; `espanol/` contiene su equivalente en español con los mismos nombres de archivo. Se conservan los nombres de los PDFs originales.

## Flujo de spec driven development

Trabajar por funcionalidades pequeñas. Para cada una: **necesidad → especificación → boceto → ajustes → plan técnico → implementación → verificación**. Los bocetos pueden empezar ahora y servir para descubrir requisitos. La documentación se actualiza cuando cambia una decisión.

| Etapa | Resultado | Situación |
| --- | --- | --- |
| Contexto y alcance | Acuerdos, responsables y dudas registradas | Base creada; falta revisar |
| Documentación básica | Problemática, RF, RNF y reglas de negocio | Borradores creados |
| Exploración de interfaz | Mapa general de cinco roles y bocetos | Brief preparado; bocetos pendientes |
| Primera entrega académica | Diagrama de contexto y diagramas de flujo de datos de niveles 0, 1 y 2 (D-29), entidad-relación y diccionario de datos, además de la documentación básica | En curso (2026-10-22): entrega el 2026-10-26 (cambiada desde el 2026-10-20); borradores actualizados hasta D-49, libros generados en `exports/`, artefactos DFD y ER en español en Claude Design como candidatos a revisión (enlaces y estado de actualización en los briefs en español), fuentes XML editables en `espanol/diagramas/`, propuestas etiquetadas; revisión del equipo, PDF en español y paquete de entrega pendientes |
| Diseño funcional y de datos | Casos de uso, secuencias y modelo relacional normalizado | Pendiente |
| Diseño técnico | Arquitectura, autenticación, acceso desde la red del hospital (nota de investigación en `docs/11-hospital-network-access.md`), contratos y scripts SQL | Pendiente; stack sin elegir |
| Implementación por flujo | Primero login y agendamiento con validaciones | Pendiente |
| Segunda entrega académica | Scripts, conexión, datos de prueba, cuatro vistas, cuatro funciones y agendamiento desde aplicación | Pendiente |

Las entregas académicas se obtuvieron de las rúbricas originales; no basta con preparar los bocetos para cubrirlas.

## Contexto para agentes

Desde el 2026-10-27 `AGENTS.md`, `CLAUDE.md`, `SKILLS.md`, `.claude/` (skills, configuración y hook) y `.agents/skills` se versionan, así que un integrante del equipo con Claude Code o Codex obtiene la misma configuración; la configuración personal (`.claude/settings.local.json`, `CLAUDE.local.md`) sigue siendo local, y cada colaborador define su propia marca de comentarios y commits en la sección "comment-xd" de `SKILLS.md`. Los comandos compartidos y la definición de terminado están en la sección de scripts compartidos de `docs/05-spec-driven-development.md` para quien trabaje sin agente.

- `AGENTS.md`: instrucciones comunes del proyecto y entrada para Codex.
- `CLAUDE.md`: importa las mismas instrucciones para Claude Code.
- `SKILLS.md`: procedimientos compartidos; `.agents/skills` enlaza a `.claude/skills/` para que ambos agentes lean las mismas skills del proyecto. Usar `claude-codex-sync` para comprobar o reparar esta configuración.
- `docs/`: contexto funcional compartido; leer solo los documentos relevantes para la tarea. `docs/10-repository-structure.md` explica cada carpeta.
- `docs/briefs/`: un brief por diagrama, boceto u otro activo visual (`template.md` ahí mismo); el brief registra qué herramienta produjo realmente el activo.
- `teammates/`: trabajo producido por integrantes del equipo para revisión (`submissions/`, nunca editado e ignorado por Git) y los informes de revisión (`reviews/`); reglas de nombres, solicitud y compartición en `teammates/README.md`.
- `specs/template.md`: formato ligero para especificar una funcionalidad cuando se empiece a trabajar en ella.
- `specs/001-schedule-appointment.md`: ejemplo en borrador para aprender el ciclo antes de implementar.
- `plans/`: planes del proyecto con fecha. Las propuestas registradas ahí no son decisiones hasta que aparezcan en `docs/00-context.md`.
- `scripts/`: herramientas versionadas: `trace_check.py` (identificadores, enlaces y espejos en español), `new_spec.sh` (esqueletos de spec nuevas en ambos idiomas), `data_dictionary_xlsx.py` (diccionario en Excel), `er_relationships.py` (tablas de relaciones ER a partir del diccionario, solo texto) y `exports_manifest.py` (manifiestos de los archivos generados). `exports/` contiene solo los libros generados del diccionario y los manifiestos; los diagramas se encargan a Claude Design y el repositorio nunca los renderiza.

Un encargo a un agente debe incluir: objetivo, RF/RN implicados, archivos a modificar, alcance, pendientes relevantes y cómo verificar el resultado. Ambos agentes pueden implementar o revisar; el equipo asigna responsabilidades por tarea.

## Briefs de diseño y Claude Design

Todo diagrama, boceto u otro activo visual empieza con un brief en `docs/briefs/` que indica su propósito, contenido, estilo, formato, restricciones, las instrucciones para Claude Design, una lista de aceptación y el resultado realmente obtenido. El primer encargo de diseño (D-06) es [docs/briefs/role-navigation-map.md](docs/briefs/role-navigation-map.md): un **mapa general de los cinco roles**, no el desarrollo del sistema. El PDF que enumera conserva las exigencias académicas; los Markdown distinguen las decisiones posteriores del equipo y las propuestas.

Formas de entregar un brief a Claude Design, comprobadas el 2026-10-17:

- Desde una sesión de Claude Code: pedir a Claude que cree el diseño a partir del brief. Claude Code usa el tipo de artefacto Design (Claude Design dentro de Claude), lee los archivos del repositorio directamente y devuelve un enlace privado de claude.ai para revisarlo en el navegador. Requiere sesión iniciada en claude.ai; Codex no tiene equivalente.
- Desde la aplicación de Claude: abrir Claude Design, adjuntar los archivos que enumera el brief y pegar su prompt.
- No existe un comando de terminal que envíe un brief: la CLI `claude` no tiene subcomando de diseño y la skill `/design-sync` solo sincroniza una biblioteca de componentes con un proyecto de sistema de diseño.

Después, registrar el resultado en el brief, incorporar al proyecto las decisiones y pendientes, y vincular los nombres de pantallas con sus identificadores `UI-*` antes de encargar su implementación. Aparte de los artefactos de los diagramas DFD y ER registrados en sus briefs, todavía no se ha producido ningún diseño.

## 26 de octubre

Entrega de la primera evaluación, planeada para el 2026-10-26 (cambiada desde la fecha anterior del 2026-10-20). Entregables (cobertura, evidencia y pendientes en [docs/09-roadmap.md](docs/09-roadmap.md)):

- [Problemática](docs/01-problem-statement.md)
- [Requerimientos funcionales y no funcionales](docs/02-requirements.md)
- [Reglas de negocio](docs/03-business-rules.md), incluidas la matriz de permisos y las transiciones de estado propuestas
- [Diagrama de contexto y diagramas de flujo de datos, niveles 0, 1 y 2](docs/diagrams/context-dfd.md) (cuatro diagramas separados en notación de Gane y Sarson, D-29): definición textual; los artefactos en español de Claude Design se listan en [el brief](docs/briefs/context-dfd.md)
- [Modelo entidad-relación](docs/07-data-model.md): tablas de relaciones y diccionario; el artefacto en español de Claude Design se lista en [el brief](docs/briefs/er-logical-model.md)
- Diccionario de datos: `exports/es/data-dictionary.xlsx`, generado desde el mismo documento

## Referencias

- [Especificaciones académicas](../contexto/ESPECIFICACIONES%20PROYECTO%20FINAL%20BASES%20DE%20DATOS%2026-2.pdf).
- [Primera rúbrica](../contexto/Ru%CC%81brica_Eval_Proyecto_1P.pdf).
- [Segunda rúbrica](../contexto/Ru%CC%81brica_Eval_Proyecto_2P.pdf).
- [Instrucciones de Codex con AGENTS.md](https://learn.chatgpt.com/docs/agent-configuration/agents-md).
- [Contexto de Claude Code e importaciones](https://code.claude.com/docs/en/memory).
- [Prototipos y entrega de Claude Design](https://academy.claude.com/tutorials/using-claude-design-for-prototypes-and-ux).
