// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// One medication: sale unit, LGS article 226 fraction, prescription and antibiotic marks, price and stock; no batches or expirations.
import type { CashierMedication } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { statusChip } from '../../ui/look-list.js';
import { ROW_TH, T_MAIN, T_NUM, T_SUB, TD, TR } from '../../ui/look-table.js';

export function medRow(m: CashierMedication): HTMLTableRowElement {
  const text = m.stock === 0 ? 'Sin existencias' : `${m.stock} en existencia`;
  const stock = m.stock === 0 ? statusChip(text, 'bad') : m.stock < 10 ? statusChip(text, 'warn') : el('span', { class: 'font-medium', text });
  return el('tr', { class: TR }, [
    el('th', { class: ROW_TH, attrs: { scope: 'row' } }, [el('span', { class: T_MAIN, text: m.name }), el('span', { class: T_SUB, text: m.presentation })]),
    el('td', { class: TD, text: m.fraction }),
    el('td', { class: TD, text: m.prescriptionRequired ? 'Requiere receta' : 'No requiere receta' }),
    el('td', { class: TD, text: m.antibiotic ? 'Sí' : 'No' }),
    el('td', { class: `${TD} ${T_NUM}` }, [el('span', { class: 'block', text: formatMoney(m.unitPrice) }), el('span', { class: T_SUB, text: `por ${m.saleUnit}` })]),
    el('td', { class: `${TD} ${T_NUM}` }, [stock]),
  ]);
}
