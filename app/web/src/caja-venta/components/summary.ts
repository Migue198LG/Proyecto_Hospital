// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR. xd
// The sale summary beside the form (canvas K03 aside.doc): chosen buyer, services and medication lines, and the total; sticky from 1000 px. xd
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { DOC_TOTAL } from '../../ui/look-doc.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY } from '../../ui/look-list.js';
import { SIDE_DOC } from '../../caja-comun/look.js';
import { chosenServices, state, total } from '../state.js';
import { buyerLabel } from './buyer.js';

const line = (text: string, amount: number): HTMLLIElement => el('li', { class: DL_SUMMARY }, [
  el('span', { class: DT_SUMMARY, text }),
  el('span', { class: `${DD_SUMMARY} whitespace-nowrap`, text: formatMoney(amount) }),
]);

export function summaryAside(): HTMLElement {
  const rows = [
    ...chosenServices().map((l) => line(l.service, l.price)),
    ...state.lines.map((l) => line(`${l.quantity} × ${l.med.name} ${l.med.presentation}`, l.med.unitPrice * l.quantity)),
  ];
  const parts: HTMLElement[] = [];
  if (state.mode === 'registered' && state.buyer) parts.push(el('p', { class: 'text-base text-ink-soft', text: `Comprador: ${buyerLabel(state.buyer)}` }));
  if (rows.length) parts.push(el('ul', {}, rows));
  parts.push(el('p', { class: DOC_TOTAL, text: `Total: ${formatMoney(total())}` }));
  return el('aside', { class: `${SIDE_DOC} flex flex-col gap-2 border-t-2 border-ink pt-3 print:hidden` }, parts);
}
