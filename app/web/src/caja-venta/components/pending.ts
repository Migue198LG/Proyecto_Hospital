// Owner: team front-caja (UI-K01). Other teams change this file only through a reviewed PR.
// Service purchases registered by reception that are waiting to be collected (D-83).
import type { CashierServicePurchase } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { emptyLine, linkButton, listRow } from '../../ui/list-row.js';
import { ROWS, SECTION, SECTION_TITLE } from '../../ui/look-list.js';

export function pendingList(items: CashierServicePurchase[], onCollect: (p: CashierServicePurchase) => void): HTMLElement {
  const body = items.length
    ? el('ul', { class: ROWS }, items.map((p) => listRow(`${p.folio}: ${p.customer}`,
      [`${p.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'}, ${p.pendingCount} servicio(s), ${formatMoney(p.amount)}`],
      [linkButton(`Cobrar ${p.folio}`, () => onCollect(p))])))
    : emptyLine('No hay compras de servicios por cobrar.', 'info');
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: 'Compras de servicios por cobrar' }), body]);
}
