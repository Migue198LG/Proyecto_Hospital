// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// The search form of Consultas: text, state and (in «Anteriores») the first day to show. xd
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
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

const INPUT = 'min-h-11 w-full rounded-md border border-line px-3 py-2';

function labeled(id: string, label: string, control: HTMLElement): HTMLElement {
  return el('div', { class: 'flex min-w-0 flex-col gap-1 sm:w-56' }, [el('label', { class: 'font-medium', text: label, attrs: { for: id } }), control]);
}

function stateSelect(current: StateKey | '', keys: StateKey[]): HTMLSelectElement {
  const select = el('select', { class: INPUT, attrs: { id: 'f-estado' } });
  select.append(el('option', { text: 'Todos', attrs: { value: '' } }));
  for (const key of keys) select.append(el('option', { text: STATE_INFO[key].text, attrs: { value: key } }));
  select.value = current;
  return select;
}

/** The form; applying reads the three controls at once. xd */
export function renderFilters(p: FilterProps): HTMLElement {
  const text = el('input', { class: INPUT, attrs: { id: 'f-texto', type: 'search', autocomplete: 'off' } });
  text.value = p.filters.text;
  const select = stateSelect(p.filters.state, p.states);
  const since = el('input', { class: INPUT, attrs: { id: 'f-desde', type: 'date', min: p.range[0], max: p.range[1] } });
  since.value = p.filters.since;
  const fields = [labeled('f-texto', 'Buscar paciente o folio', text), labeled('f-estado', 'Estado', select)];
  if (p.showSince) fields.push(labeled('f-desde', 'Desde', since));
  const buttons: HTMLElement[] = [el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Buscar', attrs: { type: 'submit' } })];
  if (p.canClear) buttons.push(button('Quitar filtros', p.onClear, false));
  const form = el('form', { class: 'mb-4 flex flex-wrap items-end gap-3', attrs: { role: 'search' } }, [...fields, ...buttons]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    const chosen = isStateKey(select.value) ? select.value : '';
    p.onApply({ text: text.value.trim().toLowerCase(), state: chosen, since: p.showSince ? since.value : p.filters.since });
  });
  return form;
}

/** «Se muestran los últimos 30 días, desde el …»: what the Anteriores window covers. xd */
export const windowHelp = (days: number, from: string): string => `Se muestran las consultas de los últimos ${days} días, desde el ${keyDateInSentence(from)}.`;
