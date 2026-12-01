# Entrega final, bloque 1: front del paciente

> **Obligatorio: antes de escribir código, lee [front-quality.md](../front-quality.md).** El HTML es solo un cascarón y toda la interfaz se construye en módulos TypeScript tipados. Un PR que rompa esa guía no se fusiona.

## 1. Resumen

- Qué haces: construyes el front completo del paciente del sistema web del Hospital Callejas, siguiendo los seis lienzos de Claude Design (D-86), en el lienzo llamado **Paciente**. Son 17 páginas del lienzo más una página de referencia del sistema de diseño.
- Tu rama: `final-1-paciente` (el dueño del proyecto la crea desde `main`).
- Contexto: la segunda entrega (2026-12-01) dejó la base de datos completa, el servidor, la API de agendado y un front de demostración donde solo «Agendar consulta» es **Final**; todas las demás pantallas son **Provisional**. La entrega final (fecha por anunciar) es el sistema completo. Tú conviertes las pantallas del paciente en **Final**.
- De qué dependes: el dueño del proyecto construye toda la base de datos, el servidor y la API, módulo por módulo. Por cada módulo, el dueño publica primero el contrato de la API (tipos en `app/shared/contract.ts` y rutas) con datos simulados (`USE_MOCKS=true`), para que nunca esperes al SQL. Los módulos que necesitas: M1 inicio de sesión y sesiones, M2 perfil y menores, M3 pago, cancelación y reembolsos, M5 receta y caso incompleto, M6 servicios.
- Quién depende de ti: nadie escribe código encima de tus páginas. El bloque 4 concilia los documentos con lo que construiste, así que escribe descripciones de PR claras. El dueño agrega tus páginas al menú y a la lista de «Final».
- «Agendar consulta» (`agendar.html`) ya es Final (PR #1 de un compañero). No la reconstruyes: la ajustas a los detalles del lienzo de 2.2 y luego le agregas la sesión (M1), los menores vinculados (M2) y el modo de seguimiento sin costo (M5) cuando lleguen esos módulos.
- Entrega: PR pequeños, uno por pantalla o por grupo de pantallas, en el orden de la sección 5. Al final todos hacen pruebas del sistema completo y un ensayo, y cada quien presenta su parte.

Stack (D-85): Node.js + TypeScript + Express + `mssql` en el servidor; cascarones HTML + Tailwind CSS v4 + TypeScript + Vite en el front. Sin React, Vue, Angular, Bootstrap ni jQuery. El texto de la interfaz va en español; el código, los identificadores y los comentarios, en inglés; los mensajes de commit, en español.

## 2. Qué entregas

Cada página del lienzo tiene dos nombres: su nombre en la lista de páginas del lienzo (por ejemplo `Citas · 1 · Citas`) y el título de su tablero (por ejemplo `UI-P05 · Citas y detalle`). Abajo van los dos; abre la página por cualquiera de ellos. El lienzo es la fuente de verdad de las pantallas del paciente (D-86).

Insignia de etapa: una página pasa a **Final** solo cuando están activos todos los módulos de la API que necesita (tabla 2.6) y se cumplen todos los criterios de abajo. Los PR intermedios (una página hecha con datos simulados, o con una sección oculta hasta que llegue su módulo) son bienvenidos y dejan la página en **Provisional**. Cuando una página está completa, su PR le pide al dueño del proyecto agregarla a `FINAL_PAGES` en `app/web/src/ui/layout.ts`.

Criterios que aplican a TODAS las pantallas (márcalos en cada una):

- [ ] El archivo HTML es un cascarón vacío (front-quality.md, regla 1). La interfaz se construye con `el()` en módulos TypeScript.
- [ ] Muestra cuatro estados: cargando, vacío, error (mensaje en español que viene de la API, nunca un código como `SLOT_TAKEN`) y éxito.
- [ ] Puede mostrar cada estado de ejemplo de su página del lienzo. Muchas páginas del lienzo tienen un selector de estados de ejemplo; este archivo los lista en «Estados de ejemplo» para cada página.
- [ ] Las horas se ven como `9:00 a. m.`, el dinero como `$850.00 MXN` y las fechas como `Jueves 5 de noviembre de 2026`, siempre con `ui/format.ts`.
- [ ] Funciona con 320 px de ancho y solo con teclado; cada campo tiene su `<label>`; los grupos de opciones usan `<fieldset>` y `<legend>`.
- [ ] El texto coincide con la página del lienzo (redacción en español, botones «Leer más» / «Leer menos», textos de estado vacío).
- [ ] `npm run typecheck` y `npm run build` pasan.

### 2.1 Reglas del lienzo para todas las páginas del paciente

- Menú (es del `layout.ts` del dueño: pídelo, sección 4): Inicio, Agendar consulta, Citas, Servicios, Mis menores (solo cuando el paciente tiene menores vinculados), Mis datos y «Cerrar sesión» con el nombre del paciente. «Citas» abre `mis-citas.html`; «Servicios» abre `mis-servicios.html` (UI-P11); la compra de servicios es `servicios.html`, a la que se llega con «Comprar servicios», «Agendar un servicio» o «Agendar servicio».
- El texto en morado con subrayado discontinuo (por ejemplo «por definir (P-XX)» y la marca pendiente dentro del panel de detalle de Citas) es un recordatorio para el equipo, no diseño final: nunca lo construyas.
- Todo nombre, folio, fecha e importe del lienzo es un dato de ejemplo ficticio. Los valores reales vienen de la API; el front nunca calcula dinero, tramos de reembolso ni totales.
- Todo pago y todo reembolso es simulado (D-38): las pantallas dicen «Pago de demostración académica: no se realiza ningún cargo real.» o «Reembolso de demostración académica: no se realiza ningún movimiento real.»
- Llegada: entre 15 minutos antes y 15 minutos después del inicio, en recepción, con una identificación oficial; para un menor, la identificación del tutor que lo acompaña. Después, la cita o el servicio queda «No acudió», sin reembolso.
- Un menor vinculado que ya cumplió 18 años muestra «Ya cumplió 18 años: debe crear su propia cuenta.» con «Leer más» / «Leer menos»; el tutor todavía puede ver su información, pero ya no puede agendar ni comprar por esa persona (D-67, D-68).

### 2.2 Ya es Final: ajustar, no reconstruir

- [ ] **UI-P03 paso 1 y paso 2** (`agendar.html`): `Agendar · 1 · Persona, médico y horario` (tablero `UI-P03 · Persona, médico y horario`) y `Agendar · 2 · Revisión` (tablero `UI-P03 · Revisión`). El asistente, sus componentes y su manejo de errores se quedan. Ajusta solo lo que todavía difiere del lienzo:
  - Ahora: compara redacción, orden y textos de «Leer más»; el estado del paso 1 «especialidad sin médicos activos»; los estados del paso 2 «horario ocupado» («Ese horario ya no está disponible.», «Elegir otro horario») y «cita rechazada» (una cita pendiente por médico, «Ver mis citas», «Elegir otro médico»); el botón «Ver política de cancelación» / «Ocultar política de cancelación» con los importes que devuelve la API.
  - M1: la pregunta 1 «¿Para quién es la consulta?» muestra al paciente con sesión («Usted, 34 años») en lugar de los pacientes de demostración, y la página deja de enviar `patientId`.
  - M2: la pregunta 1 agrega a los menores vinculados («Menor vinculado a su cuenta, 8 años»); un menor que ya cumplió 18 años aparece con el aviso de 2.1 y no se puede elegir.
  - M5: modo de seguimiento («cita de seguimiento sin costo», D-80): los pasos dicen «Médico y horario», la persona y la especialidad vienen fijas del caso, y la revisión dice «Sin costo: es la cita de seguimiento del caso INC-…» sin línea de captura ni plazo de pago. Pregunta al dueño cómo expone este modo el contrato.
  - Estados de ejemplo: con / sin menores vinculados; consulta nueva / cita de seguimiento sin costo; paso 1: normal / especialidad sin médicos activos; paso 2: normal / horario ocupado / cita rechazada.

### 2.3 Provisional hoy: reconstruir según el lienzo como Final

- [ ] **UI-P01 Inicio del paciente** (`index.html`; `Inicio · 1 · Inicio`, tablero `UI-P01 · Inicio del paciente`): «Su próxima cita» (especialidad, fecha, médico, consultorio, línea de pago pendiente, texto de llegada, «Ver detalle de la cita»), o «No tiene citas próximas» con «Agendar consulta»; acciones rápidas «Agendar consulta» y «Agendar un servicio»; las listas «Pendientes de pago» y «Pagadas, por atender» con su conteo, «Ver detalle» por fila, «Ver todas (N) en Citas» y sus textos vacíos; el aviso del caso incompleto («Tiene 1 caso de consulta incompleta…», «Ver más» / «Ver menos», folio del caso, plazo, «Ver detalle»); «Sus menores» (cada uno con «Ver información» y el aviso de 2.1), «Próxima cita de sus menores», sus listas de pendientes y pagadas, y el aviso del caso incompleto de un menor. Estados de ejemplo: citas (por pagar y pagadas, solo por pagar, solo pagadas, sin citas), avisos (con consulta incompleta, sin avisos), menores (con / sin menores vinculados), y las mismas citas y avisos de los menores. Hasta M1, Inicio conserva el selector del paciente de demostración.
- [ ] **UI-P04 Comprobante y pago** (`comprobante.html`; `Agendar · 3 · Comprobante y pago`, tablero `UI-P04 · Comprobante y pago en línea (simulado)`): encabezado de pasos, estado y folio de la cita, plazo de 8 horas desde que se agendó, «Línea de captura» (20 dígitos en grupos de cuatro) con botón de copiar y sus mensajes, «Ver ficha de pago» / «Ocultar ficha de pago», «Cómo pagar», «Pagar en línea» con el aviso de pago simulado, «Llegada» con «Leer más», «Ver política de cancelación» / «Ocultar política de cancelación», «Descargar comprobante (PDF)» e «Ir a mis citas». Estados de ejemplo: por pagar, pago no completado, pagada, vencida («Agendar una nueva cita»), cita de seguimiento sin costo (sin línea de captura). Hoy la carpeta solo tiene `main.ts`, `reference.ts` y `components/`: agrega `state.ts` y `view.ts` (front-quality, regla 2).
- [ ] **UI-P05 Citas y detalle** (`mis-citas.html`; `Citas · 1 · Citas`, tablero `UI-P05 · Citas y detalle`): filtros Persona, Estado (los ocho estados: Agendada pendiente de pago, Pagada pendiente por atender, Cancelada por falta de pago, Cancelada por el paciente, Cancelada por el doctor, Atendida, No acudió, Atención incompleta), Desde y Hasta (con el mensaje «La fecha «Desde» es posterior a la fecha «Hasta»…») y «Quitar filtros»; listas «Próximas» y «Anteriores»; acciones por fila «Ver detalle», «Pagar en línea», «Cancelar cita», «Ver receta», «Descargar PDF», «Ver caso», «Seguimiento del reembolso», «Ver cita original»; la nota en la cita de un menor; el panel de detalle con la política de cancelación y «Descargar comprobante (PDF)»; el enlace «Seguimiento de reembolsos». Estados de ejemplo: normal, cargando («Cargando sus citas…»), sin citas («Aún no tiene citas»), no se pudo cargar («Intentar de nuevo»), sesión vencida («Su sesión venció.» con «Iniciar sesión»); con filtros y sin resultados, «No hay citas con estos filtros». Hoy la carpeta solo tiene `main.ts` y `components/`: agrega `state.ts` y `view.ts`.

### 2.4 Aún no existe: construir nuevo

- [ ] **UI-P02 Mis datos** (`mis-datos.html`; `Inicio · 2 · Mis datos`, tablero `UI-P02 · Mis datos`): «Datos personales»: nombre, fecha de nacimiento y CURP de solo lectura (se corrigen en recepción); teléfono (10 dígitos) y género (Femenino, Masculino, Otro, Prefiero no decir) se editan en su lugar con «Editar» / «Guardar» / «Cancelar», mensajes de validación y de guardado. «Correo y contraseña»: «Cambiar correo» y «Cambiar contraseña», ambos piden la contraseña actual. «Datos de salud»: estatura y peso con su origen («Reportado por el paciente» o «Registrado por el médico»), fecha y valores anteriores; alergias con «Agregar alergia» y «Eliminar» mediante un diálogo con motivo obligatorio (la alergia queda en el historial); padecimientos de solo lectura (D-61, D-66). Estados de ejemplo: normal, datos guardados, estatura o peso no válidos, sin datos reportados; al guardar correo o contraseña: cambio exitoso, correo ya registrado, contraseña actual incorrecta, contraseñas no coinciden.
- [ ] **UI-P05 Receta emitida** (`receta.html`; `Citas · 2 · Receta`, tablero `UI-P05 · Receta emitida`): «Volver a Citas»; la receta fija desde que se emitió (folio, fecha de emisión, médico con especialidad y cédula profesional, paciente con edad, peso y estatura, Hallazgos, Diagnóstico, Tratamiento, Medicamentos, Servicios, Observaciones); «Descargar PDF»; «Comprar medicamentos y servicios» (opcional; la caja solo ve el folio y los nombres de los medicamentos; «Reservar servicios» abre `servicios.html`). Estados de ejemplo: receta propia; sin acceso («Receta no disponible», «No puede ver esta receta.», «Ir a Citas», sin ningún dato de la receta); no se pudo generar el PDF.
- [ ] **UI-P06 Confirmar cancelación** (`cancelar.html`; `Citas · 3 · Confirmar cancelación`, tablero `UI-P06 · Confirmar cancelación`): datos de la cita; «Reembolso» con el tramo por anticipación (100% con 48 horas o más, 50% de 24 a menos de 48 horas, 0% con menos de 24 horas; D-75), qué tramo aplica ahora y el importe, ambos de la API; las consecuencias «Al cancelar»; «Cancelar cita» y «Volver sin cancelar»; el mensaje final con «Ver seguimiento del reembolso» o «Volver a Citas». Estados de ejemplo: consulta sin pagar (no hay nada que reembolsar), consulta pagada al 100%, al 50%, al 0%, la cita ya empezó («No se puede cancelar: la cita empezó…», no cambió nada), cita sin costo (seguimiento: sin reembolso y se pierde la cita sin costo). El lienzo todavía trae textos para cancelar un servicio («¿Cancelar este servicio?»): no los construyas, los servicios nunca se cancelan (D-78).
- [ ] **UI-P08 Seguimiento de reembolsos** (`reembolsos.html`; `Citas · 4 · Seguimiento de reembolsos`, tablero `UI-P08 · Seguimiento de reembolsos`): el aviso de demostración; «Sus reembolsos» con el filtro «Origen» (Todos, Cancelada por usted, Cancelada por el médico, Consulta incompleta) y «No hay reembolsos con este origen.»; «Ver detalle» con los datos, los pasos de «Seguimiento», «Ver caso INC-…» en el reembolso de un caso incompleto y «Volver a sus reembolsos»; «No tiene reembolsos» con la nota de «No acudió» y «Ver mis citas». Estados de ejemplo: reembolsos de la paciente, consulta cancelada: en proceso, consulta cancelada: realizado, consulta incompleta: en proceso, consulta incompleta: realizado, no acudió: sin reembolso.
- [ ] **UI-P10 Comprar servicios** (`servicios.html`, cuatro páginas del lienzo: tres pasos más el comprobante; la reserva y el pago ocurren en el mismo paso, y los servicios nunca se cancelan ni se reembolsan; D-78, D-83):
  - `Servicios · 1 · Persona y servicios` (tablero `UI-P10 · Persona y servicios`): «¿Para quién son los servicios?» (el paciente y los menores vinculados; un menor que ya cumplió 18 años no se puede elegir); «¿Qué servicios necesita?» (varios a la vez, filtro «Área», precio por servicio de 1 hora, «Elija al menos un servicio para continuar.»); el total; el resumen «Su compra» (el folio se asigna al pagar); «Ver mis servicios». Estados de ejemplo: con / sin menores vinculados; normal / falta elegir servicio.
  - `Servicios · 2 · Fecha y horario` (tablero `UI-P10 · Fecha y horario`): para cada servicio elegido, «¿De qué servicio elige el horario?», el día (desde el siguiente horario libre de hoy hasta 3 meses después, selector de mes y calendario), «¿En qué turno?» y «¿A qué hora?»; el resumen agrega el lugar (laboratorio) y conserva el total; «Cambiar servicios». Estados de ejemplo: normal, horario nocturno elegido.
  - `Servicios · 3 · Revisión y pago` (tablero `UI-P10 · Revisión y pago`): secciones «Servicios, horarios y lugar» (cada servicio con «Cambiar horario») y «Antes de pagar» (Llegada, Técnico, Sin cancelación); «Pagar en línea» con el aviso de pago simulado; después del pago, «Ver comprobante» e «Ir a Servicios». Estados de ejemplo: por pagar, pago no completado («No se pudo completar el pago.», no se compró nada), pagada.
  - `Servicios · 4 · Comprobante` (tablero `UI-P10 · Comprobante de compra`): «Su compra está hecha», folio `SRV-…`, «Pagada», cada servicio «Por realizar» con su laboratorio y «Técnico: se asigna al registrar su llegada», el recordatorio de llegada, «Descargar comprobante (PDF)» e «Ir a Servicios».
- [ ] **UI-P11 Servicios** (`mis-servicios.html`; `Servicios · 5 · Servicios`, tablero `UI-P11 · Servicios`): «Comprar servicios»; filtros Persona, Realización (Todas, Por realizar, Llegada registrada, Realizado, No acudió), Desde y Hasta (con el mensaje de rango inválido) y «Quitar filtros»; listas «Próximos» y «Anteriores»; panel de detalle (folio, técnico, realización, resultado, pago, llegada) con «Descargar comprobante (PDF)»; «Ver resultado (PDF)» solo en un servicio realizado. Estados de ejemplo: con / sin menores vinculados; con servicios / sin servicios («Aún no tiene servicios»); con filtros y sin resultados, «No hay servicios con estos filtros».
- [ ] **UI-P12 Mis menores** (`menores.html`; `Inicio · 3 · Mis menores`, tablero `UI-P12 · Mis menores`): menores vinculados (fecha de nacimiento, parentesco, próxima cita, «Vínculo activo» o el aviso de 2.1); «Ver información», «Agendar consulta», «Agendar servicio» (o «Ya no puede agendar por ella.»); «Desvincular» con diálogo de confirmación (el expediente se conserva); el formulario «Agregar o vincular menor» (CURP, que también vuelve a vincular a un menor desvinculado por error; nombre completo; fecha de nacimiento; género; parentesco: Madre, Padre, Tutor legal, Otro familiar; D-67/D-68). Estados de ejemplo: normal, confirmar desvinculación, desvinculación hecha, acceso terminado, sin menores vinculados; formulario: menor agregado, menor revinculado, CURP de un adulto, ya vinculado a otro tutor.
- [ ] **UI-P12 Información del menor** (`menor.html`; `Inicio · 4 · Información del menor`, tablero `UI-P12 · Información del menor`): «Volver a Mis menores»; «Datos» de solo lectura (se corrigen en recepción); «Datos de salud» con la misma edición que UI-P02, con la etiqueta «Reportado por el tutor»; «Citas»; «Recetas» con «Ver receta» y «Descargar PDF»; «Servicios y resultados»; «Agendar consulta para …» y «Agendar servicio para …». Estados de ejemplo: un menor (Mateo) y una persona que ya cumplió 18 años (Valeria: el tutor todavía ve su información, pero ya no agenda ni reporta datos de salud); con acceso / acceso terminado («El acceso a este expediente terminó», sin mostrar información).
- [ ] **UI-P13 Consulta incompleta** (`consulta-incompleta.html`; `Citas · 5 · Consulta incompleta`, tablero `UI-P13 · Consulta incompleta`): «Datos del caso» (folio del caso, paciente, cita, especialidad, médico, fecha, motivo, apertura, pago verificado, estado de la cita «Atención incompleta», estado del caso) y nunca contenido clínico; «¿Qué prefiere?» con dos opciones excluyentes: «Continuar seguimiento» (una consulta nueva sin costo, que se agenda dentro de las 48 horas desde que se abrió el caso, D-80) o «Solicitar reembolso» (100% del pago de la consulta, el caso se cierra, D-79); «Elija una opción para continuar.»; el diálogo de confirmación y los mensajes de resultado. Estados de ejemplo: en espera de la elección, plazo vencido: solo reembolso, cita de seguimiento creada («Ver en Citas»), reembolso en proceso, reembolso realizado («Ver seguimiento del reembolso»).

### 2.5 Solo referencia

- **Sistema de diseño** (tablero `Sistema de diseño «Clínica blanca» v0.1`): el sistema de diseño. Léela para colores, espacios, componentes y reglas de texto; no construyes nada a partir de ella.

### 2.6 Módulo de la API de cada página y qué muestra antes del módulo

El dueño publica cada módulo primero como contrato con datos simulados (`USE_MOCKS=true`). Mientras el contrato de un módulo no esté en `main`, la parte que lo necesita queda oculta; nunca inventes sus datos en el front.

| Página | Módulos | Antes del contrato del módulo |
| --- | --- | --- |
| UI-P01 Inicio (`index.html`) | API actual, M1, M2, M5, M6 | la próxima cita y las dos listas con el paciente de demostración; el resumen de menores espera a M2, el aviso del caso a M5, «Agendar un servicio» a M6 |
| UI-P03 Agendar (`agendar.html`) | API actual, M1, M2, M5 | funciona como hoy con el paciente de demostración; los menores esperan a M2 y el modo de seguimiento a M5 |
| UI-P04 Comprobante (`comprobante.html`) | API actual, M3, M5 | todos los estados menos «Pagar en línea» funcionando y el PDF (M3); la variante de seguimiento sin costo espera a M5 |
| UI-P05 Citas (`mis-citas.html`) | API actual, M2, M3, M5 | lista, filtros, detalle y estados; el filtro Persona espera a M2, las acciones de pago, cancelación y reembolso a M3, «Ver receta», «Descargar PDF» y «Ver caso» a M5 |
| UI-P02 Mis datos (`mis-datos.html`) | M2, M1 | sin empezar; el cambio de correo y contraseña espera a M1 |
| UI-P12 Mis menores (`menores.html`) | M2 | sin empezar; «Agendar servicio» espera a M6 |
| UI-P12 Información del menor (`menor.html`) | M2, M3, M5, M6 | se construye con M2; las recetas esperan a M5, los servicios y resultados a M6 |
| UI-P06 Confirmar cancelación (`cancelar.html`) | M3, M5 | sin empezar; la variante de seguimiento sin costo espera a M5 |
| UI-P08 Seguimiento de reembolsos (`reembolsos.html`) | M3, M5 | sin empezar; los reembolsos de casos incompletos aparecen con M5 |
| UI-P05 Receta emitida (`receta.html`) | M5 | sin empezar |
| UI-P13 Consulta incompleta (`consulta-incompleta.html`) | M5 | sin empezar |
| UI-P10 Comprar servicios (`servicios.html`) | M6 | sin empezar |
| UI-P11 Servicios (`mis-servicios.html`) | M6 | sin empezar |

## 3. Mapa de recursos

```text
LEES (no editas)
  teammates/tasks/front-quality.md             guía de calidad obligatoria (14 reglas)
  teammates/tasks/setup-demo.md                correr la app con la base de datos real
  app/README.md                                cómo iniciar la app
  app/shared/contract.ts                       tipos de la API (solo el dueño edita)
  app/web/src/api.ts                           cliente tipado, único lugar con fetch (solo el dueño edita)
  app/web/src/ui/dom.ts                        helper el() (dueño)
  app/web/src/ui/format.ts                     formatTime, formatMoney, formatDate (dueño)
  app/web/src/ui/layout.ts                     encabezado, menú, insignia de etapa, FINAL_PAGES (dueño)
  app/web/src/shared/session.ts                paciente de demostración hoy, sesión tras M1 (dueño)
  app/web/src/style.css                        tokens del tema Tailwind (dueño)
  espanol/docs/04-view-design.md               reglas de texto de UI-P01 a UI-P13
  espanol/docs/02-requirements.md              RF/RNF
  espanol/docs/03-business-rules.md            RN
  espanol/plans/2026-12-01-post-entrega-plan.md        orden de módulos M0 a M9
  espanol/plans/2026-11-30-artifact-alignment.md       dónde los documentos difieren de los lienzos
  espanol/specs/001-schedule-appointment.md            agendado
  espanol/specs/003-service-only-booking.md            servicios
  espanol/specs/006-incomplete-consultation-follow-up.md  caso incompleto
  espanol/specs/008-minor-adult-account-transition.md  menores que cumplen 18
  espanol/specs/009-sessions-and-login.md              M1
  espanol/specs/010-patient-registration-profile-and-minors.md  M2
  espanol/specs/012-online-payment-and-expiration.md   M3 pago
  espanol/specs/013-patient-cancellation-and-refund-tracking.md  M3 cancelación y reembolsos

EDITAS (páginas existentes que son tuyas)
  app/web/index.html          + app/web/src/inicio/**
  app/web/agendar.html        + app/web/src/agendar/**
  app/web/comprobante.html    + app/web/src/comprobante/**
  app/web/mis-citas.html      + app/web/src/mis-citas/**

CREAS (páginas nuevas tuyas; cada HTML es un cascarón vacío, cada carpeta tiene main.ts, state.ts, view.ts, components/;
       comprobante/ y mis-citas/ también reciben state.ts y view.ts al reconstruirlas)
  app/web/mis-datos.html            + app/web/src/mis-datos/
  app/web/receta.html               + app/web/src/receta/
  app/web/cancelar.html             + app/web/src/cancelar/
  app/web/reembolsos.html           + app/web/src/reembolsos/
  app/web/servicios.html            + app/web/src/servicios/
  app/web/mis-servicios.html        + app/web/src/mis-servicios/
  app/web/menores.html              + app/web/src/menores/
  app/web/menor.html                + app/web/src/menor/
  app/web/consulta-incompleta.html  + app/web/src/consulta-incompleta/
```

Lienzo **Paciente** (cualquiera con el enlace puede abrirlo): https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW . Abre cada página por su nombre en la lista de páginas del lienzo o por el título de su tablero; los dos están en la sección 2. Otro lienzo que puedes necesitar ver: Acceso al sistema https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs (página de inicio de sesión, la construye el bloque 2; tú solo enlazas a ella). El lienzo es solo referencia visual: nunca pegues su HTML ni su CSS (regla 11).

## 4. Archivos que puedes tocar y los que NO

Solo puedes tocar:

- `app/web/index.html`, `app/web/agendar.html`, `app/web/comprobante.html`, `app/web/mis-citas.html` y las páginas nuevas de la sección 3 (`mis-datos.html`, `receta.html`, `cancelar.html`, `reembolsos.html`, `servicios.html`, `mis-servicios.html`, `menores.html`, `menor.html`, `consulta-incompleta.html`).
- `app/web/src/inicio/**`, `agendar/**`, `comprobante/**`, `mis-citas/**` y las carpetas nuevas de la sección 3.

NO puedes tocar (son del dueño del proyecto; pídelo en la descripción del PR o en el chat del equipo):

- `app/server/**`, `app/shared/contract.ts`, `app/web/src/api.ts`, `espanol/DB/**`, `app/package.json`, `app/vite.config.ts`.
- `app/web/src/ui/**` (`dom.ts`, `format.ts`, `layout.ts`), `app/web/src/style.css`, `app/web/src/shared/session.ts`.
- Los documentos de `docs/`, `specs/`, `plans/` (los atienden el bloque 4 y el dueño).
- Las páginas de otros bloques: `medico.html`, `recepcion.html`, `caja.html`, `admin.html`, las páginas de acceso y sus carpetas de `src/`.

Lo que le pides al dueño en la descripción del PR (nunca lo edites tú):

1. Agregar cada página nueva a `app/vite.config.ts` (la compilación solo incluye las páginas listadas).
2. Agregar los enlaces del menú en `ui/layout.ts`. El menú del lienzo es: Inicio, Agendar consulta, Citas (`mis-citas.html`), Servicios (`mis-servicios.html`), Mis menores (solo con menores vinculados), Mis datos, «Cerrar sesión» con el nombre del paciente.
3. Agregar la página a `FINAL_PAGES` en `ui/layout.ts` cuando sea Final.
4. Cualquier campo o ruta nueva de la API que necesites: abre un issue o escribe en el chat del equipo con la pantalla y el campo.
5. Antes de la primera página nueva que muestre edades («Usted, 34 años», «8 años»): mover `ageOn` de `agendar/format.ts` a `ui/format.ts`, para que todas las páginas la tomen de `ui/` (front-quality, sección 2). Nunca calcules edades ni fechas en tu propia página.

## 5. Paso a paso

Trabaja en este orden. Sigue los módulos de la API, así cada paso tiene lo que necesita. Empieza siempre con los datos simulados del dueño (`USE_MOCKS=true`).

0. Prepárate (una sola vez):
   1. Sigue [setup-demo.md](../setup-demo.md) y [app/README.md](../../../../app/README.md), o solo `npm install` y `npm run dev` (puerto 5173) si usas datos simulados.
   2. Lee completa [front-quality.md](../front-quality.md).
   3. Cámbiate a tu rama, que crea el dueño (sección 7).
1. Pantallas que usan la API que ya existe (sin módulo nuevo):
   1. Reconstruye **Inicio** (UI-P01) con el paciente de demostración. Deja ocultos el aviso del caso incompleto y el resumen de menores hasta que M5 y M2 publiquen su contrato (tabla 2.6).
   2. Ajusta **Agendar consulta** a los detalles del lienzo marcados «Ahora» en 2.2.
   3. Reconstruye **Comprobante** (UI-P04): todo excepto «Pagar en línea» funcionando (espera a M3).
   4. Reconstruye **Mis citas** (UI-P05): lista, filtros, detalle, estados vacío y de error. Las acciones «Cancelar cita», «Ver receta», «Ver caso» y «Seguimiento del reembolso» aparecen cuando llega su módulo.
2. **M1 inicio de sesión y sesiones** (spec 009; decisiones D-87 y D-88):
   1. Mientras M1 no esté activo, el paciente de demostración elegido en Inicio es el actor (el selector de pacientes de demostración que M1 reemplaza; D-87 fija los actores de demostración del personal). Sigue usando `getDemoPatientId()`.
   2. Cuando el dueño anuncie M1, el servidor lee al paciente de la sesión. Quita todo `patientId` que envíes (también en Agendar: la pregunta 1 muestra «Usted»), resuelve el estado «Su sesión venció» con un enlace «Iniciar sesión» a la página de acceso (la construye el bloque 2) y pide al dueño la acción «Cerrar sesión» (el encabezado es del dueño).
3. **M2 perfil y menores** (specs 010 y 008):
   1. Construye **Mis datos** (UI-P02), **Mis menores** (UI-P12) e **Información del menor** (UI-P12).
   2. Activa el resumen de menores en Inicio, el filtro de persona en Mis citas y los menores vinculados en la pregunta 1 de Agendar.
   3. Los cambios de correo y contraseña en Mis datos esperan a M1.
4. **M3 pago, cancelación y reembolsos** (specs 012 y 013):
   1. Conecta «Pagar en línea» en Comprobante y en Mis citas (simulado, sin cargo real).
   2. Construye **Confirmar cancelación** (UI-P06) y **Seguimiento de reembolsos** (UI-P08).
   3. Muestra el tramo de reembolso tal como lo devuelve la API; nunca calcules dinero en el front.
5. **M5 receta y caso incompleto** (spec 006):
   1. Construye **Receta emitida** (UI-P05) y conecta «Ver receta» y «Descargar PDF» en Mis citas.
   2. Construye **Consulta incompleta** (UI-P13), activa el aviso del caso en Inicio, «Ver caso» en Mis citas y las recetas en Información del menor.
   3. La cita de seguimiento se agenda con `agendar.html` en modo seguimiento (2.2, D-80); pregunta al dueño cómo lo expone el contrato.
6. **M6 servicios** (spec 003):
   1. Construye **Comprar servicios** (UI-P10, cuatro vistas en `servicios.html`) y **Servicios** (UI-P11).
   2. Activa la acción «Agendar un servicio» en Inicio, el enlace «Agendar servicio» en Mis menores y «Servicios y resultados» en Información del menor.
7. Cierre: con la base de datos real (`USE_MOCKS=false`) corre todas las pruebas de la sección 6 y luego pide la insignia Final de cada página cuyos módulos estén todos activos (sección 2).

Para cada pantalla el ciclo es el mismo:

1. Abre la página del lienzo y lista sus estados (vacío, cargando, error, éxito y cada estado de ejemplo de la sección 2).
2. Crea la carpeta con `main.ts`, `state.ts`, `view.ts`, `components/`.
3. Llama solo funciones de `api.ts`. Si la función o el tipo aún no existe, espera el contrato del dueño; no lo inventes.
4. Corre `npm run typecheck` y `npm run build`.
5. Prueba (sección 6), haz commit y abre el PR.

## 6. Cómo probar

1. Inicia la app: `cd app`, `npm install`, `npm run dev`, abre http://localhost:5173 (datos simulados) o la forma de demostración de [setup-demo.md](../setup-demo.md) (`npm run build`, `npm start`, http://localhost:3000) con `USE_MOCKS=false`.
2. En cada pantalla revisa los estados: cargando (red lenta en las herramientas del navegador), vacío (un paciente de demostración sin datos), error (apaga el servidor y recarga), éxito. Pregunta al dueño qué paciente de demostración muestra cada caso.
3. Cambia la ventana a 320 px: sin desplazamiento horizontal y sin nada cortado.
4. Usa solo el teclado (Tab, Enter, Espacio, Esc): cada acción funciona y el anillo de foco se ve.
5. Compara la página con su página del lienzo: redacción, orden, botones, textos de estado vacío.
6. Corre desde `app`:

```bash
npm run typecheck
npm run build
```

Ambos deben terminar sin errores. Pega la salida en el PR.

7. Pruebas finales con todo el equipo: el recorrido completo del paciente (agendar, pagar, revisar «Mis citas», cancelar, ver el reembolso, ver la receta, comprar servicios, ver al menor, ver el caso incompleto) en la laptop de la presentación.

## 7. Git para tu rama

Corre esto desde la carpeta `Proyecto_Hospital` (la raíz del repositorio).

La primera vez (el dueño crea la rama en GitHub; si `git switch` dice que no existe, avisa al dueño):

```bash
git fetch origin
git switch final-1-paciente
```

Al empezar cada día:

```bash
git switch final-1-paciente
git pull
```

Trae las novedades de `main` (nunca `rebase`, nunca `--force`):

```bash
git fetch origin
git merge origin/main
```

Guarda tu trabajo: agrega solo tus archivos. Ejemplo para la pantalla Mis datos:

```bash
git status
git add app/web/mis-datos.html app/web/src/mis-datos
git commit -m "Agregar la pantalla Mis datos del paciente"
git push
```

Reglas:

- Los mensajes de commit van en español y describen un cambio pequeño.
- Nunca `git add -A`. Nunca subas `.env`, `node_modules` ni `dist`.
- Antes de `git commit`, `git status` debe mostrar solo tus archivos en «Changes to be committed».

Pull request en GitHub, de `final-1-paciente` a `main`:

1. Abre https://github.com/Migue198LG/Proyecto_Hospital y pulsa «Compare & pull request».
2. En la descripción escribe: qué pantallas, qué páginas del lienzo, las peticiones al dueño de la sección 4 (entradas de vite, enlaces del menú, `FINAL_PAGES`), cómo lo probaste y capturas en escritorio y a 320 px.
3. Pide a otro compañero que lo revise.
4. Fusiona solo cuando `npm run typecheck` y `npm run build` pasen y la revisión esté hecha.
5. Si hay conflictos, conserva ambos cambios y vuelve a correr las comprobaciones. Si algo se rompe, no fuerces nada: avisa al dueño del proyecto.

## 8. Si usas IA

Reglas:

- Pega el prompt de abajo en la IA y dale los archivos que debe leer.
- Nunca aceptes código que toque archivos fuera de tu lista o que agregue librerías.
- Prueba todo tú mismo en el navegador.
- No dejes que la IA invente reglas de negocio ni campos de la API: las reglas salen de la página del lienzo y de los documentos.

Prompt listo para pegar (reemplaza lo que va entre corchetes angulares):

```text
You are my assistant for the final submission of the Proyecto_Hospital project (Hospital Callejas web system), block 1, patient front end. I work on the branch final-1-paciente.

First read, in full: teammates/tasks/front-quality.md (mandatory: follow all 14 rules), teammates/tasks/final/block-1-patient.md, app/shared/contract.ts, app/web/src/api.ts, app/web/src/ui/dom.ts, app/web/src/ui/format.ts, app/web/src/ui/layout.ts, app/web/src/shared/session.ts, app/web/src/style.css, and the existing page I am changing. Then read the Claude Design canvas page for this screen: <canvas page title and UI id>, from the canvas Paciente (https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW). If you cannot open the link, I will paste the page text and a screenshot. Do not write any code before you have read these files and summarized to me the states of the page (loading, empty, error, success, variants).

Stack: plain HTML + Tailwind CSS v4 + TypeScript + Vite. UI text is in Spanish; code, identifiers and code comments are in English.

Task: build <screen name> in <page file>.html and app/web/src/<folder>/. The HTML is a bare shell (<div id="app"></div> and one <script type="module">). All UI is built in TypeScript with el() (never innerHTML), strict types (no any), data only through functions of api.ts with types from app/shared/contract.ts, formatting only through ui/format.ts, Tailwind theme classes only (no hex colors), a label on every input, fieldset and legend on choice groups, an aria-live status element, 320 px width, keyboard support, and the four states. Do not paste the canvas HTML or CSS: rebuild it.

You may only modify these files: <list of your page .html and src folders>.

Forbidden: modifying any other file (especially app/shared/contract.ts, app/server/**, app/web/src/api.ts, app/web/src/ui/**, app/web/src/style.css, app/web/src/shared/session.ts, app/vite.config.ts, app/package.json, docs, specs, plans, and the pages of other blocks), adding libraries or npm dependencies, using React, Vue, Angular, Bootstrap or jQuery, inventing business rules, endpoints or fields that are not in contract.ts, computing money or refund amounts in the front, and committing or pushing. If you need a change in a forbidden file, tell me exactly what to ask the project owner.

When you finish, run from the app folder: npm run typecheck and npm run build, and show me the complete output. If something fails, fix it before saying you are done. Give me the exact list of files you changed.
```

Los chatbots gratuitos no pueden leer el repositorio: pega el contenido de cada archivo que nombra el prompt (o la parte que importa), y pega el texto de la página del lienzo y una captura de ella.

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar en tu plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` hace que Claude consulte a un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta contra los límites de tu plan.
- Pull requests con Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` hace push, abre el PR, lo revisa y atiende los comentarios. Es para planes Team y Enterprise; si no lo tienes, abre el PR a mano como en la sección 7. `/code-review` revisa tu diff actual antes del PR.
- Escaneo del código con Claude Security (https://code.claude.com/docs/en/claude-security): instálalo con `/plugin install claude-security@claude-plugins-official` y, antes de abrir el PR, corre `/claude-security scan my branch`. Necesita un plan de pago, gasta muchos tokens y nunca aplica parches automáticamente.

## 9. Errores comunes

- Editar `api.ts`, `contract.ts`, `layout.ts`, `style.css` o el servidor porque «falta un campo» o «la insignia está mal». No lo hagas: pídelo al dueño.
- Crear una página nueva y olvidar pedir su entrada en `vite.config.ts`: `npm run build` no la incluirá.
- Reconstruir Agendar consulta desde cero. Ya es Final: solo ajusta detalles.
- Calcular el reembolso, el precio o el total en el front. Muestra lo que devuelve la API.
- Llamar `fetch` fuera de `api.ts`, usar `innerHTML`, `any` o colores hexadecimales.
- Mostrar horas de 24 horas (`14:00`) o dinero como `850`. Siempre `2:00 p. m.` y `$850.00 MXN`.
- Mostrar un código de error en lugar del mensaje en español.
- Dejar una página en blanco cuando no hay datos. Toda página necesita su estado vacío, de carga y de error.
- Mostrar contenido clínico en la página del caso incompleto (UI-P13) o un diagnóstico fuera de la receta.
- Construir los recordatorios morados con subrayado discontinuo del lienzo, o los textos de cancelación de servicios que quedaron en UI-P06 (los servicios nunca se cancelan, D-78).
- Seguir enviando `patientId` cuando ya llegó M1.
- Copiar el HTML o el CSS del lienzo.
- Subir `.env`, `node_modules` o `dist` por usar `git add -A`.
- Probar con un solo paciente de demostración: prueba también uno sin datos y uno con un menor.
