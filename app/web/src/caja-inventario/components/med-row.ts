// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// One medication: sale unit, LGS article 226 fraction, prescription and antibiotic marks, price and stock; no batches or expirations.
import type { CashierMedication } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { listRow } from '../../ui/list-row.js';
import { statusChip } from '../../ui/look-list.js';

export function medRow(m: CashierMedication): HTMLElement {
  const marks = [`Fracción ${m.fraction}`, m.prescriptionRequired ? 'Requiere receta' : 'Sin receta', ...(m.antibiotic ? ['Antibiótico'] : [])];
  const text = m.stock === 0 ? 'Agotado' : `${m.stock} en existencia`;
  const stock = m.stock === 0 ? statusChip(text, 'bad') : m.stock < 10 ? statusChip(text, 'warn') : el('p', { class: 'text-md font-medium', text });
  return listRow(`${m.name} ${m.presentation}`, [`${formatMoney(m.unitPrice)} por ${m.saleUnit}; ${marks.join(', ')}`], [stock]);
}
