// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// «Comprobante de cita»: the summary that is also what the PDF prints.
import { formatDate, formatDateTime, formatMoney, formatReference, formatTime } from '../../ui/format.js';
import { docAside } from '../../paciente-comun/doc.js';
import { freeKind } from '../../paciente-comun/free.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { statusText } from '../../paciente-comun/texts.js';
import { pendingPhase, state } from '../state.js';
import { arrivalWindow } from './outcome.js';

export function receipt(a: Appointment): HTMLElement {
  const free = Boolean(a.freeOrigin);
  const rows: [string, string, boolean?][] = [
    ['Estado', statusText(a)], ['Paciente', a.person.name], ['Especialidad', a.specialty], ['Médico', a.doctor],
    ['Fecha', formatDate(a.startAt)], ['Horario', `${formatTime(a.startAt)} a ${formatTime(a.endAt)}`], ['Consultorio', a.room ?? 'Por asignar'],
  ];
  if (a.paymentReference) rows.push(['Línea de captura', formatReference(a.paymentReference), true]);
  if (pendingPhase() && a.paymentDeadline) rows.push(['Pagar antes de', `${formatDateTime(a.paymentDeadline)} (8 horas desde que agendó)`]);
  if (state.phase === 'paid' && state.paidAt) rows.push(['Pagada', formatDateTime(state.paidAt)]);
  rows.push(['Llegada', `${arrivalWindow(a)}, en recepción, con identificación oficial`],
    ['Si cancela', free ? 'Sin reembolso; pierde la cita sin costo' : '100% hasta 48 horas antes; 50% hasta 24 horas antes; después, sin reembolso']);
  const sum: [string, string] = [free ? `Cita de ${freeKind(a)}` : state.phase === 'paid' ? 'Consulta pagada' : 'Consulta', free ? 'Sin costo' : formatMoney(a.price)];
  const payLine = free ? `Cita de ${freeKind(a)} sin costo: no tiene línea de captura.` : 'El precio quedó fijo al generarse su línea de captura.';
  return docAside({ label: 'Comprobante de cita', title: 'Comprobante de cita', folio: `Folio ${a.folio}`, rows, sum, payLine }, []);
}
