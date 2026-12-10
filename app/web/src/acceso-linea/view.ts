// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR. xd
// Draws «Pagar con línea de captura»: the form, then the amount, deadline and status of the line, never personal data (D-04; D-139). xd
import type { PublicPaymentResult, PublicPaymentStatus } from '../../../shared/contract.js';
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { ACTION_PRIMARY } from '../ui/look-form.js';
import { formatDateTime, formatMoney } from '../ui/format.js';
import { ACTS, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { PAY_DD, PAY_DD_BIG, PAY_DD_LATE, PAY_DT, PAY_ROW, STATUS_CHIP_LG } from './look.js';
import { sameLine, state, type Key } from './state.js';

export interface LineActions {
  onInput: (key: Key, value: string) => void;
  onSearch: () => void;
  onPay: (declined: boolean) => void;
  /** Reads the line again when the result of the payment is unknown (D-145). xd */
  onRecheck: () => void;
  onAnother: () => void;
}

const STATUS: Record<PublicPaymentStatus['status'], { text: string; tone: 'normal' | 'done' | 'bad' }> = {
  pending: { text: 'Pendiente de pago', tone: 'normal' },
  paid: { text: 'Pagada', tone: 'done' },
  expired: { text: 'Vencida', tone: 'bad' },
  canceled: { text: 'Cancelada', tone: 'bad' },
};

const row = (term: string, value: string, look = PAY_DD): HTMLElement => el('div', { class: PAY_ROW }, [el('dt', { class: PAY_DT, text: term }), el('dd', { class: look, text: value })]);

// A button that is busy keeps the focus: aria-disabled instead of disabled; the handlers ignore the click while busy. xd
function busyButton(id: string, text: string, busyText: string, onClick: () => void, primary = true): HTMLButtonElement {
  const b = button(state.busy ? busyText : text, onClick, primary);
  b.id = id;
  if (state.busy) b.setAttribute('aria-disabled', 'true');
  return b;
}

// The only search path: the form's submit handler, so Enter and the click both go through it. xd
function submitButton(): HTMLButtonElement {
  return el('button', { class: ACTION_PRIMARY, text: state.busy === 'search' ? 'Buscando…' : 'Buscar',
    attrs: { type: 'submit', id: 'search', ...(state.busy ? { 'aria-disabled': 'true' } : {}) } });
}

function form(a: LineActions): HTMLElement {
  const f = el('form', { class: 'flex flex-col gap-4', attrs: { novalidate: '' } }, [
    field({ id: 'folio', label: 'Folio de la cita', value: state.values.folio, error: state.errors.folio, placeholder: 'CIT-2026-000073', large: true,
      inputClass: 'uppercase tracking-[0.04em]', onInput: (v) => a.onInput('folio', v) }),
    field({ id: 'reference', label: 'Referencia de pago (20 dígitos)', value: state.values.reference, error: state.errors.reference, inputmode: 'numeric', large: true,
      hint: 'Viene en la línea de captura que le dio recepción.', onInput: (v) => a.onInput('reference', v) }),
    submitButton(),
  ]);
  f.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  return f;
}

export const ALREADY_PAID = 'Esta línea de captura ya estaba pagada; no se cobró de nuevo.';
const PAID_NEXT = 'Preséntese en recepción con su identificación el día de la cita.';

function outcome(r: PublicPaymentResult): HTMLElement {
  if (r.outcome === 'matched') return message('ok', `Pago registrado${r.paidAt ? ` (${formatDateTime(r.paidAt)})` : ''}. ${PAID_NEXT}`);
  if (r.outcome === 'late') return notice('warn', [`${r.status === 'canceled' ? 'La cita ya estaba cancelada: el pago no la reactiva' : 'El pago llegó después del plazo: la cita no se reactiva'} y se le reembolsa el 100 %, ${formatMoney(r.amount)}.`], { attrs: { role: 'status' } });
  if (r.outcome === 'duplicate') return notice('info', [ALREADY_PAID], { attrs: { role: 'status' } });
  return message('error', 'No se pudo completar el pago. No se realizó ningún cargo; puede intentarlo de nuevo antes del plazo.');
}

function summary(status: PublicPaymentStatus, a: LineActions): HTMLElement {
  const result = state.result;
  const shown = STATUS[result && result.outcome !== 'declined' ? result.status : status.status];
  const { unknown } = state;
  // A paid line has no deadline left to show. xd
  const settled = Boolean(result && result.outcome !== 'declined') || status.status === 'paid';
  const parts: Node[] = [
    el('h2', { class: SECTION_TITLE, text: 'Su pago', attrs: { id: 'line-title', tabindex: '-1' } }),
    // The chip sits under the title as in the canvas; «Estado del pago» stays for screen readers. xd
    el('p', {}, [el('span', { class: 'sr-only', text: 'Estado del pago: ' }), el('span', { class: STATUS_CHIP_LG[unknown ? 'normal' : shown.tone], text: unknown ? 'Por confirmar' : shown.text })]),
    el('dl', {}, [
      // The canvas has no folio row; it stays so the patient sees which appointment is paid. xd
      row('Folio de la cita', state.pair?.folio ?? ''),
      row('Monto', formatMoney(status.amount), PAY_DD_BIG),
      ...(settled ? [] : [row('Fecha límite', formatDateTime(status.paymentDeadline), status.status === 'pending' ? PAY_DD_LATE : PAY_DD)]),
    ]),
  ];
  // A paid line says so however the page learned it. A search alone does not say to attend: the line stays paid after its appointment is canceled. xd
  if (status.status === 'paid' && (!result || result.outcome === 'declined')) parts.push(message('ok', state.tried ? `Pago registrado. ${PAID_NEXT}` : 'Pago registrado.'));
  else if (result) parts.push(outcome(result));
  const payable = !unknown && !settled && status.status === 'pending';
  // Only the line that the form still names can be paid; a payment already on its way keeps its busy buttons. xd
  const pay = payable && (state.busy === 'pay' || sameLine());
  if (payable && !pay) parts.push(el('p', { class: 'text-md', text: 'Cambió el folio o la referencia. Pulse «Buscar» para ver el pago de esa cita.', attrs: { id: 'changed', role: 'status' } }));
  const another = button('Buscar otra cita', a.onAnother, false);
  another.id = 'another';
  if (state.busy) another.setAttribute('aria-disabled', 'true');
  parts.push(el('div', { class: ACTS }, [
    ...(pay ? [busyButton('pay', `Pagar ${formatMoney(status.amount)} (simulado)`, 'Pagando…', () => a.onPay(false)),
      busyButton('pay-declined', 'Simular pago rechazado', 'Pagando…', () => a.onPay(true), false)] : []),
    ...(unknown ? [busyButton('recheck', 'Volver a consultar', 'Consultando…', a.onRecheck)] : []),
    another,
  ]));
  // The simulated-payment note follows the buttons, as in the canvas. xd
  if (pay) parts.push(el('p', { class: 'text-sm text-ink-soft', text: 'El pago es simulado en esta versión académica: no se cobra dinero real.' }));
  return el('section', { class: 'flex flex-col gap-3 border-t-2 border-line pt-5', attrs: { 'aria-labelledby': 'line-title' } }, parts);
}

export function render(main: HTMLElement, a: LineActions): void {
  // As the canvas: the form stays, the alert follows it and the line found sits below (the stale-answer guard of main.ts keeps it current). xd
  const parts: Node[] = [heading('Pagar una cita con línea de captura', 'Para la consulta que recepción agendó a una persona sin cuenta. Escriba el folio de la cita y la referencia de su línea de captura.', 'portal'), form(a)];
  if (state.alert) parts.push(notice('error', [state.alert], { attrs: { id: 'alert', tabindex: '-1', role: 'alert' } }));
  if (state.status) parts.push(summary(state.status, a));
  main.replaceChildren(el('div', { class: 'flex flex-col gap-5' }, parts));
}
