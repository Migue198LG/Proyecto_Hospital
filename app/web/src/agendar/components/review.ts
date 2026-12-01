// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { selectedDoctor, selectedSpecialty, state } from '../state.js';

function shifted(iso: string, minutes: number): string {
  return new Date(new Date(iso).getTime() + minutes * 60_000).toISOString();
}


function disclosure(closedText: string, openText: string, content: HTMLElement): HTMLElement {
  const summary = el('summary', { class: 'cursor-pointer underline', text: closedText });
  const details = el('details', { class: 'mt-2 text-sm text-ink-soft' }, [summary, content]);
  details.addEventListener('toggle', () => { summary.textContent = details.open ? openText : closedText; });
  return details;
}

function infoBlock(title: string, text: string, detail: string): HTMLElement {
  return el('section', { class: 'border-b border-line-soft py-4' }, [
    el('h3', { class: 'font-semibold', text: title }),
    el('p', { class: 'mt-1 text-sm', text }),
    disclosure('Leer más', 'Leer menos', el('p', { class: 'mt-2', text: detail })),
  ]);
}

export function renderReview(): HTMLElement {
  const slot = state.slot;
  const specialty = selectedSpecialty();
  const doctor = selectedDoctor();
  if (!slot || !specialty || !doctor) return el('p', { class: 'text-error', text: 'Revise las respuestas del paso 1.' });
  const before15 = shifted(slot.startAt, -15);
  const after15 = shifted(slot.startAt, 15);
  const before48 = shifted(slot.startAt, -2880);
  const before24 = shifted(slot.startAt, -1440);
  const fee = formatMoney(specialty.price);
  const arriveDate = formatDate(before15).split(' ').slice(0, 4).join(' ');
  const deadline48 = `${formatDate(before48).split(' ').slice(0, 4).join(' ')} a las ${formatTime(before48)}`;
  const deadline24 = `${formatDate(before24).split(' ').slice(0, 4).join(' ')} a las ${formatTime(before24)}`;
  return el('div', { class: 'space-y-4' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Sección 1 · Antes de confirmar' }),
    infoBlock('Pago', 'Tendrá 8 horas para pagar en línea.', 'Al confirmar recibirá una línea de captura. Si no paga a tiempo, la cita se cancela.'),
    infoBlock('Llegada', `${arriveDate}, de ${formatTime(before15)} a ${formatTime(after15)}, en recepción.`, `Registre su llegada en ese horario y presente una identificación oficial. Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor. Después de las ${formatTime(after15)} la cita se marca como «No acudió» y no hay reembolso.`),
    el('section', { class: 'border-b border-line-soft py-4' }, [
      el('h3', { class: 'font-semibold', text: 'Si cancela' }),
      el('p', { class: 'mt-1 text-sm', text: 'Le devolvemos según la anticipación con que cancele.' }),
      disclosure('Ver política de cancelación', 'Ocultar política de cancelación', el('div', { class: 'mt-2 space-y-1' }, [
        el('p', { text: 'Puede cancelar en línea antes de la consulta. De la consulta se le devuelve:' }),
        el('p', { text: `Hasta el ${deadline48}: ${fee} (100%).` }),
        el('p', { text: `Después, hasta el ${deadline24}: ${formatMoney(specialty.price / 2)} (50%).` }),
        el('p', { text: 'Después de esa hora y antes de la consulta: puede cancelar, pero sin reembolso.' }),
      ])),
    ]),
    infoBlock('Cambio de fecha', 'Las citas no se cambian de fecha.', 'Si necesita otra fecha, cancele esta cita y agende una nueva.'),
    el('p', { class: 'text-sm text-ink-soft', text: 'Al confirmar se crea la cita y su línea de captura. Todavía no se cobra nada.' }),
  ]);
}
