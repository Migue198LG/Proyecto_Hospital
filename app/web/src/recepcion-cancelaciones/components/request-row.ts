// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// One cancellation request with «Aprobar» and «Rechazar» while it can still be decided, and the decision form when open.
import type { ReceptionCancellationRequestItem } from '../../../../shared/contract.js';
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import { linkButton, listRow } from '../../ui/list-row.js';
import { ACTS, INLINE_PANEL, statusChip, type Tone } from '../../ui/look-list.js';
import type { Decision } from '../state.js';

export interface RowActions {
  onStart: (approve: boolean) => void;
  onReason: (value: string) => void;
  onConfirm: () => void;
  onCancel: () => void;
}

const STATE = { pending: 'Pendiente', approved: 'Aprobada', rejected: 'Rechazada' };
const TONE: Record<ReceptionCancellationRequestItem['state'], Tone> = { pending: 'normal', approved: 'done', rejected: 'done' };
// Reason field of 640 px; becomes FIELD_MAX from ui/ when it exists xd
const FIELD_MAX = 'max-w-160';

function decisionForm(d: Decision, a: RowActions): HTMLElement {
  const send = button(d.sending ? 'Guardando…' : d.approve ? 'Confirmar aprobación' : 'Confirmar rechazo', a.onConfirm);
  send.disabled = d.sending;
  return el('div', { class: INLINE_PANEL }, [
    el('p', { text: d.approve ? 'La cita quedará «Cancelada por el doctor» y el paciente recibirá el reembolso en línea.' : 'La cita sigue en pie; el médico verá el motivo.' }),
    el('div', { class: FIELD_MAX }, [field({ id: 'reason', label: d.approve ? 'Nota (opcional)' : 'Motivo del rechazo (obligatorio)', value: d.reason, error: d.error || undefined, onInput: a.onReason })]),
    ...(d.serverError ? [message('error', d.serverError)] : []),
    el('div', { class: ACTS }, [send, button('Cancelar', a.onCancel, false)]),
  ]);
}

export function requestRow(x: ReceptionCancellationRequestItem, d: Decision | undefined, a: RowActions): HTMLElement {
  const lines = [
    `Cita ${x.folio}: ${formatDate(x.startAt)}, ${formatTime(x.startAt)}`,
    `Solicitó ${x.doctor} el ${formatDate(x.requestedAt)}, ${formatTime(x.requestedAt)}`,
    `Motivo: «${x.reason}»`,
  ];
  if (x.decidedBy) lines.push(`Decidió ${x.decidedBy}${x.rejectionReason ? `. Motivo: «${x.rejectionReason}»` : ''}`);
  const end: Node[] = [statusChip(STATE[x.state], TONE[x.state])];
  if (x.canDecide && !d) end.push(el('span', { class: 'flex flex-wrap gap-x-5 gap-y-1' }, [linkButton('Aprobar', () => a.onStart(true)), linkButton('Rechazar', () => a.onStart(false))]));
  return listRow(x.patient, lines, end, d ? decisionForm(d, a) : undefined);
}
