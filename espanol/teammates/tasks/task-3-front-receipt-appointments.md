# Tarea 3: base visual, comprobante y Mis citas

> **Obligatorio: antes de escribir código, lee [front-quality.md](front-quality.md).** El HTML es solo un cascarón y toda la interfaz se construye en módulos TypeScript tipados. Un PR que rompa esa guía no se fusiona. La tarea 3 además crea `ui/dom.ts` y `ui/format.ts` para todos.

## 1. Resumen

- Qué haces: la base visual de toda la aplicación (tema Tailwind, encabezado, página de inicio con selector de paciente de prueba), el comprobante de la cita (UI-P04) y la lista Mis citas (UI-P05).
- Peso en la rúbrica: no tiene un renglón propio. Es la parte visible de "insertar una cita desde la aplicación con validaciones" (30%) y de la demostración de conexión a la base de datos (10%).
- Tu rama: `tarea-3-front-comprobante` (ya existe en GitHub, creada desde `main` en el commit `a864adc`).
- De quién dependes:
  - Del servidor y la base de datos (dueño del proyecto): hasta que estén listos, la app funciona con datos falsos (`USE_MOCKS=true`).
  - De la tarea 4 (API): `app/web/src/api.ts` es el cliente tipado que usas para llamar al servidor.
  - De la tarea 2 (agendar): ella guarda la cita con `saveLastBooking` y tú la lees en el comprobante.
- Quién depende de ti: la tarea 2 usa tu `app/web/src/style.css` y tu `app/web/src/ui/layout.ts`. Por eso el primer PR es pequeño y rápido.
- Entrega: PR 1 (base visual) dentro de la primera hora de trabajo. PR 2 (comprobante y Mis citas) antes del ensayo final que acuerde el equipo.
- Al final, todo el equipo hace un ensayo completo en la laptop que se va a presentar, y cada persona presenta su propia parte.

Contexto del proyecto: sistema web del Hospital Callejas para la materia de Bases de Datos. Segunda evaluación: 2026-12-01. Repositorio: https://github.com/Migue198LG/Proyecto_Hospital (rama principal `main`).

## 2. Qué entregas

PR 1 (pequeño, primera hora):

- [ ] `app/web/src/style.css` tiene un bloque `@theme` con los colores y la fuente de las reglas de diseño (sección 4 y paso 7).
- [ ] La fuente Rubik se carga con un `@import` al inicio de `style.css` y las páginas se ven con Rubik.
- [ ] `app/web/src/ui/layout.ts` dibuja el encabezado y la navegación como en el lienzo (Hospital Callejas, Inicio, Agendar consulta, Citas) y marca la página actual con el color menta. Se reescribe con `el()` (sin `innerHTML`) con la firma `renderHeader(root: HTMLElement): void`, que agrega el encabezado a `root`, como en [front-quality.md](front-quality.md) sección 1; los cascarones ya no tienen `<header id="app-header">`.
- [ ] `app/web/src/ui/dom.ts` (ayudante `el()`) y `app/web/src/ui/format.ts` (`formatTime`, `formatDate`, `formatBirthDate`, `formatMoney`) se crean tal como en las secciones 4.1 y 4.2 de [front-quality.md](front-quality.md), para que la tarea 2 pueda importarlos.
- [ ] Tus 3 páginas HTML (`index.html`, `comprobante.html`, `mis-citas.html`) son cascarones: `<div id="app"></div>` más un `<script type="module" src="/src/<página>/main.ts">`, sin script en línea, `style=` ni atributos `on*`. `agendar.html` es de la tarea 2, que convierte el suyo al mismo cascarón.
- [ ] `app/web/src/inicio/main.ts`: la página de inicio llama a `GET /api/demo/patients`, muestra a los pacientes de prueba como filas, guarda la elección con `setDemoPatientId` y muestra con claridad quién está seleccionado. La línea de estado del servidor ("Servidor conectado…") se queda.
- [ ] `npm run typecheck` y `npm run build` pasan.

PR 2 (comprobante y Mis citas):

- [ ] `comprobante.html` lee `getLastBooking()` y muestra: folio, estado, línea de captura con botón "Copiar", fecha límite de pago, precio con formato `$850.00 MXN` y el botón "Ir a mis citas".
- [ ] Si `getLastBooking()` no devuelve nada (`undefined`), el comprobante muestra un estado vacío con un enlace a "Agendar consulta" (no se queda en blanco ni da error).
- [ ] El botón "Copiar" copia los 20 dígitos de la línea de captura; después el botón dice "Copiada" y aparece el texto visible "Línea de captura copiada." (no solo un cambio de color).
- [ ] El botón de pago en línea es opcional. Si lo haces, debe decir de forma visible que el pago es simulado y no cobra nada.
- [ ] `mis-citas.html` lista las citas del paciente seleccionado usando `GET /api/patients/:id/appointments`, en el orden en que las devuelve el API (la fecha de cita más reciente primero).
- [ ] Cada cita muestra folio, especialidad, médico, fecha completa, hora de inicio y de fin en formato de 12 horas, consultorio (solo cuando `room` no es `null`), estado (el texto en español que devuelve el API), precio y, cuando `paymentReference` no es `null`, la línea de captura y la fecha límite de pago.
- [ ] Estado vacío ("Aún no tiene citas" con enlace para agendar), estado de carga y estado de error con botón "Intentar de nuevo".
- [ ] Si no hay paciente de prueba seleccionado, Mis citas lo dice y enlaza a Inicio. (El comprobante no necesita paciente: solo depende de `getLastBooking()`.)
- [ ] Las páginas se ven bien desde 320 px de ancho, tienen foco visible y todo campo tiene etiqueta.
- [ ] `npm run typecheck` y `npm run build` pasan.
- [ ] El HTML es solo un cascarón; la interfaz de Inicio, comprobante y Mis citas se construye en módulos TypeScript siguiendo la estructura de [front-quality.md](front-quality.md) (`main.ts`, `state.ts`, `view.ts`, `components/` en la carpeta de cada página).
- [ ] Sin `innerHTML` (ni `outerHTML`, `insertAdjacentHTML`, `document.write`), sin `any`, sin `@ts-ignore` y sin `fetch` fuera de `api.ts`.
- [ ] Revisado solo con teclado y a 320 px.
- [ ] Las capturas de pantalla (escritorio y 320 px) están en la descripción del PR.

## 3. Mapa de recursos

Leyenda: LEES = solo lees; EDITAS = el archivo ya existe y lo cambias; CREAS = lo creas tú.

```text
Proyecto_Hospital/
├── README.md                                      LEES  (reglas de Git)
├── plans/2026-11-30-artifact-alignment.md         LEES  (diferencias entre documentos y lienzos)
├── docs/04-view-design.md                         LEES  (UI-P01, UI-P04, UI-P05)
├── app/
│   ├── shared/contract.ts                         LEES  (tipos de la API; NO se edita)
│   ├── web/
│   │   ├── index.html                             EDITAS (solo cascarón)
│   │   ├── comprobante.html                       EDITAS (solo cascarón)
│   │   ├── mis-citas.html                         EDITAS (solo cascarón)
│   │   └── src/
│   │       ├── style.css                          EDITAS (tema Tailwind con @theme)
│   │       ├── api.ts                             LEES  (cliente de la tarea 4; NO se edita)
│   │       ├── shared/session.ts                  EDITAS (solo si hace falta)
│   │       ├── ui/dom.ts                          CREAS (ayudante el(); PR temprano; la tarea 2 lo importa)
│   │       ├── ui/format.ts                       CREAS (formateadores de hora, dinero y fecha; PR temprano)
│   │       ├── ui/layout.ts                       EDITAS (reescríbelo con el(), sin innerHTML; recibe la raíz)
│   │       ├── inicio/main.ts                     EDITAS (entrada: solo monta y conecta)
│   │       ├── comprobante/main.ts                EDITAS (igual)
│   │       ├── mis-citas/main.ts                  EDITAS (igual)
│   │       └── inicio/, comprobante/, mis-citas/  CREAS en cada una: state.ts (estado tipado), view.ts (render(state)), components/ (un archivo por pieza de interfaz)
└── espanol/teammates/tasks/task-3-front-receipt-appointments.md   LEES (este documento)
```

Lienzos de Claude Design (cualquiera con el enlace puede abrirlos):

| Lienzo | Enlace |
| --- | --- |
| Paciente (el que más usas) | https://claude.ai/artifact/DFqbpBbSnn6oLRH2TwskfW |
| Acceso al sistema | https://claude.ai/artifact/5DzMRsfDjJ6bsXF8iJKbFs |
| Médico | https://claude.ai/artifact/SD2PN1P8pCoCyiKAjTuNaK |
| Recepción | https://claude.ai/artifact/TpS1Z9a4JkWbKbaWudBia1 |
| Caja | https://claude.ai/artifact/KF6iydpHsD476EmiScq8eu |
| Administración | https://claude.ai/artifact/EG3eq7m97wTZwZd4n4pmAL |

Páginas exactas del lienzo Paciente que usas (título de la página y, entre paréntesis, su nombre en el menú de páginas del lienzo):

- "UI-P01 · Inicio del paciente" ("Inicio · 1 · Inicio"): referencia para el encabezado y la página de inicio.
- "UI-P04 · Comprobante y pago en línea (simulado)" ("Agendar · 3 · Comprobante y pago"): referencia del comprobante.
- "UI-P05 · Citas y detalle" ("Citas · 1 · Citas"): referencia de Mis citas.
- "Sistema de diseño «Clínica blanca» v0.1" ("Sistema de diseño"): colores, tipografía y componentes.

Documentos con identificadores:

- D-85 (pila tecnológica) y D-86 (los lienzos son la fuente de lo que se construye): en [docs/00-context.md](../../../docs/00-context.md) y [plans/2026-11-30-artifact-alignment.md](../../../plans/2026-11-30-artifact-alignment.md) (en español: [alineación](../../plans/2026-11-30-artifact-alignment.md)).
- UI-P01, UI-P04 y UI-P05: [docs/04-view-design.md](../../../docs/04-view-design.md) (en español: [04-view-design.md](../../docs/04-view-design.md)). Si el documento y el lienzo no coinciden, gana el lienzo (D-86).
- Contrato de la API: [app/shared/contract.ts](../../../app/shared/contract.ts).

## 4. Archivos que puedes tocar y los que NO

Puedes tocar (son tuyos):

- `app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`
- `app/web/src/inicio/**`, `app/web/src/comprobante/**`, `app/web/src/mis-citas/**`
- `app/web/src/ui/**` (`layout.ts`, `format.ts` y cualquier ayudante compartido que crees)
- `app/web/src/shared/session.ts`
- `app/web/src/style.css`

NO toques (otro equipo es dueño; solo cambian por un PR revisado y pidiendo permiso antes):

- `app/shared/contract.ts`, `app/server/index.ts`, `app/server/config.ts`, `app/server/db.ts`, `app/server/dbNames.ts`, `app/server/errors.ts`, `app/server/mocks.ts`, `app/server/time.ts`, `app/package.json`, `app/vite.config.ts`, `app/tsconfig.json`, `app/tsconfig.server.json`, `app/.env.example`: dueño del proyecto.
- `app/server/routes/appointments.ts`, `app/server/routes/catalog.ts`, `app/server/routes/patients.ts` y `app/web/src/api.ts`: tarea 4.
- `app/web/agendar.html` y `app/web/src/agendar/**`: tarea 2.
- Todo lo de `espanol/DB/`: dueño del proyecto.
- Los archivos `.md` de documentación: los termina el agente del dueño.

Tampoco se permite: instalar librerías nuevas (sin permiso del dueño), usar React, Vue, Angular, Bootstrap o jQuery. La pila es HTML simple + Tailwind CSS v4 + TypeScript (D-85).

Reglas de diseño "Clínica blanca" (obligatorias; el lienzo "Sistema de diseño" las muestra):

| Regla | Valor |
| --- | --- |
| Fondo | Blanco `#FFFFFF` |
| Texto principal | Tinta `#102A26` |
| Texto secundario | `#4B5F5B` |
| Menta | `#156B63`, solo para acciones, la opción seleccionada y la ubicación actual |
| Fondo de lo seleccionado | `#E9F4F1` |
| Ámbar | `#7A4200`, solo como texto de urgencia (por ejemplo, fecha límite de pago) |
| Rojo oscuro | `#8A1F17`, solo para errores |
| Fuente | Rubik |
| Tamaño base | 17 px; texto de ayuda 15 px, gris (`#4B5F5B`) |
| Prohibido | Tarjetas, sombras, degradados, emoji, etiquetas en mayúsculas |
| Separación | Secciones separadas por líneas de 2 px `#7A918B`; filas dentro de una lista por líneas de 1 px `#C9D6D2` |
| Horas | 12 horas: `9:00 a. m.`, `12:00 p. m.` |
| Dinero | `$850.00 MXN` |
| Fechas | Completas: `Jueves 5 de noviembre de 2026` |
| Botones "Continuar" | Siempre activos: si falta una elección, error rojo junto a la pregunta y el foco se mueve ahí |
| Ancho | Responsivo hasta 320 px |
| Accesibilidad | Etiqueta en cada campo, foco visible (contorno menta de 3 px), texto de error enlazado con `aria-describedby` |
| Listas | Personas y especialidades como filas; médicos y horarios como fichas |

El texto de la interfaz va en español. El código, los identificadores y los comentarios del código van en inglés.

## 5. Paso a paso

Parte A: preparar tu computadora (una sola vez)

1. Instala Node.js 20 o más nuevo (versión LTS) y Git.
2. Clona el repositorio y entra a tu rama (ejecútalo en la carpeta donde guardas tus proyectos):

```bash
git clone https://github.com/Migue198LG/Proyecto_Hospital.git
cd Proyecto_Hospital
git switch tarea-3-front-comprobante
cd app
npm install
```

3. Copia el archivo de configuración (tu terminal ya está en `Proyecto_Hospital/app`). macOS o Linux:

```bash
cp .env.example .env
```

Windows PowerShell:

```powershell
Copy-Item .env.example .env
```

4. Deja `USE_MOCKS=true` en `.env` hasta que la base de datos esté lista.
5. Arranca la app:

```bash
npm run dev
```

Abre http://localhost:5173/ . Si el puerto 5173 está ocupado, Vite usa otro y lo escribe en la terminal (por ejemplo `http://localhost:5174/`): abre la dirección que escribe. Para detener la app pulsa `Ctrl+C` en esa terminal.

Parte B: PR 1, base visual (primera hora)

6. Abre el lienzo Paciente, página "Sistema de diseño «Clínica blanca» v0.1", y observa los colores, la tipografía, el foco y el estilo de las listas.
7. Reemplaza el contenido de `app/web/src/style.css` con esto (la línea `@import url(...)` de Rubik debe quedar primero, antes de `@import "tailwindcss"`):

```css
@import url("https://fonts.googleapis.com/css2?family=Rubik:wght@400;500;600&display=swap");
@import "tailwindcss";

@theme {
  --color-ink: #102A26;
  --color-ink-soft: #4B5F5B;
  --color-mint: #156B63;
  --color-mint-bg: #E9F4F1;
  --color-line: #7A918B;
  --color-line-soft: #C9D6D2;
  --color-error: #8A1F17;
  --color-amber: #7A4200;
  --font-sans: "Rubik", sans-serif;
}

@layer base {
  body {
    background-color: #FFFFFF;
    color: var(--color-ink);
    font-size: 17px;
  }
  :focus-visible {
    outline: 3px solid var(--color-mint);
    outline-offset: 2px;
  }
}
```

   Cada `--color-NOMBRE` se convierte en clases de Tailwind como `text-NOMBRE`, `bg-NOMBRE` y `border-NOMBRE` (por ejemplo `text-ink`, `bg-mint-bg`, `border-line`, `text-amber`, `text-error`). El texto de ayuda usa `text-[15px] text-ink-soft`. Los valores salen de la página "Sistema de diseño"; no los cambies.
8. Reemplaza tus tres HTML (`app/web/index.html`, `app/web/comprobante.html`, `app/web/mis-citas.html`) por el cascarón de [front-quality.md](front-quality.md) sección 3, cambiando solo `<title>` y la ruta del script. Eso quita las clases del body, `<header id="app-header">`, `<main>` y los párrafos provisionales: `style.css` (paso 7) ya pone los colores del body, y todo lo demás se crea en TypeScript dentro de `#app`, incluida la línea de estado del servidor de `index.html` (usada en la demostración de conexión). `agendar.html` es archivo de la tarea 2: ella convierte el suyo.
9. Reescribe `renderHeader()` en `app/web/src/ui/layout.ts` para que el encabezado se parezca al de la página del lienzo "UI-P01 · Inicio del paciente":
   - A la izquierda, "Hospital Callejas" como enlace a `/`.
   - Tres enlaces: "Inicio" (`/`), "Agendar consulta" (`/agendar.html`) y "Citas" (`/mis-citas.html`; el lienzo lo llama "Citas").
   - La página actual en menta (`text-mint`) y marcada con `aria-current="page"`. Trata `/` y `/index.html` como Inicio.
   - Una línea inferior de 2 px (`border-b-2 border-line`). Sin sombras ni tarjetas.
   - No agregues los otros enlaces del lienzo (Servicios, Mis menores, Mis datos, Cerrar sesión): esas pantallas no se construyen y no hay inicio de sesión. Donde el lienzo muestra el nombre del paciente, puedes mostrar el nombre del paciente de prueba seleccionado.
   - A 320 px los enlaces pueden pasar a una segunda línea; el botón "Menú" del lienzo es opcional.
   - Constrúyelo con `el()` con exactamente la firma `renderHeader(root: HTMLElement): void` (agrega el encabezado a `root`); `innerHTML` está prohibido. La tarea 2 ya programa contra esa firma, así que no la cambies.
10. Crea `app/web/src/ui/dom.ts` y `app/web/src/ui/format.ts` copiando tal cual las secciones 4.1 y 4.2 de [front-quality.md](front-quality.md) (probado el 2026-11-30: `9:00 a. m.`, `12:00 p. m.`, `$850.00 MXN`, `Jueves 5 de noviembre de 2026`, `15 de mayo de 1990`, igual en laptops de cualquier zona horaria). `format.ts` exporta:
    - `formatTime(iso)` → `9:00 a. m.` / `2:00 p. m.` / `12:00 p. m.`, en hora del hospital.
    - `formatDate(iso)` → `Jueves 5 de noviembre de 2026` (día de la semana con mayúscula inicial, sin coma).
    - `formatBirthDate(date)` para `birthDate` (`'1990-05-15'`, sin hora) → `15 de mayo de 1990`. No uses `new Date('1990-05-15')` con los métodos locales: en México muestra el día anterior.
    - `formatMoney(price)` → `$850.00 MXN`.
11. En `app/web/src/inicio/main.ts`:
    - Conserva la llamada actual a `api.health()`; su línea de estado ahora es un elemento que creas en TypeScript (no hay `#status` en el HTML).
    - Agrega el título "Paciente de prueba" y una frase: "Esta versión no tiene inicio de sesión: elija un paciente de prueba."
    - Llama a `api.demoPatients()` (es `GET /api/demo/patients` en `app/web/src/api.ts`). Dibuja un `<fieldset>` con la `<legend>` "Paciente de prueba" y una fila por paciente: un botón de opción `<input type="radio" name="patient">` dentro de un `<label>` con el nombre y la fecha de nacimiento (`formatBirthDate`). Filas separadas por líneas de 1 px `border-line-soft`; la fila elegida con `bg-mint-bg`.
    - Al elegir un paciente, llama a `setDemoPatientId(id)` y actualiza una línea siempre visible arriba de la lista: "Paciente de prueba seleccionado: NOMBRE". Si todavía no hay ninguno, esa línea dice "Aún no ha elegido un paciente de prueba."
    - Al cargar, si `getDemoPatientId()` devuelve un id, marca ese botón de opción.
    - Si `api.demoPatients()` falla, muestra el `message` del error en rojo oscuro (`text-error`).
    - Agrega un enlace "Agendar consulta" con estilo de botón menta que lleve a `/agendar.html`.
12. Ejecuta las revisiones de la sección 6, abre el PR 1 (sección 7) y avisa al equipo en cuanto se mezcle, porque la tarea 2 lo necesita.

Parte C: PR 2, comprobante (UI-P04)

13. Abre el lienzo Paciente, página "UI-P04 · Comprobante y pago en línea (simulado)". Elementos a reproducir:
    - Título de la pestaña del navegador (`<title>` en `comprobante.html`): "Agendar consulta: comprobante y pago".
    - Encabezado `<h1>`: "Su cita está agendada: falta pagarla". Debajo: "Folio CIT-2026-000123." (campo `folio`) y el estado (campo `status`, tal como lo manda el API; ve la nota del paso 20).
    - Aviso de pago pendiente con la hora límite en texto ámbar (`text-amber`): "Pago pendiente: pague hoy antes de las 6:24 p. m." y debajo "Tiene 8 horas desde que agendó. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre." La hora sale de `paymentDeadline` (`formatTime`). Si la fecha límite no es hoy (se agendó después de las 4:00 p. m.), cambia "hoy antes de las 6:24 p. m." por la fecha y hora completas, por ejemplo "pague antes del Martes 3 de noviembre de 2026 a las 1:10 a. m.".
    - "Consulta" con el importe `$850.00 MXN` (campo `price`, `formatMoney`).
    - "Línea de captura": los 20 dígitos de `paymentReference` en grupos de 4 (`0482 6120 3301 7745 9921`) y el botón "Copiar". Dentro del botón agrega `<span class="sr-only"> línea de captura</span>` para que los lectores de pantalla oigan "Copiar línea de captura".
    - Debajo, un texto con `aria-live="polite"` que diga "Línea de captura copiada." después de copiar, o "No se pudo copiar. Anote los 20 números de arriba." si falla.
    - Botón "Pagar en línea" (opcional) y botón "Ir a mis citas".
    - Sección "Cómo pagar", solo si haces "Pagar en línea": tres pasos "Revise que el importe y la cita sean correctos.", "Pulse «Pagar en línea».", "Espere el aviso «Pago verificado» sin cerrar esta página." y la aclaración "Pago de demostración académica: no se realiza ningún cargo real."
    - Partes del lienzo que NO construyes: el indicador de pasos de arriba, "Ver ficha de pago", el recordatorio de llegada, la política de cancelación, el resumen "Comprobante de cita" de la derecha (especialidad, médico, fecha: la respuesta de agendar no los trae y aparecen en Citas), y los estados pagado, sin costo, cancelada por falta de pago y "Descargar comprobante (PDF)".
14. En `app/web/src/comprobante/main.ts`: llama a `renderHeader(root)` y lee `getLastBooking()`. Si devuelve `undefined`, muestra el estado vacío: el texto "No hay una cita reciente." y un enlace "Agendar consulta" a `/agendar.html`. Si existe, dibuja la pantalla con los campos `folio`, `status`, `paymentReference`, `paymentDeadline` y `price` (los nombres exactos están en `BookAppointmentResponse` de [contract.ts](../../../app/shared/contract.ts)).
15. Botón "Copiar": llama a `navigator.clipboard.writeText(paymentReference)` (los 20 dígitos sin espacios). Si funciona, cambia el texto del botón a "Copiada" y muestra "Línea de captura copiada."; si falla (por ejemplo, sin permiso), muestra "No se pudo copiar. Anote los 20 números de arriba." Los dígitos siguen en pantalla como texto normal para que se puedan seleccionar a mano.
16. Si haces el pago simulado, no llames a ningún servicio de pago ni al API: al pulsarlo, el botón dice "Verificando su pago…" y luego la pantalla muestra "Pago simulado: no se realizó ningún cargo." Deja visible todo el tiempo "Pago de demostración académica: no se realiza ningún cargo real." No se guarda nada: no hay endpoint para pagos, así que al recargar la página la cita vuelve a verse pendiente.
17. "Ir a mis citas" es un enlace a `/mis-citas.html`.

Parte D: PR 2, Mis citas (UI-P05)

18. Abre el lienzo Paciente, página "UI-P05 · Citas y detalle". Elementos a reproducir:
    - Título de la pestaña del navegador (`<title>` en `mis-citas.html`): "Citas". Encabezado `<h1>` "Citas" y, debajo, la fecha de hoy completa (`Lunes 30 de noviembre de 2026`).
    - Estado de carga: "Cargando sus citas…".
    - Estado de error (texto en `text-error`): "No se pudo cargar su historial de citas." con el texto "Sus citas no cambiaron. Intente de nuevo en unos minutos." y el botón "Intentar de nuevo", que vuelve a llamar al API sin recargar la página.
    - Estado vacío: "Aún no tiene citas" con un enlace "Agendar consulta" a `/agendar.html`.
    - Lista de citas (filas separadas por líneas de 1 px `border-line-soft`, sin tarjetas). Cada fila:
      - Línea de título: especialidad y médico, por ejemplo "Cardiología con Dra. Demo Cinco" (campos `specialty` y `doctor`).
      - Fecha y horario: "Martes 15 de diciembre de 2026, 7:00 a. m. a 9:00 a. m." (`startAt` y `endAt` con `formatDate` y `formatTime`).
      - Consultorio (campo `room`, por ejemplo "Consultorio 5"); si `room` es `null`, omite esa línea.
      - Estado (campo `status`), "Folio CIT-2026-000110" y el precio (`formatMoney`).
      - Cuando `paymentReference` no es `null`: la línea de captura en grupos de 4 y, en texto ámbar, "Pague hoy antes de las 6:24 p. m.; si no, la cita se cancela." (misma regla del paso 13 cuando la fecha límite no es hoy; la hora sale de `paymentDeadline`).
    - Opcional: dividir la lista en "Próximas" (empiezan después de ahora) y "Anteriores", conservando el orden del API dentro de cada grupo. Los filtros del lienzo (persona, estado, fechas) también son opcionales.
    - NO se construyen: "Ver detalle", "Pagar en línea", "Cancelar cita", "Ver receta", "Descargar PDF", "Ver caso", "Seguimiento del reembolso", el enlace "Seguimiento de reembolsos" ni el estado "Su sesión venció" (no hay inicio de sesión).
19. En `app/web/src/mis-citas/main.ts`: llama a `renderHeader(root)` y lee `getDemoPatientId()`. Si devuelve `undefined`, muestra "No ha elegido un paciente de prueba." con un enlace "Ir a Inicio" a `/`. Si hay un id, muestra el estado de carga, llama a `api.patientAppointments(id)` (es `GET /api/patients/:id/appointments`) y luego muestra la lista, o el estado vacío si la lista viene vacía; si la llamada falla, muestra el estado de error.
20. Texto del estado: muestra `status` exactamente como lo manda el API y no inventes otros estados. Una cita nueva regresa como "Agendada pendiente de pago"; con datos falsos también verás "Programada, pagada", "Completada" y "Cancelada". El lienzo escribe "Agendada pendiente de pago": esa redacción se decide en la base de datos, no en el front.
21. El API ya devuelve las citas ordenadas por fecha, la más reciente primero: no las reordenes en el front.
22. Prueba con los tres pacientes de prueba (sección 6), abre el PR 2 y pide revisión.

## 6. Cómo probar

Arranque (desarrollo), desde la carpeta `Proyecto_Hospital/app`:

```bash
npm run dev
```

Abre http://localhost:5173/ (Express corre en el puerto 3000 y Vite en el 5173; si Vite escribe otra dirección, usa esa).

Revisiones obligatorias antes de cada PR, desde la carpeta `Proyecto_Hospital/app` (las dos deben pasar sin errores):

```bash
npm run typecheck
npm run build
```

Para ver la app compilada: detén `npm run dev` con `Ctrl+C` (también usa el puerto 3000), ejecuta `npm run build`, luego `npm start` y abre http://localhost:3000/.

Prueba manual con `USE_MOCKS=true`:

1. En http://localhost:5173/ elige el paciente 1 ("Paciente Demo Adulto"). Debe aparecer "Paciente de prueba seleccionado: Paciente Demo Adulto" y, al recargar la página, debe seguir marcado.
2. Abre http://localhost:5173/comprobante.html en una pestaña nueva sin haber agendado: debe verse el estado vacío.
3. Agenda una cita desde http://localhost:5173/agendar.html (cuando la tarea 2 esté lista) y confirma que llegas al comprobante con folio, línea de captura y fecha límite.
4. Pulsa "Copiar" y pega en un bloc de notas: deben ser 20 dígitos sin espacios.
5. Abre http://localhost:5173/mis-citas.html: el paciente 1 muestra tres citas fijas más las que agendaste, ordenadas por fecha, la más reciente primero. Las citas agendadas con datos falsos se pierden cuando el servidor se reinicia.
6. Cambia al paciente 2 ("Paciente Demo Menor"): una cita completada de Pediatría. Cambia al paciente 3 ("Paciente Demo Inactivo"): el estado vacío "Aún no tiene citas" (el error de paciente inactivo aparece al agendar, en la pantalla de la tarea 2).
7. Estado de error: en Chrome o Edge, en Mis citas pulsa F12, abre la pestaña "Network" (Red), recarga la página, haz clic derecho en la fila `appointments` y elige "Block request URL" (Bloquear URL de solicitud). Recarga: debe aparecer el estado de error con "Intentar de nuevo". Luego haz clic derecho otra vez en la fila, elige "Unblock" (Desbloquear) y pulsa "Intentar de nuevo": la lista debe volver.
8. Reduce la ventana a 320 px de ancho (F12 → barra de dispositivos, ancho 320): nada debe salirse de la pantalla. Navega con la tecla Tab: el foco debe verse siempre.

Si la tarea 2 todavía no está mezclada, puedes simular una cita reciente: abre http://localhost:5173/comprobante.html, pulsa F12, ve a "Console" (Consola), pega esto, pulsa Enter y recarga la página (F5) en esa misma pestaña:

```javascript
sessionStorage.setItem('lastBooking', JSON.stringify({
  folio: 'CIT-2026-000123',
  status: 'Agendada pendiente de pago',
  paymentReference: '04826120330177459921',
  // 8 hours from now, written with offset -06:00 like the API
  paymentDeadline: new Date(Date.now() + 2 * 3600 * 1000).toISOString().replace(/\.\d{3}Z$/, '-06:00'),
  price: 850
}));
```

Cuando el servidor use la base real, el dueño del proyecto lo anunciará y la tarea 4 cambiará `USE_MOCKS=false`. Entonces repite la prueba.

## 7. Git para tu rama

Reglas generales: [README.md](../../../README.md) (en español: [README.md](../../README.md)). Resumen para tu rama. Ejecuta estos comandos desde la carpeta `Proyecto_Hospital` (la raíz del repositorio); si tu terminal está en `Proyecto_Hospital/app`, primero ejecuta `cd ..`.

Antes de empezar cada día:

```bash
git switch tarea-3-front-comprobante
git pull
```

Traer novedades de `main` (nunca `rebase`, nunca `--force`):

```bash
git fetch origin
git merge origin/main
```

Guardar tu trabajo (agrega solo tus archivos; nunca `git add -A` a ciegas; nunca subas `.env`, `node_modules` ni `dist`):

```bash
git status
git add app/web/index.html app/web/comprobante.html app/web/mis-citas.html app/web/src/style.css app/web/src/ui app/web/src/inicio app/web/src/comprobante app/web/src/mis-citas app/web/src/shared/session.ts
git commit -m "Agregar tema Tailwind y selector de paciente de prueba"
git push
```

Los mensajes de commit van en español y describen un cambio pequeño. Antes de `git commit`, revisa en `git status` que en "Changes to be committed" solo estén tus archivos.

Pull Request en GitHub, de `tarea-3-front-comprobante` hacia `main`:

1. Abre https://github.com/Migue198LG/Proyecto_Hospital y pulsa "Compare & pull request". Si ese botón no aparece, abre la pestaña "Pull requests", pulsa "New pull request" y elige base `main` y compare `tarea-3-front-comprobante`.
2. En la descripción escribe qué hiciste, cómo lo probaste y pega capturas de pantalla (escritorio y 320 px).
3. Pide que al menos otra persona del equipo lo revise.
4. Mezcla solo cuando `npm run typecheck` y `npm run build` pasan.
5. Si tu PR toca un archivo de otro equipo, pregúntale primero a ese equipo.
6. Si hay conflictos, conserva los dos cambios y vuelve a correr las revisiones.
7. Si algo se rompe, no fuerces nada: avisa al dueño del proyecto.

## 8. Si usas IA

Reglas:

- Pégale a la IA el prompt de abajo y los archivos que debe leer.
- No aceptes código que toque archivos fuera de tu lista o que agregue librerías.
- Prueba todo tú mismo en el navegador.
- No dejes que la IA invente reglas de negocio: las reglas salen del lienzo y de este documento.

Prompt listo para pegar:

```text
Eres mi asistente para la tarea 3 del proyecto Proyecto_Hospital (sistema web del Hospital Callejas). Trabajo en la rama tarea-3-front-comprobante.

Lee primero, completos: teammates/tasks/front-quality.md (obligatorio: sigue sus 14 reglas y su prompt), app/shared/contract.ts, app/web/src/api.ts, app/web/src/shared/session.ts, app/web/src/ui/layout.ts, app/web/src/style.css, app/web/index.html, app/web/comprobante.html, app/web/mis-citas.html, app/web/src/inicio/main.ts, app/web/src/comprobante/main.ts, app/web/src/mis-citas/main.ts y espanol/teammates/tasks/task-3-front-receipt-appointments.md.

Pila: HTML simple + Tailwind CSS v4 + TypeScript. El texto de la interfaz va en español; el código, los identificadores y los comentarios del código van en inglés.

Tarea: (1) tema Tailwind con @theme y fuente Rubik exactamente como en el paso 7 del archivo de la tarea, encabezado en ui/layout.ts (reescríbelo con el() con exactamente la firma renderHeader(root: HTMLElement): void, que agrega el encabezado a root; sin innerHTML), ayudantes en ui/dom.ts y ui/format.ts tal como en la guía, y selector de paciente de prueba en la página de inicio; (2) comprobante de cita (comprobante.html) que lee getLastBooking() (devuelve undefined cuando no hay cita); (3) lista Mis citas (mis-citas.html) que llama a api.patientAppointments(id). Muestra el texto del estado exactamente como lo devuelve el API y conserva el orden del API. Reglas de diseño Clínica blanca: fondo blanco, tinta #102A26, texto secundario #4B5F5B, menta #156B63 solo para acciones/selección/ubicación actual, ámbar #7A4200 solo para texto de urgencia, rojo oscuro #8A1F17 solo para errores, sin tarjetas, sombras, degradados, emoji ni mayúsculas, fuente Rubik 17 px, horas como "9:00 a. m.", dinero como "$850.00 MXN", fechas completas como "Jueves 5 de noviembre de 2026", responsivo hasta 320 px, etiquetas en cada campo, foco visible. Esos hexadecimales viven solo en style.css: en TypeScript usa las clases del tema (text-ink, text-ink-soft, bg-mint, bg-mint-bg, border-line, border-line-soft, text-error, text-amber).

Construye toda la interfaz en módulos TypeScript con el() (nunca innerHTML), tipos estrictos (sin any), sin fetch fuera de api.ts, con la estructura de carpetas de front-quality.md (main.ts, state.ts, view.ts, components/ en la carpeta de cada página). Los .html deben quedar como cascarones: no los edites más allá del cascarón (<div id="app"></div> y un <script type="module">); nunca agregues marcado, script en línea, style= ni atributos on*. Antes de responder, revisa tu código contra las 14 reglas.

Solo puedes modificar estos archivos: app/web/index.html, app/web/comprobante.html, app/web/mis-citas.html, app/web/src/style.css, app/web/src/shared/session.ts, y todo dentro de app/web/src/ui/, app/web/src/inicio/, app/web/src/comprobante/ y app/web/src/mis-citas/.

Prohibido: modificar cualquier otro archivo (en especial app/shared/contract.ts, app/server/**, app/web/src/api.ts, app/web/agendar.html, app/web/src/agendar/**, package.json, vite.config.ts), agregar librerías o dependencias de npm, usar React, Vue, Angular, Bootstrap o jQuery, inventar reglas de negocio, endpoints o campos que no estén en contract.ts, y hacer commit o push.

Cuando termines, ejecuta desde la carpeta app: npm run typecheck y npm run build, y muéstrame la salida completa. Si algo falla, arréglalo antes de decir que terminaste. Dime la lista exacta de archivos que cambiaste.
```

Herramientas de Claude Code (solo si usas Claude Code con un plan de pago; pueden no estar en tu plan):

- Advisor (https://code.claude.com/docs/en/advisor): `/advisor opus` hace que Claude consulte a un modelo más fuerte antes de elegir un enfoque, cuando se atora y antes de decir que terminó. Es experimental y cuenta para los límites de tu plan.
- Pull requests con Claude Ship (https://claude.com/resources/articles/introducing-claude-ship): `/ship` sube los cambios, abre el PR, lo revisa y trabaja con los comentarios. Se anunció para Team y Enterprise en GitHub y puede no estar en tu plan; si no, abre el PR a mano como se describe en la sección 7. `/code-review` revisa tus cambios antes del PR.
- Escaneo del código con Claude Security (https://code.claude.com/docs/en/claude-security): instala con `/plugin install claude-security@claude-plugins-official` y antes de abrir el PR ejecuta `/claude-security scan my branch`. Requiere plan de pago, gasta muchos tokens y nunca aplica parches automáticamente.

## 9. Errores comunes

- Editar `app/web/src/api.ts` o `app/shared/contract.ts` porque "falta un campo": no lo hagas. Pide el cambio a la tarea 4 o al dueño del proyecto.
- Darle a `renderHeader` una firma distinta de `renderHeader(root: HTMLElement): void`: la tarea 2 programa contra ella y su página deja de compilar.
- Usar el color menta para decorar. Solo va en acciones, la opción seleccionada y la ubicación actual.
- Mostrar la hora en 24 horas (`14:00`) o el dinero como `850`. Siempre `2:00 p. m.` y `$850.00 MXN`.
- Formatear `birthDate` con `new Date('1990-05-15')` y los métodos locales: en México muestra 14 de mayo. Usa `formatBirthDate` del paso 10.
- Dejar el comprobante en blanco cuando no hay `lastBooking`. Siempre debe haber un estado vacío con enlace.
- Mostrar al usuario el texto técnico de un error (`SLOT_TAKEN`, trazas). Muestra el `message` en español que manda el API.
- Reordenar las citas en el front o inventar estados que el API no devuelve.
- Subir `.env`, `node_modules` o `dist` por usar `git add -A`.
- Probar solo con el paciente 1: revisa también el menor (2), el inactivo (3) y el estado de error (sección 6, prueba 7).
