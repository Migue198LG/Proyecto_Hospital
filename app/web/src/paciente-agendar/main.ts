// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Entry point of «Agendar consulta», step 1 (D-32; D-69; D-74; D-80): choose, then go to the review.
import '../style.css';
import type { SessionPatient } from '../../../shared/contract.js';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { readBooking, saveBooking } from '../paciente-comun/draft.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { calendarDays } from './components/calendar.js';
import { findNext, loadCatalog, readSlots, workDays } from './data.js';
import { caseId, chosenDoctor, chosenSpecialty, state, today } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('agendar');

if (frame) {
  const { main, live, people } = frame;
  const person = (): SessionPatient | undefined => people.find((p) => p.patientId === state.person) ?? people[0];
  const update = (): void => keepFocus(main, () => render(main, people, actions));
  const clearFrom = (level: 'specialty' | 'doctor' | 'day'): void => {
    if (level === 'specialty') state.specialty = undefined;
    if (level !== 'day') state.doctor = undefined;
    state.day = undefined;
    state.hour = undefined;
  };

  const asked = new Set<number>();
  // Each doctor's next free date (shown in its card); the calendar of the chosen one is read month by month.
  function readDoctors(): void {
    for (const d of chosenSpecialty()?.doctors ?? []) {
      if (asked.has(d.id)) continue;
      asked.add(d.id);
      void findNext(d.id, workDays(d.days)).then((day) => { state.next[d.id] = day; update(); });
    }
  }
  function readMonth(): void {
    const doc = chosenDoctor();
    if (doc) readSlots(doc.id, workDays(doc.days), calendarDays(), update);
  }
  async function loadPerson(): Promise<void> {
    const p = person();
    if (p && !state.catalog[p.patientId]) state.catalog[p.patientId] = await loadCatalog(p);
  }

  const actions: ViewActions = {
    onPerson(id) { state.person = id; clearFrom('specialty'); update(); void loadPerson().then(update).catch(fail); },
    onSpecialty(id) { state.specialty = id; clearFrom('doctor'); readDoctors(); update(); },
    onDoctor(id) {
      state.doctor = id;
      clearFrom('day');
      const next = state.next[id];
      state.month = (next ?? today).slice(0, 7);
      readMonth();
      update();
    },
    onMonth(m) { state.month = m; readMonth(); update(); },
    onDay(d) { state.day = d; state.hour = undefined; update(); },
    onHour(m) { state.hour = m; update(); },
    onGo() {
      const sp = chosenSpecialty();
      const doc = chosenDoctor();
      const p = person();
      if (!p || !sp || !doc || !state.day || state.hour === undefined) {
        state.tried = true;
        update();
        live.textContent = 'Faltan datos por elegir.';
        focusFirstError(main);
        return;
      }
      saveBooking({
        patientId: p.patientId, personName: p.name, specialtyId: sp.id, specialty: sp.name, price: state.kase ? 0 : sp.price,
        doctorId: doc.id, doctor: doc.name, day: state.day, start: state.hour, caseId: state.kase ? caseId : '', freeReason: state.kase?.reason,
      });
      location.href = `/final/paciente/agendar-revision.html${state.kase ? `?caso=${encodeURIComponent(caseId)}` : ''}`;
    },
    onRetry: load,
  };

  function fail(error: unknown): void {
    state.status = 'failed';
    state.error = errorText(error);
    update();
  }

  // D-80: a free follow-up is open while the case has no choice and its 48 hours have not passed.
  async function readCase(): Promise<void> {
    if (!caseId) return;
    const lists = await Promise.all(people.map((p) => api.patientFreeBenefits(p.patientId).catch(() => [])));
    const k = lists.flat().find((x) => x.folio === caseId);
    state.reason = k?.reason;
    if (!k || k.state !== 'available' || Date.parse(k.deadline) <= Date.now()) return;
    state.kase = k;
    Object.assign(state, { person: k.patientId, specialty: k.specialtyId, doctor: k.originalDoctorId });
  }

  function restore(): void {
    const d = readBooking();
    if (!d || d.caseId !== (state.kase ? caseId : '')) return;
    Object.assign(state, { person: d.patientId, specialty: d.specialtyId, doctor: d.doctorId, day: d.day, hour: d.start >= 0 ? d.start : undefined, month: d.day.slice(0, 7) });
  }

  function load(): void {
    state.status = 'loading';
    state.person = people[0]?.patientId ?? 0;
    update();
    readCase()
      .then(() => { restore(); return loadPerson(); })
      .then(() => {
        state.status = 'ready';
        if (!chosenSpecialty()) clearFrom('specialty');
        else if (!chosenDoctor()) clearFrom('doctor');
        readDoctors();
        readMonth();
        update();
      })
      .catch(fail);
  }

  load();
}
