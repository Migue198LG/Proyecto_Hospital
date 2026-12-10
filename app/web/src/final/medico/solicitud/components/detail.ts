// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// A sent request: when it was sent, its state, the reason and reception's decision (D-122); the doctor cannot withdraw it. xd
import type { DoctorCancellationRequestItem } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { requestStatus } from '../../comun/estado.js';
import { dateTime, dateTimeInSentence } from '../../comun/fechas.js';
import { note, statusLabel } from '../../comun/piezas.js';
import { DD, DL_ROW, DT, ROWS, SECTION, SECTION_TITLE } from '../../../../ui/look-list.js';

const item = (term: string, value: Node | string): HTMLElement =>
  el('div', { class: DL_ROW }, [el('dt', { class: DT, text: term }), el('dd', { class: DD }, [value])]);

/** A canvas section: its title and a list of terms. xd */
const block = (id: string, title: string, items: HTMLElement[], after: HTMLElement[] = []): HTMLElement =>
  el('section', { class: `${SECTION} *:my-0`, attrs: { 'aria-labelledby': id } }, [
    el('h2', { class: SECTION_TITLE, text: title, attrs: { id } }),
    el('dl', { class: `${ROWS} max-w-190` }, items),
    ...after,
  ]);

// What the state means for the appointment; a pending request that no longer applies says so. xd
function meaning(r: DoctorCancellationRequestItem): HTMLElement | null {
  switch (r.state) {
    case 'pending':
      return note([r.isOpen
        ? 'Recepción decide antes del inicio de la cita. Si no decide a tiempo, la cita sigue en pie y usted la atiende.'
        : 'La cita cambió después de enviar la solicitud (por ejemplo, el paciente la canceló): la solicitud ya no tiene efecto.']);
    case 'rejected':
      return note(['La cita sigue en pie.'], 'warn');
    case 'approved':
      return null;
  }
}

// «Nombre (REC-00001), lunes 14 de diciembre de 2026, 9:00 a. m.»; a missing name or identifier leaves no stray comma. xd
function decidedBy(r: DoctorCancellationRequestItem, decidedAt: string): string {
  const who = [r.decidedBy ?? '', r.decidedByIdentifier ? `(${r.decidedByIdentifier})` : ''].filter(Boolean).join(' ');
  return who ? `${who}, ${dateTimeInSentence(decidedAt)}` : dateTime(decidedAt);
}

export function renderDetail(r: DoctorCancellationRequestItem): HTMLElement {
  const reply = [item('Respuesta', statusLabel(requestStatus(r)))];
  if (r.decidedAt) reply.push(item('Respondió', decidedBy(r, r.decidedAt)));
  if (r.rejectionReason) reply.push(item('Motivo del rechazo', r.rejectionReason));
  return el('div', { class: 'flex flex-col gap-6 *:my-0' }, [
    block('solicitud-cita', 'Cita', [item('Paciente', r.patient), item('Folio de la cita', r.folio), item('Fecha y hora', dateTime(r.startAt))]),
    block('solicitud-enviada', 'Su solicitud', [item('Enviada', dateTime(r.requestedAt)), item('Motivo', r.reason)]),
    block('solicitud-respuesta', 'Respuesta de recepción', reply, [meaning(r)].filter((n): n is HTMLElement => n !== null)),
  ]);
}
