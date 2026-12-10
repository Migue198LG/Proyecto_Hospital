// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// The form that moves a service whose collection expired to another free hour (D-109).
import { slotPicker } from '../../recepcion-comun/slot-picker.js';
import { button, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ACTS, INLINE_PANEL, INLINE_TITLE } from '../../ui/look-list.js';
import type { MoveForm } from '../state.js';

export interface MoveActions {
  onMoveDate: (date: string) => void;
  onMoveSlot: (startAt: string) => void;
  onMoveConfirm: () => void;
  onMoveCancel: () => void;
}

export function moveForm(m: MoveForm, a: MoveActions): HTMLElement {
  const send = button(m.sending ? 'Guardando…' : 'Confirmar nuevo horario', a.onMoveConfirm);
  const cancel = button('Cancelar', a.onMoveCancel, false);
  send.disabled = m.sending;
  cancel.disabled = m.sending;
  const parts: Node[] = [
    el('h3', { class: INLINE_TITLE, text: 'Reprogramar el servicio' }),
    el('p', { class: 'max-w-[70ch] text-ink-soft', text: 'El cobro venció sin pagarse. Se conserva el folio y el precio; el servicio se paga en caja antes de realizarse.' }),
    slotPicker({ id: 'move', date: m.date, slots: m.slots, status: m.slotStatus, error: m.slotStatus === 'failed' ? m.error : '', selected: m.slotStart,
      onDate: a.onMoveDate, onSelect: a.onMoveSlot }),
  ];
  if (m.error && m.slotStatus !== 'failed') parts.push(message('error', m.error));
  parts.push(el('div', { class: ACTS }, [send, cancel]));
  return el('div', { class: INLINE_PANEL }, parts);
}
