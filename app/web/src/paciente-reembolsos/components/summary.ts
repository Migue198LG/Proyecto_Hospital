// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// The title line, meta line and status of one refund, used by the list and the detail.
import type { RefundItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { R_TAG, ROW, ROW_END, ROW_META, ROW_NAME, statusChip } from '../../ui/look-list.js';
import { firstName } from '../../paciente-comun/records.js';
import { appointmentOf } from '../state.js';

export function summary(r: RefundItem): { title: string; meta: string; done: boolean } {
  const a = appointmentOf(r);
  const of = a && !a.person.isOwn ? ` de ${firstName(a.person)}` : '';
  const title = r.origin === 'incomplete_consultation' ? `Caso ${r.folio}, cita ${r.folio}${of}`
    : r.origin === 'unapplied_payment' ? `Cita ${r.folio}${of}, pago no aplicado`
      : `Cita ${r.folio}${of}, cancelada por ${r.origin === 'patient_cancellation' ? 'usted' : 'el médico'}`;
  const meta = `${r.specialty} con ${r.doctor}${a ? `, ${formatDate(a.startAt)}, ${formatTime(a.startAt)}` : ''}`;
  return { title, meta, done: r.state === 'completed' };
}

export function summaryRow(r: RefundItem, extra: Node[] = []): HTMLElement {
  const s = summary(r);
  return el('div', { class: ROW }, [
    el('div', { class: 'min-w-0' }, [el('span', { class: ROW_NAME, text: s.title }), el('p', { class: ROW_META, text: s.meta })]),
    el('div', { class: ROW_END }, [
      ...(r.origin === 'incomplete_consultation' ? [el('span', { class: R_TAG, text: 'De consulta incompleta' })] : []),
      statusChip(s.done ? 'Reembolso realizado' : 'En proceso', s.done ? 'done' : 'normal'),
      ...extra,
    ]),
  ]);
}
