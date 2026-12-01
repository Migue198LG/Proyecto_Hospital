# Brief: inicio público, inicio de sesión y registro de paciente (pantallas de fidelidad media)

Estado: borrador v0.2, 2026-11-18. Productor: Claude Design (tipo de artefacto Design; el repositorio nunca renderiza visuales). Resultado: ver la sección Resultado.

## Propósito

Segundo canvas de la serie de un canvas por proceso de rol solicitada por el dueño del proyecto el 2026-11-01, pedido el 2026-11-02: la entrada al sistema para todos los roles. Cubre una página de inicio pública del hospital, el inicio de sesión para todos los roles (UI-C01; SPEC-004; RF-01; RNF-11), el registro del paciente por sí mismo (UI-C02; RF-02; D-45; D-46) y el estado de acceso solo desde la red del hospital (UI-C03; D-41). Lectores: el equipo, antes de cualquier implementación. No es un entregable de la primera entrega académica. Reutiliza el sistema de diseño «Clínica blanca» v0.1 registrado en `patient-consultation-booking.md`.

## Contenido

Una página por pantalla:

1. **Página de inicio pública.** No existe un identificador UI para ella en `../04-view-design.md`; es una vista propuesta, y agregarla al inventario es una pregunta para el dueño. El 2026-11-02 el dueño pidió un sitio de hospital común para conocer el hospital, con el agendado como sección principal y un aspecto menos serio y más creativo, y aprobó esta estructura: una franja menta en la portada con un título grande y, al lado, un marcador del próximo horario libre (selector de especialidad, el próximo horario libre en letra grande con su fecha completa, otros horarios como botones de texto y «Apartar este horario», que lleva al inicio de sesión); un ejemplo con fechas desde el agendado hasta la consulta (agendar, pagar en línea en ocho horas, registrar la llegada en recepción con una identificación oficial que recepción verifica (D-55); D-04; D-43); las diez especialidades del catálogo de la fuente (`../06-source-requirements.md`) con íconos de línea, cada una preseleccionando el marcador, junto a algunos servicios del catálogo académico de D-26 con precios ficticios, que se reservan por separado de la consulta (D-54); «Su visita», con cómo llegar y el mapa como marcas «por definir (P-09)» y los horarios por turno (D-32; D-44); preguntas frecuentes respondidas con las reglas decididas (pago, tolerancia de llegada, menores, bandas de cancelación RN-07, sin reprogramación RN-05); una fila de cierre sobre cómo pedir ayuda para agendar; y un pie de página. Médicos y horarios ficticios; sin estadísticas, testimonios ni fotos inventadas.
2. **UI-C01 · Iniciar sesión.** Un solo formulario centrado, a petición del dueño del 2026-11-02: funciona como acceso de pacientes («Correo electrónico» y contraseña) y cambia a acceso de personal («Identificador institucional», con la pista de formato y la nota de solo red) cuando lo escrito tiene el formato de un identificador de personal; la detección usa solo el formato escrito y no revela nada sobre las cuentas. UI-C01 sigue ofreciendo ambos accesos: pacientes con «Correo electrónico» y contraseña, y personal con «Identificador institucional» (pista `DOC-CAR-00001`, `ADM-00001`, `REC-00001`, `CAJ-00001`; entrada normalizada a mayúsculas) y contraseña; enlace de registro. Los técnicos no tienen acceso (D-33). Estados de ejemplo: formato de correo inválido, formato de identificador inválido, credenciales inválidas (genérico), cuenta inactiva, rol no autorizado, acceso solo desde la red («Disponible solo desde la red del hospital») y falla genérica; ningún mensaje revela si la cuenta existe, la especialidad, permisos, datos médicos, una VPN ni detalles de red (RNF-11). El orden de la verificación fuera del hospital al iniciar sesión sigue pendiente (P-10), así que la pantalla no lo fija. La recuperación de contraseña está fuera del alcance (SPEC-004) y no aparece.
3. **UI-C02 · Crear cuenta de paciente.** Nombre, fecha de nacimiento, correo (el futuro identificador de acceso, D-27), contraseña; alergias opcionales (varias entradas), estatura y peso etiquetados «Reportado por el paciente» (texto propuesto del boceto; etiquetado P-32), y teléfono opcional. Un segundo flujo de ejemplo para un exmenor vinculado que cumplió 18: al guardar, la confirmación «Su cuenta quedó vinculada a su expediente; el acceso de su tutor terminó» sin paso de aprobación del tutor (D-45; RN-56). Estados de validación para campos obligatorios, correo inválido y estatura o peso inválidos. El expediente de un menor no se crea aquí (P-31). Los campos no decididos (género, P-09) no aparecen.
4. **UI-C03 · Disponible solo desde la red del hospital.** Para una función del personal solicitada fuera del hospital: el mensaje, sin contenido del paciente ni clínico, sin mencionar VPN, direcciones IP ni listas de permitidos, y una acción para reintentar una vez conectado en el hospital; variantes para una sesión que salió de la red y una sesión vencida.

Solo datos ficticios. Se deja fuera a propósito: la recuperación de contraseña, los detalles de sesión y cierre de sesión (P-10) y cualquier navegación por rol después de iniciar sesión.

## Estilo y notación

Sistema de diseño «Clínica blanca» v0.1: el blanco como color principal, Rubik, acento menta #156B63 solo en acciones, selección y ubicación actual, secciones separadas por una línea de 2 px sin cajas enmarcadas, texto base de 17 px, áreas de toque de 48 px o más, estados siempre con texto, temas claro y oscuro con interruptor, diseño responsivo hasta el ancho de teléfono, WCAG 2.1 AA. Sin degradados, sombras decorativas, emojis, fotos de archivo ni cifras inventadas.

## Formato

Un canvas privado de Claude Design llamado «Acceso al sistema», una página del canvas por pantalla, que comparte el bloque base de estilos del sistema de diseño. Una exportación aceptada, si se trae al repositorio, va a `design/access-and-public-home/`.

## Restricciones

Confirmado: D-03/D-09/D-41 (acceso del personal solo desde la red del hospital), D-04, D-27 (identificadores de acceso), D-32, D-33 (los técnicos nunca inician sesión), D-34/D-45/D-46 (datos de registro, menores vinculados que cumplen 18, datos reportados por el paciente), D-44, D-54 (los servicios se reservan por separado de la consulta), D-55 (recepción verifica una identificación oficial en el registro de llegada); RF-01, RF-02, RNF-11. Pendientes: P-09 (nombre, identidad visual, campos personales restantes), P-10 (sesiones, orden de la verificación fuera del hospital), P-31, P-32. La página de inicio pública no tiene identificador UI y es una propuesta. Nada se presenta como implementado ni probado en seguridad.

## Instrucciones para Claude Design

Creado desde una sesión de Claude Code: Claude lee directamente `docs/04-view-design.md`, `specs/004-authentication-and-staff-identifiers.md`, `docs/02-requirements.md` y este brief. Prompt:

```text
Create a private Design canvas in Spanish named "Acceso al sistema" with one canvas page per screen: public home page of the hospital (proposed view, no UI identifier), UI-C01 iniciar sesión, UI-C02 crear cuenta de paciente, UI-C03 disponible solo desde la red del hospital. Reuse the design system "Clínica blanca" v0.1 and follow the brief's content and constraints exactly; write "por definir" for undecided data such as the hospital name and contact details, and never invent statistics, testimonials, prices, or images. Include the example states listed in the brief as switches. Do not add, remove, rename, or reinterpret project elements.
```

## Lista de aceptación

- [ ] La página de inicio muestra el nombre del hospital «Por definir», las acciones en línea, los turnos de consulta, los servicios nocturnos como solo en línea y ninguna estadística ni imagen inventada; los precios de los servicios se rotulan como datos ficticios de ejemplo.
- [ ] UI-C01 separa el acceso de pacientes y el de personal, muestra la pista del identificador, y sus estados de error no revelan la existencia de la cuenta ni rol, especialidad, red o VPN.
- [ ] UI-C02 pide solo los campos de RF-02 y etiqueta los datos de salud opcionales «Reportado por el paciente»; el flujo de quien cumplió 18 muestra la confirmación de D-45 sin ningún paso del tutor.
- [ ] UI-C03 muestra «Disponible solo desde la red del hospital» sin contenido clínico ni alternativa para saltar la restricción.
- [ ] Ambos temas cumplen WCAG 2.1 AA; cada página funciona en ancho de teléfono con áreas de toque de 48 px.

## Resultado

2026-11-02: producido con Claude Design (tipo de artefacto Design) desde una sesión de Claude Code. Canvas privado «Acceso al sistema», en español: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs. Estado: candidato a revisión; el equipo no lo ha aceptado.

- Páginas: 1 · página de inicio pública (vista propuesta, sin identificador UI); 2 · UI-C01 inicio de sesión; 3 · UI-C02 registro de paciente; 4 · UI-C03 estado de solo red. Cada página tiene un interruptor de tema claro/oscuro/sistema; UI-C01 tiene nueve estados de ejemplo, UI-C02 tiene los flujos «adulto nuevo» y de quien cumplió 18 con estados de formulario, errores y cuenta creada, y UI-C03 tiene los casos fuera de la red, sesión que salió de la red y sesión vencida.
- Sistema de diseño: las páginas reutilizan «Clínica blanca» v0.1 y agregan tres componentes a la base: un encabezado público con botones compactos, campos de formulario (etiqueta, pista, campo, error en línea, botón para mostrar la contraseña) y la disposición del encabezado público en teléfono.
- Revisión: un revisor independiente aplicó las skills de revisión de accesibilidad (WCAG 2.1 AA), crítica de diseño y textos de interfaz; no encontró fallas de contraste en ningún tema, y se aplicaron sus hallazgos. Entre ellos: los errores faltantes de correo, peso y fecha de nacimiento con un resumen de seis datos; mensajes separados de cuenta desactivada para pacientes y personal, porque recepción nunca reactiva cuentas de recepcionistas ni de administradores (D-35; D-47); campos de solo lectura tomados del expediente en el flujo de quien cumplió 18, con una nota para pedir correcciones a recepción; botones distintos «Entrar como paciente» y «Entrar como personal»; y el pie de página fuera del contenido principal.
- Página de inicio pública: rehecha varias veces con el dueño el 2026-11-02; el dueño aprobó la versión descrita en Contenido, punto 1, después de corregir las especialidades y los servicios al catálogo del proyecto.
- No verificado: las páginas se revisaron desde su código; el dueño revisó la página de inicio pública en el canvas.

Preguntas y propuestas encontradas (no son decisiones; se llevarán a sus documentos propietarios):

1. Si se agrega la página de inicio pública al inventario de vistas de `../04-view-design.md` con su propio identificador UI.
2. Quién reactiva una cuenta de paciente desactivada y cómo se entera el paciente; la pantalla remite a recepción (D-35).
3. El título de la pestaña de UI-C03 sigue siendo «Disponible solo desde la red del hospital» en el caso de sesión vencida; una implementación lo cambiaría junto con el encabezado.

2026-11-18: producido con Claude Design (tipo de artefacto Design) desde una sesión de Claude Code, actualizando el mismo canvas privado «Acceso al sistema», en español: https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs. Solo se reemplazó la página de inicio pública; las páginas de inicio de sesión, registro y solo red quedaron como estaban publicadas. Estado: candidato a revisión; el equipo no lo ha aceptado.

- Páginas: sin cambios (1 · página de inicio pública; 2 · UI-C01; 3 · UI-C02; 4 · UI-C03).
- Cambios en la página de inicio pública, tres ediciones de texto por D-54 y D-55: la frase de registro de llegada del encabezado y el paso de registro de llegada del ejemplo con fechas ahora dicen que recepción verifica una identificación oficial (D-55), y la nota de servicios ahora dice que se reservan por separado de la consulta (D-54).
- Revisión: un revisor independiente comparó la página con D-52 a D-57 y el inventario de vistas; sus hallazgos se aplicaron a este brief (D-54 y D-55 en Restricciones y Contenido, la lista de aceptación alineada con los precios ficticios). Los demás hallazgos pasaron a las preguntas siguientes.
- No verificado: revisado desde el código; no se vio en un navegador. Al publicar, la herramienta avisó de que la versión anterior se había guardado desde la propia página del canvas y de que el archivo de la página de inicio pública se reemplazó desde la copia local; cualquier edición manual hecha en la página a ese archivo después de la copia leída el 2026-11-18 podría perderse, y el dueño debe revisarlo.
- 2026-11-18, pasada de consistencia entre los trece canvases (vuelto a publicar): los datos del próximo horario libre usan los mismos médicos y turnos ficticios que los demás canvases, Radiografía cuesta $650.00 MXN como en el catálogo ficticio compartido, el intervalo de registro de llegada escribe «a. m.» después de cada hora y los plazos de reembolso de consultas en las preguntas frecuentes llevan la marca «propuesta, por definir (P-06)». Se conservó la palabra «estudios» que aprobó el dueño (pregunta 8).

Preguntas y propuestas adicionales encontradas (no son decisiones):

4. Si el pie de página («Consultas de 7:00 a. m. a 9:00 p. m. Estudios y caja, 24 horas.») debe indicar los límites nocturnos (servicios solo con reserva pagada en línea, caja solo medicamentos; D-32; D-44) o remitir a la sección «Su visita».
5. Si las preguntas frecuentes sobre menores deben decir que el tutor presenta su propia identificación oficial en recepción (RN-51; RF-24; UI-R06).
6. Si la nota de servicios debe decir «con al menos 24 horas de anticipación» solo para las reservas en línea, porque las reservas de servicios del mismo día en recepción están exentas y las reservas en línea tienen un límite de tres meses (D-44; D-32).
7. Los precios de los servicios en la página son datos ficticios de ejemplo; el catálogo académico (D-26) no fija ninguno, por lo que conservarlos queda a elección del dueño.
8. La página de inicio pública que aprobó el dueño dice «estudios», mientras que el menú del paciente, los demás canvases y el inventario de vistas dicen «servicios» para los mismos servicios adicionales; alinear la redacción queda a elección del dueño.

**Actualización del 2026-11-30:** el canvas de este brief se consolidó en el canvas por rol [Acceso al sistema](https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs), editado después del 2026-11-18 fuera de este brief. Según D-86, ese canvas es la fuente de la segunda evaluación. El contenido, las restricciones y la lista de aceptación de arriba son anteriores a D-58–D-84 y no se actualizaron; las diferencias se listan en [el plan de alineación con los artifacts](../../plans/2026-11-30-artifact-alignment.md).
