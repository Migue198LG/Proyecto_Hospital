// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR. xd
// The medications as the canvas table (K06 .tbl), in a scroll region named by the page title. xd
import type { CashierMedication } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { T_NUM, TABLE_PLAIN, TABLE_SCROLL, TH } from '../../ui/look-table.js';
import { medRow } from './med-row.js';

const HEADS: [string, boolean][] = [
  ['Medicamento', false], ['Fracción (art. 226 LGS)', false], ['Receta', false], ['Antibiótico', false], ['Precio', true], ['Existencias', true],
];

export function medTable(list: CashierMedication[]): HTMLElement {
  const head = el('tr', {}, HEADS.map(([text, num]) => el('th', { class: num ? `${TH} ${T_NUM}` : TH, text, attrs: { scope: 'col' } })));
  const table = el('table', { class: TABLE_PLAIN }, [el('thead', {}, [head]), el('tbody', {}, list.map(medRow))]);
  return el('div', { class: TABLE_SCROLL, attrs: { tabindex: '0', role: 'region', 'aria-labelledby': 'page-title' } }, [table]);
}
