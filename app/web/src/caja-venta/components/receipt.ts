// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// The receipt of the sale just collected.
import type { CashierSaleResponse } from '../../../../shared/contract.js';
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';

export function receiptView(r: CashierSaleResponse, services: number, onNew: () => void): HTMLElement {
  const lines = [
    message('ok', r.alreadyCollected ? `La venta ${r.folio} ya estaba cobrada; no se cobró dos veces.` : `Venta ${r.folio} cobrada.`),
    el('p', { text: `${r.buyer} · ${formatDate(r.soldAt)}, ${formatTime(r.soldAt)}` }),
    el('p', { class: 'text-lg font-semibold', text: `Total: ${formatMoney(r.total)} · ${r.lineCount} línea(s)` }),
  ];
  if (services) lines.push(el('p', { text: 'Indique a la persona que pase a recepción para registrar su llegada al servicio, dentro de su horario.' }));
  const view = el('a', { class: 'underline underline-offset-4', text: 'Ver el recibo', attrs: { href: `/caja-recibos.html#${r.folio}` } });
  return el('section', { class: 'flex flex-col gap-3' }, [...lines, el('div', { class: 'flex flex-wrap items-center gap-4' }, [button('Nueva venta', onNew), view])]);
}
