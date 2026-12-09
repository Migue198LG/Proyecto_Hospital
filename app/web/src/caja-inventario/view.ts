// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// Draws «Existencias»: a filter by name, then the medication list with its title and count. xd
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { FILTER_FIELD_GROW } from '../caja-comun/look.js';
import { emptyLine } from '../ui/list-row.js';
import { COUNT, FILTERS, SECTION_TITLE } from '../ui/look-list.js';
import { medTable } from './components/med-table.js';
import { state, visible } from './state.js';

export interface ViewActions {
  onFilter: (value: string) => void;
  onRetry: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Existencias', 'Medicamentos activos en su unidad de venta. Los cambios de precio y de existencia los hace administración.', 'staff');
  intro.querySelector('h1')?.setAttribute('id', 'page-title');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando existencias…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.error), button('Reintentar', a.onRetry)); return; }
  const list = visible();
  const search = el('form', { class: FILTERS, attrs: { novalidate: '' } }, [el('div', { class: FILTER_FIELD_GROW }, [
    field({ id: 'filter', label: 'Buscar medicamento', value: state.filter, onInput: a.onFilter, action: { text: 'Buscar', type: 'submit' } })])]);
  // The list already filters while typing; «Buscar» only keeps Enter from reloading the page xd
  search.addEventListener('submit', (e) => e.preventDefault());
  // The list title and its count (canvas K06 h2 and .count) xd
  const head = el('div', { class: 'flex flex-wrap items-baseline gap-x-4 gap-y-1 pt-2' }, [
    el('h2', { class: SECTION_TITLE, text: 'Medicamentos' }),
    el('p', { class: COUNT, text: list.length === 1 ? '1 medicamento' : `${list.length} medicamentos` }),
  ]);
  main.replaceChildren(intro, search, head, list.length ? medTable(list)
    : emptyLine(state.medications.length ? 'Ningún medicamento coincide.' : 'No hay medicamentos activos.', state.medications.length ? 'search' : undefined));
}
