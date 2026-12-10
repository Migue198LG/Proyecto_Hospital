// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// «¿Qué prefiere?»: a free follow-up booked within 48 hours (D-80) or a 100% refund without administrator validation (D-79).
import type { FreeBenefitItem } from '../../../../shared/contract.js';
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDateTime, formatMoney } from '../../ui/format.js';
import { ACTION_PRIMARY, ACTION_QUIET, FIELD_ERROR, LEGEND_QUESTION, OPT_END, OPT_META, OPT_NAME, RADIO_ROW_END, ROW_INPUT } from '../../ui/look-form.js';
import { icon } from '../../ui/icon.js';
import { FORM_ACTS_STICKY, SECTION, SECTION_HELP } from '../../ui/look-list.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { state, type Pick } from '../state.js';

export interface ChoiceActions {
  onPick: (p: Pick) => void;
  onRefund: () => void;
}

/** The free follow-up can still be booked (D-80). xd */
export const followOpen = (c: FreeBenefitItem): boolean => Date.parse(c.deadline) > Date.now() && c.canBook;

/** One option row of the canvas: radio, name with its grey description, and the end column. xd */
function row(value: Pick, text: string, end: string, error: boolean, onPick: (p: Pick) => void): HTMLElement {
  const at = text.indexOf(':');
  const rest = text.slice(at + 2);
  const input = el('input', { class: ROW_INPUT, attrs: { type: 'radio', name: 'choice', value } });
  input.checked = value === state.pick;
  if (error) {
    input.setAttribute('aria-describedby', 'choice-error');
    input.setAttribute('aria-invalid', 'true');
  }
  input.addEventListener('change', () => onPick(value));
  return el('label', { class: RADIO_ROW_END }, [
    input,
    el('span', { class: 'min-w-0' }, [el('span', { class: OPT_NAME, text: text.slice(0, at) }), el('span', { class: OPT_META, text: rest.charAt(0).toUpperCase() + rest.slice(1) })]),
    el('span', { class: OPT_END, text: end }),
  ]);
}

export function choice(c: FreeBenefitItem, price: number, a: ChoiceActions): HTMLElement[] {
  const open = followOpen(c);
  const limit = lowerFirst(formatDateTime(c.deadline));
  const follow = open
    ? `Continuar seguimiento: una consulta nueva de ${c.specialty}, sin costo. Tiene hasta el ${limit} para agendarla.`
    : `Continuar seguimiento: ya no está disponible (venció el ${limit}).`;
  const refund = `Solicitar reembolso: el 100% del pago, ${formatMoney(price)}, en línea; el caso se cierra.`;
  const missing = state.tried && !state.pick;
  const rows = [row('refund', refund, formatMoney(price), missing, a.onPick)];
  if (open) rows.unshift(row('follow', follow, 'Sin costo', missing, a.onPick));
  const err = missing ? [el('p', { class: `${FIELD_ERROR} mt-1.5`, attrs: { id: 'choice-error' } }, [icon('alert', { size: 16 }), el('span', { text: 'Elija una opción para continuar.' })])] : [];
  const pick: HTMLElement[] = [el('fieldset', { class: 'flex min-w-0 flex-col', attrs: { 'aria-describedby': 'choice-help' } }, [
    el('legend', { class: LEGEND_QUESTION, text: '¿Qué prefiere?' }),
    el('p', { class: `${SECTION_HELP} mb-3`, text: 'Puede elegir una de las dos opciones; no puede tener ambas.', attrs: { id: 'choice-help' } }),
    el('div', { class: 'border-t border-line-soft' }, rows),
    ...err,
  ])];
  if (!open) pick.push(el('p', { class: 'text-sm text-amber', text: follow }));
  const go = state.pick === 'follow'
    ? el('a', { class: ACTION_PRIMARY, text: 'Agendar cita de seguimiento', attrs: { href: `/final/paciente/agendar.html?caso=${encodeURIComponent(c.folio)}` } })
    : button('Solicitar reembolso', a.onRefund);
  go.id = 'choice-go';
  return [el('section', { class: SECTION }, pick), el('div', { class: FORM_ACTS_STICKY }, [go, el('a', { class: ACTION_QUIET, text: 'Volver al inicio', attrs: { href: '/final/paciente/inicio.html' } })])];
}
