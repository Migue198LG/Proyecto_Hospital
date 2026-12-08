// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// «Enviadas»: the doctor's requests, filtered by state, each with a link to its own page (the list highlights nothing). xd
import { el } from '../../../../ui/dom.js';
import { dayKeyOf } from '../../comun/fechas.js';
import { requestRow } from '../../comun/filas.js';
import { requests } from '../../comun/solicitudes.js';
import { doctorPage } from '../../comun/reglas.js';
import { FILTERS, matches, state, type RequestFilter } from '../state.js';

const EMPTY: Record<RequestFilter, string> = {
  all: 'No ha enviado solicitudes.',
  pending: 'No tiene solicitudes pendientes.',
  approved: 'No tiene solicitudes aprobadas.',
  rejected: 'No tiene solicitudes rechazadas.',
};

function filterSelect(onSelect: (filter: RequestFilter) => void): HTMLElement {
  const select = el('select', { class: 'min-h-11 w-full rounded-md border border-line px-3 py-2 sm:w-56', attrs: { id: 'filtro-estado' } });
  for (const [value, text] of FILTERS) select.append(el('option', { text, attrs: { value } }));
  select.value = state.filter;
  select.addEventListener('change', () => {
    const chosen = FILTERS.find(([value]) => value === select.value);
    if (chosen) onSelect(chosen[0]);
  });
  return el('div', { class: 'mb-3 flex flex-col gap-1' }, [el('label', { class: 'font-medium', text: 'Estado', attrs: { for: 'filtro-estado' } }), select]);
}

export function renderSent(onSelect: (filter: RequestFilter) => void): HTMLElement {
  const shown = requests().filter(matches);
  const list = shown.length
    ? el('ul', {}, shown.map((r) => requestRow(r, `${doctorPage('solicitud')}?cita=${encodeURIComponent(r.folio)}&dia=${encodeURIComponent(dayKeyOf(r.startAt))}`)))
    : el('p', { class: 'py-3 text-ink-soft', text: EMPTY[state.filter] });
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': 'solicitudes-enviadas' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Enviadas', attrs: { id: 'solicitudes-enviadas' } }),
    filterSelect(onSelect),
    list,
  ]);
}
