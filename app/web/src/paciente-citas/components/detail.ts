// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Detail of the chosen appointment. The portal shows no prescription content here (D-142): only its folio.
import { el } from '../../ui/dom.js';
import { yearsBetween } from '../../ui/days.js';
import { formatDate, formatDateTime, formatMoney, formatReference, formatTime, hospitalDay } from '../../ui/format.js';
import type { SessionPatient } from '../../../../shared/contract.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { lowerFirst, statusText } from '../../paciente-comun/texts.js';
import { caseOf, refundOf, state, upcoming } from '../state.js';
import { detailNote } from './detail-note.js';
import { pdfNote } from '../../paciente-comun/pdf.js';

const CHOICE: Record<string, string> = { available: 'Pendiente', used: 'Continuar seguimiento', refund_chosen: 'Solicitar reembolso', forfeited: 'Continuar seguimiento', expired: 'Pendiente' };

function rows(a: Appointment, self: SessionPatient): [string, string][] {
  const kid = !a.person.isOwn;
  const out: [string, string][] = [['Estado', statusText(a)], ['Paciente', kid ? `${a.person.name}, ${yearsBetween(a.person.birthDate, hospitalDay())} años` : a.person.name]];
  if (kid) out.push(['Tutor o tutora', self.name]);
  out.push(['Especialidad', a.specialty], ['Médico', a.doctor], ['Fecha', formatDate(a.startAt)], ['Horario', `${formatTime(a.startAt)} a ${formatTime(a.endAt)}`]);
  if ((upcoming(a) || a.statusNo === 6) && a.room) out.push(['Consultorio', a.room]);
  const paidAt = state.paidAt[a.folio];
  if (a.freeOrigin) out.push(['Importe', 'Sin costo'], ['Cita original', a.freeOrigin.folio], ['Si la cancela', 'Sin reembolso; pierde la cita sin costo']);
  else if (a.statusNo === 1) {
    out.push(['Importe', formatMoney(a.price)], ['Línea de captura', formatReference(a.paymentReference ?? '')]);
    if (a.paymentDeadline) out.push(['Pagar antes de', formatDateTime(a.paymentDeadline)]);
  } else if (a.statusNo === 3) out.push(['Importe', formatMoney(a.price)], ['Reembolso', 'No aplica: no hubo pago']);
  else if (paidAt) out.push(['Pagado', `${formatMoney(a.price)}, el ${lowerFirst(formatDateTime(paidAt))}`]);
  const r = refundOf(a.folio);
  if (a.statusNo === 4 || a.statusNo === 5) out.push(['Reembolso', r ? `${formatMoney(r.amount)} (${r.percent}%)` : 'Sin reembolso']);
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
  const title = a.freeOrigin ? 'Cita de seguimiento sin costo' : receipt ? 'Comprobante de cita' : 'Detalle de la cita';
  const parts: Node[] = [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [
      el('h2', { class: 'text-xl font-semibold', text: title, attrs: { id: 'detail-title', tabindex: '-1' } }),
      el('span', { class: 'text-sm text-ink-soft', text: `Folio ${a.folio}` }),
    ]),
    el('dl', { class: 'flex flex-col' }, rows(a, self).map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [
      el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v }),
    ]))),
    el('p', { class: 'text-sm', text: detailNote(a) }),
  ];
  if (upcoming(a) && !a.freeOrigin) {
    parts.push(el('p', { class: 'text-sm text-ink-soft', text: 'Política de cancelación: puede cancelar en línea antes de la hora de inicio; reembolso del 100% con 48 horas o más de anticipación, del 50% de 24 a menos de 48 horas y del 0% con menos de 24 horas.' }));
  }
  // The server issues the PDF only for a paid appointment (D-52): a free follow-up or replacement has no payment, so no receipt (D-80) xd
  if (receipt && a.statusNo !== 1 && a.price > 0 && !a.freeOrigin) {
    const pdf = el('button', { class: 'min-h-11 self-start rounded-md border border-line px-4 py-2 font-medium', text: 'Descargar comprobante (PDF)', attrs: { type: 'button' } });
    pdf.id = 'pdf'; // keepFocus finds the button again by its id after each redraw xd
    pdf.addEventListener('click', () => onPdf(a));
    parts.push(pdf);
    const note = pdfNote(a.folio);
    if (note) parts.push(note);
  }
  return el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-labelledby': 'detail-title' } }, parts);
}
