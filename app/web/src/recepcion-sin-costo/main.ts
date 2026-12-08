// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Entry point of «Citas sin costo»: finds the patient's benefits and books one for a doctor, day and start.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { checkBooking, startBooking, state, type Booking } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('sin-costo');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onPatient: (v) => { state.patientId = v; },
    onSearch: () => { void search(); },
    onStart: (folio) => { void start(folio); },
    onDoctor: (id) => { const b = state.booking; if (b) { b.doctorId = id; void loadSlots(b, b.date); } },
    onDate: (v) => { const b = state.booking; if (b) void loadSlots(b, v); },
    onChange: update,
    onConfirm: () => { void confirm(); },
    onCancel: () => { state.booking = undefined; update(); },
  }));

  // Only the latest search is drawn; a late answer for another patient is discarded xd
  let seq = 0;
  async function search(): Promise<void> {
    const id = Number(state.patientId);
    state.patientError = Number.isInteger(id) && id > 0 ? undefined : 'Escriba el número de paciente.';
    if (state.patientError) { update(); focusFirstError(main); return; }
    Object.assign(state, { status: 'loading', booking: undefined, done: undefined });
    update();
    const mine = ++seq;
    try {
      const benefits = await api.freeBenefits(id);
      if (mine !== seq) return;
      state.benefits = benefits;
      state.status = 'ready';
      live.textContent = `${state.benefits.length} resultado(s).`;
    } catch (error) {
      if (mine !== seq) return;
      state.status = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    update();
  }

  async function start(folio: string): Promise<void> {
    const benefit = state.benefits.find((x) => x.folio === folio);
    if (!benefit) return;
    const b = startBooking(benefit);
    update();
    try {
      // Without patientId: that filter needs a patient session; the booking itself still rejects a doctor who may not attend a minor (D-69).
      b.doctors = await api.doctors(benefit.specialtyId);
      b.doctorStatus = 'ready';
      if (!b.doctors.some((d) => d.id === b.doctorId)) b.doctorId = undefined;
    } catch (error) {
      b.doctorStatus = 'failed';
      b.errors.server = errorText(error);
    }
    // The answer belongs to this booking only; a booking closed or replaced meanwhile is not redrawn xd
    if (state.booking !== b) return;
    update();
    main.querySelector<HTMLElement>('input[name="doctor"]:checked, input[name="doctor"]')?.focus();
  }

  async function loadSlots(b: Booking, date: string): Promise<void> {
    Object.assign(b, { date, slots: [], slotStart: undefined, slotStatus: date ? 'loading' : 'idle' });
    b.errors.slot = undefined;
    update();
    const doctorId = b.doctorId;
    if (!date || doctorId === undefined) return;
    const current = (): boolean => state.booking === b && b.date === date && b.doctorId === doctorId;
    try {
      const slots = await api.doctorSlots(doctorId, date);
      if (!current()) return;
      b.slots = slots;
      b.slotStatus = 'ready';
    } catch (error) {
      if (!current()) return;
      b.slotStatus = 'failed';
      b.errors.slot = errorText(error);
    }
    update();
    document.getElementById('free-day')?.focus();
  }

  async function confirm(): Promise<void> {
    const b = state.booking;
    if (!b) return;
    if (!checkBooking(b) || b.doctorId === undefined || !b.slotStart) { update(); focusFirstError(main); return; }
    b.sending = true;
    b.errors.server = undefined;
    update();
    try {
      state.done = await api.bookFree(b.benefit.folio, { patientId: b.benefit.patientId, doctorId: b.doctorId, startAt: b.slotStart });
      live.textContent = `Cita sin costo ${state.done.folio} agendada.`;
      state.booking = undefined;
      state.benefits = await api.freeBenefits(b.benefit.patientId);
    } catch (error) {
      b.sending = false;
      b.errors.server = errorText(error);
      live.textContent = b.errors.server;
    }
    update();
    if (b.errors.server) focusFirstError(main);
  }

  update();
}
