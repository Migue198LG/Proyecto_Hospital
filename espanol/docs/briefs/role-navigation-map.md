# Brief: mapa de navegación por rol y seis vistas iniciales

Estado: borrador v0.3, 2026-10-19; el texto del encargo proviene de `../04-view-design.md` v0.1 (2026-10-12) y se movió aquí sin cambiar su alcance; actualizado con D-25–D-28, D-30, D-31, el nombre del hospital `Por definir` y RNF-07 el 2026-10-19. Productor: Claude Design. Resultado: pendiente; no se ha producido ningún diseño.

## Propósito

Objetivo confirmado D-06: explorar el mapa general de los cinco roles antes de cualquier desarrollo del sistema. El resultado alimenta el inventario de vistas de `../04-view-design.md`, revela requisitos y preguntas, y no es un entregable de la primera entrega académica.

## Contenido

1. Mapa de navegación de los cinco perfiles y puntos donde se relacionan sus tareas.
2. Bocetos de baja fidelidad de login y una pantalla principal por rol: seis vistas iniciales (UI-C01, UI-P01, UI-D01, UI-R01, UI-K01, UI-A01).
3. Prototipo navegable mínimo entre las vistas iniciales, con datos ficticios.
4. Inventario de pantallas secundarias, nombradas con los identificadores de `../04-view-design.md`, y lista de decisiones/preguntas detectadas.

El selector de rol, si se usa para presentar el prototipo, debe indicar **modo demostración**. En producción el acceso depende de la cuenta autenticada; el selector no concede permisos. Después de revisar el mapa, detallar un flujo por vez. No diseñar todas las pantallas con acabado final en la primera iteración.

## Estilo y notación

Interfaz en español, legible y sobria; contenido operativo primero. Componentes consistentes entre perfiles: buscadores, formularios, tablas, tarjetas de citas, etiquetas de estado y confirmaciones. Las etiquetas llevan texto, no solo color.

La marca, paleta y tipografía se elegirán después. Mostrar el nombre del hospital como `Por definir` (P-09) y usar datos ficticios. No agregar fotografías o decoración que compitan con agendas y formularios. Moneda, fechas y campos de ejemplo son de demostración hasta que se acuerden sus formatos. Conforme a RNF-07 (propuesto), los estatus de cita usan los siete nombres de la fuente, los importes muestran dos decimales y un folio se ve idéntico en cada pantalla que lo muestra.

## Formato

Vistas del paciente para móvil y computadora; vistas del doctor para computadora y tableta; recepción, caja y administración para computadora. El entregable es un diseño navegable (artefacto de Claude Design, o su exportación HTML o de imagen) guardado en `design/role-navigation-map/` cuando se incorpore al repositorio, más las decisiones y preguntas registradas en la sección Resultado y después en sus documentos propietarios.

## Restricciones

La sección "Acuerdos que el boceto debe conservar" de `../04-view-design.md` aplica por completo: separación recepción/caja, estados de VPN, sin reagendamiento, prepago en línea (D-04), datos sensibles del doctor (RN-12/RN-13). La ubicación de menús, las funciones del administrador y las reglas PRN-* son propuestas y deben verse como propuestas. Las correcciones de revisión adoptadas como D-24 están registradas en `../00-context.md` y no cambian las seis vistas iniciales. Confirmado después de la primera versión y también obligatorio: el personal inicia sesión con su identificador institucional y los pacientes con su correo registrado (D-27); la vista Personal de recepción (UI-R04) registra, consulta y desactiva cuentas de cajero, pero nunca actúa sobre cuentas de administrador, nunca reactiva y nunca cambia roles, mientras que el administrador (UI-A02) además las reactiva (D-28); el inicio de caja (UI-K01) muestra la cola de órdenes de pago pendientes en el hospital y nunca pagos ni reembolsos de consultas (D-04, D-25, D-26); la consulta del doctor (UI-D02) es una consulta en progreso con autoguardado, nunca etiquetada como receta en borrador, que se cierra explícitamente para crear la receta definitiva (D-30); las recetas del doctor (UI-D04) muestran el envío por correo como pendiente, enviado, fallido con reintento o sin correo registrado, con la impresión siempre disponible (D-31). Nada en el boceto demuestra que los permisos, la VPN o las reglas estén implementados. No elegir el stack de producción.

## Instrucciones para Claude Design

Adjuntar `contexto/ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf`, `docs/00-context.md`, `docs/02-requirements.md`, `docs/03-business-rules.md`, `docs/04-view-design.md` y este brief. Cuando el diseño se crea desde una sesión de Claude Code, Claude lee esos archivos directamente del repositorio. Prompt:

```text
Estamos diseñando un proyecto académico de sistema hospitalario en etapa temprana. Queremos explorar navegación y distribución de contenido antes de desarrollar el sistema.

Lee el PDF original «ESPECIFICACIONES PROYECTO FINAL BASES DE DATOS 26-2.pdf» y los documentos derivados adjuntos: 00-context.md, 02-requirements.md, 03-business-rules.md, 04-view-design.md y este brief. Usa el PDF para comprobar las exigencias académicas; los Markdown registran también las decisiones posteriores del equipo. Distingue decisiones confirmadas de propuestas y preguntas pendientes. Si detectas una discrepancia, señálala para revisión. Conserva los IDs UI/RF/RN para poder relacionar diseño y especificaciones.

Toda la aplicación es web y tiene cinco roles: paciente, doctor, recepcionista, cajero y administrador. Recepción, caja y administración requieren acceso por VPN a la red privada del hospital. El doctor requiere el mismo acceso para consulta, historial médico y recetas (UI-D02/UI-D03/UI-D04); sin él, mostrar acceso denegado sin contenido clínico. La política de red para otras funciones del doctor sigue pendiente en P-10. El paciente necesita adaptación móvil; los otros perfiles necesitan una distribución cómoda en computadora, y doctor también en tableta.

Primero crea el mapa general de navegación de los cinco roles y bocetos de baja fidelidad de seis vistas: login (UI-C01, con dos accesos: "Acceso de pacientes" por "Correo electrónico" y "Acceso de personal" por "Identificador institucional" como DOC-CAR-00001, con mensajes de error genéricos), inicio paciente (UI-P01), agenda doctor (UI-D01), inicio recepción (UI-R01), inicio cajero (UI-K01) e inicio administrador (UI-A01). Incluye menús para sus vistas secundarias, identificando cuáles están pendientes de diseñar. Haz navegable esta presentación mínima con datos ficticios. Si usas un selector de perfil para recorrer el prototipo, identifícalo como modo demostración.

Reglas críticas: recepción no cobra ni ve recetas o historial médico; caja cobra únicamente medicamentos y servicios adicionales. Las consultas se pagan por anticipado en línea mediante línea de captura; pagos, cancelaciones y reembolsos de consultas se gestionan en línea sin intervención de caja (D-04). La cancelación del doctor sigue requiriendo aprobación de recepción en línea. No hay reagendamiento. Las citas se solicitan entre 48 horas y tres meses de anticipación, con doctor y horario disponibles dentro de su jornada; no puede haber otra cita pendiente del paciente con ese mismo doctor. El comprobante incluye línea de captura y plazo de 8 horas. El proveedor y mecanismo de verificación del pago siguen pendientes. Cancelación de paciente: propuesta de intervalos 100% a partir de 48 horas, 50% de 24 a menos de 48 y 0% antes de 24; cancelación por doctor devuelve 100%. Ejecutar el reembolso en línea es distinto de cancelar. Las bitácoras no se editan ni borran. También confirmado: la vista Personal de recepción registra, consulta y desactiva cuentas de cajero, nunca cuentas de administrador, reactivaciones ni cambios de rol; solo el administrador reactiva una cuenta de cajero (D-28). El inicio de caja lista las órdenes de pago pendientes en el hospital originadas en consultas y nunca muestra pagos ni reembolsos de consultas (D-25). La consulta del doctor es una consulta en progreso con estados visibles de autoguardado (Guardando, Guardado a las <hora>, No se pudo guardar, conflicto de revisión); nunca la llames receta en borrador; una acción explícita de cierre crea la receta definitiva (D-30). Las recetas del doctor muestran el envío por correo como pendiente, enviado, fallido con reintento o sin correo registrado, y la impresión sigue disponible (D-31). Muestra el nombre del hospital como "Por definir".

Los permisos detallados del administrador y algunas reglas siguen pendientes. No le otorgues acceso clínico o permisos universales por defecto. Señala toda propuesta nueva en una lista aparte, sin presentarla como requisito confirmado.

Incluye variantes de vista vacía y con datos, y representación de error/acceso interno sin VPN. No hace falta detallar todas las pantallas ahora. Propón una distribución visual coherente en español y registra las decisiones. El resultado es un boceto con simulaciones; no conectes base de datos, VPN o pagos reales.

Entrega: mapa por rol, seis vistas iniciales, recorrido navegable mínimo, inventario de secundarias con sus IDs y lista breve de dudas. No elijas el stack de producción. Cuando una duda no impida el mapa general, déjala registrada y continúa.
```

## Lista de aceptación

- [ ] Aparecen los cinco perfiles y las seis vistas iniciales solicitadas.
- [ ] Se respetan la separación recepción/caja y el acceso clínico del doctor.
- [ ] La navegación permite comprender quién agenda, confirma, atiende y cancela.
- [ ] Hay estados vacíos y errores, y las propuestas no se presentan como funciones aprobadas.
- [ ] Las vistas se nombran con identificadores `UI-*` y se enlazan con RF/RN.
- [ ] Las preguntas de negocio nuevas se listan aparte para el equipo.
- [ ] El nombre del hospital aparece como `Por definir`; estatus, importes y folios siguen RNF-07.
- [ ] UI-R04 permite a recepción solo registrar, consultar y desactivar cuentas de cajero; solo UI-A02 las reactiva; ninguna pantalla da a recepción acciones sobre cuentas de administrador ni cambios de rol (D-28).
- [ ] UI-K01 muestra órdenes de pago pendientes en el hospital y ningún pago ni reembolso de consulta (D-04, D-25).
- [ ] La navegación del doctor llega a UI-D02 como consulta en progreso con estados de autoguardado y una acción explícita de cierre, nunca una receta en borrador, y UI-D04 muestra los estados del envío por correo con la impresión disponible (D-30, D-31).

## Resultado

Pendiente al 2026-10-17: no existe artefacto ni exportación. Cuando exista, registrar la fecha, la herramienta realmente usada (Claude Design desde Claude Code, Claude Design en la aplicación de Claude u otra), el enlace del artefacto o la ruta de exportación, el revisor y las decisiones o preguntas detectadas. Incorporar los cambios de negocio en los documentos compartidos antes de pedir a Codex o Claude Code que implemente ese comportamiento.

2026-10-19: brief actualizado a las decisiones vigentes (D-25–D-28, D-30, D-31, nombre del hospital `Por definir`, RNF-07). No existe artefacto de Claude Design para este brief, así que no se actualizó ninguno; tampoco se encargó, porque esta pasada solo actualiza artefactos existentes y la regla del proyecto prohíbe encargar briefs ajenos a M1 sin una solicitud. Estado: brief listo; artefacto pendiente de que el propietario del proyecto lo encargue.

Referencia sobre flujos, prototipos y entrega de diseños: [guía oficial de Claude Design](https://academy.claude.com/tutorials/using-claude-design-for-prototypes-and-ux).
