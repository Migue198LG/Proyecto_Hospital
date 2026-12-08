// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// A sent request: when it was sent, its state, the reason and reception's decision (D-122); the doctor cannot withdraw it. xd
import type { DoctorCancellationRequestItem } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { requestStatus } from '../../comun/estado.js';
import { dateTime, dateTimeInSentence } from '../../comun/fechas.js';
import { note, statusLabel } from '../../comun/piezas.js';

function item(term: string, value: Node | string, wide = false): HTMLElement {
  return el('div', { class: wide ? 'sm:col-span-2' : '' }, [el('dt', { class: 'text-sm text-ink-soft', text: term }), el('dd', { class: 'font-medium' }, [value])]);
}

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
  const items = [item('Enviada', dateTime(r.requestedAt)), item('Estado', statusLabel(requestStatus(r))), item('Motivo', r.reason, true)];
  if (r.decidedAt) items.push(item('Decidió', decidedBy(r, r.decidedAt)));
  if (r.rejectionReason) items.push(item('Motivo del rechazo', r.rejectionReason, true));
  return el('div', {}, [el('dl', { class: 'my-4 grid gap-4 sm:grid-cols-2' }, items), ...[meaning(r)].filter((n): n is HTMLElement => n !== null)]);
}
