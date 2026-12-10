// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Books the free appointment: a doctor of the same specialty (the original one preselected), a day and a start.
import { button, message, radios } from '../../ui/controls.js';
import { slotPicker } from '../../recepcion-comun/slot-picker.js';
import { el } from '../../ui/dom.js';
import { ACTION_QUIET } from '../../ui/look-form.js';
import { STICKY_ACTS } from '../../ui/look-frame.js';
import { FORM_ACTS, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { TITLE, type Booking } from '../state.js';

export interface BookingActions {
  onDoctor: (doctorId: number) => void;
  onDate: (value: string) => void;
  onChange: () => void;
  onConfirm: () => void;
  backHref: string;
}

function doctorChoice(b: Booking, a: BookingActions): HTMLElement {
  if (b.doctorStatus === 'loading') return message('loading', 'Cargando médicos…');
  if (b.doctorStatus === 'failed') return message('error', b.errors.server ?? 'No se pudieron cargar los médicos.');
  return radios<string>({ name: 'doctor', layout: 'columns', legend: `Médico de ${b.benefit.specialty}`, error: b.errors.doctor,
    selected: b.doctorId === undefined ? undefined : String(b.doctorId), onSelect: (v) => a.onDoctor(Number(v)),
    options: b.doctors.map((d) => [String(d.id), `${d.name} (${d.shift}, ${d.days.join(', ')})`]) });
}

export function bookingForm(b: Booking, a: BookingActions): HTMLElement {
  // The submit names the appointment it creates, as the canvas does xd
  const send = button(b.sending ? 'Agendando…' : TITLE[b.benefit.reason], a.onConfirm);
  send.disabled = b.sending;
  // Step titles as the existing «1. Persona»; the shared picker draws day and hour together, so step 2 takes R07's joint question xd
  const parts: HTMLElement[] = [el('div', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: '1. Médico' }), doctorChoice(b, a)])];
  if (b.doctorStatus === 'ready' && b.doctorId !== undefined) {
    parts.push(el('div', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: '2. ¿Qué día y a qué hora?' }), slotPicker({ id: 'free', date: b.date, slots: b.slots, status: b.slotStatus, error: b.errors.slot ?? '', selected: b.slotStart,
      onDate: a.onDate, onSelect: (v) => { b.slotStart = v; a.onChange(); } })]));
  }
  if (b.errors.server && b.doctorStatus !== 'failed') parts.push(message('error', b.errors.server));
  // The action bar: a real link back, as the canvas draws «Cancelar» xd
  parts.push(el('div', { class: `${FORM_ACTS} ${STICKY_ACTS}` }, [send, el('a', { class: ACTION_QUIET, text: 'Cancelar', attrs: { href: a.backHref } })]));
  return el('div', { class: 'flex max-w-220 flex-col gap-4' }, parts);
}
