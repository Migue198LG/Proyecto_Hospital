// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR.
// Draws «Pagar con línea de captura»: the form, then the amount, deadline and status of the line, never personal data (D-04; D-139).
import type { PublicCaptureLine } from '../../../shared/contract.js';
import { button, field } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDateTime, formatMoney } from '../ui/format.js';
import { state, type Key } from './state.js';

export interface LineActions {
  onInput: (key: Key, value: string) => void;
  onSearch: () => void;
  onPay: () => void;
  onAnother: () => void;
}

const PAYMENT: Record<PublicCaptureLine['paymentState'], string> = {
  issued: 'Pendiente de pago', paid: 'Pagada', expired: 'Vencida', canceled: 'Cancelada', none: 'Sin línea de captura',
};

const row = (k: string, v: string): HTMLElement =>
  el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]);

function form(a: LineActions): HTMLElement {
  const go = button(state.busy ? 'Buscando…' : 'Buscar', a.onSearch);
  go.disabled = state.busy;
  const f = el('form', { class: 'flex flex-col gap-4', attrs: { novalidate: '' } }, [
    field({ id: 'folio', label: 'Folio de la cita', value: state.values.folio, error: state.errors.folio, placeholder: 'CIT-2026-000073',
      onInput: (v) => a.onInput('folio', v) }),
    field({ id: 'reference', label: 'Referencia de pago (20 dígitos)', value: state.values.reference, error: state.errors.reference, inputmode: 'numeric',
      hint: 'Viene en la línea de captura que le dio recepción.', onInput: (v) => a.onInput('reference', v) }),
    el('div', {}, [go]),
  ]);
  f.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  return f;
}

function summary(line: PublicCaptureLine, a: LineActions): HTMLElement {
  const paid = state.paid;
  const parts: Node[] = [
    el('h2', { class: 'text-xl font-semibold', text: `Cita ${line.folio}`, attrs: { id: 'line-title', tabindex: '-1' } }),
    el('dl', {}, [
      row('Importe', formatMoney(paid?.amount ?? line.amount)),
      ...(line.paymentDeadline && !paid ? [row('Pagar antes de', formatDateTime(line.paymentDeadline))] : []),
      row('Estado del pago', PAYMENT[paid?.paymentState ?? line.paymentState]),
      row('Estado de la cita', paid?.appointmentStatus ?? line.appointmentStatus),
    ]),
  ];
  if (paid?.outcome === 'matched') parts.push(el('p', { class: 'rounded-md border border-mint px-4 py-3', attrs: { role: 'status' },
    text: `Pago registrado${paid.paidAt ? ` (${formatDateTime(paid.paidAt)})` : ''}. Preséntese en recepción con su identificación el día de la cita.` }));
  else if (paid?.outcome === 'late') parts.push(el('p', { class: 'rounded-md border border-amber px-4 py-3 text-amber', attrs: { role: 'status' },
    text: `El pago llegó después del plazo: la cita no se reactiva y se le reembolsa el 100%${paid.refundAmount === null ? '' : `, ${formatMoney(paid.refundAmount)}`}.` }));
  else if (paid?.outcome === 'duplicate') parts.push(el('p', { class: 'rounded-md border border-amber px-4 py-3 text-amber', attrs: { role: 'status' },
    text: 'Esta línea de captura ya estaba pagada; no se cobró de nuevo.' }));
  else if (line.paymentState === 'issued') {
    const pay = button(state.busy ? 'Pagando…' : `Pagar ${formatMoney(line.amount)} (simulado)`, a.onPay);
    pay.disabled = state.busy;
    parts.push(el('p', { class: 'text-sm text-ink-soft', text: 'El pago es simulado en esta versión académica: no se cobra dinero real.' }), el('div', {}, [pay]));
  }
  parts.push(el('div', {}, [button('Buscar otra cita', a.onAnother, false)]));
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'line-title' } }, parts);
}

export function render(main: HTMLElement, a: LineActions): void {
  const parts: Node[] = [
    el('h1', { class: 'text-2xl font-semibold', text: 'Pagar una cita con línea de captura' }),
    el('p', { text: 'Para la consulta que recepción agendó a una persona sin cuenta. Escriba el folio de la cita y la referencia de su línea de captura.' }),
  ];
  if (state.alert) parts.push(el('p', { class: 'rounded-md border border-error px-4 py-3 text-error', text: state.alert, attrs: { id: 'alert', tabindex: '-1', role: 'alert' } }));
  parts.push(state.line ? summary(state.line, a) : form(a));
  main.replaceChildren(el('div', { class: 'flex flex-col gap-4 rounded-lg border border-line-soft p-6' }, parts));
}
