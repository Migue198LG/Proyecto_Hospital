# Guía de calidad del front (léela antes de escribir cualquier interfaz)

Esta guía es para todas las personas que construyen una página de la aplicación web, con o sin un chatbot de IA. Aplica a las tareas 2 y 3 y a cualquier cambio posterior del front. Regla del dueño: los archivos HTML son cascarones vacíos y toda la interfaz se construye en módulos de TypeScript, limpia y tipada. Nada de código chapucero.

La terminología y los responsables coinciden con [README.md](README.md), la [tarea 2](task-2-front-booking.md) y la [tarea 3](task-3-front-receipt-appointments.md). Si esta guía y un archivo de tarea difieren en calidad de código, manda esta guía. Si dudas, pregunta al dueño del proyecto.

## 1. Las 14 reglas

Cada regla lleva su razón en una línea.

1. **Cada página `.html` es solo un cascarón.** `<head>` con charset, viewport y título; `<body>` sin atributos y solo con UN elemento raíz `<div id="app"></div>` y UN `<script type="module" src="/src/<página>/main.ts"></script>`. Nada más de marcado, sin `<script>` en línea, sin `style=`, sin `onclick=` ni otro atributo `on*`. Razón: todo el comportamiento vive en código tipado que el compilador revisa.
2. **Toda la interfaz se construye en módulos de TypeScript** dentro de `app/web/src/<página>/`: `main.ts` (entrada: arma el marco de la página, carga los datos y conecta las acciones), `state.ts` (un objeto de estado tipado y las funciones que lo cambian), `view.ts` (`render(...)` dibuja la página a partir del estado), `components/` (un archivo por pieza de interfaz, cada uno exporta una función que devuelve un `HTMLElement`). Las piezas compartidas vienen de `app/web/src/ui/` (`dom.ts`, `format.ts`, `layout.ts`), a cargo de la tarea 3. Razón: cada archivo tiene un solo trabajo y se lee y revisa fácil.
3. **DOM seguro.** Crea elementos con el helper `el()` o `document.createElement` y pon el texto con `textContent`. Están prohibidos `innerHTML`, `outerHTML`, `insertAdjacentHTML` y `document.write`. Razón: los datos de la API dentro de cadenas HTML son un riesgo de XSS y las cadenas se saltan los tipos.
4. **Eventos con `addEventListener`, dentro de TypeScript.** Tras cada cambio, actualiza el estado y vuelve a llamar a `render`. Sin variables globales salvo el estado del módulo. Razón: una sola fuente de verdad, sin valores ocultos.
5. **TypeScript estricto.** Sin `any`, sin `as unknown as`, sin `@ts-ignore`, sin `@ts-expect-error`, sin `@ts-nocheck`, sin `!` de no nulo. Importa los tipos de petición y respuesta de `app/shared/contract.ts`. Cuando el resultado dependa de un `ErrorCode` (o de cualquier otra unión), usa un `Record<ErrorCode, ...>` o un `switch` con un `case` por valor, para que el compilador avise si falta uno (ejemplo en 4.7). Razón: el compilador encuentra los errores antes que el navegador.
6. **Datos solo mediante `app/web/src/api.ts`** (a cargo de la tarea 4). `fetch` en cualquier otro lugar está prohibido. Razón: un solo lugar maneja errores y tipos.
7. **Estilos con clases utilitarias de Tailwind** y los tokens del tema que la tarea 3 define en `style.css` (`@theme`): `text-ink`, `text-ink-soft`, `bg-mint`, `bg-mint-bg`, `border-line`, `border-line-soft`, `text-error`, `text-amber` (tarea 3, paso 7), ampliados para el front final con el resto de la paleta de Clínica blanca: los colores `paper`, `ink-off`, `mint-deep`, `hover`, `band`, `off-bg`, `line-mid`, `error-bg`, `error-line`, `info`, `info-bg`, `info-line`, `doc`, `ok-bg`, `ok-ink`, `ok-rule`, `warn-bg`, `warn-rule` y `slot` (con cualquier utilidad de color, como `bg-paper` o `border-line-mid`) y la escala tipográfica de `text-xs` a `text-4xl`, incluido `text-md`. Reutiliza las constantes de clases compartidas de `ui/look-frame.ts`, `ui/look-form.ts`, `ui/look-list.ts` y `ui/notice.ts` en lugar de copiar cadenas de clases. El ámbar es solo texto; la menta es solo para acciones, la selección y el lugar actual. Excepciones del dueño (2026-12-09), donde el lienzo las muestra: la franja del inicio público es `bg-mint-bg`; una lista positiva puede usar `ok-bg`, `ok-ink` y `ok-rule` (el único verde); una caja de aviso puede usar `warn-bg` con `warn-rule` y `text-amber`; los íconos vienen solo de `ui/icon.ts`, nunca como SVG locales; y las pantallas de acceso C01–C05 usan la tarjeta blanca sobre la franja con grano de papel y bloques de citas (`bg-slot`), como el lienzo, mediante `ui/access-backdrop.ts`. La aplicación es solo de modo claro (el dueño descartó el modo oscuro el 2026-12-09): sin clases `dark:`. Sin archivos CSS propios y sin colores hexadecimales en TypeScript: usa las clases de los tokens desde el principio; se aplican en cuanto se fusione el PR 1 de la tarea 3. Sigue las reglas de Clínica blanca ya escritas en los archivos de tarea. Razón: una sola apariencia para toda la aplicación.
8. **Formato solo mediante `ui/format.ts`** (sección 4.2): `formatTime` (`9:00 a. m.`), `formatMoney` (`$850.00 MXN`), `formatDate` (`Jueves 5 de noviembre de 2026`) y `formatBirthDate` (`15 de mayo de 1990`), siempre en hora del hospital (`America/Mexico_City`). Nunca uses `getHours()`, `toLocaleString()` ni algo parecido sobre un `Date` en otro lugar. Razón: un mismo valor debe verse igual en todas las pantallas y en todas las laptops.
9. **Accesibilidad.**
   - Todo campo tiene su `<label>`.
   - Los grupos de opciones usan `<fieldset>` + `<legend>` con inputs radio nativos con aspecto de filas o mosaicos (el teclado funciona gratis).
   - Las acciones son `<button type="button">`; la navegación es `<a>`.
   - El texto de error se enlaza con `aria-describedby` y el foco pasa al primer error.
   - Los mensajes de estado van en un elemento `aria-live="polite"` que `main.ts` crea una sola vez y deja en la página; cambia solo su `textContent` (un elemento que se inserta ya lleno muchas veces no se anuncia).
   - El anillo de foco es visible.

   Razón: hay personas que usan teclado y lector de pantalla, y el curso lo revisará.
10. **Tamaño y nombres.** Archivos de unas 150 líneas como máximo, funciones pequeñas, identificadores y comentarios en inglés, textos de interfaz en español. La primera línea de cada `.ts` nuevo es su comentario de responsable, como en la sección 4. Sin `console.log`, sin código comentado, sin código sin usar. Razón: los archivos cortos se revisan bien.
11. **Nunca pegues el HTML ni el CSS del canvas.** El canvas de Claude Design es solo referencia visual. Reconstrúyelo con Tailwind y los componentes de arriba. Razón: el marcado pegado rompe las reglas 1 a 9.
12. **Sin dependencias npm nuevas, sin frameworks** (React, Vue, Angular, Svelte, jQuery, Bootstrap, Alpine, htmx), **sin scripts de CDN.** Razón: D-85 fija el stack.
13. **Maneja todos los estados:** cargando, vacío, error (cada `ErrorCode` con el mensaje en español que llega de la API) y éxito. Razón: la demostración nunca debe mostrar una pantalla en blanco.
14. **Antes de cualquier PR:** todo lo de la sección 5 (Definición de terminado) está marcado. Razón: un PR roto le cuesta tiempo a todo el equipo.

Encabezado compartido (lo escribe la tarea 3, lo usan todas las páginas): `ui/layout.ts` exporta `renderHeader(root: HTMLElement): void`, que arma el encabezado con `el()` y lo agrega a `root`. Cada `main.ts` lo llama una vez, antes de agregar su `<main>` (sección 4.6). El `layout.ts` actual todavía usa `innerHTML` y `#app-header` y no recibe argumentos: no copies ese patrón. Mientras no se fusione el PR 1 de la tarea 3, la tarea 2 omite el import y la llamada a `renderHeader` (la firma vieja no compila con `root`).

## 2. Estructura de carpetas

```text
app/web/
├── agendar.html              solo cascarón (regla 1)
└── src/
    ├── agendar/
    │   ├── main.ts           entrada: busca #app, monta encabezado y <main>, carga datos
    │   ├── state.ts          estado tipado + funciones que lo cambian
    │   ├── view.ts           render(...): dibuja la página a partir del estado
    │   ├── errors.ts         título de cada ErrorCode (sección 4.7)
    │   └── components/
    │       ├── specialty-list.ts   una pieza de interfaz, devuelve un HTMLElement
    │       └── ...                 doctor-list.ts, day-picker.ts, ...
    ├── ui/                   compartido, a cargo de la tarea 3
    │   ├── dom.ts            helper el()
    │   ├── format.ts         hora, dinero, fechas
    │   └── layout.ts         encabezado y navegación: renderHeader(root)
    ├── api.ts                único lugar que llama a fetch (tarea 4)
    ├── shared/session.ts     paciente de demostración y última reserva (tarea 3)
    └── style.css             tema de Tailwind (tarea 3)
```

Cada carpeta de página tiene la misma forma: `comprobante/`, `mis-citas/`, `inicio/`. Trabaja solo dentro de la carpeta que te toca. Si necesitas un cambio en `ui/`, `shared/`, `style.css` o `api.ts`, pídeselo a su responsable o abre un PR que ellos revisen.

## 3. Cascarón HTML (exacto)

Cópialo y cambia solo `<title>` y la ruta del script:

```html
<!doctype html>
<html lang="es">
  <head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Agendar consulta · Hospital Callejas</title>
  </head>
  <body>
    <div id="app"></div>
    <script type="module" src="/src/agendar/main.ts"></script>
  </body>
</html>
```

`<body>` no lleva clases: `style.css` (tarea 3, paso 7) ya pone el fondo blanco, el color de texto tinta, la fuente y su tamaño. El encabezado y el `<main>` se crean en TypeScript dentro de `#app` (sección 4.6).

## 4. Ejemplo completo

Este código se compiló con el `tsconfig.json` del proyecto (`npx tsc -p tsconfig.json --noEmit`) junto con un `renderHeader(root)` como el de arriba. Úsalo como patrón; la pantalla real tiene más preguntas y componentes. La tarea 3 copia tal cual los archivos 4.1 y 4.2 en `ui/`; los archivos 4.3 a 4.7 muestran el patrón de la tarea 2, y la tarea 3 sigue la misma forma en sus carpetas.

### 4.1 `app/web/src/ui/dom.ts`

```ts
// Owner: team front-base. Other teams change this file only through a reviewed PR.
// Safe DOM helper: builds elements with createElement and textContent.
type Child = Node | string;

export interface ElOptions {
  class?: string;
  text?: string;
  attrs?: Record<string, string>;
}

export function el<K extends keyof HTMLElementTagNameMap>(
  tag: K,
  options: ElOptions = {},
  children: Child[] = [],
): HTMLElementTagNameMap[K] {
  const node = document.createElement(tag);
  if (options.class) node.className = options.class;
  if (options.text !== undefined) node.textContent = options.text;
  for (const [name, value] of Object.entries(options.attrs ?? {})) {
    node.setAttribute(name, value);
  }
  node.append(...children);
  return node;
}
```

### 4.2 `app/web/src/ui/format.ts`

```ts
// Owner: team front-base. Other teams change this file only through a reviewed PR.
// Every date, time and amount the person sees is formatted here, in hospital time.
const TIME_ZONE = 'America/Mexico_City';
const WEEKDAYS = ['Domingo', 'Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado'];
const MONTHS = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];

interface HospitalParts {
  year: number;
  month: number;
  day: number;
  hour: number;
  minute: number;
}

// Reads an ISO date-time in hospital time, whatever the laptop's time zone is.
function hospitalParts(iso: string): HospitalParts {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: TIME_ZONE,
    year: 'numeric',
    month: 'numeric',
    day: 'numeric',
    hour: 'numeric',
    minute: 'numeric',
    hourCycle: 'h23',
  }).formatToParts(new Date(iso));
  const get = (type: Intl.DateTimeFormatPartTypes): number =>
    Number(parts.find((part) => part.type === type)?.value);
  return { year: get('year'), month: get('month'), day: get('day'), hour: get('hour'), minute: get('minute') };
}

// '2026-12-01T09:00:00-06:00' -> '9:00 a. m.'; noon -> '12:00 p. m.'
export function formatTime(iso: string): string {
  const { hour, minute } = hospitalParts(iso);
  const period = hour < 12 ? 'a. m.' : 'p. m.';
  return `${hour % 12 || 12}:${String(minute).padStart(2, '0')} ${period}`;
}

// '2026-11-05T10:00:00-06:00' -> 'Jueves 5 de noviembre de 2026'
export function formatDate(iso: string): string {
  const { year, month, day } = hospitalParts(iso);
  const weekday = new Date(Date.UTC(year, month - 1, day)).getUTCDay();
  return `${WEEKDAYS[weekday]} ${day} de ${MONTHS[month - 1]} de ${year}`;
}

// '1990-05-15' (a date without time) -> '15 de mayo de 1990'
export function formatBirthDate(date: string): string {
  const [year, month, day] = date.split('-').map(Number);
  return `${day} de ${MONTHS[month - 1]} de ${year}`;
}

// 850 -> '$850.00 MXN'
export function formatMoney(amount: number): string {
  const text = new Intl.NumberFormat('es-MX', { style: 'currency', currency: 'MXN' }).format(amount);
  return `${text} MXN`;
}
```

Para un día de calendario sin hora (`'2026-12-10'`, como en el selector de días de la tarea 2), llama a `formatDate('2026-12-10T12:00:00-06:00')`.

### 4.3 `app/web/src/agendar/state.ts`

```ts
// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// The page state: one typed object and the functions that change it.
import type { Specialty } from '../../../shared/contract.js';

export interface BookingState {
  status: 'loading' | 'ready' | 'failed';
  specialties: Specialty[];
  specialtyId: number | undefined;
  specialtyError: string | undefined;
}

export const state: BookingState = {
  status: 'loading',
  specialties: [],
  specialtyId: undefined,
  specialtyError: undefined,
};

export function selectSpecialty(id: number): void {
  state.specialtyId = id;
  state.specialtyError = undefined;
}

// Returns false and stores the error text when nothing is chosen.
export function requireSpecialty(): boolean {
  if (state.specialtyId !== undefined) return true;
  state.specialtyError = 'Elija una especialidad para continuar.';
  return false;
}
```

### 4.4 `app/web/src/agendar/components/specialty-list.ts`

```ts
// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// Radio rows for choosing a specialty.
import type { Specialty } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';

export interface SpecialtyListProps {
  specialties: Specialty[];
  selectedId: number | undefined;
  error: string | undefined;
  onSelect: (id: number) => void;
}

const ERROR_ID = 'specialty-error';
const ROW_CLASS =
  'relative flex cursor-pointer items-center justify-between gap-4 border-b border-line-soft px-3 py-4 ' +
  'has-checked:bg-mint-bg has-focus-visible:outline-3 has-focus-visible:outline-mint';

function renderRow(item: Specialty, props: SpecialtyListProps): HTMLElement {
  const input = el('input', {
    class: 'sr-only',
    attrs: { type: 'radio', name: 'specialty', value: String(item.id) },
  });
  input.checked = item.id === props.selectedId;
  if (props.error) input.setAttribute('aria-describedby', ERROR_ID);
  input.addEventListener('change', () => props.onSelect(item.id));
  return el('label', { class: ROW_CLASS }, [
    input,
    el('span', { text: item.name }),
    el('span', { class: 'text-ink-soft', text: formatMoney(item.price) }),
  ]);
}

export function renderSpecialtyList(props: SpecialtyListProps): HTMLElement {
  const children: Node[] = [el('legend', { class: 'mb-2 text-lg font-medium', text: '¿Qué especialidad necesita?' })];
  if (props.error) {
    children.push(el('p', { class: 'mb-2 text-error', text: props.error, attrs: { id: ERROR_ID } }));
  }
  children.push(...props.specialties.map((item) => renderRow(item, props)));
  return el('fieldset', {}, children);
}
```

Qué muestra: un `fieldset` con `legend`; inputs radio nativos (ocultos a la vista con `sr-only`, pero alcanzables con teclado) dentro de filas `label` separadas por líneas de 1 px; la fila elegida con `bg-mint-bg` y el anillo de foco con `has-checked:` y `has-focus-visible:`; el texto de error enlazado con `aria-describedby`; `addEventListener`; sin `innerHTML`; precio con `formatMoney`.

### 4.5 `app/web/src/agendar/view.ts`

```ts
// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// Draws the page from the state; main.ts calls it again after every change.
import { el } from '../ui/dom.js';
import { renderSpecialtyList } from './components/specialty-list.js';
import { state } from './state.js';

export interface ViewActions {
  onSelect: (id: number) => void;
  onRetry: () => void;
  onContinue: () => void;
}

function button(text: string, onClick: () => void): HTMLButtonElement {
  const node = el('button', { class: 'mt-4 rounded-md bg-mint px-4 py-2 text-white', text, attrs: { type: 'button' } });
  node.addEventListener('click', onClick);
  return node;
}

function renderContent(actions: ViewActions): HTMLElement {
  switch (state.status) {
    case 'loading':
      return el('p', { text: 'Cargando...' });
    case 'failed':
      return el('div', {}, [
        el('p', { class: 'text-error', text: 'No se pudieron cargar las especialidades. Intente de nuevo.' }),
        button('Reintentar', actions.onRetry),
      ]);
    case 'ready':
      return el('div', {}, [
        renderSpecialtyList({
          specialties: state.specialties,
          selectedId: state.specialtyId,
          error: state.specialtyError,
          onSelect: actions.onSelect,
        }),
        button('Continuar a revisión', actions.onContinue),
      ]);
  }
}

export function render(main: HTMLElement, actions: ViewActions): void {
  main.replaceChildren(el('h1', { class: 'mb-6 text-2xl font-semibold', text: 'Agendar consulta' }), renderContent(actions));
}
```

### 4.6 `app/web/src/agendar/main.ts`

```ts
// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// Entry point: builds the page frame, loads the data and wires the actions.
import '../style.css';
import { api } from '../api.js';
import { getDemoPatientId } from '../shared/session.js';
import { el } from '../ui/dom.js';
import { renderHeader } from '../ui/layout.js';
import { requireSpecialty, selectSpecialty, state } from './state.js';
import { render } from './view.js';

const root = document.querySelector<HTMLElement>('#app');
if (!root) throw new Error('agendar.html has no #app element');

const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
const main = el('main', { class: 'mx-auto max-w-3xl px-4 py-8' });
renderHeader(root);
root.append(live, main);

function update(): void {
  render(main, { onSelect, onRetry: load, onContinue });
}

function onSelect(id: number): void {
  selectSpecialty(id);
  update();
}

function onContinue(): void {
  const ok = requireSpecialty();
  update();
  if (!ok) main.querySelector<HTMLElement>('[aria-describedby]')?.focus();
}

function load(): void {
  state.status = 'loading';
  update();
  api
    .specialties(getDemoPatientId())
    .then((list) => {
      state.specialties = list;
      state.status = list.length > 0 ? 'ready' : 'failed';
    })
    .catch(() => {
      state.status = 'failed';
    })
    .finally(() => {
      live.textContent = state.status === 'ready' ? 'Especialidades cargadas.' : 'No se pudieron cargar las especialidades.';
      update();
    });
}

load();
```

El elemento `aria-live` se crea una sola vez aquí y solo cambia su texto. `onContinue` muestra cómo "Continuar" sigue habilitado: guarda el error, vuelve a dibujar y pasa el foco al primer campo enlazado con el error (regla 9).

### 4.7 `app/web/src/agendar/errors.ts`

```ts
// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// Panel title for each server error; Record<ErrorCode, string> makes the compiler require every code.
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';

const ERROR_TITLES: Record<ErrorCode, string> = {
  SLOT_TAKEN: 'Ese horario ya no está disponible.',
  PENDING_WITH_SAME_DOCTOR: 'No se pudo agendar esta cita.',
  OUTSIDE_DOCTOR_SCHEDULE: 'Ese horario está fuera del horario del médico.',
  TOO_SOON_48H: 'La cita debe agendarse con al menos 48 horas de anticipación.',
  TOO_FAR_3_MONTHS: 'La cita no puede agendarse con más de 3 meses de anticipación.',
  AGE_SPECIALTY_MISMATCH: 'Esta especialidad no corresponde a la edad de la persona.',
  DOCTOR_OR_SPECIALTY_INACTIVE: 'El médico o la especialidad ya no está disponible.',
  PATIENT_INACTIVE: 'Esta cuenta está inactiva y no puede agendar citas.',
  VALIDATION_ERROR: 'Faltan datos o no son válidos.',
  INTERNAL_ERROR: 'No se pudo agendar la cita. Intente de nuevo.',
};

// api.ts turns network failures into INTERNAL_ERROR; anything else unexpected is shown the same way.
export function errorCode(error: unknown): ErrorCode {
  return error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR';
}

export function errorTitle(code: ErrorCode): string {
  return ERROR_TITLES[code];
}
```

Úsalo en el paso 2 de la tarea 2: `catch (error)` → `errorCode(error)` → `errorTitle(code)` para el título en negritas, y el `message` del `ApiClientError` para el cuerpo (tarea 2, sección 5.5).

## 5. Definición de terminado (para cualquier PR del front)

Marca cada casilla en la descripción del PR. Corre los comandos desde la carpeta `app/`: en macOS en Terminal, en Windows en Git Bash (se instala con Git; en la carpeta `app`, clic derecho → "Open Git Bash here"), porque PowerShell no tiene `grep`. Cada `grep` no debe imprimir nada. Si una línea apunta a un archivo que no es tuyo (README, sección 5), no lo edites: avisa a su responsable.

- [ ] `npm run typecheck` pasa.
- [ ] `npm run build` pasa.
- [ ] Sin `innerHTML` ni APIs relacionadas:

```bash
grep -rnE "innerHTML|outerHTML|insertAdjacentHTML|document\.write" web/src
```

- [ ] Sin `any` ni escapes de tipos:

```bash
grep -rnE "([:<,|]| as) *any([^A-Za-z0-9_]|$)|as unknown as|@ts-ignore|@ts-expect-error|@ts-nocheck" web/src
```

- [ ] Sin `fetch` fuera de `api.ts`:

```bash
grep -rn "fetch(" web/src | grep -v "^web/src/api.ts:"
```

- [ ] Sin colores hexadecimales en TypeScript:

```bash
grep -rnE "#[0-9A-Fa-f]{6}" web/src --include="*.ts"
```

- [ ] Sin llamadas a `console`:

```bash
grep -rn "console\." web/src
```

- [ ] Los HTML son cascarones vacíos. El primer comando imprime cada línea que no forma parte del cascarón de la sección 3 (clases en el body, marcado extra, scripts en línea, `style=`, atributos `on*`); el segundo imprime cada página sin `<div id="app"></div>`:

```bash
grep -HnviE '^[[:space:]]*(<!doctype html>|<html lang="es">|</html>|</?head>|</?body>|<meta charset="utf-8" ?/?>|<meta name="viewport" content="[^"]*" ?/?>|<title>[^<]*</title>|<div id="app"></div>|<script type="module" src="/src/[a-z-]+/main\.ts"></script>)?[[:space:]]*$' web/*.html
grep -L '<div id="app"></div>' web/*.html
```

- [ ] Sin código comentado ni código sin usar: lee tu propio diff (`git diff`) línea por línea.
- [ ] Sin dependencias nuevas: después de `git fetch origin`, `git diff origin/main -- package.json` no imprime nada.
- [ ] Probado a 320 px de ancho (sin desplazamiento horizontal) y solo con teclado (Tab, Shift+Tab, flechas, Espacio, Enter; el anillo de foco siempre se ve).
- [ ] Funcionan todos los estados: cargando, vacío, cada error, éxito.
- [ ] Capturas en el PR: una de escritorio y una a 320 px.
- [ ] La sección "AI use" del PR está llena y leíste todo el código.

## 6. Prompt para tu IA

Pégalo al inicio de cada chat con el chatbot, junto con esta guía, y después agrega tu tarea.

```text
Me ayudas a construir una página de una aplicación web. Sigue estas reglas sin excepciones. Si una regla impide lo que te pido, avísame en vez de romperla.

Stack: TypeScript estricto, Vite, clases utilitarias de Tailwind CSS v4. Sin React, Vue, Angular, Svelte, jQuery, Bootstrap, Alpine ni htmx. Sin paquetes npm nuevos. Sin scripts de CDN.

1. El archivo .html es un cascarón vacío, exactamente como en la sección 3 de front-quality.md: head con charset, viewport y título; <body> sin atributos y solo con <div id="app"></div> y <script type="module" src="/src/<página>/main.ts"></script>. Nada más de marcado, sin script en línea, sin style=, sin atributos on*.
2. Construye toda la interfaz en TypeScript dentro de app/web/src/<página>/: main.ts (arma el marco, carga datos, conecta acciones), state.ts (un objeto de estado tipado y las funciones que lo cambian), view.ts (render dibuja la página a partir del estado), components/ (un archivo por pieza; cada uno exporta una función que devuelve un HTMLElement). Sigue el ejemplo de la sección 4 de front-quality.md. Archivos de menos de 150 líneas, funciones pequeñas. La primera línea de cada .ts nuevo es su comentario de responsable.
3. Crea elementos con el() de ui/dom.ts (o document.createElement) y pon el texto con textContent. Nunca uses innerHTML, outerHTML, insertAdjacentHTML ni document.write.
4. Agrega eventos con addEventListener. Tras un cambio, actualiza el estado y llama otra vez a render. Sin variables globales salvo el estado del módulo.
5. Sin any, sin "as unknown as", sin @ts-ignore, sin @ts-expect-error, sin @ts-nocheck, sin "!" de no nulo. Importa los tipos de app/shared/contract.ts. Para ErrorCode usa un Record<ErrorCode, ...> o un switch con un case por código.
6. Obtén datos solo mediante api.ts. Nunca llames a fetch en otro lugar.
7. Estiliza solo con clases utilitarias de Tailwind y las clases del tema de style.css (text-ink, text-ink-soft, bg-mint, bg-mint-bg, border-line, border-line-soft, text-error, text-amber, y los demás colores del tema paper, ink-off, mint-deep, hover, band, off-bg, line-mid, error-bg, error-line, info, info-bg, info-line, doc, ok-bg, ok-ink, ok-rule, warn-bg, warn-rule y slot, y la escala tipográfica de text-xs a text-4xl, incluido text-md). Reutiliza las constantes de clases de ui/look-frame.ts, ui/look-form.ts, ui/look-list.ts y ui/notice.ts, y los íconos solo de ui/icon.ts. Excepciones del dueño (2026-12-09), donde el lienzo las muestra: la franja del inicio en bg-mint-bg, listas verdes con los colores ok-* y cajas de aviso con warn-bg, warn-rule y text-amber, y las pantallas de acceso C01–C05 en la tarjeta blanca sobre la franja con grano y bloques (ui/access-backdrop.ts). Sin archivos CSS. Sin clases dark:. Sin colores hexadecimales en TypeScript. Clínica blanca: sin tarjetas, sombras, degradados, emoji ni etiquetas en mayúsculas.
8. Da formato solo con ui/format.ts: formatTime (9:00 a. m.), formatMoney ($850.00 MXN), formatDate (Jueves 5 de noviembre de 2026), formatBirthDate. Nunca llames a getHours(), toLocaleString() ni algo parecido sobre un Date.
9. Accesibilidad: todo campo tiene label; los grupos de opciones usan fieldset + legend con inputs radio nativos con aspecto de filas o mosaicos; las acciones son <button type="button">; los enlaces son <a>; los errores se enlazan con aria-describedby y el foco pasa al primer error; los mensajes de estado van en un solo elemento aria-live creado una vez en main.ts; el anillo de foco es visible.
10. Identificadores y comentarios en inglés; textos de interfaz en español. Sin console.log, sin código comentado, sin código sin usar.
11. Si te pego HTML o CSS de un canvas de diseño, no lo copies: úsalo solo como referencia visual y reconstrúyelo con los componentes de arriba.
12. Maneja los estados cargando, vacío, error (cada ErrorCode con el mensaje en español que llega de la API) y éxito.

Antes de responder, revisa tu propio código contra estas 12 reglas y corrige cualquier violación. Después entrégame los archivos completos con su ruta, no fragmentos.
```
