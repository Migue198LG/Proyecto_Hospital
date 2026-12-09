// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// The log to read and its filters: a period (both days included) and the appointment folio or the service number.
import { field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ACTION_PRIMARY_SM } from '../../ui/look-form.js';
import { FILTER_FIELD, FILTERS } from '../../ui/look-list.js';
import { state, type LogKind } from '../state.js';

export interface FilterActions {
  onKind: (kind: LogKind) => void;
  onSearch: () => void;
}

export function filters(a: FilterActions): HTMLElement {
  const kinds: [LogKind, string][] = [['status', 'Estados de citas'], ['history', 'Historial de consultas'], ['catalog', 'Cambios del catálogo de servicios']];
  const extra = state.kind === 'catalog'
    ? field({ id: 'service', label: 'Número de servicio', type: 'number', hint: 'Opcional.', value: state.serviceId, error: state.errors.serviceId, onInput: (v) => { state.serviceId = v; } })
    : field({ id: 'folio', label: 'Folio de la cita', hint: 'Opcional.', value: state.folio, onInput: (v) => { state.folio = v; } });
  const form = el('form', { class: 'flex flex-col gap-6', attrs: { novalidate: '' } }, [
    radios<LogKind>({ name: 'kind', legend: 'Bitácora', options: kinds, selected: state.kind, onSelect: a.onKind }),
    el('div', { class: FILTERS }, [
      el('div', { class: FILTER_FIELD }, [field({ id: 'from', label: 'Desde', type: 'date', value: state.from, onInput: (v) => { state.from = v; } })]),
      el('div', { class: FILTER_FIELD }, [field({ id: 'to', label: 'Hasta', type: 'date', value: state.to, error: state.errors.to, onInput: (v) => { state.to = v; } })]),
      el('div', { class: FILTER_FIELD }, [extra]),
    ]),
    el('div', {}, [el('button', { class: ACTION_PRIMARY_SM, text: 'Consultar', attrs: { type: 'submit' } })]),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  return el('section', { class: 'max-w-205' }, [form]);
}
