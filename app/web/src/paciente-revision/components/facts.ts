// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// «Antes de confirmar»: payment, arrival, cancellation and date changes (D-36; D-75; D-80; D-128; D-131).
import type { SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { addHours } from '../../ui/days.js';
import { formatDay, formatTime } from '../../ui/format.js';
import { MORE_SUMMARY, MORE_TEXT } from '../../ui/look-form.js';
import { SECTION } from '../../ui/look-list.js';
import { FACT_ROW, MORE_BODY, SECTION_TITLE } from '../../paciente-comun/look.js';
import { refundPolicy } from '../../paciente-comun/texts.js';
import type { BookingDraft } from '../../paciente-comun/draft.js';
import { startAt } from '../state.js';

function more(label: string, body: Node[]): HTMLElement {
  return el('details', { class: MORE_TEXT }, [el('summary', { class: MORE_SUMMARY, text: label }), el('div', { class: MORE_BODY }, body)]);
}

function fact(title: string, text: string, extra?: HTMLElement): HTMLElement {
  return el('li', { class: FACT_ROW }, [
    el('strong', { class: 'font-semibold', text: title }), el('div', {}, extra ? [el('p', { text }), extra] : [el('p', { text })]),
  ]);
}

export function facts(d: BookingDraft, person: SessionPatient | undefined): HTMLElement {
  const start = startAt(d);
  const win = `${formatDay(d.day)}, de ${formatTime(addHours(start, -0.25))} a ${formatTime(addHours(start, 0.25))}`;
  const kid = Boolean(person && !person.isOwn);
  const items = d.caseId
    ? [
      fact('Pago', `Sin costo: es la cita de seguimiento del caso ${d.caseId}. No hay línea de captura ni plazo de pago.`),
      fact('Llegada', `${win}, en recepción, con una identificación oficial. Después, la cita se marca como «No acudió» y ya no hay otra cita sin costo.`),
      fact('Si cancela', 'Puede cancelarla en línea antes de su inicio, pero no hay reembolso (no pagó nada en esta cita) y pierde la cita sin costo.'),
      fact('Cambio de fecha', 'Las citas no se cambian de fecha.'),
    ]
    : [
      fact('Pago', 'Tendrá 8 horas para pagar en línea.', more('Leer más', [el('p', { text: 'Al confirmar recibirá una línea de captura. Si no paga a tiempo, la cita se cancela.' })])),
      fact('Llegada', `${win}, en recepción.`, more('Leer más', [el('p', {
        text: `Registre su llegada en ese horario y presente una identificación oficial. ${kid ? 'Como la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.' : 'Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.'} Después de las ${formatTime(addHours(start, 0.25))} la cita se marca como «No acudió» y no hay reembolso.`,
      })])),
      fact('Si cancela', 'Le devolvemos según la anticipación con que cancele.', more('Ver política de cancelación', [
        el('p', { text: 'Puede cancelar en línea antes de la consulta. De la consulta se le devuelve:' }),
        el('ul', { class: 'mt-1.5 flex list-disc flex-col gap-1 pl-5' }, refundPolicy(start, d.price).map((t) => el('li', { text: t }))),
      ])),
      fact('Cambio de fecha', 'Las citas no se cambian de fecha.', more('Leer más', [el('p', { text: 'Si necesita otra fecha, cancele esta cita y agende una nueva.' })])),
    ];
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'facts-title' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Antes de confirmar', attrs: { id: 'facts-title' } }), el('ul', {}, items),
  ]);
}
