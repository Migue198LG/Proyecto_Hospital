// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// The body once the payment is settled: paid, free (D-80) or cancelled for lack of payment (D-24).
import { el } from '../../ui/dom.js';
import { addHours } from '../../ui/days.js';
import { formatDate, formatDateTime, formatMoney, formatTime } from '../../ui/format.js';
import { ACTION_PRIMARY } from '../../ui/look-form.js';
import { notice } from '../../ui/notice.js';
import { FACT_ROW } from '../../paciente-comun/look.js';
import { firstName, type Appointment } from '../../paciente-comun/records.js';
import { freeCost } from '../../paciente-comun/free.js';
import { more } from '../../paciente-comun/more.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { state } from '../state.js';

export const arrivalWindow = (a: Appointment): string => `${formatDate(a.startAt)}, de ${formatTime(addHours(a.startAt, -0.25))} a ${formatTime(addHours(a.startAt, 0.25))}`;

function item(title: string, ...body: Node[]): HTMLElement {
  return el('li', { class: FACT_ROW }, [el('strong', { class: 'font-semibold', text: title }), el('div', {}, body)]);
}

export function settled(a: Appointment): HTMLElement {
  const kid = !a.person.isOwn;
  const win = arrivalWindow(a);
  if (state.phase === 'expired') {
    return el('div', { class: 'flex flex-col gap-5 pt-2' }, [
      notice('error', [
        el('strong', { class: 'font-semibold', text: 'Su cita se canceló porque no se pagó a tiempo. ' }),
        `El plazo terminó el ${a.paymentDeadline ? lowerFirst(formatDateTime(a.paymentDeadline)) : 'día que vencía'}. No se le cobró nada. Si aún necesita la consulta, agende una nueva cita.`,
      ], { attrs: { id: 'notice', tabindex: '-1' } }),
      el('a', { class: ACTION_PRIMARY, text: 'Agendar una nueva cita', attrs: { href: '/final/paciente/agendar.html' } }),
    ]);
  }
  if (state.phase === 'free') {
    const o = a.freeOrigin;
    return el('ul', { class: 'flex flex-col pt-2' }, [
      item('Costo', el('p', { text: `${freeCost(o?.reason, o?.folio ?? '')}${o?.reason === 'no_show' ? '' : ', ligada a esa cita'}. No hay línea de captura ni pago.` })),
      item('Llegada', el('p', { text: `${win}, en recepción, con una identificación oficial. Después, la cita se marca «No acudió» y ya no hay otra cita sin costo.` })),
      item('Si cancela', el('p', { text: 'Puede cancelarla en «Citas» antes de su inicio, sin reembolso, y pierde la cita sin costo.' })),
    ]);
  }
  const bring = kid ? `Como la cita es de ${firstName(a.person)}, presente la identificación oficial de quien lo acompaña como tutor.` : 'Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.';
  const how = `Registre ${kid ? 'la' : 'su'} llegada entre 15 minutos antes y 15 minutos después de la hora de la consulta y presente una identificación oficial. ${bring}`;
  return el('ul', { class: 'flex flex-col pt-2' }, [
    item('Pagado', el('p', { text: `${formatMoney(a.price)}${state.paidAt ? ` el ${lowerFirst(formatDateTime(state.paidAt))}` : ''}` })),
    item('Llegada', el('p', { text: `${win}, en recepción. Después, la cita se marca «No acudió», sin reembolso.` }), more('Leer más', 'Leer menos', [el('p', { text: how })])),
  ]);
}
