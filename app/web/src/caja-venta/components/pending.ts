// Owner: team front-caja (UI-K01). Other teams change this file only through a reviewed PR.
// Service purchases registered by reception that are waiting to be collected (D-83).
import type { CashierServicePurchase } from '../../../../shared/contract.js';
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';

export function pendingList(items: CashierServicePurchase[], onCollect: (p: CashierServicePurchase) => void): HTMLElement {
  const body = items.length
    ? el('ul', {}, items.map((p) => el('li', { class: 'flex flex-wrap items-center justify-between gap-3 border-b border-line-soft py-2' }, [
      el('div', {}, [
        el('p', { class: 'font-medium', text: `${p.folio} · ${p.customer}` }),
        el('p', { class: 'text-sm text-ink-soft', text: `${p.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'} · ${p.pendingCount} servicio(s) · ${formatMoney(p.amount)}` }),
      ]),
      button(`Cobrar ${p.folio}`, () => onCollect(p), false),
    ])))
    : message('empty', 'No hay compras de servicios por cobrar.');
  return el('section', {}, [el('h2', { class: 'text-xl font-semibold', text: 'Compras de servicios por cobrar' }), body]);
}
