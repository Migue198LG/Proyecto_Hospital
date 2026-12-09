// Owner: team front-caja (UI-K04). Other teams change this file only through a reviewed PR.
// Draws «Recibos»: a filter by folio or buyer, the list, and the receipt opened under its row.
import type { CashierReceipt } from '../../../shared/contract.js';
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../ui/format.js';
import { receiptDetail } from './components/receipt-detail.js';
import { state, visible } from './state.js';

export interface ViewActions {
  onFilter: (value: string) => void;
  onOpen: (folio: string) => void;
  onClose: () => void;
  onRetry: () => void;
}

function row(r: CashierReceipt, a: ViewActions): HTMLElement {
  const open = state.opened?.folio === r.folio ? state.opened : undefined;
  const top = el('div', { class: 'flex flex-wrap items-center justify-between gap-3' }, [
    el('div', {}, [
      el('p', { class: 'font-medium', text: `${r.folio}: ${r.buyer}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `${formatDate(r.soldAt)}, ${formatTime(r.soldAt)}; ${r.lineCount} línea(s); ${formatMoney(r.total)}; ${r.status}` }),
    ]),
    ...(open ? [] : [button(`Ver ${r.folio}`, () => a.onOpen(r.folio), false)]),
  ]);
  return el('li', { class: 'border-b border-line-soft py-3', attrs: { id: r.folio } }, open ? [top, receiptDetail(open, a.onClose)] : [top]);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Recibos', 'Una venta cobrada es definitiva: no se cancela ni se modifica.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando recibos…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.error), button('Reintentar', a.onRetry)); return; }
  const list = visible();
  main.replaceChildren(intro,
    el('div', { class: 'mb-4 w-72 max-w-full print:hidden' }, [field({ id: 'filter', label: 'Buscar por folio o comprador', value: state.filter, onInput: a.onFilter })]),
    list.length ? el('ul', {}, list.map((r) => row(r, a))) : message('empty', state.receipts.length ? 'Ningún recibo coincide.' : 'Aún no hay recibos.'));
}
