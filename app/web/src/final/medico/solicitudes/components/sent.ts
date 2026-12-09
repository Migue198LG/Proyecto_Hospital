// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// «Mis solicitudes»: the doctor's requests, filtered by state, each with a link to its own page (the list highlights nothing). xd
import { el } from '../../../../ui/dom.js';
import { emptyLine } from '../../../../ui/list-row.js';
import { FILTER_FIELD, FILTER_INPUT, FILTERS as FILTER_BAR, COUNT, ROWS, SECTION, SECTION_HELP, SECTION_TITLE } from '../../../../ui/look-list.js';
import { LABEL } from '../../../../ui/look-form.js';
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

// The empty line plus the canvas explanation: what the list holds, or how to see the requests another state hides. xd
function empty(hidden: boolean): HTMLElement {
  const box = emptyLine(EMPTY[state.filter], 'file-text');
  const why = hidden ? 'Elija «Todas» en Estado para ver sus otras solicitudes.' : 'Aquí aparecen las solicitudes que envía a recepción y su respuesta: pendiente, aprobada o rechazada.';
  box.append(el('p', { class: 'text-base text-ink-soft', text: why }));
  return box;
}

function filterSelect(onSelect: (filter: RequestFilter) => void): HTMLElement {
  const select = el('select', { class: `${FILTER_INPUT} cursor-pointer`, attrs: { id: 'filtro-estado' } });
  for (const [value, text] of FILTERS) select.append(el('option', { text, attrs: { value } }));
  select.value = state.filter;
  select.addEventListener('change', () => {
    const chosen = FILTERS.find(([value]) => value === select.value);
    if (chosen) onSelect(chosen[0]);
  });
  return el('div', { class: FILTER_BAR }, [
    el('div', { class: `${FILTER_FIELD} max-w-70` }, [el('label', { class: LABEL, text: 'Estado', attrs: { for: 'filtro-estado' } }), select]),
  ]);
}

const plural = (n: number): string => (n === 1 ? '1 solicitud' : `${n} solicitudes`);

export function renderSent(onSelect: (filter: RequestFilter) => void): HTMLElement {
  const total = requests().length;
  const shown = requests().filter(matches);
  const list = shown.length
    ? el('ul', { class: ROWS }, shown.map((r) => requestRow(r, `${doctorPage('solicitud')}?cita=${encodeURIComponent(r.folio)}&dia=${encodeURIComponent(dayKeyOf(r.startAt))}`)))
    : empty(total > 0);
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'solicitudes-enviadas' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Mis solicitudes', attrs: { id: 'solicitudes-enviadas', tabindex: '-1' } }),
    el('p', { class: SECTION_HELP, text: 'La respuesta de recepción a cada solicitud: pendiente, aprobada o rechazada.' }),
    filterSelect(onSelect),
    ...(total > 0 ? [el('p', { class: COUNT, text: state.filter === 'all' ? plural(total) : `${shown.length} de ${plural(total)}` })] : []),
    list,
  ]);
}
