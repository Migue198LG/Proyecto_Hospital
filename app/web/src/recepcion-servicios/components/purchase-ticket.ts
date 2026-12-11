// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// The ticket of one service purchase (D-151): each service with its laboratory and time, whether it is paid, and the total due at the cashier or paid.
import type { ServicePurchaseTicket } from '../../../../shared/contract.js';
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';

export function purchaseTicket(t: ServicePurchaseTicket, onClose: () => void): HTMLElement {
  const rows = t.lines.map((l) => el('li', { class: 'flex flex-wrap justify-between gap-2 border-b border-line-soft py-2' }, [
    el('span', { text: `${l.quantity} × ${l.service} (${l.laboratory}), ${formatDate(l.startAt)}, ${formatTime(l.startAt)}; ${l.paid ? `pagado${l.receipt ? ` (${l.receipt})` : ' en línea'}` : 'por pagar en caja'}` }),
    el('span', { class: 'font-medium', text: formatMoney(l.lineTotal) }),
  ]));
  const totals: HTMLElement[] = [el('p', { class: 'text-lg font-semibold', text: `Total de la compra: ${formatMoney(t.total)}` })];
  if (t.dueTotal > 0) totals.push(el('p', { class: 'font-semibold text-error', text: `Total a pagar en caja: ${formatMoney(t.dueTotal)}` }));
  if (t.paidTotal > 0) totals.push(el('p', { class: 'font-medium', text: `Pagado: ${formatMoney(t.paidTotal)}` }));
  return el('section', { class: 'mt-3 flex max-w-3xl flex-col gap-2 rounded-md border border-line p-4', attrs: { id: `ticket-${t.folio}`, tabindex: '-1', 'aria-label': `Ticket ${t.folio}` } }, [
    el('h3', { class: 'text-lg font-semibold', text: `Ticket ${t.folio}` }),
    el('p', { class: 'text-sm text-ink-soft', text: `${t.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'}: ${t.customer}. Registrada ${formatDate(t.registeredAt)}, ${formatTime(t.registeredAt)}; ${t.status}. Emitido ${formatDate(t.issuedAt)}, ${formatTime(t.issuedAt)}` }),
    el('ul', {}, rows),
    ...totals,
    el('p', { class: 'text-sm text-ink-soft', text: 'Los servicios se pagan antes de realizarse y no se cancelan ni se reembolsan.' }),
    el('div', { class: 'flex gap-3 print:hidden' }, [button('Imprimir', () => window.print(), false), button('Cerrar ticket', onClose, false)]),
  ]);
}
