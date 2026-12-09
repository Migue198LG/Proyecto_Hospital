// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Filters of «Citas»: person, status and a range of days.
import type { SessionPatient } from '../../../../shared/contract.js';
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { FILTER_FIELD, FILTERS } from '../../ui/look-list.js';
import { select } from '../../ui/select.js';
import { STATUS } from '../../paciente-comun/records.js';
import { rangeWrong, state, type Filters } from '../state.js';

export function filters(people: SessionPatient[], onFilter: (key: keyof Filters, value: string) => void): HTMLElement {
  const f = state.filters;
  const wrong = rangeWrong() ? 'La fecha «Desde» es posterior a la fecha «Hasta». Corrija una de las dos.' : undefined;
  const parts: HTMLElement[] = [];
  if (people.length > 1) {
    parts.push(select({ id: 'f-person', label: 'Persona', value: f.person, options: [['todas', 'Todas las personas'], ...people.map((p): [string, string] => [String(p.patientId), p.name])], onChange: (v) => onFilter('person', v) }));
  }
  parts.push(
    select({ id: 'f-status', label: 'Estado', value: f.status, options: [['todos', 'Todos los estados'], ...Object.values(STATUS).map((s): [string, string] => [s, s])], onChange: (v) => onFilter('status', v) }),
    field({ id: 'f-from', label: 'Desde', type: 'date', value: f.from, error: wrong, onInput: (v) => onFilter('from', v) }),
    field({ id: 'f-to', label: 'Hasta', type: 'date', value: f.to, onInput: (v) => onFilter('to', v) }),
  );
  return el('div', { class: FILTERS, attrs: { role: 'search', 'aria-label': 'Filtrar mis citas' } }, parts.map((c) => el('div', { class: FILTER_FIELD }, [c])));
}
