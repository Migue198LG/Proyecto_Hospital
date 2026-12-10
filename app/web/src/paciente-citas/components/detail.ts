// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Detail of the chosen appointment. The portal shows no prescription content here (D-142): only its folio.
import { el } from '../../ui/dom.js';
import { yearsBetween } from '../../ui/days.js';
import { ACTION_QUIET } from '../../ui/look-form.js';
import { docAside } from '../../paciente-comun/doc.js';
import { formatDate, formatDateTime, formatMoney, formatReference, formatTime, hospitalDay } from '../../ui/format.js';
import type { SessionPatient } from '../../../../shared/contract.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { lowerFirst, statusText } from '../../paciente-comun/texts.js';
import { caseOf, refundOf, state, upcoming } from '../state.js';
import { detailNote } from './detail-note.js';
import { freeKind } from '../../paciente-comun/free.js';
import { pdfNote } from '../../paciente-comun/pdf.js';

const CHOICE: Record<string, string> = { available: 'Pendiente', used: 'Continuar seguimiento', refund_chosen: 'Solicitar reembolso', forfeited: 'Continuar seguimiento', expired: 'Pendiente' };

function rows(a: Appointment, self: SessionPatient): [string, string, boolean?][] {
  const kid = !a.person.isOwn;
  const out: [string, string, boolean?][] = [['Estado', statusText(a)], ['Paciente', kid ? `${a.person.name}, ${yearsBetween(a.person.birthDate, hospitalDay())} años` : a.person.name]];
  if (kid) out.push(['Tutor o tutora', self.name]);
  out.push(['Especialidad', a.specialty], ['Médico', a.doctor], ['Fecha', formatDate(a.startAt)], ['Horario', `${formatTime(a.startAt)} a ${formatTime(a.endAt)}`]);
  if ((upcoming(a) || a.statusNo === 6) && a.room) out.push(['Consultorio', a.room]);
  const paidAt = state.paidAt[a.folio];
  if (a.freeOrigin) out.push(['Importe', 'Sin costo'], ['Cita original', a.freeOrigin.folio], ['Si la cancela', 'Sin reembolso; pierde la cita sin costo']);
  else if (a.statusNo === 1) {
    out.push(['Importe', formatMoney(a.price)], ['Línea de captura', formatReference(a.paymentReference ?? ''), true]);
    if (a.paymentDeadline) out.push(['Pagar antes de', formatDateTime(a.paymentDeadline)]);
  } else if (a.statusNo === 3) out.push(['Importe', formatMoney(a.price)], ['Reembolso', 'No aplica: no hubo pago']);
  else if (paidAt) out.push(['Pagado', `${formatMoney(a.price)}, el ${lowerFirst(formatDateTime(paidAt))}`]);
  const r = refundOf(a.folio);
  if (a.statusNo === 4 || a.statusNo === 5) out.push(['Reembolso', r ? `${formatMoney(r.amount)} (${r.percent}%)` : 'Sin reembolso']);
  // The replacement booked for a No-show, read from the benefit itself, not from the bookable ones. xd
  const rep = state.records.replacements.find((b) => b.folio === a.folio)?.freeFolio;
  if (rep) out.push(['Cita de reposición', rep]);
  const c = caseOf(a.folio);
  if (c) {
    out.push(['Caso', c.item.folio], ['Su elección', CHOICE[c.item.state] ?? 'Pendiente']);
    if (c.item.freeFolio) out.push(['Cita de seguimiento', c.item.freeFolio]);
    if (c.item.state === 'refund_chosen' && r) out.push(['Reembolso', `${r.executedAt ? 'Realizado' : 'En proceso'}, 100%`]);
  }
  return out;
}

export function detail(a: Appointment, self: SessionPatient, onPdf: (a: Appointment) => void): HTMLElement {
  const receipt = upcoming(a) || a.statusNo === 6;
  const title = a.freeOrigin ? `Cita de ${freeKind(a)} sin costo` : receipt ? 'Comprobante de cita' : 'Detalle de la cita';
  const extra: Node[] = [el('p', { class: 'mt-2.5 text-sm leading-snug text-ink-soft', text: detailNote(a) })];
  if (upcoming(a) && !a.freeOrigin) {
    extra.push(el('p', { class: 'mt-2.5 text-sm leading-snug text-ink-soft', text: 'Política de cancelación: puede cancelar en línea antes de la hora de inicio; reembolso del 100% con 48 horas o más de anticipación, del 50% de 24 a menos de 48 horas y del 0% con menos de 24 horas.' }));
  }
  // The server issues the PDF only for a paid appointment (D-52): a free follow-up or replacement has no payment, so no receipt (D-80) xd
  if (receipt && a.statusNo !== 1 && a.price > 0 && !a.freeOrigin) {
    const pdf = el('button', { class: ACTION_QUIET, text: 'Descargar comprobante (PDF)', attrs: { type: 'button' } });
    pdf.id = 'pdf'; // keepFocus finds the button again by its id after each redraw xd
    pdf.addEventListener('click', () => onPdf(a));
    extra.push(pdf);
    const note = pdfNote(a.folio);
    if (note) extra.push(note);
  }
  return docAside({ label: title, title, titleId: 'detail-title', folio: `Folio ${a.folio}`, rows: rows(a, self) }, extra);
}
