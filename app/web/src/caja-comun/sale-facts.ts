// Owner: team front-caja (UI-K01–UI-K06). Other teams change this file only through a reviewed PR. xd
// The facts of a collected sale as the canvas ticket lists them (K03 and K04 .doc dl): date, cashier, buyer and prescription. xd
import type { CashierReceipt } from '../../../shared/contract.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY } from '../ui/look-list.js';

const fact = (term: string, value: string): HTMLDivElement => el('div', { class: DL_SUMMARY }, [
  el('dt', { class: DT_SUMMARY, text: term }),
  el('dd', { class: DD_SUMMARY, text: value }),
]);

/** The prescription value: the hospital folio, an external prescription, or none. xd */
function prescription(r: CashierReceipt): string {
  if (r.prescriptionSource === 'external') return 'Receta externa';
  if (r.prescriptionSource === 'hospital') return r.prescriptionFolio ?? 'Receta del hospital';
  return 'Sin receta';
}

export function saleFacts(r: CashierReceipt): HTMLDListElement {
  return el('dl', {}, [
    fact('Fecha', `${formatDate(r.soldAt)}, ${formatTime(r.soldAt)}`),
    fact('Cajero', r.cashierId),
    fact('Cliente', r.buyer),
    fact('Receta', prescription(r)),
  ]);
}
