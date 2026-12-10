// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// One consultation or service of the day with its administrative state; never clinical content.
import type { ArrivalRegistryItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatTime } from '../../ui/format.js';
import { LINK_ROW } from '../../ui/look-form.js';
import { ROW_META, ROW_NAME, statusChip, type Tone } from '../../ui/look-list.js';

// The canvas row (.rows.arr): a 104 px start-time column, the name, and the end column; one column under 641 px xd
const ARR_ROW = 'grid grid-cols-1 items-start gap-x-5 gap-y-1.5 border-b border-line-soft py-3.5 @min-[641px]:grid-cols-[104px_minmax(0,1fr)_auto]';
const ARR_TIME = 'pt-0.5 pr-3 text-md font-semibold [overflow-wrap:anywhere]';
const ARR_END = 'flex flex-col items-start gap-1.5 @min-[641px]:max-w-105 @min-[641px]:items-end';
const ARR_EXTRA = 'text-sm text-ink-soft @min-[641px]:text-right';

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
  // statusCode '7' is No acudió (bad); an arrival is done xd
  const tone: Tone = x.statusCode === '7' ? 'bad' : x.arrivedAt ? 'done' : 'normal';
  const chip = statusChip(status, tone);
  // The longest chip text, «Atención incompleta. Llegó 12:30 p. m.», must wrap at 320 px xd
  chip.classList.replace('whitespace-nowrap', 'whitespace-normal');
  const side: Node[] = [chip];
  if (WINDOW[x.windowState]) side.push(el('p', { class: ARR_EXTRA, text: WINDOW[x.windowState] }));
  // While the check-in window is open, the row leads to «Llegadas de hoy» with the form already open (D-55; D-128) xd
  if (x.kind === 'consultation' && x.windowState === 'open' && !x.arrivedAt && (x.paid || x.isFree)) {
    side.push(el('a', { class: LINK_ROW, text: 'Registrar llegada',
      attrs: { href: `/recepcion-llegadas.html?cita=${encodeURIComponent(x.itemId)}`, 'aria-label': `Registrar llegada de ${x.patient}, cita ${x.folio}` } }));
  }
  return el('li', { class: ARR_ROW }, [
    el('p', { class: ARR_TIME, text: formatTime(x.startAt) }),
    el('div', { class: 'min-w-0' }, [el('p', { class: ROW_NAME, text: x.patient }), ...lines.map((l) => el('p', { class: ROW_META, text: l }))]),
    el('div', { class: ARR_END }, side),
  ]);
}
