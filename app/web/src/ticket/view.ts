// Owner: front teams (reception and administration). Changes through a reviewed PR.
// Draws the ticket: the patient, each paid service and medication, and the total. No payments, sale details or clinical content (D-147).
import type { PatientTicket } from '../../../shared/contract.js';
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../ui/format.js';
import { ACTION_PRIMARY_SM } from '../ui/look-form.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY, EMPTY, EMPTY_LINE, FILTER_FIELD, FILTERS } from '../ui/look-list.js';
import { state } from './state.js';

export interface ViewActions {
  onPatient: (value: string) => void;
  onIssue: () => void;
}

function ticketView(t: PatientTicket): HTMLElement {
  const rows = t.lines.map((l) => el('li', { class: DL_SUMMARY }, [
    el('span', { class: DT_SUMMARY, text: `${l.kind === 'service' ? 'Servicio' : 'Medicamento'}: ${l.quantity} × ${l.itemName} a ${formatMoney(l.unitPrice)}; ${l.reference}; ${formatDate(l.createdAt)}` }),
    el('span', { class: DD_SUMMARY, text: formatMoney(l.lineTotal) }),
  ]));
  return el('section', { class: 'flex max-w-205 flex-col gap-3.5', attrs: { id: 'ticket', tabindex: '-1', 'aria-label': 'Ticket' } }, [
    // Document header with a 2 px ink line; becomes DOC_HEAD from ui/ when it exists xd
    el('div', { class: 'flex flex-col gap-1 border-b-2 border-ink pb-3' }, [
      el('h2', { class: 'text-xl font-semibold', text: `Ticket de ${t.patientName}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `Paciente ${t.patientId}; emitido ${formatDate(t.issuedAt)}, ${formatTime(t.issuedAt)}` }),
    ]),
    // Empty line; becomes emptyLine() from ui/ when it exists xd
    t.lines.length ? el('ul', {}, rows) : el('div', { class: EMPTY }, [el('p', { class: EMPTY_LINE, text: 'El paciente aún no ha pagado servicios ni medicamentos.' })]),
    // Document total of 22 px; becomes DOC_TOTAL from ui/ when it exists xd
    el('p', { class: 'pt-2.5 text-2xl font-semibold', text: `Total pagado en servicios y medicamentos: ${formatMoney(t.total)}` }),
    el('div', { class: 'print:hidden' }, [button('Imprimir', () => window.print(), false)]),
  ]);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const form = el('form', { class: `${FILTERS} print:hidden`, attrs: { novalidate: '' } }, [
    el('div', { class: FILTER_FIELD }, [field({ id: 'patient', label: 'Número de paciente', type: 'number', value: state.patientId, error: state.error, onInput: a.onPatient })]),
    el('button', { class: ACTION_PRIMARY_SM, text: 'Emitir ticket', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onIssue(); });
  const parts: HTMLElement[] = [heading('Ticket del paciente', 'Suma de los servicios y medicamentos que el paciente ya pagó.', 'staff'), form];
  if (state.status === 'loading') parts.push(message('loading', 'Emitiendo…'));
  if (state.status === 'failed') parts.push(message('error', state.loadError));
  if (state.status === 'ready' && state.ticket) parts.push(ticketView(state.ticket));
  main.replaceChildren(...parts);
}
