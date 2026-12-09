// Owner: front teams (reception and administration). Changes through a reviewed PR.
// Draws the ticket: the patient, each paid service and medication, and the total. No payments, sale details or clinical content (D-147).
import type { PatientTicket } from '../../../shared/contract.js';
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../ui/format.js';
import { state } from './state.js';

export interface ViewActions {
  onPatient: (value: string) => void;
  onIssue: () => void;
}

function ticketView(t: PatientTicket): HTMLElement {
  const rows = t.lines.map((l) => el('li', { class: 'flex flex-wrap justify-between gap-2 border-b border-line-soft py-2' }, [
    el('span', { text: `${l.kind === 'service' ? 'Servicio' : 'Medicamento'}: ${l.quantity} × ${l.itemName} a ${formatMoney(l.unitPrice)}; ${l.reference}; ${formatDate(l.createdAt)}` }),
    el('span', { class: 'font-medium', text: formatMoney(l.lineTotal) }),
  ]));
  return el('section', { class: 'mt-6 flex max-w-3xl flex-col gap-3 rounded-md border border-line p-4', attrs: { id: 'ticket', tabindex: '-1', 'aria-label': 'Ticket' } }, [
    el('h2', { class: 'text-xl font-semibold', text: `Ticket de ${t.patientName}` }),
    el('p', { class: 'text-sm text-ink-soft', text: `Paciente ${t.patientId}; emitido ${formatDate(t.issuedAt)}, ${formatTime(t.issuedAt)}` }),
    t.lines.length ? el('ul', {}, rows) : message('empty', 'El paciente aún no ha pagado servicios ni medicamentos.'),
    el('p', { class: 'text-lg font-semibold', text: `Total pagado en servicios y medicamentos: ${formatMoney(t.total)}` }),
    el('div', { class: 'print:hidden' }, [button('Imprimir', () => window.print(), false)]),
  ]);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const form = el('form', { class: 'flex flex-wrap items-end gap-3 print:hidden', attrs: { novalidate: '' } }, [
    el('div', { class: 'w-56' }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.error, onInput: a.onPatient })]),
    el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Emitir ticket', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onIssue(); });
  const parts: HTMLElement[] = [heading('Ticket del paciente', 'Suma de los servicios y medicamentos que el paciente ya pagó.', 'staff'), form];
  if (state.status === 'loading') parts.push(message('loading', 'Emitiendo…'));
  if (state.status === 'failed') parts.push(message('error', state.loadError));
  if (state.status === 'ready' && state.ticket) parts.push(ticketView(state.ticket));
  main.replaceChildren(...parts);
}
