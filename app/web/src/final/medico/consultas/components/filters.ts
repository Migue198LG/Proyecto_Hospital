// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// The search form of Consultas: text, state and (in «Anteriores») the first day to show. xd
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { LABEL, SEARCH, SEARCH_BTN } from '../../../../ui/look-form.js';
import { FILTERS, FILTER_FIELD, FILTER_INPUT } from '../../../../ui/look-list.js';
import { isStateKey, STATE_INFO, type StateKey } from '../../comun/estado.js';
import { keyDateInSentence } from '../../comun/fechas.js';
import type { Filters } from '../state.js';

export interface FilterProps {
  filters: Filters;
  /** The states offered in the current tab. xd */
  states: StateKey[];
  /** The earliest and latest day «Desde» accepts (the «Anteriores» window). xd */
  range: [string, string];
  showSince: boolean;
  canClear: boolean;
  onApply: (filters: Filters) => void;
  onClear: () => void;
}

// Wide search field of the canvas (.field.grow); no ui/ constant yet. xd
const FIELD_GROW = 'flex min-w-0 max-w-130 flex-[2_1_320px] flex-col gap-1.5';

function labeled(id: string, label: string, control: HTMLElement, cls = FILTER_FIELD): HTMLElement {
  return el('div', { class: cls }, [el('label', { class: LABEL, text: label, attrs: { for: id } }), control]);
}

function stateSelect(current: StateKey | '', keys: StateKey[]): HTMLSelectElement {
  const select = el('select', { class: `${FILTER_INPUT} cursor-pointer`, attrs: { id: 'f-estado' } });
  select.append(el('option', { text: 'Todos', attrs: { value: '' } }));
  for (const key of keys) select.append(el('option', { text: STATE_INFO[key].text, attrs: { value: key } }));
  select.value = current;
  return select;
}

/** The form; applying reads the three controls at once. xd */
export function renderFilters(p: FilterProps): HTMLElement {
  const text = el('input', { class: `${FILTER_INPUT} min-w-0 flex-auto`, attrs: { id: 'f-texto', type: 'search', autocomplete: 'off' } });
  text.value = p.filters.text;
  const select = stateSelect(p.filters.state, p.states);
  const since = el('input', { class: FILTER_INPUT, attrs: { id: 'f-desde', type: 'date', min: p.range[0], max: p.range[1] } });
  since.value = p.filters.since;
  const search = el('div', { class: SEARCH }, [text, el('button', { class: SEARCH_BTN, text: 'Buscar', attrs: { type: 'submit' } })]);
  const fields = [labeled('f-texto', 'Paciente o folio de cita', search, FIELD_GROW), labeled('f-estado', 'Estado', select)];
  if (p.showSince) fields.push(labeled('f-desde', 'Desde', since));
  const buttons: HTMLElement[] = [];
  if (p.canClear) buttons.push(button('Quitar filtros', p.onClear, false));
  const form = el('form', { class: FILTERS, attrs: { role: 'search', 'aria-label': 'Filtrar consultas' } }, [...fields, ...buttons]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    const chosen = isStateKey(select.value) ? select.value : '';
    p.onApply({ text: text.value.trim().toLowerCase(), state: chosen, since: p.showSince ? since.value : p.filters.since });
  });
  return form;
}

/** «Se muestran los últimos 30 días, desde el …»: what the Anteriores window covers. xd */
export const windowHelp = (days: number, from: string): string => `Se muestran las consultas de los últimos ${days} días, desde el ${keyDateInSentence(from)}.`;
