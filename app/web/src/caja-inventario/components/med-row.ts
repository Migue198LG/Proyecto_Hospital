// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// One medication: sale unit, LGS article 226 fraction, prescription and antibiotic marks, price and stock; no batches or expirations.
import type { CashierMedication } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';

export function medRow(m: CashierMedication): HTMLElement {
  const marks = [`Fracción ${m.fraction}`, m.prescriptionRequired ? 'Requiere receta' : 'Sin receta', ...(m.antibiotic ? ['Antibiótico'] : [])];
  const stockClass = m.stock === 0 ? 'text-error' : m.stock < 10 ? 'text-amber' : '';
  return el('li', { class: 'flex flex-wrap items-start justify-between gap-3 border-b border-line-soft py-3' }, [
    el('div', { class: 'min-w-0' }, [
      el('p', { class: 'font-medium', text: `${m.name} ${m.presentation}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `${formatMoney(m.unitPrice)} por ${m.saleUnit} · ${marks.join(' · ')}` }),
    ]),
    el('p', { class: `font-semibold ${stockClass}`, text: m.stock === 0 ? 'Agotado' : `${m.stock} en existencia` }),
  ]);
}
