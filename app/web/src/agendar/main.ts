// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import '../style.css';
import { api } from '../api.js';
import { getDemoPatientId, saveLastBooking, setDemoPatientId } from '../shared/session.js';
import { currentSession, homeFor } from '../shared/auth.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { getErrorCode, getErrorMessage } from './errors.js';
import { clearAfterDay, clearAfterDoctor, clearAfterPatient, clearAfterSpecialty, selectedPatient, selectedSpecialty, state } from './state.js';
import { render } from './view.js';

// Header and <main> come from the shared frame; view.ts redraws everything inside <main> xd
const main = renderPage('Agendar consulta');
const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite', 'aria-atomic': 'true' } });
main.before(live);
state.patientId = getDemoPatientId();
// Staff do not book consultations: send them to their own screen xd
void currentSession().then((info) => { if (info.role !== 'patient') location.replace(homeFor(info.role)); }).catch(() => undefined);

function update(): void {
  live.textContent = state.patientsStatus === 'loading' || state.specialtiesStatus === 'loading' || state.doctorsStatus === 'loading' || state.slotsStatus === 'loading' ? 'Cargando...' : '';
  render(main, { patient: selectPatient, specialty: selectSpecialty, doctor: selectDoctor, day: selectDay, month: selectMonth, slot: selectSlot, retry, continue: continueToReview, back, confirm, errorAction });
}

async function loadPatients(): Promise<void> {
  state.patientsStatus = 'loading'; update();
  try {
    state.patients = await api.sessionPatients();
    state.patientsStatus = 'ready';
    if (!state.patients.some((patient) => patient.id === state.patientId)) state.patientId = state.patients.length === 1 ? state.patients[0]?.id : undefined; // one person in the session: no question to ask xd
    if (state.patientId !== undefined) await loadSpecialties();
  } catch {
    state.patientsStatus = 'failed';
  }
  update();
}

async function loadSpecialties(): Promise<void> {
  if (!state.patientId) return;
  state.specialtiesStatus = 'loading'; update();
  try {
    state.specialties = await api.specialties(state.patientId);
    state.specialtiesStatus = state.specialties.length > 0 ? 'ready' : 'failed';
  } catch {
    state.specialtiesStatus = 'failed';
  }
  update();
}

async function loadDoctors(): Promise<void> {
  if (!state.specialtyId) return;
  state.doctorsStatus = 'loading'; update();
  try {
    state.doctors = await api.doctors(state.specialtyId);
    state.doctorsStatus = 'ready';
  } catch {
    state.doctorsStatus = 'failed';
  }
  update();
}

async function loadSlots(): Promise<void> {
  if (!state.doctorId || !state.day) return;
  state.slotsStatus = 'loading'; update();
  try {
    state.slots = await api.slots(state.doctorId, state.day);
    state.slotsStatus = 'ready';
  } catch {
    state.slotsStatus = 'failed';
  }
  update();
}

function selectPatient(id: number): void {
  clearAfterPatient(); state.patientId = id; state.errors = {};
  setDemoPatientId(id); update(); void loadSpecialties();
}
function selectSpecialty(id: number): void {
  clearAfterSpecialty(); state.specialtyId = id; update(); void loadDoctors();
}
function selectDoctor(id: number): void {
  clearAfterDoctor(); state.doctorId = id; state.calendarMonth = undefined; update();
}
function selectDay(day: string): void {
  if (!day) return;
  clearAfterDay(); state.day = day; state.calendarMonth = day.slice(0, 7); update(); void loadSlots();
}
function selectMonth(month: string): void { state.calendarMonth = month; update(); }
function selectSlot(slot: import('../../../shared/contract.js').Slot): void { state.slot = slot; state.errors[5] = undefined; update(); }

function continueToReview(): void {
  state.errors = {};
  const missing = state.patientId === undefined ? 1 : state.specialtyId === undefined ? 2
    : state.doctorId === undefined ? 3 : state.day === undefined ? 4 : state.slot === undefined ? 5 : 0;
  if (missing) {
    const messages: Record<1 | 2 | 3 | 4 | 5, string> = {
      1: 'Elija para quién es la consulta.', 2: 'Elija una especialidad para continuar.',
      3: 'Elija un médico para continuar.', 4: 'Elija un día para continuar.',
      5: 'Elija un horario para continuar.',
    };
    state.errors[missing] = messages[missing]; update();
    const target = main.querySelector<HTMLElement>(`[aria-describedby="question-${missing}-error"]`);
    target?.focus();
    return;
  }
  state.bookingError = undefined; state.step = 2; update();
}

function back(): void { state.step = 1; state.bookingError = undefined; state.errors = {}; update(); }

async function confirm(): Promise<void> {
  const patient = selectedPatient();
  const specialty = selectedSpecialty();
  if (!patient || !specialty || !state.doctorId || !state.slot) return;
  state.sending = true; state.bookingError = undefined; update();
  try {
    const response = await api.bookAppointment({
      patientId: patient.id, doctorId: state.doctorId, specialtyId: specialty.id, startAt: state.slot.startAt,
    });
    saveLastBooking(response, patient.id);
    location.href = '/comprobante.html';
  } catch (error) {
    state.bookingError = { code: getErrorCode(error), message: getErrorMessage(error) };
    state.sending = false; update();
  }
}
function errorAction(action: string): void {
  if (action === 'home' || action === 'appointments') { location.href = action === 'home' ? '/' : '/mis-citas.html'; return; }
  if (action === 'retry') { void confirm(); return; }
  state.bookingError = undefined; state.sending = false; state.step = 1;
  if (action === 'SLOT_TAKEN' || action === 'OUTSIDE_DOCTOR_SCHEDULE') {
    state.slot = undefined; state.slots = []; state.slotsStatus = 'idle'; update(); void loadSlots(); return;
  }
  if (action === 'TOO_SOON_48H' || action === 'TOO_FAR_3_MONTHS') {
    clearAfterDay(); state.day = undefined; state.calendarMonth = undefined; update(); return;
  }
  if (action === 'AGE_SPECIALTY_MISMATCH') {
    clearAfterSpecialty(); update(); return;
  }
  if (action === 'DOCTOR_OR_SPECIALTY_INACTIVE' || action === 'doctor') {
    clearAfterDoctor(); update(); return;
  }
  if (action === 'VALIDATION_ERROR') { update(); return; }
  update();
}
function retry(question: 1 | 2 | 3 | 5): void {
  if (question === 1) void loadPatients();
  if (question === 2) void loadSpecialties();
  if (question === 3) void loadDoctors();
  if (question === 5) void loadSlots();
}
void loadPatients();
