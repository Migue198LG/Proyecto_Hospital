// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// «Pagar en línea»: the simulated payment of the whole purchase; nothing exists until it is paid (D-83; D-138).
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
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
    parts.push(el('p', { class: 'rounded-md border border-error px-4 py-3 text-error', attrs: { role: 'alert', id: 'notice', tabindex: '-1' } }, [
      el('strong', { text: `${title} ` }), state.phase === 'changed' && state.message ? `${state.message} ${text}` : text,
    ]));
  }
  const pay = button(busy ? 'Verificando su pago…' : 'Pagar en línea', p.onPay);
  pay.id = 'pay';
  const decline = button('Simular pago rechazado', p.onDecline, false);
  decline.id = 'decline';
  if (busy) for (const b of [pay, decline]) b.setAttribute('aria-disabled', 'true');
  parts.push(el('div', { class: 'flex flex-col gap-3 rounded-lg bg-mint-bg p-4' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Pagar en línea', attrs: { id: 'pay-title' } }),
    el('ol', { class: 'list-decimal pl-6' }, ['Revise que los servicios, los horarios y el total sean correctos.', 'Pulse «Pagar en línea».', 'Espere el aviso «Pago verificado» sin cerrar esta página.'].map((t) => el('li', { text: t }))),
    el('p', { class: 'text-sm', text: 'Pago de demostración académica: no se realiza ningún cargo real.' }),
    ...(busy ? [el('p', { class: 'font-medium', text: 'No cierre esta página.' })] : []),
    el('div', { class: 'flex flex-wrap gap-3' }, [pay, decline]),
  ]));
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'pay-title' } }, parts);
}
