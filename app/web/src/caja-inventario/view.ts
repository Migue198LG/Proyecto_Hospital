// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// Draws «Existencias»: a filter by name and the medication list.
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { EMPTY, EMPTY_LINE, FILTER_FIELD, FILTERS, ROWS } from '../ui/look-list.js';
import { medRow } from './components/med-row.js';
import { state, visible } from './state.js';

export interface ViewActions {
  onFilter: (value: string) => void;
  onRetry: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Existencias', 'Medicamentos activos en su unidad de venta. Los cambios de precio y de existencia los hace administración.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando existencias…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.error), button('Reintentar', a.onRetry)); return; }
  const list = visible();
  main.replaceChildren(intro,
    el('div', { class: FILTERS }, [el('div', { class: FILTER_FIELD }, [field({ id: 'filter', label: 'Buscar medicamento', value: state.filter, onInput: a.onFilter })])]),
    list.length ? el('ul', { class: `${ROWS} max-w-225` }, list.map(medRow))
      : el('div', { class: EMPTY }, [el('p', { class: EMPTY_LINE, text: state.medications.length ? 'Ningún medicamento coincide.' : 'No hay medicamentos activos.' })])); // Empty line; becomes emptyLine() from ui/ when it exists xd
}
