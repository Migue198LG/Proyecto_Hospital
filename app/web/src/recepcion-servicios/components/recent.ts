// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Purchases registered at reception, newest first, with their payment status at the cashier.
import type { ServicePurchaseStatus } from '../../../../shared/contract.js';
import { message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { listRow } from '../../ui/list-row.js';
import { ROWS, SECTION } from '../../ui/look-list.js';

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

export function recentList(items: ServicePurchaseStatus[]): HTMLElement {
  const body = items.length
    ? el('ul', { class: ROWS }, items.map((p) => listRow(`${p.folio}: ${p.customer}`, [
      `${p.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'}, ${p.requestCount} servicio(s), ${formatMoney(p.total)}, ${p.status}`,
      `Registrada ${formatDate(p.registeredAt)}, ${formatTime(p.registeredAt)}`,
    ], [])))
    : message('empty', 'Aún no hay compras registradas.');
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: 'Compras registradas' }), body]);
}
