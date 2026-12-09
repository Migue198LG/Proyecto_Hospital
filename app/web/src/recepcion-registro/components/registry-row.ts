// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// One consultation or service of the day with its administrative state; never clinical content.
import type { ArrivalRegistryItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatTime } from '../../ui/format.js';
import { listRow } from '../../ui/list-row.js';
import { LINK_ROW } from '../../ui/look-form.js';
import { ROW_META, statusChip } from '../../ui/look-list.js';

const WINDOW: Record<ArrivalRegistryItem['windowState'], string> = {
  arrived: 'Llegada registrada',
  before: 'Aún no abre el registro de llegada',
  open: 'Registro de llegada abierto',
  closed: 'Registro de llegada cerrado',
  not_applicable: '',
};

export function registryRow(x: ArrivalRegistryItem): HTMLElement {
  const what = x.kind === 'consultation' ? `Consulta ${x.folio}${x.doctor ? `: ${x.doctor}` : ''}` : `Servicio ${x.folio}${x.service ? `: ${x.service}` : ''}`;
  const lines = [what, `${formatTime(x.startAt)} a ${formatTime(x.endAt)}${x.place ? `, ${x.place}` : ''}`];
  if (x.isMinor) lines.push(`Menor. Tutora o tutor: ${x.guardianName ?? 'sin registrar'}`);
  if (x.technician) lines.push(`Técnico: ${x.technician}`);
  if (x.isFree) lines.push('Sin costo');
  const status = x.arrivedAt ? `${x.status}. Llegó ${formatTime(x.arrivedAt)}` : x.status;
  const chip = statusChip(status, x.arrivedAt ? 'done' : 'normal');
  // The longest chip text, «Atención incompleta. Llegó 12:30 p. m.», must wrap at 320 px xd
  chip.classList.replace('whitespace-nowrap', 'whitespace-normal');
  const side: Node[] = [chip];
  if (WINDOW[x.windowState]) side.push(el('p', { class: ROW_META, text: WINDOW[x.windowState] }));
  // While the check-in window is open, the row leads to «Llegadas de hoy» with the form already open (D-55; D-128) xd
  if (x.kind === 'consultation' && x.windowState === 'open' && !x.arrivedAt && (x.paid || x.isFree)) {
    side.push(el('a', { class: LINK_ROW, text: 'Registrar llegada',
      attrs: { href: `/recepcion-llegadas.html?cita=${encodeURIComponent(x.itemId)}`, 'aria-label': `Registrar llegada de ${x.patient}, cita ${x.folio}` } }));
  }
  // The end column stacks its parts and aligns them to the right from 521 px xd
  return listRow(x.patient, lines, [el('div', { class: 'flex flex-col items-start gap-1 @min-[521px]:items-end' }, side)]);
}
