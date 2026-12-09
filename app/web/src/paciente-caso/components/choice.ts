// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// «¿Qué prefiere?»: a free follow-up booked within 48 hours (D-80) or a 100% refund without administrator validation (D-79).
import type { FreeBenefitItem } from '../../../../shared/contract.js';
import { button, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney } from '../../ui/format.js';
import { INLINE_PANEL } from '../../ui/look-list.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { state, type Pick } from '../state.js';

export interface ChoiceActions {
  onPick: (p: Pick) => void;
  onRefund: () => void;
  onConfirm: () => void;
  onBack: () => void;
}

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export function choice(c: FreeBenefitItem, price: number, a: ChoiceActions): HTMLElement[] {
  const open = Date.parse(c.deadline) > Date.now() && c.canBook;
  const limit = lowerFirst(formatDateTime(c.deadline));
  const follow = open
    ? `Continuar seguimiento: una consulta nueva de ${c.specialty}, sin costo. Tiene hasta el ${limit} para agendarla.`
    : `Continuar seguimiento: ya no está disponible (venció el ${limit}).`;
  const options: [Pick, string][] = open ? [['follow', follow], ['refund', `Solicitar reembolso: el 100% del pago, ${formatMoney(price)}, en línea; el caso se cierra.`]]
    : [['refund', `Solicitar reembolso: el 100% del pago, ${formatMoney(price)}, en línea; el caso se cierra.`]];
  const parts: HTMLElement[] = [
    radios({ name: 'choice', legend: '¿Qué prefiere? Puede elegir una de las dos opciones; no puede tener ambas.', options, selected: state.pick,
      error: state.tried && !state.pick ? 'Elija una opción para continuar.' : undefined, onSelect: a.onPick }),
  ];
  if (!open) parts.push(el('p', { class: 'text-sm text-amber', text: follow }));
  if (state.confirming) {
    const yes = button(state.sending ? 'Enviando…' : 'Solicitar reembolso', a.onConfirm);
    if (state.sending) yes.setAttribute('aria-disabled', 'true');
    yes.id = 'confirm-go';
    parts.push(el('div', { class: INLINE_PANEL, attrs: { role: 'group', 'aria-labelledby': 'confirm-title' } }, [
      el('p', { class: 'font-semibold', text: `¿Solicitar el reembolso del caso ${c.folio}?`, attrs: { id: 'confirm-title', tabindex: '-1' } }),
      el('p', { text: `Se le reembolsan ${formatMoney(price)} (100% del pago de la consulta) en línea y el caso se cierra.${open ? ' Ya no podrá agendar la cita de seguimiento sin costo.' : ''}` }),
      el('div', { class: 'flex flex-wrap gap-3' }, [yes, button('Volver', a.onBack, false)]),
    ]));
  } else {
    const go = state.pick === 'follow'
      ? el('a', { class: 'inline-flex min-h-11 items-center rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Agendar cita de seguimiento', attrs: { href: `/final/paciente/agendar.html?caso=${encodeURIComponent(c.folio)}` } })
      : button('Solicitar reembolso', a.onRefund);
    go.id = 'choice-go';
    parts.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3' }, [go, el('a', { class: LINK, text: 'Volver al inicio', attrs: { href: '/final/paciente/inicio.html' } })]));
  }
  return parts;
}
