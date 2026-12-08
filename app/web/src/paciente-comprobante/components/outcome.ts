// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// The body once the payment is settled: paid, free follow-up (D-80) or cancelled for lack of payment (D-24).
import { el } from '../../ui/dom.js';
import { addHours } from '../../ui/days.js';
import { formatDate, formatDateTime, formatMoney, formatTime } from '../../ui/format.js';
import { firstName, type Appointment } from '../../paciente-comun/records.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { state } from '../state.js';

const BTN = 'inline-flex min-h-11 items-center self-start rounded-md bg-mint px-4 py-2 font-medium text-white';

export const arrivalWindow = (a: Appointment): string => `${formatDate(a.startAt)}, de ${formatTime(addHours(a.startAt, -0.25))} a ${formatTime(addHours(a.startAt, 0.25))}`;

function item(title: string, ...body: Node[]): HTMLElement {
  return el('li', { class: 'grid gap-1 border-b border-line-soft py-3 sm:grid-cols-[9rem_1fr]' }, [el('strong', { text: title }), el('div', {}, body)]);
}

export function settled(a: Appointment): HTMLElement {
  const kid = !a.person.isOwn;
  const win = arrivalWindow(a);
  if (state.phase === 'expired') {
    return el('div', { class: 'flex flex-col gap-3' }, [
      el('p', { class: 'rounded-md border border-error px-4 py-3 text-error', attrs: { id: 'notice', tabindex: '-1' } }, [
        el('strong', { text: 'Su cita se canceló porque no se pagó a tiempo. ' }),
        `El plazo terminó el ${a.paymentDeadline ? lowerFirst(formatDateTime(a.paymentDeadline)) : 'día que vencía'}. No se le cobró nada. Si aún necesita la consulta, agende una nueva cita.`,
      ]),
      el('a', { class: BTN, text: 'Agendar una nueva cita', attrs: { href: '/final/paciente/agendar.html' } }),
    ]);
  }
  if (state.phase === 'free') {
    const o = a.freeOrigin;
    return el('ul', {}, [
      item('Costo', el('p', { text: `Sin costo: es la cita de seguimiento del caso ${o?.folio ?? ''}, ligada a esa cita. No hay línea de captura ni pago.` })),
      item('Llegada', el('p', { text: `${win}, en recepción, con una identificación oficial. Después, la cita se marca «No acudió» y ya no hay otra cita sin costo.` })),
      item('Si cancela', el('p', { text: 'Puede cancelarla en «Citas» antes de su inicio, sin reembolso, y pierde la cita sin costo.' })),
    ]);
  }
  return el('ul', {}, [
    item('Pagado', el('p', { text: `${formatMoney(a.price)}${state.paidAt ? ` el ${lowerFirst(formatDateTime(state.paidAt))}` : ''}` })),
    item('Llegada', el('p', { text: `${win}, en recepción. Después, la cita se marca «No acudió», sin reembolso.` }), el('details', {}, [
      el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más' }),
      el('p', { text: `Registre ${kid ? 'la' : 'su'} llegada entre 15 minutos antes y 15 minutos después de la hora de la consulta y presente una identificación oficial. ${kid ? `Como la cita es de ${firstName(a.person)}, presente la identificación oficial de quien lo acompaña como tutor.` : 'Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.'}` }),
    ])),
  ]);
}
