// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Books the free appointment: a doctor of the same specialty (the original one preselected), a day and a start.
import { button, message, radios } from '../../recepcion-comun/controls.js';
import { slotPicker } from '../../recepcion-comun/slot-picker.js';
import { el } from '../../ui/dom.js';
import type { Booking } from '../state.js';

export interface BookingActions {
  onDoctor: (doctorId: number) => void;
  onDate: (value: string) => void;
  onChange: () => void;
  onConfirm: () => void;
  onCancel: () => void;
}

function doctorChoice(b: Booking, a: BookingActions): HTMLElement {
  if (b.doctorStatus === 'loading') return message('loading', 'Cargando médicos…');
  if (b.doctorStatus === 'failed') return message('error', b.errors.server ?? 'No se pudieron cargar los médicos.');
  return radios<string>({ name: 'doctor', legend: `Médico de ${b.benefit.specialty}`, error: b.errors.doctor,
    selected: b.doctorId === undefined ? undefined : String(b.doctorId), onSelect: (v) => a.onDoctor(Number(v)),
    options: b.doctors.map((d) => [String(d.id), `${d.name} · ${d.shift}, ${d.days.join(', ')}`]) });
}

export function bookingForm(b: Booking, a: BookingActions): HTMLElement {
  const send = button(b.sending ? 'Agendando…' : 'Agendar sin costo', a.onConfirm);
  send.disabled = b.sending;
  const parts: HTMLElement[] = [doctorChoice(b, a)];
  if (b.doctorStatus === 'ready' && b.doctorId !== undefined) {
    parts.push(slotPicker({ id: 'free', date: b.date, slots: b.slots, status: b.slotStatus, error: b.errors.slot ?? '', selected: b.slotStart,
      onDate: a.onDate, onSelect: (v) => { b.slotStart = v; a.onChange(); } }));
  }
  if (b.errors.server && b.doctorStatus !== 'failed') parts.push(message('error', b.errors.server));
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [send, button('Cancelar', a.onCancel, false)]));
  return el('div', { class: 'mt-3 flex flex-col gap-4 rounded-md border border-line p-4' }, parts);
}
