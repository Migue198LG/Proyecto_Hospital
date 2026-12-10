// Owner: team front-paciente (UI-P11). Other teams change this file only through a reviewed PR.
// Filters of «Servicios»: person, state and a range of days.
import type { SessionPatient } from '../../../../shared/contract.js';
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { FILTERS, FILTER_FIELD } from '../../ui/look-list.js';
import { select } from '../../ui/select.js';
import { rangeWrong, state, STATE_TEXT, type Filters } from '../state.js';

export function filters(people: SessionPatient[], onFilter: (key: keyof Filters, value: string) => void): HTMLElement {
  const f = state.filters;
  const wrong = rangeWrong() ? 'La fecha «Desde» es posterior a la fecha «Hasta». Corrija una de las dos.' : undefined;
  const parts: HTMLElement[] = [];
  if (people.length > 1) {
    parts.push(select({ id: 'f-person', label: 'Persona', value: f.person, options: [['todas', 'Todas las personas'], ...people.map((p): [string, string] => [String(p.patientId), p.name])], onChange: (v) => onFilter('person', v) }));
  }
  const states = [...new Set(Object.values(STATE_TEXT))];
  parts.push(
    select({ id: 'f-state', label: 'Realización', value: f.state, options: [['todos', 'Todas'], ...states.map((s): [string, string] => [s, s])], onChange: (v) => onFilter('state', v) }),
    field({ id: 'f-from', label: 'Desde', type: 'date', value: f.from, error: wrong, onInput: (v) => onFilter('from', v) }),
    field({ id: 'f-to', label: 'Hasta', type: 'date', value: f.to, onInput: (v) => onFilter('to', v) }),
  );
  const cells = parts.map((control) => el('div', { class: FILTER_FIELD }, [control]));
  return el('div', { class: FILTERS, attrs: { role: 'search', 'aria-label': 'Filtrar servicios' } }, cells);
}
