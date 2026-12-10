// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// «Datos del caso»: administrative data only, never clinical content (D-57; D-81).
import type { FreeBenefitItem, SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatDateTime, formatMoney, formatTime } from '../../ui/format.js';
import { DD, DL_ROW, DT, SECTION, SECTION_HELP, SECTION_TITLE, type Tone } from '../../ui/look-list.js';
import { DL_WRAP } from '../../paciente-comun/look.js';
import type { Appointment } from '../../paciente-comun/records.js';

export const STATE_TEXT: Record<FreeBenefitItem['state'], string> = {
  available: 'Pendiente de su elección', used: 'Cita de seguimiento agendada', forfeited: 'Cita de seguimiento perdida',
  refund_chosen: 'Reembolso elegido: caso cerrado', expired: 'Solo puede pedir reembolso',
};

/** The tone of the case's status chip; never mint. xd */
export const STATE_TONE: Record<FreeBenefitItem['state'], Tone> = { available: 'normal', used: 'done', forfeited: 'soft', refund_chosen: 'done', expired: 'warn' };

/** A case whose follow-up deadline passed reads as «expired». xd */
export const stateKey = (c: FreeBenefitItem): FreeBenefitItem['state'] => (c.state === 'available' && Date.parse(c.deadline) <= Date.now() ? 'expired' : c.state);

export function stateText(c: FreeBenefitItem): string {
  return STATE_TEXT[stateKey(c)];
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
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: 'Datos del caso' }),
    el('dl', { class: DL_WRAP }, rows.map(([k, v]) => el('div', { class: DL_ROW }, [el('dt', { class: DT, text: k }), el('dd', { class: DD, text: v })]))),
    el('p', { class: SECTION_HELP, text: 'Aquí no se muestra contenido clínico de la consulta. La consulta original no se reanuda: si elige seguimiento, tendrá una consulta nueva.' }),
  ]);
}
