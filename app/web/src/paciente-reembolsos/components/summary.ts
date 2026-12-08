// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// The title line, meta line and status of one refund, used by the list and the detail.
import type { RefundItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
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
  return el('div', { class: 'flex flex-wrap items-start justify-between gap-2 border-b border-line-soft py-3' }, [
    el('div', { class: 'min-w-0' }, [el('p', { class: 'font-semibold', text: s.title }), el('p', { class: 'text-sm text-ink-soft', text: s.meta })]),
    el('div', { class: 'flex flex-wrap items-center gap-3' }, [
      ...(r.origin === 'incomplete_consultation' ? [el('span', { class: 'text-sm', text: 'De consulta incompleta' })] : []),
      el('span', { class: `text-sm font-medium ${s.done ? 'text-mint' : 'text-amber'}`, text: s.done ? 'Reembolso realizado' : 'En proceso' }),
      ...extra,
    ]),
  ]);
}
