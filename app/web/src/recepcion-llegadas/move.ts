// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// «Reprogramar» a service whose collection expired (start + 15 minutes, still unpaid): same folio and frozen price (D-109; D-145).
import { api, isBadInput, isUnknownResult } from '../api.js';
import { errorText } from '../ui/controls.js';
import { formatDate, formatTime, hospitalDay } from '../ui/format.js';
import { clearResult, state } from './state.js';

export interface MoveHooks {
  update: () => void;
  reload: () => void;
  say: (text: string) => void;
  /** Draws again and puts the focus on the form's error. xd */
  fail: () => void;
}

export function openMove(requestId: number, h: MoveHooks): void {
  state.form = undefined;
  clearResult();
  state.move = { requestId, date: '', slots: [], slotStatus: 'idle', slotStart: undefined, error: '', sending: false };
  void moveDate(hospitalDay(), h);
}

export async function moveDate(date: string, h: MoveHooks): Promise<void> {
  const m = state.move;
  if (!m) return;
  Object.assign(m, { date, slots: [], slotStart: undefined, error: '', slotStatus: date ? 'loading' : 'idle' });
  h.update();
  if (!date) return;
  try {
    const slots = await api.serviceSlots(date);
    if (state.move !== m || m.date !== date) return;
    m.slots = slots.filter((s) => Date.parse(s.startAt) > Date.now());
    m.slotStatus = 'ready';
  } catch (error) {
    if (state.move !== m || m.date !== date) return;
    Object.assign(m, { slotStatus: 'failed', error: errorText(error) });
  }
  h.update();
}

export async function confirmMove(h: MoveHooks): Promise<void> {
  const m = state.move;
  if (!m) return;
  if (!m.slotStart) {
    m.error = 'Elija el nuevo horario.';
    h.fail();
    return;
  }
  m.sending = true;
  h.update();
  try {
    const r = await api.rescheduleService(m.requestId, m.slotStart);
    state.move = undefined;
    state.done = `Servicio ${r.folio} reprogramado al ${formatDate(r.startAt).toLowerCase()}, ${formatTime(r.startAt)}. Se cobra en caja antes de realizarse.`;
    h.say(state.done);
  } catch (error) {
    if (isUnknownResult(error)) {
      state.move = undefined;
      state.unknown = true;
      h.say('No se sabe si se reprogramó; se recargaron las listas.');
    } else {
      Object.assign(m, { sending: false, error: errorText(error) });
      h.say(m.error);
      // A rejection by the current data: the lists are read again and the form stays with its error (D-145) xd
      if (isBadInput(error)) h.fail(); else h.reload();
      return;
    }
  }
  h.reload();
}
