// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// Draws «Registro del día» from the state.
import { button, field, heading, message } from '../recepcion-comun/controls.js';
import { el } from '../ui/dom.js';
import { formatDate } from '../ui/format.js';
import { registryRow } from './components/registry-row.js';
import { state } from './state.js';

export interface ViewActions {
  onDate: (value: string) => void;
  onSearch: () => void;
}

function results(a: ViewActions): HTMLElement {
  if (state.status === 'loading') return message('loading', 'Cargando el registro…');
  if (state.status === 'failed') return el('div', {}, [message('error', state.error), button('Reintentar', a.onSearch)]);
  if (!state.items.length) return message('empty', 'No hay consultas ni servicios ese día.');
  return el('div', {}, [
    el('h2', { class: 'text-xl font-semibold', text: formatDate(`${state.date}T12:00:00-06:00`) }),
    el('p', { class: 'mb-2 text-sm text-ink-soft', text: `${state.items.length} registros` }),
    el('ul', {}, state.items.map(registryRow)),
  ]);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const search = el('div', { class: 'mb-6 flex flex-wrap items-end gap-3' }, [
    el('div', { class: 'w-56' }, [field({ id: 'day', label: 'Día', type: 'date', value: state.date, onInput: a.onDate })]),
    button('Ver el día', a.onSearch, false),
  ]);
  main.replaceChildren(heading('Registro del día', 'Todas las consultas y los servicios de un día, con su llegada. Sin contenido clínico.'), search, results(a));
}
