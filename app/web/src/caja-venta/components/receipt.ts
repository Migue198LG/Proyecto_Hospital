// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// The receipt of the sale just collected: its folio, the facts the canvas ticket lists, and the total. xd
import type { CashierSaleResponse } from '../../../../shared/contract.js';
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { DOC_HEAD, DOC_TOTAL } from '../../ui/look-doc.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { STICKY_ACTS } from '../../ui/look-frame.js';
import { FORM_ACTS } from '../../ui/look-list.js';
import { saleFacts } from '../../caja-comun/sale-facts.js';

export function receiptView(r: CashierSaleResponse, services: number, onNew: () => void): HTMLElement {
  const lines = [
    message('ok', r.alreadyCollected ? `La venta ${r.folio} ya estaba cobrada; no se cobró dos veces.` : `Venta ${r.folio} cobrada.`),
    el('div', { class: DOC_HEAD }, [el('h3', { class: 'text-xl font-semibold', text: `Recibo ${r.folio}` })]),
    saleFacts(r),
    el('p', { class: DOC_TOTAL, text: `Total: ${formatMoney(r.total)}, ${r.lineCount} línea(s)` }),
  ];
  if (services) lines.push(el('p', { text: 'Indique a la persona que pase a recepción para registrar su llegada al servicio, dentro de su horario.' }));
  const view = el('a', { class: LINK_ACTION, text: 'Ver el recibo', attrs: { href: `/caja-recibos.html#${r.folio}` } });
  return el('section', { class: 'flex max-w-140 flex-col gap-3.5' }, [...lines, el('div', { class: `${FORM_ACTS} ${STICKY_ACTS} print:hidden` }, [button('Nueva venta', onNew), view])]);
}
