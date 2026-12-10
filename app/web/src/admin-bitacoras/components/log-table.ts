// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// Pieces of the wide log tables: the scroll region, the header row and the cells (canvas .gt as a real <table>). xd
import { el } from '../../ui/dom.js';
import { TABLE_SCROLL, TD, TH, TR, T_MAIN, T_NUM, T_SUB } from '../../ui/look-table.js';

// TABLE_PLAIN with a wider minimum for the wide logs (canvas .gt1/.gt2), so a narrow screen scrolls them xd
export const TABLE_WIDE = 'w-full min-w-300 border-collapse text-base';
export const TABLE_WIDER = 'w-full min-w-375 border-collapse text-base';

export interface Column { head: string; num?: boolean }
export interface CellOptions { main?: boolean; sub?: string | null; before?: string | null; num?: boolean }

/** A body cell: an optional grey line above (before), the value (T_MAIN when main), an optional grey line below (sub). xd */
export function cell(text: string, o: CellOptions = {}): HTMLTableCellElement {
  const parts: HTMLElement[] = [];
  if (o.before) parts.push(el('span', { class: T_SUB, text: o.before }));
  parts.push(el('span', { class: o.main ? T_MAIN : 'block', text }));
  if (o.sub) parts.push(el('span', { class: T_SUB, text: o.sub }));
  return el('td', { class: o.num ? `${TD} ${T_NUM}` : TD }, parts);
}

export const logRow = (cells: HTMLTableCellElement[]): HTMLTableRowElement => el('tr', { class: TR }, cells);

export function logTable(labelledBy: string, tableClass: string, columns: Column[], rows: HTMLTableRowElement[]): HTMLElement {
  const head = columns.map((c) => el('th', { class: c.num ? `${TH} ${T_NUM}` : TH, text: c.head, attrs: { scope: 'col' } }));
  return el('div', { class: TABLE_SCROLL, attrs: { role: 'region', tabindex: '0', 'aria-labelledby': labelledBy } }, [
    el('table', { class: tableClass }, [el('thead', {}, [el('tr', {}, head)]), el('tbody', {}, rows)]),
  ]);
}
