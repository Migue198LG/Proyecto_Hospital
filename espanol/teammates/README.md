# Trabajo del equipo para revisión

Esta carpeta recibe el trabajo producido por integrantes del equipo (documentos, diagramas, hojas de cálculo, scripts, diseños exportados) para que Claude o Codex lo revisen contra las decisiones confirmadas, los requerimientos y las reglas de negocio del proyecto. Esta es la versión en español de `teammates/README.md`.

## Qué va aquí

- `submissions/`: los originales exactamente como los entregó su autor. Nadie más que el autor los edita, mueve, renombra o borra. Git los ignora, así que permanecen en la máquina de quien revisa salvo que el autor acepte compartirlos.
- `reviews/`: un informe de revisión por entrega, escrito a partir de `reviews/template.md`, versionado en Git con su espejo en español en `espanol/teammates/reviews/`.

El trabajo que ya es un documento del proyecto (una spec, la fuente de un diagrama, un cambio del modelo de datos) pasa a su carpeta del proyecto cuando el equipo lo acepta; la entrega es donde espera la revisión.

## Cómo nombrar los archivos

- Una carpeta por entrega: `submissions/AAAA-MM-DD-<autor>-<tema>/`, con los archivos dentro con sus nombres originales. Un archivo suelto puede dejarse directamente como `submissions/AAAA-MM-DD-<autor>-<tema>.<ext>`.
- `<autor>` es un nombre de pila o alias en minúsculas sin espacios; `<tema>` es un slug corto con guiones (`dfd-nivel-1`, `reglas-cancelacion`).
- La revisión toma el mismo nombre base: `reviews/AAAA-MM-DD-<autor>-<tema>.md`; una segunda ronda agrega `-r2`.

## Cómo solicitar una revisión

1. Copiar los archivos en una carpeta de entrega nueva.
2. Agregar `request.md` (en cualquier idioma) con: autor, fecha, qué es el trabajo, con qué entregable o documento se relaciona (por ejemplo, los diagramas de contexto de S2 o `docs/03-business-rules.md`), las preguntas que quieres que se respondan y si los originales pueden compartirse en el repositorio.
3. Citar los identificadores del proyecto tal como los definen los documentos propietarios (`D-*` y `P-*` en `docs/00-context.md`, `RF-*`/`RNF-*` en `docs/02-requirements.md`, `RN-*`/`PRN-*` en `docs/03-business-rules.md`, `UI-*` en `docs/04-view-design.md`) en lugar de numerar reglas o requerimientos propios; una numeración paralela choca con la del proyecto y la revisión tiene que traducirla. Los elementos realmente nuevos van sin número o con una etiqueta visible de borrador; el equipo asigna los identificadores en el documento propietario.
4. Pedir a quien administra el repositorio, o directamente a Claude/Codex: "Revisa `teammates/submissions/<carpeta>`". El informe aparece en `reviews/` con su versión en español en `espanol/teammates/reviews/`.

## Reglas de la revisión

- La entrega pertenece a su autor: quien revisa nunca la edita, mueve, renombra ni borra. Las copias convertidas para leerla (PDF o DOCX a texto) viven fuera del repositorio.
- La revisión compara el trabajo con las decisiones confirmadas (`docs/00-context.md`), los requerimientos (`docs/02-requirements.md`), las reglas de negocio (`docs/03-business-rules.md`), el inventario de vistas, el modelo de datos y los requisitos de la fuente (`docs/06-source-requirements.md`). Cita identificadores y separa las decisiones confirmadas de las propuestas (`PRN-*`, elementos del plan) y de las preguntas pendientes (`P-*`, `IQ-*`).
- Cada hallazgo tiene ubicación, fundamento, severidad y cambio sugerido. Una divergencia respecto a una propuesta es un punto por resolver con el equipo, no un error.
- Si la entrega revela un hueco en los documentos del proyecto, el informe lo dice; los documentos propietarios cambian solo por el procedimiento habitual, nunca dentro de la revisión.
- Compartir: una entrega entra a Git solo cuando su autor lo indicó en `request.md` o por escrito, y entonces de forma explícita con `git add -f`. Los informes citan solo lo necesario para ubicar un hallazgo.
