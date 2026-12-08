// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// «Comprobante de cita»: the summary that is also what the PDF prints.
import { el } from '../../ui/dom.js';
import { formatDate, formatDateTime, formatMoney, formatReference, formatTime } from '../../ui/format.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { statusText } from '../../paciente-comun/texts.js';
import { pendingPhase, state } from '../state.js';
import { arrivalWindow } from './outcome.js';

export function receipt(a: Appointment): HTMLElement {
  const free = Boolean(a.freeOrigin);
  const rows: [string, string][] = [
    ['Estado', statusText(a)], ['Paciente', a.person.name], ['Especialidad', a.specialty], ['Médico', a.doctor],
    ['Fecha', formatDate(a.startAt)], ['Horario', `${formatTime(a.startAt)} a ${formatTime(a.endAt)}`], ['Consultorio', a.room ?? 'Por asignar'],
  ];
  if (a.paymentReference) rows.push(['Línea de captura', formatReference(a.paymentReference)]);
  if (pendingPhase() && a.paymentDeadline) rows.push(['Pagar antes de', `${formatDateTime(a.paymentDeadline)} (8 horas desde que agendó)`]);
  if (state.phase === 'paid' && state.paidAt) rows.push(['Pagada', formatDateTime(state.paidAt)]);
  rows.push(['Llegada', `${arrivalWindow(a)}, en recepción, con identificación oficial`],
    ['Si cancela', free ? 'Sin reembolso; pierde la cita sin costo' : '100% hasta 48 horas antes; 50% hasta 24 horas antes; después, sin reembolso']);
  return el('aside', { class: 'flex flex-col gap-3 rounded-lg border border-line-soft p-5', attrs: { 'aria-label': 'Comprobante de cita' } }, [
    el('div', { class: 'flex flex-wrap items-baseline justify-between gap-2' }, [el('h2', { class: 'text-xl font-semibold', text: 'Comprobante de cita' }), el('span', { class: 'text-sm text-ink-soft', text: `Folio ${a.folio}` })]),
    el('dl', {}, rows.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]))),
    el('p', { class: 'flex justify-between text-lg' }, [el('span', { text: free ? 'Cita de seguimiento' : state.phase === 'paid' ? 'Consulta pagada' : 'Consulta' }), el('strong', { text: free ? 'Sin costo' : formatMoney(a.price) })]),
    el('p', { class: 'text-sm', text: free ? 'Cita de seguimiento sin costo: no tiene línea de captura.' : 'El precio quedó fijo al generarse su línea de captura.' }),
  ]);
}
