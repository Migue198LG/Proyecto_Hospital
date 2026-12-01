// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// Entry: doctor agenda with real data plus a labelled provisional section. xd
import '../style.css';
import { api } from '../api.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { createFilters, fillSelect } from './components/filters.js';
import { createProvisional } from './components/provisional.js';
import { toViewError } from './errors.js';
import { resetResult, setFailed, setLoading, setReady, state } from './state.js';
import { render } from './view.js';

const main = renderPage('Agenda del médico', 'Citas de un médico en una fecha. Solo desde la red del hospital.');
const filters = createFilters(state.date);
const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
const result = el('div', { attrs: { id: 'agenda-result' } });
main.append(filters.root, live, result, createProvisional());

// Counts agenda requests so an older answer never overwrites a newer choice xd
let agendaRequest = 0;

async function loadAgenda(): Promise<void> {
  const requestId = ++agendaRequest;
  if (state.doctorId === null || !state.date) {
    resetResult();
    render(result, live);
    return;
  }
  setLoading();
  render(result, live);
  try {
    const items = await api.doctorAgenda(state.doctorId, state.date);
    if (requestId !== agendaRequest) return;
    setReady(items);
  } catch (error) {
    if (requestId !== agendaRequest) return;
    setFailed(toViewError(error));
  }
  render(result, live);
}

async function loadDoctors(): Promise<void> {
  agendaRequest++; // a pending agenda answer belongs to the previous doctor xd
  state.doctorId = null;
  state.doctors = [];
  fillSelect(filters.doctor, 'Elige un médico', [], null);
  if (state.specialtyId === null) return;
  try {
    state.doctors = await api.doctors(state.specialtyId);
    fillSelect(filters.doctor, 'Elige un médico', state.doctors.map((d) => ({ id: d.id, label: d.name })), null);
  } catch (error) {
    setFailed(toViewError(error));
  }
}

filters.specialty.addEventListener('change', () => {
  state.specialtyId = filters.specialty.value ? Number(filters.specialty.value) : null;
  resetResult();
  void loadDoctors().then(() => render(result, live));
});
filters.doctor.addEventListener('change', () => {
  state.doctorId = filters.doctor.value ? Number(filters.doctor.value) : null;
  void loadAgenda();
});
filters.date.addEventListener('change', () => {
  state.date = filters.date.value;
  void loadAgenda();
});

async function init(): Promise<void> {
  fillSelect(filters.doctor, 'Elige un médico', [], null);
  setLoading();
  render(result, live);
  try {
    // Without a patient id the API lists every specialty, which is what a staff page needs xd
    state.specialties = await api.specialties();
    fillSelect(filters.specialty, 'Elige una especialidad', state.specialties.map((s) => ({ id: s.id, label: s.name })), null);
    resetResult();
  } catch (error) {
    setFailed(toViewError(error));
  }
  render(result, live);
}

void init();
