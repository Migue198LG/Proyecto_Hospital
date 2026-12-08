// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// «Datos del caso»: administrative data only, never clinical content (D-57; D-81).
import type { FreeBenefitItem, SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatDateTime, formatMoney, formatTime } from '../../ui/format.js';
import type { Appointment } from '../../paciente-comun/records.js';

export const STATE_TEXT: Record<FreeBenefitItem['state'], string> = {
  available: 'Pendiente de su elección', used: 'Cita de seguimiento agendada', forfeited: 'Cita de seguimiento perdida',
  refund_chosen: 'Reembolso elegido: caso cerrado', expired: 'Solo puede pedir reembolso',
};

export function stateText(c: FreeBenefitItem): string {
  return c.state === 'available' && Date.parse(c.deadline) <= Date.now() ? STATE_TEXT.expired : STATE_TEXT[c.state];
}

export function facts(c: FreeBenefitItem, person: SessionPatient, a: Appointment | undefined): HTMLElement {
  const rows: [string, string][] = [
    ['Folio del caso', c.folio],
    ['Paciente', person.isOwn ? person.name : `${person.name}, menor a su cargo; usted elige como su tutor o tutora`],
    ['Cita', c.folio], ['Especialidad', c.specialty], ['Médico', c.originalDoctor],
    ['Fecha de la cita', `${formatDate(c.originalStartAt)}, ${formatTime(c.originalStartAt)}${a ? ` a ${formatTime(a.endAt)}` : ''}`],
    ['Motivo', 'La consulta no se pudo completar.'],
    ['Caso abierto', formatDateTime(c.openedAt)],
    ['Pago verificado de la consulta', a ? formatMoney(a.price) : 'Ver en Citas'],
    ['Estado de la cita', 'Atención incompleta'],
    ['Estado del caso', stateText(c)],
  ];
  return el('section', { class: 'flex flex-col gap-2' }, [
    el('h2', { class: 'text-xl font-semibold', text: 'Datos del caso' }),
    el('dl', {}, rows.map(([k, v]) => el('div', { class: 'flex flex-wrap justify-between gap-x-4 border-b border-line-soft py-2' }, [el('dt', { class: 'text-ink-soft', text: k }), el('dd', { class: 'font-medium', text: v })]))),
    el('p', { class: 'text-sm text-ink-soft', text: 'Aquí no se muestra contenido clínico de la consulta. La consulta original no se reanuda: si elige seguimiento, tendrá una consulta nueva.' }),
  ]);
}
