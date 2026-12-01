# Tarea 2: pantalla "Agendar consulta" (asistente de dos pasos)

Lee todo este archivo antes de empezar. Si algo no está aquí, no lo inventes: pregunta al dueño del proyecto.

> **Obligatorio: antes de escribir código, lee [front-quality.md](front-quality.md).** El HTML es solo un cascarón y toda la interfaz se construye en módulos TypeScript tipados. Un PR que rompa esa guía no se fusiona.

## 1) Resumen

- Qué construyes: la página `agendar.html`, el asistente para agendar una consulta. Paso 1: persona, especialidad, médico, día y horario de 2 horas. Paso 2: revisión y confirmación.
- Peso en la rúbrica: es la parte visible del punto "insertar una cita desde la aplicación con validaciones" (30 %). La validación real vive en el servidor y la base de datos; tu pantalla debe mostrar bien cada resultado.
- Rama: `tarea-2-front-agendar`.
- Dependes de:
  - Tarea 4 (API): `app/web/src/api.ts` y las rutas del servidor. Ya funcionan con datos falsos si `USE_MOCKS=true`.
  - Tarea 3 (base visual): tema Tailwind en `app/web/src/style.css`, `app/web/src/ui/layout.ts` (`renderHeader(root)`), `ui/dom.ts` y `ui/format.ts`. Mientras no esté fusionado, usa de todos modos los nombres de clase del tema (sección 5.2) y copias temporales de `dom.ts` y `format.ts` (sección 3).
- Dependen de ti: Tarea 3 (el comprobante lee lo que tú guardas con `saveLastBooking`) y el ensayo final.
- Entrega: antes del ensayo final que acuerde el equipo.

## 2) Qué entregas

Marca cada punto solo cuando lo hayas probado tú en el navegador.

- [ ] `http://localhost:5173/agendar.html` muestra el paso 1 con las cinco preguntas, en este orden: persona, especialidad, médico, día, hora.
- [ ] Cada pregunta se desbloquea al contestar la anterior. Si cambias una respuesta, se borran las posteriores.
- [ ] La lista de especialidades cambia según el paciente de prueba (adulto no ve Pediatría; menor sí). Eso lo filtra el servidor: tú solo pasas `patientId`.
- [ ] El calendario muestra un mes a la vez, solo permite navegar dentro de los próximos 3 meses y deshabilita los días fuera del rango o en los que el médico no atiende.
- [ ] Los horarios son mosaicos de 2 horas con formato de 12 horas (`9:00 a. m.`).
- [ ] El resumen "Su cita" junto a las preguntas (debajo de ellas en pantallas angostas) se actualiza con cada respuesta y muestra `Sin elegir` en lo que falta.
- [ ] El pie del paso 1 muestra el total (`$850.00 MXN`) y los botones "Volver al inicio" y "Continuar a revisión". "Continuar a revisión" siempre está habilitado: si falta una respuesta, muestra el error en rojo junto a la pregunta y mueve el foco ahí.
- [ ] El paso 2 muestra la sección "Antes de confirmar", el resumen "Su cita" (paciente, especialidad, médico, fecha, horario, consulta) y los botones "Anterior: persona, médico y horario" y "Confirmar cita".
- [ ] Al confirmar con éxito (respuesta 201): `saveLastBooking(respuesta)` y redirección a `/comprobante.html`.
- [ ] Los 10 códigos de error del contrato se muestran con su texto en español (sección 5.5, tabla de errores).
- [ ] Hay estados de carga, vacío (sin médicos, sin horarios) y falla de red.
- [ ] Funciona hasta 320 px de ancho, con teclado y con etiquetas en todos los campos.
- [ ] El HTML es un cascarón: `agendar.html` solo tiene `<div id="app"></div>` y un `<script type="module">`, sin script en línea, `style=` ni atributos `on*`. Toda la interfaz se construye en módulos TypeScript dentro de `app/web/src/agendar/` (`main.ts`, `state.ts`, `view.ts`, `components/`) como en [front-quality.md](front-quality.md).
- [ ] Sin `innerHTML` (ni `outerHTML`, `insertAdjacentHTML`, `document.write`), sin `any`, sin `@ts-ignore` y sin `fetch` fuera de `api.ts`.
- [ ] Revisado solo con teclado y a 320 px, con capturas (escritorio y 320 px) en el PR.
- [ ] `npm run typecheck` y `npm run build` pasan sin errores.
- [ ] Pull Request abierto hacia `main`, con capturas de pantalla (escritorio y 320 px) y revisado por al menos otra persona.

## 3) Mapa de recursos

```text
Proyecto_Hospital/
├── README.md                                   LEES (reglas generales de Git)
├── plans/2026-11-30-artifact-alignment.md      LEES (diferencias entre documentos y lienzos)
├── docs/04-view-design.md                      LEES (UI-P03, UI-P04)
├── docs/00-context.md                          LEES (D-85, D-86, D-69)
├── docs/03-business-rules.md                   LEES (RN-01 a RN-04, RN-07, RN-47, RN-63)
└── app/
    ├── shared/contract.ts                      LEES (tipos de la API; NO se edita)
    ├── .env.example                            LEES (se copia a .env)
    └── web/
        ├── agendar.html                        EDITAS (solo cascarón: #app y el script)
        └── src/
            ├── agendar/
            │   ├── main.ts                     EDITAS (entrada: busca #app, carga datos, llama a render)
            │   ├── state.ts                    CREAS (estado tipado + funciones que lo cambian)
            │   ├── view.ts                     CREAS (render(state))
            │   └── components/                 CREAS (un archivo por pieza de interfaz: specialty-list.ts, doctor-list.ts, day-picker.ts, ...)
            ├── api.ts                          LEES (cliente de la API; NO se edita)
            ├── shared/session.ts               LEES (NO se edita)
            ├── ui/dom.ts, ui/format.ts         LEES (el() y formateadores; los crea la tarea 3; NO se editan)
            ├── ui/layout.ts                    LEES (encabezado; NO se edita)
            └── style.css                       LEES (tema de la tarea 3; NO se edita)
```

Ayudantes compartidos: usa `ui/dom.ts` (`el()`) y `ui/format.ts` cuando se fusione el PR temprano de la tarea 3 (primera hora). Mientras tanto, conserva copias locales temporales dentro de `src/agendar/` (por ejemplo `src/agendar/dom.ts` y `src/agendar/format.ts`, copiadas de la guía), y bórralas y cambia los imports a `../ui/` en cuanto se fusione ese PR. Agrega en ese mismo momento la llamada a `renderHeader(root)` (front-quality.md, sección 4.6); antes, omítela.

Lienzos de diseño (Claude Design). Cualquiera con el enlace puede abrirlos.

- Lienzo "Paciente": https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW
  - Página "UI-P03 · Persona, médico y horario" (paso 1).
  - Página "UI-P03 · Revisión" (paso 2).
  - Página "Sistema de diseño «Clínica blanca» v0.1" (colores, tipografía, reglas).
  - Página "UI-P01 · Inicio del paciente" (de dónde vienes) y "UI-P04 · Comprobante y pago en línea (simulado)" (a dónde vas; es la tarea 3).
- Los otros lienzos no los necesitas: Acceso al sistema https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs, Médico https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK, Recepción https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1, Caja https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu, Administración https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL.

Documentos (enlaces desde esta carpeta):

- [README del repositorio](../../README.md): reglas generales de Git y del proyecto.
- [Contrato de la API](../../../app/shared/contract.ts)
- [Cliente de la API](../../../app/web/src/api.ts)
- [Ayudantes de sesión](../../../app/web/src/shared/session.ts)
- [Vista UI-P03 en el diseño de vistas](../../docs/04-view-design.md)
- [Decisiones D-85 (pila tecnológica), D-86 (los lienzos mandan) y D-69 (edad y especialidad)](../../docs/00-context.md)
- [Reglas de negocio de la cita](../../docs/03-business-rules.md)
- [Plan de alineación con los lienzos](../../plans/2026-11-30-artifact-alignment.md)

Regla de oro (D-86): los lienzos son la fuente de lo que se construye. Si un documento y el lienzo se contradicen, sigue el lienzo.

## 4) Archivos que puedes tocar y los que NO

Puedes tocar solo:

- `app/web/agendar.html`
- `app/web/src/agendar/**` (puedes crear más archivos `.ts` dentro de esa carpeta)

NO toques (cambian solo con un Pull Request revisado por su equipo):

- `app/shared/contract.ts`, `app/server/**`, `app/package.json`, `app/vite.config.ts`, `app/tsconfig*.json`, `app/.env.example`: dueño del servidor y la base.
- `app/web/src/api.ts`, `app/server/routes/**`: tarea 4.
- `app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`, `app/web/src/inicio/**`, `app/web/src/comprobante/**`, `app/web/src/mis-citas/**`, `app/web/src/ui/**`, `app/web/src/shared/session.ts`, `app/web/src/style.css`: tarea 3.
- Cualquier archivo fuera de `app/`.

Si necesitas un cambio en un archivo ajeno (por ejemplo, un color nuevo en `style.css`), pídeselo al equipo dueño o abre un PR que ellos revisen. No instales librerías nuevas: la pila es HTML + Tailwind CSS v4 + TypeScript, sin React, Vue, Angular, Bootstrap ni jQuery (D-85).

## 5) Paso a paso

Idioma: los textos que ve la persona van en español; el código, los nombres y los comentarios del código van en inglés.

### 5.1 Preparar el entorno

1. Instala Node.js 20 o superior (versión LTS) y Git.
2. Clona el repositorio, entra a tu rama, instala y arranca la app (comandos completos en la sección 6).
3. Abre `http://localhost:5173/agendar.html`. Verás el texto "Pendiente: lo construye el equipo front-agendar".

### 5.2 Diseño visual ("Clínica blanca")

Estas reglas son obligatorias. Míralas en el lienzo "Paciente", página "Sistema de diseño «Clínica blanca» v0.1".

- Fondo blanco. Texto principal `#102A26`; texto secundario `#4B5F5B`.
- Verde menta `#156B63` solo para acciones, la opción elegida y la ubicación actual. Fondo de la opción elegida: `#E9F4F1`.
- Ámbar solo como texto de urgencia. Rojo oscuro para errores.
- Fuente Rubik. Tamaño base 17 px; texto de ayuda 15 px, gris.
- Sin tarjetas, sombras, degradados, emoji ni etiquetas en mayúsculas.
- Secciones separadas por líneas de 2 px `#7A918B`.
- Horas en formato de 12 horas: `9:00 a. m.`, `12:00 p. m.`. Montos: `$850.00 MXN`. Fechas completas: `Jueves 5 de noviembre de 2026`.
- Médicos y horarios como mosaicos; personas y especialidades como filas.
- Responsivo hasta 320 px. Etiqueta en cada campo, foco visible, textos de error enlazados con `aria-describedby`.

Usa desde el principio las clases del tema de la tarea 3, nunca valores hexadecimales en TypeScript: `text-ink` (`#102A26`), `text-ink-soft` (`#4B5F5B`), `bg-mint` y `text-mint` (`#156B63`), `bg-mint-bg` (`#E9F4F1`), `border-line` (`#7A918B`), `border-line-soft` (`#C9D6D2`), `text-error`, `text-amber`. Mientras no se fusione el PR 1 de la tarea 3, la página muestra colores por defecto; los colores aparecen solos cuando se fusione.

### 5.3 Paso 1: "Persona, médico y horario"

Encabezado: `Agendar consulta`. Indicador: `Paso 1 de 2` y, a su lado, `Paso 2: Revisión` (pendiente). Cada pregunta lleva su número ("Pregunta 1") y un título. Cada pregunta es una sección separada de la siguiente por la línea de 2 px.

Disposición (igual en los pasos 1 y 2): a la izquierda, las preguntas seguidas del pie; a la derecha, el resumen "Su cita". Cuando la pantalla es demasiado angosta para las dos columnas, el resumen pasa abajo. El resumen tiene el título `Su cita`, el texto `Folio: se asigna al confirmar` y estos pares etiqueta y valor: `Paciente`, `Especialidad`, `Médico`, `Fecha`, `Horario`; después `Consulta` con el total, la línea `Tendrá 8 horas para pagarla.` y "Leer más sobre el pago" (textos en la sección 5.4). En el paso 1 se actualiza con cada respuesta; un valor aún no elegido dice `Sin elegir`.

**Pregunta 1: "¿Para quién es la consulta?"**

- Lista de filas (inputs radio nativos en un `fieldset` con `legend`, con aspecto de filas como en front-quality.md sección 4.4) con los pacientes de `api.demoPatients()`.
- Cada fila: nombre y, abajo, la edad calculada de `birthDate` (`34 años`). No hay inicio de sesión: la persona de prueba la elige quien usa la demo.
- Valor inicial: `getDemoPatientId()`. Si existe, esa fila aparece elegida. Al elegir otra, llama a `setDemoPatientId(id)` y vuelve a pedir las especialidades.
- Error si falta elegir: `Elija para quién es la consulta.`

**Pregunta 2: "¿Qué especialidad necesita?"**

- Texto de ayuda: `Precio por consulta de 2 horas.` y, con "Leer más", `El precio ya no cambia cuando reciba su línea de captura (referencia de pago).`
- Solo cuando la persona elegida es menor (menos de 18 años según `birthDate`), agrega este texto de ayuda: `Para <nombre de pila> se muestra Pediatría y, si requiere un pediatra especializado, las especialidades con médicos que también atienden a menores.`
- Lista de filas de `api.specialties(patientId)`: nombre y a la derecha el precio (`$850.00 MXN`). El lienzo también muestra cuántos médicos tiene cada especialidad; el contrato no lo entrega: omítelo.
- Al elegir una, se piden los médicos con `api.doctors(specialtyId)`.
- Error si falta elegir: `Elija una especialidad para continuar.`

**Pregunta 3: "¿Con qué médico?"**

- Ayuda: `Médicos de <especialidad>.` y con "Leer más": `Cada médico atiende en un turno y días fijos. Al elegirlo, abajo verá sus días y horarios libres.`
- Mosaicos de `api.doctors(...)`: nombre, turno (`shift`, por ejemplo `Matutino`) y días (`days`). `days` llega como una lista de nombres completos de días con mayúscula inicial y acentos, por ejemplo `["Lunes", "Miércoles", "Viernes"]`; muéstralos unidos con comas (`Lunes, Miércoles, Viernes`). Puedes ver los datos reales en el navegador en `http://localhost:5173/api/doctors?specialtyId=1`.
- El mosaico elegido tiene el fondo `#E9F4F1` y el texto `Su elección`.
- Antes de elegir especialidad: `Elija primero una especialidad en la pregunta 2. Aquí aparecerán sus médicos.`
- Error si falta elegir: `Elija un médico para continuar.`
- Estado vacío (lista vacía): `Esta especialidad no tiene médicos disponibles por ahora. Elija otra especialidad.`
- El lienzo muestra "Próxima fecha disponible" en cada mosaico. El contrato no la entrega: no la inventes, omítela.

**Pregunta 4: "¿Qué día?"**

- Ayuda: `Elija el día de su consulta.` y `Puede agendar con al menos 48 horas y hasta 3 meses de anticipación.` Con "Leer más": `Los días apagados no tienen horarios: faltan menos de 48 horas, el médico no atiende ese día o ya no hay lugar.`
- Selector de mes: una lista (`<select>`) con la etiqueta `Mes` cuyas opciones son solo los meses que contienen días que se pueden agendar, escritos como `Diciembre de 2026`. Debajo, el título `Días de <mes> de <año>` y una cuadrícula con un mes visible a la vez y los encabezados `Lun Mar Mié Jue Vie Sáb Dom` (la semana empieza en lunes).
- Un día está habilitado solo si: (a) su fecha es hoy + 2 días o después (si hoy es lunes, el primer día posible es el miércoles), (b) su fecha es hoy + 3 meses o antes, (c) el nombre de su día de la semana está en `days` del médico. Los demás se ven apagados y no se pueden elegir.
- Al elegir un día, muestra `Día elegido: <fecha completa>.` (`formatDate('YYYY-MM-DDT12:00:00-06:00')`, front-quality.md sección 4.2) y pide `api.slots(doctorId, 'YYYY-MM-DD')`.
- Antes de elegir médico: `Elija primero un médico en la pregunta 3. Aquí aparecerán sus días con horarios libres.`
- Error si falta elegir: `Elija un día para continuar.`
- La versión mínima no calcula los horarios libres de cada día (el lienzo los cuenta debajo del día). Eso es opcional; hazlo solo si ya terminaste todo lo demás.
- Aunque tu pantalla ya filtre los días, el servidor vuelve a validar todo. No confíes en tu filtro.

**Pregunta 5: "¿A qué hora?"**

- Ayuda: `Cada consulta dura 2 horas.`
- Mosaicos con el rango de cada bloque de `api.slots(...)`, por ejemplo `9:00 a. m. a 11:00 a. m.`. El mosaico elegido tiene el fondo `#E9F4F1` y el texto `Su elección`.
- Tip importante: `startAt` llega como `2026-12-10T09:00:00-06:00`. Muéstralo con `formatTime(startAt)` de `ui/format.ts`, que siempre usa la hora del hospital; nunca con `new Date(startAt).getHours()`, que cambia la hora en una laptop con otra zona horaria.
- Antes de elegir día: `Elija primero un día en la pregunta 4. Aquí aparecerán sus horarios libres.`
- Estado vacío (lista vacía): `Ese día ya no tiene horarios libres. Elija otro día.`
- Error si falta elegir: `Elija un horario para continuar.`

**Pie del paso 1** (después de la pregunta 5; en pantallas de menos de 700 px queda fijo en la parte de abajo de la pantalla al desplazarse)

- A la izquierda: `Consulta` y el total, por ejemplo `$850.00 MXN`. Si no hay especialidad: `Por calcular`.
- Botones: `Volver al inicio` (enlace a `/`) y `Continuar a revisión`.
- `Continuar a revisión` nunca está deshabilitado. Si falta algo, busca la primera pregunta sin respuesta, muestra su error en rojo junto a la pregunta, enlázalo con `aria-describedby` y mueve el foco ahí (`element.focus()`).
- Si todo está elegido, pasa al paso 2 sin recargar la página.

### 5.4 Paso 2: "Revisión"

Encabezado `Revisión` y el texto `Revise los datos de su consulta y confirme la cita.` Indicador: `Paso 1, hecho` y `Paso 2 de 2`.

A la derecha, el resumen "Su cita" (misma disposición que en el paso 1, `Folio: se asigna al confirmar`), ya completo, con estos pares etiqueta y valor:

| Etiqueta | Valor |
| --- | --- |
| Paciente | nombre de la persona elegida |
| Especialidad | nombre |
| Médico | nombre |
| Fecha | fecha completa, por ejemplo `Jueves 5 de noviembre de 2026` |
| Horario | `10:00 a. m. a 12:00 p. m.` |
| Consulta | precio, por ejemplo `$850.00 MXN` |

Debajo: `Tendrá 8 horas para pagarla.` y, con "Leer más sobre el pago": `Al confirmar recibirá una línea de captura (referencia de pago) para pagar en línea. Las 8 horas cuentan desde que confirma la cita. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre para otra persona. La consulta no se paga en caja.`

A la izquierda, la sección "Sección 1 · Antes de confirmar", cuatro bloques cortos, cada uno con su título en negritas, su texto corto y un texto oculto "Leer más" / "Leer menos". Los valores entre ángulos salen de la cita elegida; los ejemplos son los del lienzo (cita el jueves 5 de noviembre a las 10:00 a. m. por `$850.00 MXN`):

1. Título `Pago`. Texto: `Tendrá 8 horas para pagar en línea.` Leer más: `Al confirmar recibirá una línea de captura. Si no paga a tiempo, la cita se cancela.`
2. Título `Llegada`. Texto: `<Jueves 5 de noviembre>, de <9:45 a. m.> a <10:15 a. m.>, en recepción.` (de 15 minutos antes a 15 minutos después del inicio). Leer más: `Registre su llegada en ese horario y presente una identificación oficial. Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor. Después de las <10:15 a. m.> la cita se marca como «No acudió» y no hay reembolso.`
3. Título `Si cancela`. Texto: `Le devolvemos según la anticipación con que cancele.` Enlace "Ver política de cancelación" / "Ocultar política de cancelación" que muestra: `Puede cancelar en línea antes de la consulta. De la consulta se le devuelve:` y tres líneas: `Hasta el <martes 3 de noviembre> a las <10:00 a. m.>: <$850.00 MXN> (100%).` (48 horas antes del inicio), `Después, hasta el <miércoles 4 de noviembre> a las <10:00 a. m.>: <$425.00 MXN> (50%).` (24 horas antes del inicio, la mitad del precio) y `Después de esa hora y antes de la consulta: puede cancelar, pero sin reembolso.`
4. Título `Cambio de fecha`. Texto: `Las citas no se cambian de fecha.` Leer más: `Si necesita otra fecha, cancele esta cita y agende una nueva.`

Debajo de la sección, el texto `Al confirmar se crea la cita y su línea de captura. Todavía no se cobra nada.` y después el lugar del panel de error (sección 5.5).

Pie del paso 2 (misma posición y comportamiento que en el paso 1): `Consulta` y el total; botones `Anterior: persona, médico y horario` (vuelve al paso 1 conservando las respuestas) y `Confirmar cita`.

Confirmar:

1. Desactiva `Confirmar cita` mientras espera (evita doble clic) y muestra `Confirmando...`.
2. Llama a `api.bookAppointment({ patientId, doctorId, specialtyId, startAt })`. `startAt` es el valor exacto que devolvió el servidor para ese horario.
3. Si responde 201: `saveLastBooking(respuesta)` y `location.href = '/comprobante.html'`.
4. Si falla: captura `ApiClientError` y muestra el error según la tabla de abajo.

El lienzo también muestra la variante "cita de seguimiento sin costo" y servicios. No son parte de esta tarea: ignóralas.

### 5.5 Errores del servidor (paso 2)

Los errores aparecen en un panel con `role="alert"` entre el texto `Al confirmar se crea la cita...` y el pie del paso 2: texto rojo oscuro sobre fondo claro con un borde delgado (sin sombra). Al mostrarse, mueve el foco al panel (dale `tabindex="-1"` y llama a `focus()`). El panel empieza con el título en negritas y, en el mismo párrafo, sigue el texto. El estado HTTP viene entre paréntesis. Mientras el panel se muestra, el botón `Confirmar cita` del pie se reemplaza por el botón de la columna "Botón del pie"; `Anterior: persona, médico y horario` se queda.

El lienzo dibuja exactamente las dos primeras filas; sigue sus textos palabra por palabra y llena los valores entre ángulos con la cita elegida. Para los demás códigos, el texto es el `message` del servidor (ya llega en español y es seguro mostrarlo) seguido de `No se creó ninguna cita ni se generó un pago.` Esa frase es verdad: si hay error, no se guardó nada.

| Código (HTTP) | Título (negritas) | Texto | Enlaces dentro del panel | Botón del pie |
| --- | --- | --- | --- | --- |
| `SLOT_TAKEN` (409) | `Ese horario ya no está disponible.` | `Otra persona agendó el <jueves 5 de noviembre> de <10:00 a. m.> a <12:00 p. m.> mientras usted revisaba. No se creó ninguna cita ni se generó un pago. Elija otro horario.` Además, en "Su cita", el valor de `Horario` termina con ` (ya no disponible)`. | ninguno | `Elegir otro horario` (vuelve al paso 1 conservando persona, especialidad, médico y día, borra el horario y vuelve a pedir los horarios) |
| `PENDING_WITH_SAME_DOCTOR` (409) | `No se pudo agendar esta cita.` | `Usted ya tiene una cita pendiente con <nombre del médico>, y solo puede tener una cita pendiente con cada médico. No se creó ninguna cita. Puede cancelar la otra en «Mis citas» o elegir otro médico.` (el lienzo dice «Citas»; en esta app la página se llama "Mis citas") | `Ver mis citas` (a `/mis-citas.html`), `Elegir otro médico` (vuelve al paso 1 y borra médico, día y horario) | `Ver mis citas` |
| `OUTSIDE_DOCTOR_SCHEDULE` (422) | `Ese horario está fuera del horario del médico.` | `message` del servidor + frase fija | ninguno | `Elegir otro horario` |
| `TOO_SOON_48H` (422) | `La cita debe agendarse con al menos 48 horas de anticipación.` | `message` del servidor + frase fija | ninguno | `Elegir otro día` (vuelve al paso 1 y borra día y horario) |
| `TOO_FAR_3_MONTHS` (422) | `La cita no puede agendarse con más de 3 meses de anticipación.` | `message` del servidor + frase fija | ninguno | `Elegir otro día` |
| `AGE_SPECIALTY_MISMATCH` (422) | `Esta especialidad no corresponde a la edad de la persona.` | `message` del servidor + frase fija | ninguno | `Elegir otra especialidad` (vuelve al paso 1 y borra la especialidad y todo lo que sigue) |
| `DOCTOR_OR_SPECIALTY_INACTIVE` (422) | `El médico o la especialidad ya no está disponible.` | `message` del servidor + frase fija | ninguno | `Elegir otro médico` |
| `PATIENT_INACTIVE` (403) | `Esta cuenta está inactiva y no puede agendar citas.` | `message` del servidor + frase fija | ninguno | `Volver al inicio` (a `/`) |
| `VALIDATION_ERROR` (400) | `Faltan datos o no son válidos.` | `message` del servidor + frase fija | ninguno | `Volver al paso 1` (vuelve al paso 1 conservando las respuestas) |
| `INTERNAL_ERROR` (500) y falla de red | `No se pudo agendar la cita. Intente de nuevo.` | `message` del servidor + frase fija | ninguno | `Intentar de nuevo` (envía otra vez la misma petición) |

Dos mensajes del servidor repiten el título palabra por palabra (`TOO_SOON_48H` y `TOO_FAR_3_MONTHS`). En esos dos casos muestra solo el título y la frase fija.

### 5.6 Estados que debes cubrir

| Dónde | Estado | Qué se ve |
| --- | --- | --- |
| Preguntas 1, 2, 3 y 5 (las que llaman a la API) | Cargando | Texto `Cargando...` dentro de la pregunta, y el mismo texto en el único elemento `aria-live` de la página (front-quality.md, regla 9) |
| Pregunta 1 | Falla de red | `No se pudieron cargar las personas de prueba. Intente de nuevo.` y botón `Reintentar` |
| Pregunta 2 | Falla o lista vacía | `No se pudieron cargar las especialidades. Intente de nuevo.` con `Reintentar` |
| Pregunta 3 | Falla de red | `No se pudieron cargar los médicos. Intente de nuevo.` con `Reintentar` |
| Pregunta 3 | Lista vacía | Ver sección 5.3 |
| Pregunta 5 | Falla de red | `No se pudieron cargar los horarios. Intente de nuevo.` con `Reintentar` |
| Pregunta 5 | Lista vacía | Ver sección 5.3 |
| Paso 2 | Enviando | Botón desactivado con `Confirmando...` |
| Paso 2 | Error | Panel de la sección 5.5 |
| Éxito | 201 | Guardar y redirigir a `/comprobante.html` |

## 6) Cómo probar

Instalación y arranque (una sola vez; el resto de las veces solo `npm run dev`):

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git switch tarea-2-front-agendar
cd app
npm install
cp .env.example .env
npm run dev
```

En Windows PowerShell, en lugar de `cp`, usa:

```powershell
Copy-Item .env.example .env
```

Deja `USE_MOCKS=true` en `.env` hasta que el dueño anuncie que la base de datos está lista.

`npm run dev` arranca dos programas en la misma terminal: Express (la API) en el puerto 3000 y Vite (las páginas, con recarga en vivo) en el puerto 5173. Deja esa terminal abierta; para detener los dos, pulsa Ctrl+C en ella.

- Inicio: `http://localhost:5173/`.
- Tu página: `http://localhost:5173/agendar.html`.
- Comprobación de la API: `http://localhost:5173/api/health` debe responder `{"ok":true,"db":"mock"}` (Vite reenvía toda dirección `/api/...` a Express en el puerto 3000).

Revisiones obligatorias antes de cada Pull Request:

```bash
cd app
npm run typecheck
npm run build
```

Ambas deben terminar sin errores. Para ver la versión construida: detén `npm run dev` (Ctrl+C), ejecuta `npm start` y abre `http://localhost:3000`.

Los datos falsos: pacientes 1 "Paciente Demo Adulto" (adulto), 2 "Paciente Demo Menor" (menor) y 3 "Paciente Demo Inactivo" (inactivo); especialidades Medicina General $450.00, Pediatría $550.00, Ginecología $650.00 y Cardiología $800.00 (el lienzo usa $850.00 solo como ejemplo); médico 1 "Dr. Demo Uno" (Medicina General, Matutino, de lunes a viernes, horarios a las 7:00, 9:00 y 11:00 a. m.). Los datos falsos recuerdan las citas que agendas solo mientras el servidor está corriendo: detener `npm run dev` o guardar un archivo de `app/server/` las borra.

Truco para probar cada error con los datos falsos (`USE_MOCKS=true`). Algunas filas te piden cambiar tu propio código por un momento: deshaz ese cambio antes de cada commit.

| Quieres ver | Haz esto |
| --- | --- |
| Éxito (201) | Paciente 1, Medicina General, médico 2 "Dra. Demo Dos" (lunes, miércoles y viernes), un día a 3 días o más y cualquier horario. |
| `SLOT_TAKEN` | Paciente 1, Medicina General, médico 1, un día válido y el horario de las 9:00 a. m.; el servidor lo rechaza a propósito. Si el paciente 1 ya tiene una cita agendada con el médico 1 en esta ejecución, sale `PENDING_WITH_SAME_DOCTOR` en su lugar: detén y vuelve a arrancar `npm run dev` y prueba otra vez. |
| `PATIENT_INACTIVE` | Paciente 3, cualquier especialidad, médico, día y horario. |
| `PENDING_WITH_SAME_DOCTOR` | Después de la prueba de éxito, vuelve a `agendar.html` y agenda otra vez con el paciente 1 y el médico 2 en otro día u horario. La segunda falla. |
| `TOO_SOON_48H` | Elige el primer día habilitado (hoy + 2 días) y su horario más temprano cuando la hora del día ya pasó la de ese horario (por ejemplo, horario de las 7:00 a. m. y pruebas a las 10:00 a. m.). Si es muy temprano en el día, quita temporalmente el filtro (a) de la pregunta 4, elige mañana y confirma. |
| `TOO_FAR_3_MONTHS` | Quita temporalmente el filtro (b) de la pregunta 4, elige un día posterior a hoy + 3 meses y confirma. |
| `OUTSIDE_DOCTOR_SCHEDULE` | Cambia temporalmente en tu código el `startAt` que envías para que los minutos sean `30` (por ejemplo `...T09:30:00-06:00`) y confirma. |
| `AGE_SPECIALTY_MISMATCH` | Tu pantalla normalmente no lo permite porque el servidor ya filtra las especialidades. Con el paciente 1 y un día y horario válidos, envía temporalmente `specialtyId: 2` (Pediatría) y `doctorId: 3` ("Dra. Demo Tres", Pediatría) y confirma. Revisa también que al cambiar de persona después de elegir especialidad, la especialidad se borre. |
| `DOCTOR_OR_SPECIALTY_INACTIVE` | El médico 99 está inactivo y no sale en las listas. Con el paciente 1, envía temporalmente `doctorId: 99` y confirma. |
| `VALIDATION_ERROR` | Con el paciente 1, envía temporalmente `specialtyId: 0` y confirma. |
| `INTERNAL_ERROR` / red | Llega al paso 2, detén `npm run dev` con Ctrl+C y pulsa `Confirmar cita`. Después vuelve a arrancar `npm run dev`. |

Pruebas manuales mínimas:

1. Teclado: recorre todo el asistente solo con Tab, flechas, Enter y Espacio.
2. Pantalla de 320 px: abre las herramientas de desarrollo del navegador y reduce el ancho; no debe aparecer barra de desplazamiento horizontal.
3. Pulsa `Continuar a revisión` sin contestar: debe aparecer en rojo el error de la primera pregunta sin respuesta y el foco debe ir ahí (la pregunta 1 si no hay persona elegida; la pregunta 2 si vienes de Inicio con una persona ya elegida).
4. Éxito completo: debes terminar en `/comprobante.html` (si la tarea 3 aún no lo tiene listo, verás su pantalla provisional; revisa que `sessionStorage` tenga la clave `lastBooking`).

## 7) Git para tu rama

Reglas generales: [README del repositorio](../../README.md). Resumen: nunca hagas commit en `main`; trabajas solo en tu rama; nunca uses `--force` ni `rebase`.

Antes de empezar cada día:

```bash
git switch tarea-2-front-agendar
git pull
```

Guardar tu trabajo (commits pequeños, mensaje en español, solo tus archivos):

```bash
git status
git add app/web/agendar.html app/web/src/agendar
git commit -m "Agregar el paso 1 del asistente para agendar consulta"
git push
```

Nunca uses `git add -A` ni `git add .`. Nunca subas `.env`, `node_modules` ni `dist`.

Traer los cambios nuevos de `main` a tu rama:

```bash
git fetch origin
git merge origin/main
```

Si hay conflictos, conserva los dos cambios y vuelve a correr `npm run typecheck` y `npm run build`. Si algo se rompe, no fuerces nada: pregunta al dueño.

Pull Request:

1. En GitHub abre un Pull Request de `tarea-2-front-agendar` hacia `main`.
2. En la descripción escribe: qué hiciste, cómo lo probaste (los casos de la sección 6) y capturas de pantalla (escritorio y 320 px).
3. Pide revisión al menos a otra persona del equipo.
4. Fusiona solo cuando `npm run typecheck` y `npm run build` pasen.
5. Si tu PR toca un archivo de otro equipo, pregúntale primero.

## 8) Si usas IA

Reglas:

- Dale al chatbot el prompt de abajo y los archivos que debe leer.
- No aceptes código que toque archivos fuera de tu lista (sección 4) ni que agregue librerías.
- Prueba todo tú mismo en el navegador.
- No dejes que la IA invente reglas de negocio: las reglas salen del lienzo y de este archivo.
- Si el chatbot gratuito no puede leer archivos, pega el contenido de cada archivo en la conversación.

Prompt listo para pegar:

```text
Eres mi asistente para construir la pantalla "Agendar consulta" de un proyecto escolar (Hospital Callejas).
Lee primero estos archivos completos, en este orden:
0. teammates/tasks/front-quality.md (obligatorio: sigue todas sus reglas y su prompt, sin excepciones)
1. teammates/tasks/task-2-front-booking.md (o su versión en español, espanol/teammates/tasks/task-2-front-booking.md)
2. app/shared/contract.ts
3. app/web/src/api.ts
4. app/web/src/shared/session.ts
5. app/web/agendar.html y app/web/src/agendar/main.ts
6. app/web/src/ui/layout.ts y app/web/src/style.css

Pila: HTML + Tailwind CSS v4 + TypeScript. Prohibido: React, Vue, Angular, Bootstrap, jQuery y cualquier dependencia npm nueva.

Solo puedes modificar o crear estos archivos:
- app/web/agendar.html (solo como el cascarón de front-quality.md: head, <div id="app"></div> y un <script type="module">; nunca agregues marcado, script en línea, style= ni atributos on* al HTML)
- app/web/src/agendar/** (archivos nuevos solo dentro de esa carpeta: main.ts, state.ts, view.ts, components/)

Está prohibido modificar cualquier otro archivo. Si crees que hace falta un cambio fuera de esa lista, dímelo y no lo hagas.

Reglas:
- Construye toda la interfaz en TypeScript con el(), nunca con innerHTML, con tipos estrictos (sin any), y sigue las 14 reglas de front-quality.md. Antes de responder, revisa tu código contra ellas.
- Usa solo el cliente app/web/src/api.ts y los ayudantes de app/web/src/shared/session.ts. No llames a fetch directamente.
- Los textos que ve la persona van en español; el código, los nombres y los comentarios en inglés.
- No inventes reglas de negocio, endpoints, códigos de error ni textos: usa solo lo que dice el archivo de la tarea y el contrato.
- Muestra horas, fechas y dinero solo con formatTime, formatDate y formatMoney de ui/format.ts; nunca getHours() ni toLocaleString() sobre un Date.
- Sigue el diseño "Clínica blanca" descrito en el archivo de la tarea (sin tarjetas, sombras, degradados ni emoji).
- Primera línea de cada archivo .ts nuevo: // Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.

Al terminar cada cambio, ejecuta en la carpeta app:
  npm run typecheck
  npm run build
y muéstrame la salida completa de ambos comandos. Si fallan, corrígelo y vuelve a ejecutarlos. No digas que algo funciona si no lo ejecutaste.
Termina listando exactamente qué archivos modificaste.
```

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar disponibles en tu plan):

- Advisor ([documentación](https://code.claude.com/docs/en/advisor)): `/advisor opus` hace que Claude consulte un modelo más potente antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta contra los límites de tu plan.
- Pull Requests con Claude Ship ([anuncio](https://claude.com/resources/articles/introducing-claude-ship)): `/ship` sube los cambios, abre el Pull Request, lo revisa y atiende los comentarios. Se anunció para planes Team y Enterprise en GitHub; puede que tu plan no lo tenga. Si no, abre el PR a mano como en la sección 7. `/code-review` revisa tus cambios actuales antes del PR.
- Escaneo del código con Claude Security ([documentación](https://code.claude.com/docs/en/claude-security)): instala con `/plugin install claude-security@claude-plugins-official` y ejecuta `/claude-security scan my branch` antes de abrir el PR. Requiere un plan de pago, gasta muchos tokens y nunca aplica parches automáticamente.

## 9) Errores comunes

- Probar con `localhost:3000` durante el desarrollo. La página con recarga en vivo está en `http://localhost:5173/agendar.html`; durante `npm run dev`, el 3000 solo responde las direcciones `/api/...`, y sirve páginas solo con `npm start` (la versión construida, sin tus últimos cambios hasta que vuelvas a ejecutar `npm run build`).
- Mostrar la hora con `new Date(startAt).getHours()`. En una computadora con otra zona horaria cambia la hora. Usa `formatTime(startAt)` de `ui/format.ts`.
- Deshabilitar `Continuar a revisión` hasta que todo esté elegido. El diseño lo quiere siempre habilitado y con un error rojo junto a la pregunta que falta.
- No borrar las respuestas posteriores al cambiar una anterior (por ejemplo, cambiar de médico y conservar el horario viejo). Provoca `SLOT_TAKEN` y `OUTSIDE_DOCTOR_SCHEDULE` sin motivo.
- Enviar `startAt` armado a mano. Usa el valor exacto que devolvió `api.slots(...)`.
- Permitir dos clics en `Confirmar cita`. Desactiva el botón mientras espera la respuesta.
- Olvidar `saveLastBooking(...)` antes de redirigir. Sin eso, el comprobante de la tarea 3 sale vacío.
- Editar `style.css`, `api.ts` o `contract.ts` "solo un poco". No es tu archivo: pide el cambio al equipo dueño.
- Confiar en tu filtro de 48 horas y 3 meses como si fuera la regla. La regla vive en el servidor y la base de datos; tu filtro solo ayuda a la persona.
