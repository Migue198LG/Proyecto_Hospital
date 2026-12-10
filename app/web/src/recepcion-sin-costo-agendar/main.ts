// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Entry point of the booking page: loads the benefit named by the URL and books it for a doctor, day and start.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { checkBooking, folio, patientId, startBooking, state, type Booking } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('sin-costo');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onDoctor: (id) => { const b = state.booking; if (b) { b.doctorId = id; void loadSlots(b, b.date); } },
    onDate: (v) => { const b = state.booking; if (b) void loadSlots(b, v); },
    onChange: update,
    onConfirm: () => { void confirm(); },
  }));

  async function load(): Promise<void> {
    if (!Number.isInteger(patientId) || patientId <= 0 || !folio) { missing(); return; }
    try {
      const benefit = (await api.freeBenefits(patientId)).find((x) => x.folio === folio);
      if (!benefit) { missing(); return; }
      state.benefit = benefit;
      state.status = 'ready';
      if (benefit.canBook) { await start(benefit); return; }
    } catch (error) {
      state.status = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    update();
  }

  function missing(): void {
    state.status = 'missing';
    live.textContent = 'No se encontró la cita';
    update();
  }

  async function start(benefit: NonNullable<typeof state.benefit>): Promise<void> {
    const b = startBooking(benefit);
    update();
    try {
      // Without patientId: that filter needs a patient session; the booking itself still rejects a doctor who may not attend a minor (D-69). xd
      b.doctors = await api.doctors(benefit.specialtyId);
      b.doctorStatus = 'ready';
      if (!b.doctors.some((d) => d.id === b.doctorId)) b.doctorId = undefined;
    } catch (error) {
      b.doctorStatus = 'failed';
      b.errors.server = errorText(error);
    }
    // The answer belongs to this booking only; a booking replaced meanwhile is not redrawn xd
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
      // A failed re-read must not turn the created appointment into an error xd
      try { state.benefit = (await api.freeBenefits(b.benefit.patientId)).find((x) => x.folio === b.benefit.folio) ?? state.benefit; } catch { /* keep the loaded benefit xd */ }
    } catch (error) {
      b.sending = false;
      b.errors.server = errorText(error);
      live.textContent = b.errors.server;
    }
    update();
    if (b.errors.server) focusFirstError(main);
    else document.getElementById('cita-creada')?.focus();
  }

  update();
  void load();
}
