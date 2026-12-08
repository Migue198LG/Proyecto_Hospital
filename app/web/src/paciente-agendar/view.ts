// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Draws «Agendar consulta», step 1: the questions on the left and «Su cita» beside them.
import type { SessionPatient } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate } from '../ui/format.js';
import { calendar } from './components/calendar.js';
import { doctorQuestion, personQuestion, specialtyQuestion, type ChoiceActions } from './components/choices.js';
import { hours } from './components/hours.js';
import { summary, total } from './components/summary.js';
import { caseId, followUp, state } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export interface ViewActions extends ChoiceActions {
  onMonth: (m: string) => void;
  onDay: (d: string) => void;
  onHour: (m: number) => void;
  onGo: () => void;
  onRetry: () => void;
}

function steps(first: string): HTMLElement {
  return el('nav', { attrs: { 'aria-label': 'Pasos para agendar' } }, [el('ol', { class: 'flex flex-wrap gap-x-6 gap-y-1 text-sm' }, [
    el('li', { class: 'font-semibold text-mint', text: `1. ${first}`, attrs: { 'aria-current': 'step' } }),
    el('li', { class: 'text-ink-soft', text: '2. Revisión' }),
  ])]);
}

function caseNote(): HTMLElement | undefined {
  const k = state.kase;
  if (!k) return undefined;
  const origin = k.reason === 'no_show' ? `Reposición sin costo de la cita ${k.folio} («No acudió»` : `Cita de seguimiento sin costo del caso ${k.folio} (consulta incompleta`;
  return el('p', { class: 'rounded-md bg-mint-bg px-4 py-3', text: `${origin} de ${k.specialty} del ${formatDate(k.originalStartAt)}). La persona y la especialidad ya están fijas; viene elegido el médico de la consulta original y puede cambiarlo por otro médico de la misma especialidad. Elija fecha y horario.` });
}

export function render(main: HTMLElement, people: SessionPatient[], a: ViewActions): void {
  // A No-show replacement has no case page: it goes back to «Citas» (D-102) xd
  const backHref = !followUp() ? '/final/paciente/inicio.html' : state.kase?.reason === 'no_show'
    ? `/final/paciente/citas.html?folio=${encodeURIComponent(caseId)}` : `/final/paciente/consulta-incompleta.html?caso=${encodeURIComponent(caseId)}`;
  if (state.status === 'loading') return main.replaceChildren(message('loading', 'Cargando especialidades y médicos…'));
  if (state.status === 'failed') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  if (caseId && !state.kase) {
    return main.replaceChildren(el('div', { class: 'flex max-w-2xl flex-col gap-4' }, [
      el('h1', { class: 'text-2xl font-semibold', text: 'Agendar cita de seguimiento' }),
      el('p', { class: 'rounded-md border border-error px-4 py-3 text-error', attrs: { role: 'alert' } }, [
        el('strong', { text: 'Esta cita de seguimiento ya no se puede agendar. ' }),
        `La cita ${caseId} ya tiene una elección o una cita sin costo, o pasaron las 48 horas para agendarla.`,
      ]),
      el('a', { class: LINK, text: 'Ir a mis citas', attrs: { href: `/final/paciente/citas.html?folio=${encodeURIComponent(caseId)}` } }),
    ]));
  }
  const person = people.find((p) => p.patientId === state.person) ?? people[0];
  if (!person) return main.replaceChildren(message('error', 'No encontramos sus datos de paciente.'));
  const many = people.length > 1;
  const n = many ? 1 : 0;
  const questions: Node[] = [
    steps(many ? 'Persona, médico y horario' : 'Médico y horario'),
    el('h1', { class: 'text-2xl font-semibold', text: !followUp() ? 'Agendar consulta' : state.kase?.reason === 'no_show' ? 'Agendar reposición sin costo' : 'Agendar cita de seguimiento' }),
  ];
  const note = caseNote();
  if (note) questions.push(note);
  if (many) questions.push(personQuestion(people, 1, a));
  questions.push(specialtyQuestion(person, 1 + n, a), doctorQuestion(2 + n, a), calendar(3 + n, a.onMonth, a.onDay), hours(4 + n, a.onHour));
  const go = button('Continuar a revisión', a.onGo);
  go.id = 'booking-go';
  questions.push(el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3 border-t border-line-soft pt-4' }, [
    el('p', { class: 'text-lg lg:hidden' }, ['Consulta: ', el('strong', { text: total() })]),
    el('a', { class: LINK, text: followUp() ? 'Volver al caso' : 'Volver al inicio', attrs: { href: backHref } }), go,
  ]));
  main.replaceChildren(el('div', { class: 'grid gap-8 lg:grid-cols-[minmax(0,1fr)_20rem]' }, [
    el('div', { class: 'flex min-w-0 flex-col gap-8' }, questions),
    el('div', { class: 'lg:sticky lg:top-4 lg:self-start' }, [summary(person.name)]),
  ]));
}
