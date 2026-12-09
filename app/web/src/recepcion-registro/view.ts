// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// Draws «Registro del día» from the state.
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate } from '../ui/format.js';
import { FILTER_FIELD, FILTERS, ROWS, SECTION } from '../ui/look-list.js';
import { registryRow } from './components/registry-row.js';
import { state } from './state.js';

export interface ViewActions {
  onDate: (value: string) => void;
  onSearch: () => void;
}

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

// Count line of 16 px; becomes COUNT from ui/ when it exists xd
const COUNT = 'text-base text-ink-soft';

function results(a: ViewActions): HTMLElement {
  if (state.status === 'loading') return message('loading', 'Cargando el registro…');
  if (state.status === 'failed') return el('div', { class: 'flex flex-col gap-3.5' }, [message('error', state.error), button('Reintentar', a.onSearch)]);
  if (!state.items.length) return message('empty', 'No hay consultas ni servicios ese día.');
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: formatDate(`${state.date}T12:00:00-06:00`) }),
    el('p', { class: COUNT, text: `${state.items.length} registros` }),
    el('ul', { class: ROWS }, state.items.map(registryRow)),
  ]);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const search = el('div', { class: FILTERS }, [
    el('div', { class: FILTER_FIELD }, [field({ id: 'day', label: 'Día', type: 'date', value: state.date, onInput: a.onDate })]),
    button('Ver el día', a.onSearch, false),
  ]);
  main.replaceChildren(heading('Registro del día', 'Todas las consultas y los servicios de un día, con su llegada. Sin contenido clínico.', 'staff'), search, results(a));
}
