// Owner: team front-paciente (UI-P04). xd
// The receipt: folio, status, payment reference, deadline and price. xd
import type { BookAppointmentResponse } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { groupReference } from '../reference.js';
import { renderCopyButton } from './copy-button.js';

function row(label: string, value: string): HTMLElement[] {
  return [el('dt', { class: 'text-ink-soft', text: label }), el('dd', { class: 'font-medium', text: value })];
}

export function renderReceipt(booking: BookAppointmentResponse, live: HTMLElement): HTMLElement {
  const deadline = `${formatDate(booking.paymentDeadline)}, ${formatTime(booking.paymentDeadline)}`;
  const reference = el('p', { class: 'mt-1 font-mono text-2xl tracking-wider', text: groupReference(booking.paymentReference) });
  return el('section', { class: 'mt-6 border border-line-soft p-5', attrs: { 'aria-labelledby': 'receipt-title' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Cita agendada', attrs: { id: 'receipt-title' } }),
    el('dl', { class: 'mt-3 grid grid-cols-[auto_1fr] gap-x-6 gap-y-2' }, [
      ...row('Folio', booking.folio),
      ...row('Estado', booking.status),
      ...row('Importe', formatMoney(booking.price)),
      ...row('Pagar antes de', deadline),
    ]),
    el('div', { class: 'mt-5 border-t border-line-soft pt-4' }, [
      el('p', { class: 'text-ink-soft', text: 'Línea de captura' }),
      reference,
      el('div', { class: 'mt-3 flex flex-wrap items-center gap-3' }, [renderCopyButton(booking.paymentReference, live)]),
      el('p', { class: 'mt-3 text-sm text-ink-soft', text: 'El pago en línea es simulado en esta demostración.' }),
    ]),
  ]);
}
