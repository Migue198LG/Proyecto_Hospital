// Owner: team front-caja (UI-K04). Other teams change this file only through a reviewed PR.
// Draws «Recibos»: a filter by folio or buyer, the receipts table, and the opened receipt beside it. xd
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { emptyLine } from '../ui/list-row.js';
import { EMPTY_LINE, FILTERS } from '../ui/look-list.js';
import { COLS, COLS_MAIN, FILTER_FIELD_GROW, SIDE_DOC } from '../caja-comun/look.js';
import { receiptDetail } from './components/receipt-detail.js';
import { receiptTable } from './components/receipt-table.js';
import { state, visible } from './state.js';

export interface ViewActions {
  onFilter: (value: string) => void;
  onOpen: (folio: string) => void;
  onClose: () => void;
  onRetry: () => void;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Recibos', 'Una venta cobrada es definitiva: no se cancela ni se modifica.', 'staff');
  intro.classList.add('print:hidden');
  intro.querySelector('h1')?.setAttribute('id', 'page-title');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando recibos…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.error), button('Reintentar', a.onRetry)); return; }
  const list = visible();
  // The preview shows only while its row is listed, as when it opened inside the row xd
  const open = list.some((r) => r.folio === state.opened?.folio) ? state.opened : undefined;
  const search = el('form', { class: `${FILTERS} print:hidden`, attrs: { novalidate: '' } }, [el('div', { class: FILTER_FIELD_GROW }, [
    field({ id: 'filter', label: 'Buscar por folio o cliente', value: state.filter, onInput: a.onFilter, action: { text: 'Buscar', type: 'submit' } })])]);
  // The list already filters while typing; «Buscar» only keeps Enter from reloading the page xd
  search.addEventListener('submit', (e) => e.preventDefault());
  const body = list.length ? receiptTable(list, a.onOpen) : emptyLine(state.receipts.length ? 'Ningún recibo coincide.' : 'Aún no hay recibos.', state.receipts.length ? 'search' : undefined);
  // A filter that finds nothing explains itself as the canvas empty state does (K04 .empty p) xd
  if (!list.length && state.receipts.length) body.append(el('p', { class: EMPTY_LINE, text: 'Revise el folio con el cliente. Aquí aparecen las ventas cobradas.' }));
  const cols: HTMLElement[] = [el('div', { class: `${COLS_MAIN} print:hidden` }, [body])];
  if (open) cols.push(el('aside', { class: SIDE_DOC, attrs: { id: 'recibo-abierto' } }, [receiptDetail(open, a.onClose)]));
  main.replaceChildren(intro, search, el('div', { class: COLS }, cols));
}
