// Owner: team front-paciente (UI-P05). xd
// One appointment of the list. xd
import type { PatientAppointment } from '../../../../shared/contract.js';
import { groupReference } from '../../comprobante/reference.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';

function detail(label: string, value: string): HTMLElement {
  return el('div', {}, [el('dt', { class: 'text-sm text-ink-soft', text: label }), el('dd', { text: value })]);
}

export function renderAppointmentRow(item: PatientAppointment): HTMLElement {
  const details = [
    detail('Fecha', formatDate(item.startAt)),
    detail('Horario', `${formatTime(item.startAt)} - ${formatTime(item.endAt)}`),
    detail('Consultorio', item.room ?? 'Por asignar'),
    detail('Importe', formatMoney(item.price)),
  ];
  const children: Node[] = [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [
      el('h2', { class: 'text-lg font-semibold', text: `${item.specialty} · ${item.doctor}` }),
      el('span', { class: 'bg-mint-bg px-2 py-1 text-sm font-medium text-mint', text: item.status }),
    ]),
    el('p', { class: 'text-sm text-ink-soft', text: `Folio ${item.folio}` }),
    el('dl', { class: 'mt-3 grid gap-3 sm:grid-cols-4' }, details),
  ];
  if (item.paymentReference) {
    const deadline = item.paymentDeadline ? ` Vence: ${formatDate(item.paymentDeadline)}, ${formatTime(item.paymentDeadline)}.` : '';
    children.push(
      el('p', { class: 'mt-3 text-sm', text: `Línea de captura: ${groupReference(item.paymentReference)}.${deadline}` }),
    );
  }
  return el('li', { class: 'border border-line-soft p-4' }, children);
}
