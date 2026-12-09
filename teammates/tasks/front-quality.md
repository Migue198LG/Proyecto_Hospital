# Front-end quality guide (read before writing any UI)

This guide is for everyone who builds a page of the web app, with or without an AI chatbot. It applies to tasks 2 and 3 and to any later front-end change. Owner's rule: the HTML files are bare shells and the whole UI is built in TypeScript modules, clean and typed. No sloppy code.

Terminology and owners match [README.md](README.md), [task 2](task-2-front-booking.md) and [task 3](task-3-front-receipt-appointments.md). If this guide and a task file disagree on code quality, this guide wins. If you are unsure, ask the project owner.

## 1. The 14 rules

Each rule has a one-line reason.

1. **Each `.html` page is only a shell.** `<head>` with charset, viewport and title; `<body>` with no attributes and only ONE root element `<div id="app"></div>` and ONE `<script type="module" src="/src/<page>/main.ts"></script>`. No other markup, no inline `<script>`, no `style=`, no `onclick=` or any other `on*` attribute. Reason: all behavior lives in typed code that the compiler checks.
2. **All UI is built in TypeScript modules** under `app/web/src/<page>/`: `main.ts` (entry: builds the page frame, loads data and wires the actions), `state.ts` (one typed state object and the functions that change it), `view.ts` (`render(...)` draws the page from the state), `components/` (one file per UI piece, each exporting a function that returns an `HTMLElement`). Shared pieces come from `app/web/src/ui/` (`dom.ts`, `format.ts`, `layout.ts`), owned by task 3. Reason: each file has one job, so it is easy to read and review.
3. **Safe DOM.** Create elements with the `el()` helper or `document.createElement` and set text with `textContent`. `innerHTML`, `outerHTML`, `insertAdjacentHTML` and `document.write` are forbidden. Reason: API data inside HTML strings is an XSS risk, and strings bypass the types.
4. **Events with `addEventListener`, inside TypeScript.** After each change, update the state and call `render` again. No global variables except the module state. Reason: one source of truth, no hidden values.
5. **TypeScript strict.** No `any`, no `as unknown as`, no `@ts-ignore`, no `@ts-expect-error`, no `@ts-nocheck`, no non-null `!`. Import request and response types from `app/shared/contract.ts`. When the result depends on an `ErrorCode` (or any other union), use a `Record<ErrorCode, ...>` or a `switch` with one `case` per value, so the compiler complains when one is missing (example in 4.7). Reason: the compiler finds bugs before the browser does.
6. **Data only through `app/web/src/api.ts`** (task 4 owns it). `fetch` anywhere else is forbidden. Reason: one place handles errors and types.
7. **Styling with Tailwind utility classes** and the theme tokens that task 3 defines in `style.css` (`@theme`): `text-ink`, `text-ink-soft`, `bg-mint`, `bg-mint-bg`, `border-line`, `border-line-soft`, `text-error`, `text-amber` (task 3, step 7), extended for the final front with the rest of the Clínica blanca palette: the colors `paper`, `ink-off`, `mint-deep`, `hover`, `band`, `off-bg`, `line-mid`, `error-bg`, `error-line`, `info`, `info-bg`, `info-line`, `doc`, `ok-bg`, `ok-ink`, `ok-rule`, `warn-bg`, `warn-rule` and `slot` (with any color utility, such as `bg-paper` or `border-line-mid`) and the type scale `text-xs` to `text-4xl`, including `text-md`. Reuse the shared class constants of `ui/look-frame.ts`, `ui/look-form.ts`, `ui/look-list.ts` and `ui/notice.ts` instead of copying class strings. Amber is only text; mint is only for actions, the selection and the current place. Owner exceptions (2026-12-09), where the canvas shows them: the band of the public home page is `bg-mint-bg`; a positive list may use `ok-bg`, `ok-ink` and `ok-rule` (the only green); a warning box may use `warn-bg` with `warn-rule` and `text-amber`; icons come only from `ui/icon.ts`, never as local SVG; and the access pages C01–C05 use the white card on the band with paper grain and appointment blocks (`bg-slot`), as the canvas, through `ui/access-backdrop.ts`. The app is light only (the owner discarded dark mode on 2026-12-09): no `dark:` classes. No custom CSS files and no hex colors in TypeScript: use the token classes from the start, and they take effect as soon as task 3's PR 1 is merged. Follow the Clínica blanca rules already written in the task files. Reason: one look for the whole app.
8. **Formatting only through `ui/format.ts`** (section 4.2): `formatTime` (`9:00 a. m.`), `formatMoney` (`$850.00 MXN`), `formatDate` (`Jueves 5 de noviembre de 2026`) and `formatBirthDate` (`15 de mayo de 1990`), always in hospital time (`America/Mexico_City`). Never `getHours()`, `toLocaleString()` or similar on a `Date` anywhere else. Reason: the same value must look the same on every screen and on every laptop.
9. **Accessibility.**
   - Every input has a `<label>`.
   - Choice groups use `<fieldset>` + `<legend>` with native radio inputs styled as rows or tiles (the keyboard works for free).
   - Actions are `<button type="button">`; navigation is `<a>`.
   - Error text is linked with `aria-describedby` and focus moves to the first error.
   - Status messages go in an `aria-live="polite"` element that `main.ts` creates once and keeps on the page; change only its `textContent` (an element that is inserted already filled is often not announced).
   - The focus ring is visible.

   Reason: people use keyboards and screen readers, and the course will check it.
10. **Size and naming.** Files under about 150 lines, small functions, English identifiers and comments, Spanish UI text. The first line of every new `.ts` file is its owner comment, as in section 4. No `console.log`, no commented-out code, no unused code. Reason: short files are reviewed properly.
11. **Never paste the canvas HTML or CSS.** The Claude Design canvas is a visual reference only. Rebuild it with Tailwind and the components above. Reason: pasted markup breaks rules 1 to 9.
12. **No new npm dependencies, no frameworks** (React, Vue, Angular, Svelte, jQuery, Bootstrap, Alpine, htmx), **no CDN scripts.** Reason: D-85 fixes the stack.
13. **Handle every state:** loading, empty, error (each `ErrorCode` with the Spanish message that comes from the API) and success. Reason: the demo must never show a blank screen.
14. **Before any PR:** everything in section 5 (Definition of done) is ticked. Reason: a broken PR costs the whole team time.

Shared header (task 3 writes it, every page uses it): `ui/layout.ts` exports `renderHeader(root: HTMLElement): void`, which builds the header with `el()` and appends it to `root`. Each `main.ts` calls it once, before appending its `<main>` (section 4.6). The current `layout.ts` still uses `innerHTML`, `#app-header` and takes no argument: do not copy that pattern. Until task 3's PR 1 is merged, task 2 leaves out the `renderHeader` import and call (the old signature does not compile with `root`).

## 2. Folder layout

```text
app/web/
├── agendar.html              shell only (rule 1)
└── src/
    ├── agendar/
    │   ├── main.ts           entry: finds #app, mounts header and <main>, loads data
    │   ├── state.ts          typed state + functions that change it
    │   ├── view.ts           render(...): draws the page from the state
    │   ├── errors.ts         title of each ErrorCode (section 4.7)
    │   └── components/
    │       ├── specialty-list.ts   one UI piece, returns an HTMLElement
    │       └── ...                 doctor-list.ts, day-picker.ts, ...
    ├── ui/                   shared, owned by task 3
    │   ├── dom.ts            el() helper
    │   ├── format.ts         time, money, dates
    │   └── layout.ts         header and navigation: renderHeader(root)
    ├── api.ts                the only place that calls fetch (task 4)
    ├── shared/session.ts     demo patient and last booking (task 3)
    └── style.css             Tailwind theme (task 3)
```

Each page folder follows the same shape: `comprobante/`, `mis-citas/`, `inicio/`. Work only inside the folder you own. If you need a change in `ui/`, `shared/`, `style.css` or `api.ts`, ask its owner or open a PR they review.

## 3. HTML shell (exact)

Copy it, change only `<title>` and the script path:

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

`<body>` has no classes: `style.css` (task 3, step 7) already sets the white background, the ink text color, the font and its size. The header and `<main>` are created in TypeScript inside `#app` (section 4.6).

## 4. Complete example

This code was compiled with the project's `tsconfig.json` (`npx tsc -p tsconfig.json --noEmit`) together with a `renderHeader(root)` like the one above. Use it as the pattern; the real screen has more questions and components. Files 4.1 and 4.2 are copied as they are by task 3 into `ui/`; files 4.3 to 4.7 show task 2's pattern, and task 3 follows the same shape in its folders.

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

For a calendar day without time (`'2026-12-10'`, as in task 2's day picker), call `formatDate('2026-12-10T12:00:00-06:00')`.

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

What it shows: a `fieldset` with a `legend`; native radio inputs (hidden visually with `sr-only`, still reachable by keyboard) inside `label` rows separated by 1 px lines; the selected row with `bg-mint-bg` and the focus ring with `has-checked:` and `has-focus-visible:`; the error text linked with `aria-describedby`; `addEventListener`; no `innerHTML`; price through `formatMoney`.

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

The `aria-live` element is created once here and only its text changes. `onContinue` shows how "Continuar" stays enabled: it stores the error, draws again and moves focus to the first input linked to the error (rule 9).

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

Use it in step 2 of task 2: `catch (error)` → `errorCode(error)` → `errorTitle(code)` for the bold title, and `error.message` from the `ApiClientError` for the body (task 2, section 5.5).

## 5. Definition of done (for any front PR)

Tick every box in the PR description. Run the commands from the `app/` folder: on macOS in Terminal, on Windows in Git Bash (installed with Git; in the `app` folder, right-click → "Open Git Bash here"), because PowerShell has no `grep`. Each `grep` must print nothing. If a line points to a file you do not own (README, section 5), do not edit it: tell its owner.

- [ ] `npm run typecheck` passes.
- [ ] `npm run build` passes.
- [ ] No `innerHTML` and related APIs:

```bash
grep -rnE "innerHTML|outerHTML|insertAdjacentHTML|document\.write" web/src
```

- [ ] No `any` or type escapes:

```bash
grep -rnE "([:<,|]| as) *any([^A-Za-z0-9_]|$)|as unknown as|@ts-ignore|@ts-expect-error|@ts-nocheck" web/src
```

- [ ] No `fetch` outside `api.ts`:

```bash
grep -rn "fetch(" web/src | grep -v "^web/src/api.ts:"
```

- [ ] No hex colors in TypeScript:

```bash
grep -rnE "#[0-9A-Fa-f]{6}" web/src --include="*.ts"
```

- [ ] No `console` calls:

```bash
grep -rn "console\." web/src
```

- [ ] The HTML files are bare shells. The first command prints every line that is not part of the shell in section 3 (body classes, extra markup, inline scripts, `style=`, `on*` attributes); the second prints every page without `<div id="app"></div>`:

```bash
grep -HnviE '^[[:space:]]*(<!doctype html>|<html lang="es">|</html>|</?head>|</?body>|<meta charset="utf-8" ?/?>|<meta name="viewport" content="[^"]*" ?/?>|<title>[^<]*</title>|<div id="app"></div>|<script type="module" src="/src/[a-z-]+/main\.ts"></script>)?[[:space:]]*$' web/*.html
grep -L '<div id="app"></div>' web/*.html
```

- [ ] No commented-out code and no unused code: read your own diff (`git diff`) line by line.
- [ ] No new dependency: after `git fetch origin`, `git diff origin/main -- package.json` prints nothing.
- [ ] Tested at 320 px width (no horizontal scroll) and with the keyboard only (Tab, Shift+Tab, arrows, Space, Enter; the focus ring is always visible).
- [ ] Every state works: loading, empty, each error, success.
- [ ] Screenshots in the PR: one desktop and one at 320 px.
- [ ] The "AI use" section of the PR is filled in and you read all the code.

## 6. Prompt for your AI

Paste this at the start of every chat with the chatbot, together with this guide, then add your task.

```text
You are helping me build a page of a web app. Follow these rules without exceptions. If a rule blocks what I ask, tell me instead of breaking it.

Stack: TypeScript strict, Vite, Tailwind CSS v4 utility classes. No React, Vue, Angular, Svelte, jQuery, Bootstrap, Alpine or htmx. No new npm packages. No CDN scripts.

1. The .html file is a bare shell, exactly as in section 3 of front-quality.md: head with charset, viewport and title; <body> with no attributes and only <div id="app"></div> and <script type="module" src="/src/<page>/main.ts"></script>. No other markup, no inline script, no style=, no on* attributes.
2. Build the whole UI in TypeScript under app/web/src/<page>/: main.ts (builds the frame, loads data, wires actions), state.ts (one typed state object and functions that change it), view.ts (render draws the page from the state), components/ (one file per piece; each exports a function that returns an HTMLElement). Follow the example in section 4 of front-quality.md. Files under 150 lines, small functions. The first line of each new .ts file is its owner comment.
3. Create elements with el() from ui/dom.ts (or document.createElement) and set text with textContent. Never use innerHTML, outerHTML, insertAdjacentHTML or document.write.
4. Add events with addEventListener. After a change, update the state and call render again. No global variables except the module state.
5. No any, no "as unknown as", no @ts-ignore, no @ts-expect-error, no @ts-nocheck, no non-null "!". Import types from app/shared/contract.ts. For ErrorCode use a Record<ErrorCode, ...> or a switch with one case per code.
6. Get data only through api.ts. Never call fetch anywhere else.
7. Style only with Tailwind utility classes and the theme classes of style.css (text-ink, text-ink-soft, bg-mint, bg-mint-bg, border-line, border-line-soft, text-error, text-amber, and the other theme colors paper, ink-off, mint-deep, hover, band, off-bg, line-mid, error-bg, error-line, info, info-bg, info-line, doc, ok-bg, ok-ink, ok-rule, warn-bg, warn-rule and slot, and the type scale text-xs to text-4xl, including text-md). Reuse the class constants of ui/look-frame.ts, ui/look-form.ts, ui/look-list.ts and ui/notice.ts, and icons only from ui/icon.ts. Owner exceptions (2026-12-09), where the canvas shows them: the home band in bg-mint-bg, green lists with the ok-* colors, warning boxes with warn-bg, warn-rule and text-amber, and the access pages C01–C05 in the white card on the band with grain and blocks (ui/access-backdrop.ts). No CSS files. No dark: classes. No hex colors in TypeScript. Clínica blanca: no cards, shadows, gradients, emoji or uppercase labels.
8. Format with ui/format.ts only: formatTime (9:00 a. m.), formatMoney ($850.00 MXN), formatDate (Jueves 5 de noviembre de 2026), formatBirthDate. Never call getHours(), toLocaleString() or similar on a Date.
9. Accessibility: every input has a label; choice groups use fieldset + legend with native radio inputs styled as rows or tiles; actions are <button type="button">; links are <a>; errors are linked with aria-describedby and focus moves to the first error; status messages go in one aria-live element created once in main.ts; the focus ring is visible.
10. Identifiers and comments in English; UI text in Spanish. No console.log, no commented-out code, no unused code.
11. If I paste HTML or CSS from a design canvas, do not copy it: use it only as a visual reference and rebuild it with the components above.
12. Handle loading, empty, error (every ErrorCode with the Spanish message from the API) and success states.

Before you answer, check your own code against these 12 rules and fix any violation. Then give me the complete files with their paths, not fragments.
```
