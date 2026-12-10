// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Purchases registered at reception, newest first, with their payment status at the cashier.
import type { ServicePurchaseStatus } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { emptyLine, listRow } from '../../ui/list-row.js';
import { ROWS, SECTION, SECTION_TITLE } from '../../ui/look-list.js';

export function recentList(items: ServicePurchaseStatus[]): HTMLElement {
  const body = items.length
    ? el('ul', { class: ROWS }, items.map((p) => listRow(`${p.folio}: ${p.customer}`, [
      `${p.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'}, ${p.requestCount} servicio(s), ${formatMoney(p.total)}, ${p.status}`,
      `Registrada ${formatDate(p.registeredAt)}, ${formatTime(p.registeredAt)}`,
    ], [])))
    : emptyLine('Aún no hay compras registradas.');
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: 'Compras registradas' }), body]);
}
