// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Purchases registered at reception, newest first, with their payment status at the cashier.
import type { ServicePurchaseStatus } from '../../../../shared/contract.js';
import { message } from '../../recepcion-comun/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';

export function recentList(items: ServicePurchaseStatus[]): HTMLElement {
  const body = items.length
    ? el('ul', {}, items.map((p) => el('li', { class: 'border-b border-line-soft py-2' }, [
      el('p', { class: 'font-medium', text: `${p.folio} · ${p.customer}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `${p.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'} · ${p.requestCount} servicio(s) · ${formatMoney(p.total)} · ${p.status}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `Registrada ${formatDate(p.registeredAt)}, ${formatTime(p.registeredAt)}` }),
    ])))
    : message('empty', 'Aún no hay compras registradas.');
  return el('section', { class: 'mt-10' }, [el('h2', { class: 'text-xl font-semibold', text: 'Compras registradas' }), body]);
}
