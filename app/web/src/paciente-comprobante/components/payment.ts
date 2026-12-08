// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// «Pago pendiente»: the línea de captura, its payment slip and the simulated online payment (D-38; D-138; D-145).
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney, formatReference, formatTime } from '../../ui/format.js';
import { lowerFirst, payAction } from '../../paciente-comun/texts.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { state } from '../state.js';

export interface PaymentActions {
  onPay: () => void;
  onDecline: () => void;
  onCopy: () => void;
}

const row = (k: string, v: Node | string): HTMLElement => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium' }, [v])]);

function problem(a: Appointment): HTMLElement | undefined {
  const due = a.paymentDeadline ? formatTime(a.paymentDeadline) : '';
  const text = state.phase === 'declined'
    ? ['No se pudo completar el pago.', `No se realizó ningún cargo y su cita sigue agendada pendiente de pago. Vuelva a pulsar «Pagar en línea» antes de las ${due}; después de esa hora la cita se cancela por falta de pago.`]
    : state.phase === 'noanswer'
      ? ['No recibimos respuesta del pago.', 'Revisamos su cita: sigue agendada pendiente de pago y no se registró ningún cargo. Puede volver a pulsar «Pagar en línea».']
      : undefined;
  return text && el('p', { class: 'rounded-md border border-error px-4 py-3 text-error', attrs: { role: 'alert' } }, [el('strong', { text: `${text[0]} ` }), text[1]]);
}

export function payment(a: Appointment, p: PaymentActions): HTMLElement {
  const ref = formatReference(a.paymentReference ?? '');
  const busy = state.phase === 'verifying';
  const copy = el('button', { class: 'ml-2 min-h-11 rounded-md border border-line px-3 text-sm', attrs: { type: 'button', id: 'copy' } }, [
    state.copied === 'ok' ? 'Copiada' : 'Copiar', el('span', { class: 'sr-only', text: ' línea de captura' }),
  ]);
  copy.addEventListener('click', p.onCopy);
  const pay = button(busy ? 'Verificando su pago…' : 'Pagar en línea', p.onPay);
  pay.id = 'pay';
  const decline = button('Simular pago rechazado', p.onDecline, false);
  decline.id = 'decline';
  if (busy) for (const b of [pay, decline]) b.setAttribute('aria-disabled', 'true');
  const parts: Node[] = [
    el('h2', { class: 'text-xl font-semibold text-amber', text: `Pago pendiente: ${lowerFirst(payAction(a))}`, attrs: { id: 'due-title', tabindex: '-1' } }),
    el('p', { text: 'Tiene 8 horas desde que agendó. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre.' }),
  ];
  const warn = problem(a);
  if (warn) parts.push(warn);
  parts.push(
    el('dl', {}, [row('Consulta', formatMoney(a.price)), row('Línea de captura', el('span', {}, [el('span', { class: 'font-mono', text: ref }), copy]))]),
    el('details', {}, [el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Ver ficha de pago' }), el('dl', {}, [
      row('Beneficiario', 'Hospital Callejas'), row('Línea de captura', ref), row('Concepto', `Consulta de ${a.specialty}, folio ${a.folio}`),
      row('Importe', formatMoney(a.price)), row('Vigencia', a.paymentDeadline ? `Hasta el ${lowerFirst(formatDateTime(a.paymentDeadline))}` : 'Sin dato'),
    ])]),
    el('p', { class: 'text-sm', attrs: { role: 'status' }, text: state.copied === 'ok' ? 'Línea de captura copiada.' : state.copied === 'no' ? 'No se pudo copiar. Anote los 20 números de arriba.' : '' }),
    el('div', { class: 'flex flex-col gap-3 rounded-lg bg-mint-bg p-4' }, [
      el('h3', { class: 'font-semibold', text: 'Cómo pagar' }),
      el('ol', { class: 'list-decimal pl-6' }, ['Revise que el importe y la cita sean correctos.', 'Pulse «Pagar en línea».', 'Espere el aviso «Pago verificado» sin cerrar esta página.'].map((t) => el('li', { text: t }))),
      el('p', { class: 'text-sm', text: 'Pago de demostración académica: no se realiza ningún cargo real.' }),
      ...(busy ? [el('p', { class: 'font-medium', text: 'No cierre esta página.' })] : []),
      el('div', { class: 'flex flex-wrap gap-3' }, [pay, decline]),
    ]),
  );
  return el('section', { class: 'flex flex-col gap-3 rounded-lg border border-amber p-5', attrs: { 'aria-labelledby': 'due-title' } }, parts);
}
