// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// «Pedir la cancelación de una cita»: paid appointments still to come without a request, each with a link to the request form. xd
import { el } from '../../../../ui/dom.js';
import { formatDate } from '../../../../ui/format.js';
import { LINK_ROW } from '../../../../ui/look-form.js';
import { appointments } from '../../comun/citas.js';
import { AHEAD_DAYS } from '../../comun/constantes.js';
import { timeRange } from '../../comun/fechas.js';
import { link } from '../../comun/piezas.js';
import { apptHref, cancellable } from '../../comun/reglas.js';
import { requestOf } from '../../comun/solicitudes.js';

// Stacked on narrow screens, a link would otherwise stretch to the full row width. xd
const selfStart = (a: HTMLAnchorElement): HTMLAnchorElement => {
  a.classList.add('self-start');
  return a;
};

export function renderCandidates(): HTMLElement {
  const open = appointments().filter((a) => cancellable(a) && !requestOf(a.folio));
  const rows = open.map((a) =>
    el('li', { class: 'flex flex-col gap-3 border-b border-line-soft py-3 sm:flex-row sm:items-start sm:justify-between' }, [
      el('div', { class: 'min-w-0 flex-1' }, [
        el('p', { class: 'font-medium', text: formatDate(a.start) }),
        el('p', { class: 'text-sm text-ink-soft', text: timeRange(a.start, a.end) }),
        el('p', { class: 'text-sm text-ink-soft', text: `${a.patient}, folio ${a.folio}` }),
      ]),
      selfStart(link('Pedir cancelación', apptHref('solicitud', a), LINK_ROW)),
    ]));
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': 'solicitudes-nueva' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Pedir la cancelación de una cita', attrs: { id: 'solicitudes-nueva' } }),
    el('p', { class: 'text-ink-soft', text: `Citas pagadas de los próximos ${AHEAD_DAYS} días.` }),
    rows.length ? el('ul', {}, rows) : el('p', { class: 'py-3 text-ink-soft', text: 'No tiene citas pagadas por venir sin solicitud.' }),
  ]);
}
