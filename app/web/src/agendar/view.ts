// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { Slot } from '../../../shared/contract.js';
import { el } from '../ui/dom.js';
import { button } from './dom.js';
import { renderFooter } from './components/booking-footer.js';
import { renderErrorPanel } from './components/error-panel.js';
import { renderPatientList } from './components/patient-list.js';
import { renderSpecialtyList } from './components/specialty-list.js';
import { renderDoctorList } from './components/doctor-list.js';
import { renderDayPicker } from './components/day-picker.js';
import { renderSlotList } from './components/slot-list.js';
import { renderAppointmentSummary } from './components/appointment-summary.js';
import { renderReview } from './components/review.js';
import { ageOn } from './format.js';
import { selectedDoctor, selectedPatient, selectedSpecialty, state } from './state.js';

type QuestionNumber = 1 | 2 | 3 | 4 | 5;

export interface Actions {
  patient: (id: number) => void; specialty: (id: number) => void; doctor: (id: number) => void;
  day: (day: string) => void; month: (month: string) => void; slot: (value: Slot) => void;
  retry: (question: 1 | 2 | 3 | 5) => void; continue: () => void; back: () => void;
  confirm: () => void; errorAction: (action: string) => void;
}

function question(number: QuestionNumber, content: HTMLElement): HTMLElement {
  const error = state.errors[number];
  const errorId = `question-${number}-error`;
  if (error && !content.querySelector(`#${errorId}`)) {
    const message = el('p', { class: 'mt-2 text-error', text: error, attrs: { id: errorId, tabindex: '-1' } });
    content.append(message);
    const target = content.querySelector<HTMLElement>('input, select, button');
    if (target) target.setAttribute('aria-describedby', errorId);
    else message.setAttribute('aria-describedby', errorId);
  }
  return el('section', { class: 'border-b-2 border-line py-5' }, [
    el('p', { class: 'mb-2 text-xs font-semibold text-ink-soft', text: `Pregunta ${number}` }), content,
  ]);
}

function loading(): HTMLElement { return el('p', { class: 'py-3 text-sm text-ink-soft', text: 'Cargando...' }); }
function questionStatus(title: string, content: HTMLElement): HTMLElement {
  return el('div', {}, [el('h2', { class: 'text-lg font-semibold', text: title }), content]);
}
function retryBox(message: string, retry: () => void): HTMLElement {
  return el('div', { class: 'py-3' }, [
    el('p', { class: 'text-sm text-error', text: message }),
    button('Reintentar', retry, 'mt-2 bg-mint text-white'),
  ]);
}

function questionOne(actions: Actions): HTMLElement {
  if (state.patientsStatus === 'loading') return question(1, questionStatus('¿Para quién es la consulta?', loading()));
  if (state.patientsStatus === 'failed') return question(1, questionStatus('¿Para quién es la consulta?', retryBox('No se pudieron cargar las personas de prueba. Intente de nuevo.', () => actions.retry(1))));
  return question(1, renderPatientList({ items: state.patients, selectedId: state.patientId, error: state.errors[1], onSelect: actions.patient }));
}

function questionTwo(actions: Actions): HTMLElement {
  if (!selectedPatient()) return question(2, el('div', {}, [
    el('h2', { class: 'text-lg font-semibold', text: '¿Qué especialidad necesita?' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Elija primero una persona en la pregunta 1. Aquí aparecerán las especialidades disponibles.' }),
  ]));
  if (state.specialtiesStatus === 'loading') return question(2, questionStatus('¿Qué especialidad necesita?', loading()));
  if (state.specialtiesStatus === 'failed' || state.specialties.length === 0) return question(2, questionStatus('¿Qué especialidad necesita?', retryBox('No se pudieron cargar las especialidades. Intente de nuevo.', () => actions.retry(2))));
  const patient = selectedPatient();
  const minorNotice = patient && ageOn(patient.birthDate) < 18
    ? `Para ${patient.name.split(' ')[0]} se muestra Pediatría y, si requiere un pediatra especializado, las especialidades con médicos que también atienden a menores.`
    : undefined;
  return question(2, renderSpecialtyList({ items: state.specialties, selectedId: state.specialtyId, error: state.errors[2], minorNotice, onSelect: actions.specialty }));
}

function questionThree(actions: Actions): HTMLElement {
  if (!selectedSpecialty()) return question(3, el('div', {}, [
    el('h2', { class: 'text-lg font-semibold', text: '¿Con qué médico?' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Elija primero una especialidad en la pregunta 2. Aquí aparecerán sus médicos.' }),
  ]));
  if (state.doctorsStatus === 'loading') return question(3, questionStatus('¿Con qué médico?', loading()));
  if (state.doctorsStatus === 'failed') return question(3, questionStatus('¿Con qué médico?', retryBox('No se pudieron cargar los médicos. Intente de nuevo.', () => actions.retry(3))));
  if (state.doctors.length === 0) return question(3, el('div', {}, [
    el('h2', { class: 'text-lg font-semibold', text: '¿Con qué médico?' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Esta especialidad no tiene médicos disponibles por ahora. Elija otra especialidad.' }),
    ...(state.errors[3] ? [el('p', { class: 'mt-2 text-error', text: state.errors[3], attrs: { id: 'question-3-error', tabindex: '-1', 'aria-describedby': 'question-3-error' } })] : []),
  ]));
  return question(3, renderDoctorList({ items: state.doctors, selectedId: state.doctorId, error: state.errors[3], specialtyName: selectedSpecialty()?.name ?? '', onSelect: actions.doctor }));
}

function questionFour(actions: Actions): HTMLElement {
  const doctor = selectedDoctor();
  if (!doctor) return question(4, el('div', {}, [
    el('h2', { class: 'text-lg font-semibold', text: '¿Qué día?' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Elija primero un médico en la pregunta 3. Aquí aparecerán sus días con horarios libres.' }),
  ]));
  return question(4, renderDayPicker({ doctor, selectedDay: state.day, month: state.calendarMonth, error: state.errors[4], onSelect: actions.day, onMonthChange: actions.month }));
}

function questionFive(actions: Actions): HTMLElement {
  if (!state.day) return question(5, el('div', {}, [
    el('h2', { class: 'text-lg font-semibold', text: '¿A qué hora?' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Elija primero un día en la pregunta 4. Aquí aparecerán sus horarios libres.' }),
  ]));
  if (state.slotsStatus === 'loading') return question(5, questionStatus('¿A qué hora?', loading()));
  if (state.slotsStatus === 'failed') return question(5, questionStatus('¿A qué hora?', retryBox('No se pudieron cargar los horarios. Intente de nuevo.', () => actions.retry(5))));
  if (state.slots.length === 0) return question(5, el('div', {}, [
    el('h2', { class: 'text-lg font-semibold', text: '¿A qué hora?' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Ese día ya no tiene horarios libres. Elija otro día.' }),
    ...(state.errors[5] ? [el('p', { class: 'mt-2 text-error', text: state.errors[5], attrs: { id: 'question-5-error', tabindex: '-1', 'aria-describedby': 'question-5-error' } })] : []),
  ]));
  return question(5, renderSlotList({ items: state.slots, selected: state.slot, error: state.errors[5], onSelect: actions.slot }));
}

export function render(main: HTMLElement, actions: Actions): void {
  const footerProps = { onContinue: actions.continue, onBack: actions.back, onConfirm: actions.confirm, onErrorAction: actions.errorAction };
  if (state.step === 1) {
    const questions = el('div', { class: 'min-w-0' }, [
      questionOne(actions), questionTwo(actions), questionThree(actions), questionFour(actions), questionFive(actions),
    ]);
    const content = el('div', { class: 'grid min-w-0 gap-8 lg:grid-cols-[minmax(0,1.4fr)_minmax(16rem,0.8fr)]' }, [
      el('div', { class: 'min-w-0' }, [questions, renderFooter(footerProps)]),
      renderAppointmentSummary({ unavailable: state.bookingError?.code === 'SLOT_TAKEN' }),
    ]);
    main.replaceChildren(
      el('div', { class: 'mb-6 flex flex-wrap items-center justify-between gap-3' }, [
        el('div', {}, [el('h1', { class: 'text-2xl font-semibold', text: 'Agendar consulta' }), el('p', { class: 'mt-1 text-sm text-ink-soft', text: 'Paso 1 de 2' })]),
        el('p', { class: 'text-sm text-ink-soft', text: 'Paso 2: Revisión' }),
      ]),
      content, el('div', { class: 'h-24 lg:hidden' }),
    );
    return;
  }
  const panel = renderErrorPanel({ onAction: actions.errorAction });
  const left = el('div', { class: 'min-w-0' }, [
    el('h1', { class: 'text-2xl font-semibold', text: 'Revisión' }),
    el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Revise los datos de su consulta y confirme la cita.' }),
    el('p', { class: 'mt-5 text-sm font-semibold text-mint', text: 'Paso 1, hecho · Paso 2 de 2' }),
    renderReview(),
  ]);
  if (panel) left.append(panel);
  const content = el('div', { class: 'grid min-w-0 gap-8 lg:grid-cols-[minmax(0,1.4fr)_minmax(16rem,0.8fr)]' }, [left, renderAppointmentSummary({ unavailable: state.bookingError?.code === 'SLOT_TAKEN' })]);
  main.replaceChildren(content, renderFooter(footerProps), el('div', { class: 'h-24 lg:hidden' }));
  if (panel) panel.focus();
}
