// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR. xd
// Draws «Pagar con línea de captura»: the form, then the amount, deadline and status of the line, never personal data (D-04; D-139). xd
import type { PublicPaymentResult, PublicPaymentStatus } from '../../../shared/contract.js';
import { button, field, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { ACTION_PRIMARY } from '../ui/look-form.js';
import { formatDateTime, formatMoney } from '../ui/format.js';
import { DD_SUMMARY, DL_SUMMARY, DT_SUMMARY, type Tone, statusChip } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { state, type Key } from './state.js';

export interface LineActions {
  onInput: (key: Key, value: string) => void;
  onSearch: () => void;
  onPay: (declined: boolean) => void;
  onAnother: () => void;
}

const STATUS: Record<PublicPaymentStatus['status'], { text: string; tone: Tone }> = {
  pending: { text: 'Pendiente de pago', tone: 'normal' },
  paid: { text: 'Pagada', tone: 'done' },
  expired: { text: 'Vencida', tone: 'bad' },
  canceled: { text: 'Cancelada', tone: 'bad' },
};

const row = (term: string, value: Node | string): HTMLElement => el('div', { class: DL_SUMMARY }, [el('dt', { class: DT_SUMMARY, text: term }), el('dd', { class: DD_SUMMARY }, [value])]);

// A button that is busy keeps the focus: aria-disabled instead of disabled; the handlers ignore the click while busy. xd
function busyButton(id: string, text: string, busyText: string, onClick: () => void, primary = true): HTMLButtonElement {
  const b = button(state.busy ? busyText : text, onClick, primary);
  b.id = id;
  if (state.busy) b.setAttribute('aria-disabled', 'true');
  return b;
}

// The only search path: the form's submit handler, so Enter and the click both go through it. xd
function submitButton(): HTMLButtonElement {
  return el('button', { class: ACTION_PRIMARY, text: state.busy ? 'Buscando…' : 'Buscar',
    attrs: { type: 'submit', id: 'search', ...(state.busy ? { 'aria-disabled': 'true' } : {}) } });
}

function form(a: LineActions): HTMLElement {
  const f = el('form', { class: 'flex flex-col items-start gap-4', attrs: { novalidate: '' } }, [
    field({ id: 'folio', label: 'Folio de la cita', value: state.values.folio, error: state.errors.folio, placeholder: 'CIT-2026-000073', onInput: (v) => a.onInput('folio', v) }),
    field({ id: 'reference', label: 'Referencia de pago (20 dígitos)', value: state.values.reference, error: state.errors.reference, inputmode: 'numeric',
      hint: 'Viene en la línea de captura que le dio recepción.', onInput: (v) => a.onInput('reference', v) }),
    submitButton(),
  ]);
  f.addEventListener('submit', (e) => { e.preventDefault(); a.onSearch(); });
  return f;
}

function outcome(r: PublicPaymentResult): HTMLElement {
  if (r.outcome === 'matched') return message('ok', `Pago registrado${r.paidAt ? ` (${formatDateTime(r.paidAt)})` : ''}. Preséntese en recepción con su identificación el día de la cita.`);
  if (r.outcome === 'late') return notice('warn', [`El pago llegó después del plazo: la cita no se reactiva y se le reembolsa el 100 %, ${formatMoney(r.amount)}.`], { attrs: { role: 'status' } });
  if (r.outcome === 'duplicate') return notice('info', ['Esta línea de captura ya estaba pagada; no se cobró de nuevo.'], { attrs: { role: 'status' } });
  return message('error', 'No se pudo completar el pago. No se realizó ningún cargo; puede intentarlo de nuevo antes del plazo.');
}

function summary(status: PublicPaymentStatus, a: LineActions): HTMLElement {
  const result = state.result;
  const shown = STATUS[result && result.outcome !== 'declined' ? result.status : status.status];
  const settled = Boolean(result && result.outcome !== 'declined');
  const parts: Node[] = [
    el('h2', { class: 'text-xl font-semibold', text: `Cita ${state.pair?.folio ?? ''}`, attrs: { id: 'line-title', tabindex: '-1' } }),
    el('dl', {}, [
      row('Importe', formatMoney(status.amount)),
      ...(settled ? [] : [row('Pagar antes de', formatDateTime(status.paymentDeadline))]),
      row('Estado del pago', statusChip(shown.text, shown.tone)),
    ]),
  ];
  if (result) parts.push(outcome(result));
  if (!settled && status.status === 'pending') {
    parts.push(
      el('p', { class: 'text-sm text-ink-soft', text: 'El pago es simulado en esta versión académica: no se cobra dinero real.' }),
      el('div', { class: 'flex flex-wrap items-center gap-x-7 gap-y-2' }, [
        busyButton('pay', `Pagar ${formatMoney(status.amount)} (simulado)`, 'Pagando…', () => a.onPay(false)),
        busyButton('pay-declined', 'Simular pago rechazado', 'Pagando…', () => a.onPay(true), false),
      ]),
    );
  }
  const another = button('Buscar otra cita', a.onAnother, false);
  another.id = 'another';
  if (state.busy) another.setAttribute('aria-disabled', 'true');
  parts.push(el('div', {}, [another]));
  return el('section', { class: 'flex flex-col gap-4', attrs: { 'aria-labelledby': 'line-title' } }, parts);
}

export function render(main: HTMLElement, a: LineActions): void {
  const parts: Node[] = [heading('Pagar una cita con línea de captura', 'Para la consulta que recepción agendó a una persona sin cuenta. Escriba el folio de la cita y la referencia de su línea de captura.', 'portal')];
  if (state.alert) {
    const alert = message('error', state.alert);
    alert.id = 'alert';
    parts.push(alert);
  }
  parts.push(state.status ? summary(state.status, a) : form(a));
  main.replaceChildren(...parts);
}
