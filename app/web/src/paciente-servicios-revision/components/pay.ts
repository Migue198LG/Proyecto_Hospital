// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «Pagar en línea»: the simulated payment of the whole purchase; nothing exists until it is paid (D-83; D-138).
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { SECTION } from '../../ui/look-list.js';
import { notice } from '../../ui/notice.js';
import { state } from '../state.js';

export interface PayActions {
  onPay: () => void;
  onDecline: () => void;
}

const PROBLEM: Record<'declined' | 'noanswer' | 'changed', [string, string]> = {
  declined: ['No se pudo completar el pago.', 'No se realizó ningún cargo y no se compró nada. Vuelva a pulsar «Pagar en línea».'],
  noanswer: ['No recibimos respuesta del pago.', 'Antes de volver a pagar, revise en «Servicios» si la compra ya aparece; si no aparece, no se le cobró nada.'],
  changed: ['No se pudo completar la compra.', 'No se realizó ningún cargo y no se compró nada.'],
};

export function payBox(p: PayActions): HTMLElement {
  const busy = state.phase === 'verifying';
  const parts: Node[] = [];
  if (state.phase === 'declined' || state.phase === 'noanswer' || state.phase === 'changed') {
    const [title, text] = PROBLEM[state.phase];
    parts.push(notice('error', [
      el('strong', { class: 'font-semibold', text: `${title} ` }), state.phase === 'changed' && state.message ? `${state.message} ${text}` : text,
    ], { attrs: { role: 'alert', id: 'notice', tabindex: '-1' } }));
  }
  const pay = button(busy ? 'Verificando su pago…' : 'Pagar en línea', p.onPay);
  pay.id = 'pay';
  const decline = button('Simular pago rechazado', p.onDecline, false);
  decline.id = 'decline';
  if (busy) for (const b of [pay, decline]) b.setAttribute('aria-disabled', 'true');
  const waiting = el('p', { class: 'flex min-h-14 items-center gap-3 text-lg font-medium' }, [icon('spinner', { size: 24, class: 'animate-spin motion-reduce:animate-none' }), 'No cierre esta página.']);
  parts.push(el('div', { class: 'flex flex-col gap-3.5 border-t border-line-soft pt-5' }, [
    el('h2', { class: 'text-2xl font-semibold', text: 'Pagar en línea', attrs: { id: 'pay-title' } }),
    el('ol', { class: 'flex list-decimal flex-col gap-1.5 pl-6' }, ['Revise que los servicios, los horarios y el total sean correctos.', 'Pulse «Pagar en línea».', 'Espere el aviso «Pago verificado» sin cerrar esta página.'].map((t) => el('li', { text: t }))),
    notice('info', ['Pago de demostración académica: no se realiza ningún cargo real.']),
    ...(busy ? [waiting] : []),
    el('div', { class: 'flex flex-wrap items-center gap-x-4 gap-y-3' }, [pay, decline]),
  ]));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'pay-title' } }, parts);
}
