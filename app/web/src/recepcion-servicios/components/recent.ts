// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Purchases registered at reception, newest first, with their payment status at the cashier and their ticket (D-151).
import type { ServicePurchaseStatus } from '../../../../shared/contract.js';
import { message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { emptyLine, linkButton, listRow } from '../../ui/list-row.js';
import { ROWS, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { state } from '../state.js';
import { purchaseTicket } from './purchase-ticket.js';

export interface RecentActions {
  onTicket: (folio: string) => void;
  onCloseTicket: () => void;
}

// The ticket under the purchase it belongs to, or its loading or error message
function ticketArea(folio: string, a: RecentActions): HTMLElement[] {
  const t = state.purchaseTicket;
  if (t.folio !== folio) return [];
  if (t.status === 'loading') return [message('loading', 'Emitiendo ticket…')];
  if (t.status === 'failed') return [message('error', t.error)];
  return t.ticket ? [purchaseTicket(t.ticket, a.onCloseTicket)] : [];
}

export function recentList(items: ServicePurchaseStatus[], a: RecentActions): HTMLElement {
  const body = items.length
    ? el('ul', { class: ROWS }, items.map((p) => {
      const ticket = ticketArea(p.folio, a);
      return listRow(`${p.folio}: ${p.customer}`, [
        `${p.customerKind === 'patient' ? 'Paciente' : 'Cliente sin cuenta'}, ${p.requestCount} servicio(s), ${formatMoney(p.total)}, ${p.status}`,
        `Registrada ${formatDate(p.registeredAt)}, ${formatTime(p.registeredAt)}`,
      ], [linkButton('Ver ticket', () => a.onTicket(p.folio))], ticket.length ? el('div', {}, ticket) : undefined);
    }))
    : emptyLine('Aún no hay compras registradas.');
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: 'Compras registradas' }), body]);
}
