// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { selectedDoctor, selectedPatient, selectedSpecialty, state } from '../state.js';

interface Props { unavailable?: boolean; }

function pair(label: string, value: string): HTMLElement {
  return el('div', { class: 'grid grid-cols-[6.5rem_minmax(0,1fr)] gap-2 border-b border-line-soft py-2 text-sm' }, [
    el('dt', { class: 'text-ink-soft', text: label }), el('dd', { class: 'font-medium text-ink', text: value }),
  ]);
}

export function renderAppointmentSummary(props: Props = {}): HTMLElement {
  const patient = selectedPatient();
  const specialty = selectedSpecialty();
  const doctor = selectedDoctor();
  const date = state.day ? formatDate(`${state.day}T12:00:00-06:00`) : 'Sin elegir';
  const time = state.slot ? `${formatTime(state.slot.startAt)} a ${formatTime(state.slot.endAt)}${props.unavailable ? ' (ya no disponible)' : ''}` : 'Sin elegir';
  const price = specialty ? formatMoney(specialty.price) : 'Por calcular';
  return el('aside', { class: 'min-w-0 border-t-2 border-line pt-4 lg:border-t-0 lg:border-l-2 lg:pl-6 lg:pt-0' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Su cita' }),
    el('p', { class: 'mt-1 text-sm text-ink-soft', text: 'Folio: se asigna al confirmar' }),
    el('dl', { class: 'mt-3' }, [
      pair('Paciente', patient?.name ?? 'Sin elegir'),
      pair('Especialidad', specialty?.name ?? 'Sin elegir'),
      pair('Médico', doctor?.name ?? 'Sin elegir'),
      pair('Fecha', date),
      pair('Horario', time),
      pair('Consulta', price),
    ]),
    el('p', { class: 'mt-4 text-sm font-medium', text: 'Tendrá 8 horas para pagarla.' }),
    paymentDetails(),
  ]);
}

function paymentDetails(): HTMLElement {
  const summary = el('summary', { class: 'cursor-pointer underline', text: 'Leer más sobre el pago' });
  const details = el('details', { class: 'mt-2 text-sm text-ink-soft' }, [
    summary,
    el('p', { class: 'mt-2', text: 'Al confirmar recibirá una línea de captura (referencia de pago) para pagar en línea. Las 8 horas cuentan desde que confirma la cita. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre para otra persona. La consulta no se paga en caja.' }),
  ]);
  details.addEventListener('toggle', () => { summary.textContent = details.open ? 'Leer menos sobre el pago' : 'Leer más sobre el pago'; });
  return details;
}
