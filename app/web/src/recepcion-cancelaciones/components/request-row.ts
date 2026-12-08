// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// One cancellation request with «Aprobar» and «Rechazar» while it can still be decided, and the decision form when open.
import type { ReceptionCancellationRequestItem } from '../../../../shared/contract.js';
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatTime } from '../../ui/format.js';
import type { Decision } from '../state.js';

export interface RowActions {
  onStart: (approve: boolean) => void;
  onReason: (value: string) => void;
  onConfirm: () => void;
  onCancel: () => void;
}

const STATE = { pending: 'Pendiente', approved: 'Aprobada', rejected: 'Rechazada' };

function decisionForm(d: Decision, a: RowActions): HTMLElement {
  const send = button(d.sending ? 'Guardando…' : d.approve ? 'Confirmar aprobación' : 'Confirmar rechazo', a.onConfirm);
  send.disabled = d.sending;
  return el('div', { class: 'mt-3 flex flex-col gap-3 border-l-4 border-mint bg-mint-bg p-4' }, [
    el('p', { text: d.approve ? 'La cita quedará «Cancelada por el doctor» y el paciente recibirá el reembolso en línea.' : 'La cita sigue en pie; el médico verá el motivo.' }),
    field({ id: 'reason', label: d.approve ? 'Nota (opcional)' : 'Motivo del rechazo (obligatorio)', value: d.reason, error: d.error || undefined, onInput: a.onReason }),
    ...(d.serverError ? [message('error', d.serverError)] : []),
    el('div', { class: 'flex flex-wrap gap-3' }, [send, button('Cancelar', a.onCancel, false)]),
  ]);
}

export function requestRow(x: ReceptionCancellationRequestItem, d: Decision | undefined, a: RowActions): HTMLElement {
  const lines = [
    `Cita ${x.folio}: ${formatDate(x.startAt)}, ${formatTime(x.startAt)}`,
    `Solicitó ${x.doctor} el ${formatDate(x.requestedAt)}, ${formatTime(x.requestedAt)}`,
    `Motivo: «${x.reason}»`,
  ];
  if (x.decidedBy) lines.push(`Decidió ${x.decidedBy}${x.rejectionReason ? `. Motivo: «${x.rejectionReason}»` : ''}`);
  const end = el('div', { class: 'flex flex-wrap items-center gap-3' }, [el('span', { class: 'text-sm', text: STATE[x.state] })]);
  if (x.canDecide && !d) end.append(button('Aprobar', () => a.onStart(true), false), button('Rechazar', () => a.onStart(false), false));
  const top = el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
    el('div', { class: 'min-w-0' }, [el('p', { class: 'font-medium', text: x.patient }), ...lines.map((t) => el('p', { class: 'text-sm text-ink-soft', text: t }))]),
    end,
  ]);
  return el('li', { class: 'border-b border-line-soft py-3' }, d ? [top, decisionForm(d, a)] : [top]);
}
