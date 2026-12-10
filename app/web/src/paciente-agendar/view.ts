// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Draws «Agendar consulta», step 1: the questions on the left and «Su cita» beside them.
import type { SessionPatient } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate } from '../ui/format.js';
import { ACTION_PRIMARY, ACTION_QUIET } from '../ui/look-form.js';
import { TITLE_PORTAL } from '../ui/look-frame.js';
import { notice } from '../ui/notice.js';
import { COLS, DOC_WRAP, FORM, MTOTAL, TOP } from '../paciente-comun/look.js';
import { kindOf } from '../paciente-comun/free.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { calendar } from './components/calendar.js';
import { doctorQuestion, personQuestion, specialtyQuestion, type ChoiceActions } from './components/choices.js';
import { hours } from './components/hours.js';
import { summary, total } from './components/summary.js';
import { caseId, followUp, state } from './state.js';
import { FORM_ACTS_STICKY } from '../ui/look-list.js';

export interface ViewActions extends ChoiceActions {
  onMonth: (m: string) => void;
  onDay: (d: string) => void;
  onHour: (m: number) => void;
  onGo: () => void;
  onRetry: () => void;
}

function caseNote(): HTMLElement | undefined {
  const k = state.kase;
  if (!k) return undefined;
  const origin = k.reason === 'no_show' ? `Reposición sin costo de la cita ${k.folio} («No acudió»` : `Cita de seguimiento sin costo del caso ${k.folio} (consulta incompleta`;
  return notice('info', [`${origin} de ${k.specialty} del ${formatDate(k.originalStartAt)}). La persona y la especialidad ya están fijas; viene elegido el médico de la consulta original y puede cambiarlo por otro médico de la misma especialidad. Elija fecha y horario.`], { class: 'mb-6' });
}

export function render(main: HTMLElement, people: SessionPatient[], a: ViewActions): void {
  // A No-show replacement has no case page: it goes back to «Citas» (D-102) xd
  const backHref = !followUp() ? '/final/paciente/inicio.html' : state.kase?.reason === 'no_show'
    ? `/final/paciente/citas.html?folio=${encodeURIComponent(caseId)}` : `/final/paciente/consulta-incompleta.html?caso=${encodeURIComponent(caseId)}`;
  if (state.status === 'loading') return main.replaceChildren(message('loading', 'Cargando especialidades y médicos…'));
  if (state.status === 'failed') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  if (caseId && !state.kase) {
    const free = state.reason ? `cita de ${kindOf(state.reason)}` : 'cita sin costo';
    return main.replaceChildren(el('div', { class: 'flex flex-col gap-5 pt-2' }, [
      el('h1', { class: TITLE_PORTAL, text: `Agendar ${free}` }),
      notice('error', [
        el('strong', { class: 'font-semibold', text: `Esta ${free} ya no se puede agendar. ` }),
        `La cita ${caseId} ya tiene una elección o una cita sin costo, o pasaron las 48 horas para agendarla.`,
      ], { attrs: { role: 'alert' } }),
      el('a', { class: ACTION_PRIMARY, text: 'Ir a mis citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(caseId)}` } }),
    ]));
  }
  const person = people.find((p) => p.patientId === state.person) ?? people[0];
  if (!person) return main.replaceChildren(message('error', 'No encontramos sus datos de paciente.'));
  const many = people.length > 1;
  const n = many ? 1 : 0;
  const steps = flowSteps('Pasos para agendar', [{ name: many ? 'Persona, médico y horario' : 'Médico y horario' }, { name: 'Revisión' }], 0);
  const questions: Node[] = [
    el('div', { class: TOP }, [el('h1', { class: TITLE_PORTAL, text: !followUp() ? 'Agendar consulta' : state.kase?.reason === 'no_show' ? 'Agendar reposición sin costo' : 'Agendar cita de seguimiento' })]),
  ];
  const note = caseNote();
  if (note) questions.push(note);
  if (many) questions.push(personQuestion(people, 1, a));
  questions.push(specialtyQuestion(person, 1 + n, a), doctorQuestion(2 + n, a), calendar(3 + n, a.onMonth, a.onDay), hours(4 + n, a.onHour));
  const go = button('Continuar a revisión', a.onGo);
  go.id = 'booking-go';
  questions.push(el('div', { class: FORM_ACTS_STICKY }, [
    el('p', { class: MTOTAL }, [el('span', { text: 'Consulta: ' }), el('strong', { class: 'font-semibold', text: total() })]),
    el('a', { class: ACTION_QUIET, text: followUp() ? 'Volver al caso' : 'Volver al inicio', attrs: { href: backHref } }), go,
  ]));
  main.replaceChildren(steps, el('div', { class: COLS }, [
    el('div', { class: FORM }, questions),
    el('div', { class: DOC_WRAP }, [summary(person.name)]),
  ]));
}
