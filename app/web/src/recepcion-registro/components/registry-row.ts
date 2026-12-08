// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// One consultation or service of the day with its administrative state; never clinical content.
import type { ArrivalRegistryItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatTime } from '../../ui/format.js';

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
  return el('li', { class: 'flex flex-wrap items-start justify-between gap-3 border-b border-line-soft py-3' }, [
    el('div', { class: 'min-w-0' }, [el('p', { class: 'font-medium', text: x.patient }), ...lines.map((t) => el('p', { class: 'text-sm text-ink-soft', text: t }))]),
    el('div', { class: 'text-sm sm:text-right' }, [el('p', { text: status }), el('p', { class: 'text-ink-soft', text: WINDOW[x.windowState] })]),
  ]);
}
