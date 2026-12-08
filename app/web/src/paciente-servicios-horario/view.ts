// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws «Elija fecha y horario»: the questions for the current service and «Su compra».
import type { SessionPatient } from '../../../shared/contract.js';
import { button } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import type { ServicesDraft } from '../paciente-comun/draft.js';
import { purchaseSummary } from '../paciente-comun/purchase.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { dayQuestion } from './components/day.js';
import { hourQuestion, shiftQuestion } from './components/hour.js';
import { which } from './components/which.js';
import { state, type Shift } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';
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
  const parts: Node[] = [
    flowSteps('Pasos para comprar servicios', [{ name: first, href: BUY }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 1),
    el('div', {}, [el('h1', { class: 'text-2xl font-semibold', text: 'Elija fecha y horario' }), el('p', { class: 'text-ink-soft' }, [
      'Cada servicio dura 1 hora y se hace en el laboratorio de su especialidad. ', el('a', { class: 'text-mint underline underline-offset-4', text: 'Cambiar servicios', attrs: { href: BUY } }),
    ])]),
    which(a.onService), dayQuestion(line?.name ?? '', a.onMonth, a.onDay), shiftQuestion(a.onShift), hourQuestion(a.onHour),
    el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3 border-t border-line-soft pt-4' }, [
      el('p', { class: 'text-lg lg:hidden' }, ['Total: ', el('strong', { text: total })]),
      el('a', { class: LINK, text: `Anterior: ${first.toLowerCase()}`, attrs: { href: BUY } }), go,
    ]),
  ];
  const aside = purchaseSummary(d.personName, d.lines, 'Se paga en el siguiente paso, en línea.', true);
  main.replaceChildren(el('div', { class: 'grid gap-8 lg:grid-cols-[minmax(0,1fr)_22rem]' }, [
    el('div', { class: 'flex min-w-0 flex-col gap-8' }, parts), el('div', { class: 'lg:sticky lg:top-4 lg:self-start' }, [aside]),
  ]));
}
