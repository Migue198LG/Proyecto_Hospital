// Owner: team front-caja (UI-K04). Other teams change this file only through a reviewed PR.
// One receipt with its lines at the frozen prices; service lines show their SRV folio and slot.
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { DOC_HEAD, DOC_TOTAL } from '../../ui/look-doc.js';
import { ACTS, DD_SUMMARY, DL_SUMMARY, DT_SUMMARY } from '../../ui/look-list.js';
import type { Opened } from '../state.js';

const SOURCE = { hospital: 'receta del hospital', external: 'receta externa' };

export function receiptDetail(o: Opened, onClose: () => void): HTMLElement {
  if (o.status === 'loading') return message('loading', 'Cargando recibo…');
  if (o.status === 'failed' || !o.detail) return el('div', { class: 'flex flex-col gap-3.5' }, [message('error', o.error), button('Cerrar', onClose, false)]);
  const d = o.detail;
  // Both views share the sale's line number; itemId is the catalog service, not the request xd
  const slot = (lineNumber: number): string => {
    const s = o.services.find((x) => x.lineNumber === lineNumber);
    if (!s) return '';
    return ` (${s.serviceFolio}, ${s.laboratory}; ${s.startAt ? `${formatDate(s.startAt)}, ${formatTime(s.startAt)}` : 'horario al registrar la llegada'})`;
  };
  const rows = d.lines.map((l) => el('li', { class: DL_SUMMARY }, [
    el('span', { class: DT_SUMMARY, text: l.itemKind === 'medication'
      ? `${l.quantity} × ${l.itemName}${l.presentation ? ` ${l.presentation}` : ''} a ${formatMoney(l.unitPrice)}`
      : `${l.itemName}${slot(l.lineNumber)}` }),
    el('span', { class: `${DD_SUMMARY} whitespace-nowrap`, text: formatMoney(l.lineTotal) }),
  ]));
  const print = button('Imprimir', () => window.print(), false);
  return el('div', { class: 'flex flex-col gap-3.5' }, [
    el('div', { class: DOC_HEAD }, [
      el('h3', { class: 'text-xl font-semibold', text: `Recibo ${d.folio}` }),
      el('p', { class: 'text-base text-ink-soft', text: `${d.buyer}; ${formatDate(d.soldAt)}, ${formatTime(d.soldAt)}; cajero ${d.cashierId}` }),
    ]),
    ...(d.prescriptionSource ? [el('p', { class: 'text-base text-ink-soft', text: `Con ${SOURCE[d.prescriptionSource]}${d.prescriptionFolio ? ` ${d.prescriptionFolio}` : ''}` })] : []),
    el('ul', {}, rows),
    el('p', { class: DOC_TOTAL, text: `Total: ${formatMoney(d.total)} (${d.status})` }),
    el('div', { class: `${ACTS} print:hidden` }, [print, button('Cerrar', onClose, false)]),
  ]);
}
