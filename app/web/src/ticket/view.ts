// Owner: front teams (reception and administration). Changes through a reviewed PR.
// Draws the ticket: the patient, each paid service and medication, and the total. No payments, sale details or clinical content (D-147).
import type { CashierBuyer, PatientTicket } from '../../../shared/contract.js';
import { button, field, heading, message, radios } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../ui/format.js';
import { ACTION_PRIMARY_SM } from '../ui/look-form.js';
import { emptyLine } from '../ui/list-row.js';
import { DOC_HEAD, DOC_TOTAL } from '../ui/look-doc.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY, FILTER_FIELD, FILTERS } from '../ui/look-list.js';
import { state } from './state.js';

export interface ViewActions {
  onQuery: (value: string) => void;
  onSearch: () => void;
  onPick: (key: string) => void;
}

function ticketView(t: PatientTicket): HTMLElement {
  const rows = t.lines.map((l) => el('li', { class: DL_SUMMARY }, [
    el('span', { class: DT_SUMMARY, text: `${l.kind === 'service' ? 'Servicio' : 'Medicamento'}: ${l.quantity} × ${l.itemName} a ${formatMoney(l.unitPrice)}; ${l.reference}; ${formatDate(l.createdAt)}` }),
    el('span', { class: DD_SUMMARY, text: formatMoney(l.lineTotal) }),
  ]));
  return el('section', { class: 'flex max-w-205 flex-col gap-3.5', attrs: { id: 'ticket', tabindex: '-1', 'aria-label': 'Ticket' } }, [
    el('div', { class: DOC_HEAD }, [
      el('h2', { class: 'text-xl font-semibold', text: `Ticket de ${t.patientName}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `${t.customerKind === 'walk_in' ? 'Cliente sin cuenta' : 'Paciente'} ${t.patientId}; emitido ${formatDate(t.issuedAt)}, ${formatTime(t.issuedAt)}` }),
    ]),
    t.lines.length ? el('ul', {}, rows) : emptyLine('Aún no ha pagado servicios ni medicamentos.'),
    el('p', { class: DOC_TOTAL, text: `Total pagado en servicios y medicamentos: ${formatMoney(t.total)}` }),
    el('div', { class: 'print:hidden' }, [button('Imprimir', () => window.print(), false)]),
  ]);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const form = el('form', { class: `${FILTERS} print:hidden`, attrs: { novalidate: '', role: 'search' } }, [
    el('div', { class: FILTER_FIELD }, [field({ id: 'patient', label: 'Buscar por nombre', hint: 'Paciente o cliente sin cuenta; nombre, correo o teléfono, al menos 2 caracteres', value: state.query, error: state.error, onInput: a.onQuery })]),
    el('button', { class: ACTION_PRIMARY_SM, text: 'Buscar', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  // Only the ticket prints: the title, the search and the messages stay on screen xd
  const head = heading('Ticket del paciente', 'Suma de los servicios y medicamentos que la persona ya pagó. Busque al paciente o al cliente sin cuenta y elíjalo para emitir su ticket.', 'staff');
  head.classList.add('print:hidden');
  const parts: HTMLElement[] = [head, form];
  const note = (m: HTMLElement): HTMLElement => { m.classList.add('print:hidden'); return m; };
  if (state.search === 'loading') parts.push(note(message('loading', 'Buscando…')));
  if (state.search === 'ready' && !state.found.length) parts.push(note(emptyLine('No hay ningún paciente ni cliente sin cuenta con ese nombre.')));
  if (state.search === 'ready' && state.found.length) {
    const legend = state.found.length === 1 ? 'Coincidencia; elíjala para emitir el ticket' : `${state.found.length} coincidencias; elija a la persona para emitir su ticket`;
    const label = (b: CashierBuyer): string => `${b.fullName} (${b.kind === 'patient' ? 'paciente' : 'cliente sin cuenta'})${b.email ? ` · ${b.email}` : ''}`;
    parts.push(el('div', { class: 'max-w-xl print:hidden' }, [radios<string>({ name: 'ticket-patient', legend,
      options: state.found.map((b) => [`${b.kind}:${b.id}`, label(b)]), selected: state.chosen, onSelect: a.onPick })]));
  }
  if (state.status === 'loading') parts.push(note(message('loading', 'Emitiendo…')));
  if (state.status === 'failed') parts.push(note(message('error', state.loadError)));
  if (state.status === 'ready' && state.ticket) parts.push(ticketView(state.ticket));
  main.replaceChildren(...parts);
}
