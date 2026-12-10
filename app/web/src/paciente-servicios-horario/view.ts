// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws «Elija fecha y horario»: the questions for the current service and «Su compra».
import type { SessionPatient } from '../../../shared/contract.js';
import { button } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import { INTRO_PORTAL, TITLE_PORTAL } from '../ui/look-frame.js';
import { ACTION_QUIET, LINK_INLINE } from '../ui/look-form.js';
import { FORM_ACTS_STICKY } from '../ui/look-list.js';
import { COLS, DOC_WRAP, FORM, MTOTAL, TOP } from '../paciente-comun/look.js';
import type { ServicesDraft } from '../paciente-comun/draft.js';
import { purchaseSummary } from '../paciente-comun/purchase.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { dayQuestion } from './components/day.js';
import { hourQuestion, shiftQuestion } from './components/hour.js';
import { which } from './components/which.js';
import { state, type Shift } from './state.js';

const BUY = '/final/paciente/comprar-servicios.html';

export interface ViewActions {
  onService: (key: string) => void;
  onMonth: (m: string) => void;
  onDay: (d: string) => void;
  onShift: (s: Shift) => void;
  onHour: (t: number) => void;
  onGo: () => void;
}

export function render(main: HTMLElement, people: SessionPatient[], d: ServicesDraft, a: ViewActions): void {
  const first = people.length > 1 ? 'Persona y servicios' : 'Servicios';
  const line = d.lines.find((l) => l.key === state.current);
  const total = formatMoney(d.lines.reduce((t, l) => t + l.price, 0));
  const go = button('Continuar a revisión', a.onGo);
  go.id = 'hours-go';
  const steps = flowSteps('Pasos para comprar servicios', [{ name: first, href: BUY }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 1);
  const parts: Node[] = [
    el('div', { class: TOP }, [el('div', {}, [el('h1', { class: TITLE_PORTAL, text: 'Elija fecha y horario' }), el('p', { class: INTRO_PORTAL }, [
      'Cada servicio dura 1 hora y se hace en el laboratorio de su especialidad. ', el('a', { class: LINK_INLINE, text: 'Cambiar servicios', attrs: { href: BUY } }),
    ])])]),
    which(a.onService), dayQuestion(line?.name ?? '', a.onMonth, a.onDay), shiftQuestion(a.onShift), hourQuestion(a.onHour),
    el('div', { class: FORM_ACTS_STICKY }, [
      el('p', { class: MTOTAL }, [el('span', { text: 'Total: ' }), el('strong', { class: 'font-semibold', text: total })]),
      el('a', { class: ACTION_QUIET, text: `Anterior: ${first.toLowerCase()}`, attrs: { href: BUY } }), go,
    ]),
  ];
  const aside = purchaseSummary(d.personName, d.lines, 'Se paga en el siguiente paso, en línea.', true);
  main.replaceChildren(steps, el('div', { class: COLS }, [el('div', { class: FORM }, parts), el('div', { class: DOC_WRAP }, [aside])]));
}
