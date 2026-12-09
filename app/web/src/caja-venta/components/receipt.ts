// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// The receipt of the sale just collected.
import type { CashierSaleResponse } from '../../../../shared/contract.js';
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { ACTS, SECTION } from '../../ui/look-list.js';

export function receiptView(r: CashierSaleResponse, services: number, onNew: () => void): HTMLElement {
  const lines = [
    message('ok', r.alreadyCollected ? `La venta ${r.folio} ya estaba cobrada; no se cobró dos veces.` : `Venta ${r.folio} cobrada.`),
    el('p', { class: 'text-base text-ink-soft', text: `${r.buyer}; ${formatDate(r.soldAt)}, ${formatTime(r.soldAt)}` }),
    // Document total of 22 px; becomes DOC_TOTAL from ui/ when it exists xd
    el('p', { class: 'text-2xl font-semibold', text: `Total: ${formatMoney(r.total)}, ${r.lineCount} línea(s)` }),
  ];
  if (services) lines.push(el('p', { text: 'Indique a la persona que pase a recepción para registrar su llegada al servicio, dentro de su horario.' }));
  const view = el('a', { class: LINK_ACTION, text: 'Ver el recibo', attrs: { href: `/caja-recibos.html#${r.folio}` } });
  return el('section', { class: `${SECTION} max-w-140` }, [...lines, el('div', { class: ACTS }, [button('Nueva venta', onNew), view])]);
}
