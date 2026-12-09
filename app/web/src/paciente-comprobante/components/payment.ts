// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// «Pago pendiente»: the línea de captura, its payment slip and the simulated online payment (D-38; D-138; D-145).
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { formatDateTime, formatMoney, formatReference, formatTime } from '../../ui/format.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { DD, DL_ROW, DT, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { notice } from '../../ui/notice.js';
import { DD_BIG, DD_NUM, DL_WRAP, MORE_SUMMARY_INHERIT } from '../../paciente-comun/look.js';
import { switchText } from '../../paciente-comun/more.js';
import { lowerFirst, payAction } from '../../paciente-comun/texts.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { state } from '../state.js';

export interface PaymentActions {
  onPay: () => void;
  onDecline: () => void;
  onCopy: () => void;
}

const row = (k: string, v: (Node | string)[], dd = DD): HTMLElement => el('div', { class: DL_ROW }, [el('dt', { class: DT, text: k }), el('dd', { class: dd }, v)]);

// The payment slip is a plainer list: a top line only, labels of 190 px from 521 px of container. xd
const SLIP_ROW = 'grid grid-cols-1 gap-x-4 gap-y-0.5 border-b border-line-soft py-2 text-base last:border-b-0 @min-[521px]:grid-cols-[190px_minmax(0,1fr)]';
const slipRow = (k: string, v: string, dd = 'font-medium'): HTMLElement => el('div', { class: SLIP_ROW }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: dd, text: v })]);

function problem(a: Appointment): HTMLElement | undefined {
  const due = a.paymentDeadline ? formatTime(a.paymentDeadline) : '';
  const text = state.phase === 'declined'
    ? ['No se pudo completar el pago.', `No se realizó ningún cargo y su cita sigue agendada pendiente de pago. Vuelva a pulsar «Pagar en línea» antes de las ${due}; después de esa hora la cita se cancela por falta de pago.`]
    : state.phase === 'noanswer'
      ? ['No recibimos respuesta del pago.', 'Revisamos su cita: sigue agendada pendiente de pago y no se registró ningún cargo. Puede volver a pulsar «Pagar en línea».']
      : undefined;
  return text && notice('error', [el('strong', { class: 'font-semibold', text: `${text[0]} ` }), text[1]], { attrs: { role: 'alert' } });
}

// The payment slip opens under «Ver ficha de pago» and closes under «Ocultar ficha de pago». xd
function slip(a: Appointment, ref: string): HTMLElement {
  const summary = el('summary', { class: MORE_SUMMARY_INHERIT, text: 'Ver ficha de pago' });
  const box = el('details', { class: 'max-w-160' }, [summary, el('dl', { class: 'mt-1.5 border-t border-line-soft py-1' }, [
    slipRow('Beneficiario', 'Hospital Callejas'), slipRow('Línea de captura', ref, 'font-medium tracking-[0.04em]'), slipRow('Concepto', `Consulta de ${a.specialty}, folio ${a.folio}`),
    slipRow('Importe', formatMoney(a.price)), slipRow('Vigencia', a.paymentDeadline ? `Hasta el ${lowerFirst(formatDateTime(a.paymentDeadline))}` : 'Sin dato'),
  ])]);
  switchText(box, summary, 'Ver ficha de pago', 'Ocultar ficha de pago');
  return box;
}

export function payment(a: Appointment, p: PaymentActions): HTMLElement {
  const ref = formatReference(a.paymentReference ?? '');
  const busy = state.phase === 'verifying';
  const copy = el('button', { class: LINK_ACTION, attrs: { type: 'button', id: 'copy' } }, [
    state.copied === 'ok' ? 'Copiada' : 'Copiar', el('span', { class: 'sr-only', text: ' línea de captura' }),
  ]);
  copy.addEventListener('click', p.onCopy);
  const pay = button(busy ? 'Verificando su pago…' : 'Pagar en línea', p.onPay);
  pay.id = 'pay';
  const decline = button('Simular pago rechazado', p.onDecline, false);
  decline.id = 'decline';
  if (busy) for (const b of [pay, decline]) b.setAttribute('aria-disabled', 'true');
  const parts: Node[] = [
    el('h2', { class: `flex items-start gap-2.5 ${SECTION_TITLE} text-amber`, attrs: { id: 'due-title', tabindex: '-1' } }, [
      icon('warning', { size: 24, class: 'mt-0.75' }), el('span', { text: `Pago pendiente: ${lowerFirst(payAction(a))}` }),
    ]),
    el('p', { class: '-mt-2 text-base text-amber', text: 'Tiene 8 horas desde que agendó. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre.' }),
  ];
  const warn = problem(a);
  if (warn) parts.push(warn);
  parts.push(
    el('dl', { class: DL_WRAP }, [row('Consulta', [formatMoney(a.price)]), row('Línea de captura', [el('span', { class: DD_NUM, text: ref }), copy], DD_BIG)]),
    slip(a, ref),
    el('p', { class: 'text-sm text-ink-soft empty:hidden', attrs: { role: 'status' }, text: state.copied === 'ok' ? 'Línea de captura copiada.' : state.copied === 'no' ? 'No se pudo copiar. Anote los 20 números de arriba.' : '' }),
    el('div', { class: 'flex flex-col gap-3.5 border-t border-line-soft pt-5' }, [
      el('h3', { class: SECTION_TITLE, text: 'Cómo pagar' }),
      el('ol', { class: 'flex list-decimal flex-col gap-1.5 pl-6' }, ['Revise que el importe y la cita sean correctos.', 'Pulse «Pagar en línea».', 'Espere el aviso «Pago verificado» sin cerrar esta página.'].map((t) => el('li', { text: t }))),
      notice('info', ['Pago de demostración académica: no se realiza ningún cargo real.']),
      ...(busy ? [el('p', { class: 'flex min-h-14 items-center gap-3 text-lg font-medium' }, [icon('spinner', { size: 24, class: 'animate-spin motion-reduce:animate-none' }), 'No cierre esta página.'])] : []),
      el('div', { class: 'flex flex-wrap items-center gap-x-4 gap-y-3' }, [pay, decline]),
    ]),
  );
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'due-title' } }, parts);
}
