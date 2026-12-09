// Owner: team front-caja (UI-K04). Other teams change this file only through a reviewed PR. xd
// The receipts as the canvas table (K04 .tbl): folio and time, buyer (marked when without an account), lines, total, status and «Ver»; the open one is marked. xd
import type { CashierReceipt } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { linkButton } from '../../ui/list-row.js';
import { ROW_TH, T_ACT, T_ID, T_MAIN, T_NUM, T_SUB, TABLE_PLAIN, TABLE_SCROLL, TD, TH, TR } from '../../ui/look-table.js';
import { state } from '../state.js';

const head = (text: string, num = false): HTMLTableCellElement => el('th', { class: num ? `${TH} ${T_NUM}` : TH, text, attrs: { scope: 'col' } });

function row(r: CashierReceipt, onOpen: (folio: string) => void): HTMLTableRowElement {
  const open = state.opened?.folio === r.folio;
  return el('tr', { class: open ? `${TR} bg-mint-bg hover:bg-mint-bg` : TR, attrs: { id: r.folio } }, [
    el('th', { class: ROW_TH, attrs: { scope: 'row' } }, [
      el('span', { class: `${T_MAIN} ${T_ID}`, text: r.folio }),
      el('span', { class: T_SUB, text: `${formatDate(r.soldAt)}, ${formatTime(r.soldAt)}` }),
    ]),
    el('td', { class: TD }, r.buyerKind === 'patient' ? [r.buyer] : [r.buyer, el('span', { class: T_SUB, text: 'Cliente sin cuenta' })]),
    el('td', { class: TD, text: `${r.lineCount} línea(s)` }),
    el('td', { class: `${TD} ${T_NUM}`, text: formatMoney(r.total) }),
    el('td', { class: TD, text: r.status }),
    el('td', { class: `${TD} ${T_ACT}` }, open ? [] : [linkButton(`Ver ${r.folio}`, () => onOpen(r.folio))]),
  ]);
}

export function receiptTable(list: CashierReceipt[], onOpen: (folio: string) => void): HTMLElement {
  const actions = el('th', { class: TH, attrs: { scope: 'col' } }, [el('span', { class: 'sr-only', text: 'Acciones' })]);
  const table = el('table', { class: TABLE_PLAIN }, [
    el('thead', {}, [el('tr', {}, [head('Folio'), head('Cliente'), head('Conceptos'), head('Total', true), head('Estado'), actions])]),
    el('tbody', {}, list.map((r) => row(r, onOpen))),
  ]);
  return el('div', { class: TABLE_SCROLL, attrs: { tabindex: '0', role: 'region', 'aria-labelledby': 'page-title' } }, [table]);
}
