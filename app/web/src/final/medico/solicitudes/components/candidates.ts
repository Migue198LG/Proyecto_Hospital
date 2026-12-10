// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// «Pedir la cancelación de una cita»: paid appointments still to come without a request, each with a button that opens the request dialog. xd
import { el } from '../../../../ui/dom.js';
import { formatDate } from '../../../../ui/format.js';
import { emptyLine, linkButton, listRow } from '../../../../ui/list-row.js';
import { ROWS, SECTION, SECTION_HELP, SECTION_TITLE } from '../../../../ui/look-list.js';
import { appointments, type Appt } from '../../comun/citas.js';
import { AHEAD_DAYS } from '../../comun/constantes.js';
import { timeRange } from '../../comun/fechas.js';
import { withPatient } from '../../comun/filas.js';
import { cancellable } from '../../comun/reglas.js';
import { requestOf } from '../../comun/solicitudes.js';

export function renderCandidates(onAsk: (a: Appt) => void): HTMLElement {
  const open = appointments().filter((a) => cancellable(a) && !requestOf(a.folio));
  const rows = open.map((a) =>
    listRow(formatDate(a.start), [timeRange(a.start, a.end), `${a.patient}, folio ${a.folio}`], [withPatient(linkButton('Pedir cancelación', () => onAsk(a)), a.patient)]));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'solicitudes-nueva' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Pedir la cancelación de una cita', attrs: { id: 'solicitudes-nueva' } }),
    el('p', { class: SECTION_HELP, text: `Citas pagadas de los próximos ${AHEAD_DAYS} días.` }),
    rows.length ? el('ul', { class: ROWS }, rows) : emptyLine('No tiene citas pagadas por venir sin solicitud.'),
  ]);
}
