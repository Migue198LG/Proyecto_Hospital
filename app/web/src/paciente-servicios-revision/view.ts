// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws «Revisión y pago»: lines, what to know, the payment and «Su compra».
import type { SessionPatient } from '../../../shared/contract.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import type { ServicesDraft } from '../paciente-comun/draft.js';
import { purchaseSummary } from '../paciente-comun/purchase.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { before, lines } from './components/lines.js';
import { payBox, type PayActions } from './components/pay.js';
import { total } from './state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export function render(main: HTMLElement, people: SessionPatient[], d: ServicesDraft, a: PayActions): void {
  const first = people.length > 1 ? 'Persona y servicios' : 'Servicios';
  const person = people.find((p) => p.patientId === d.patientId);
  const parts: Node[] = [
    flowSteps('Pasos para comprar servicios', [{ name: first, href: '/final/paciente/comprar-servicios.html' }, { name: 'Fecha y horario', href: '/final/paciente/servicios-horario.html' }, { name: 'Revisión y pago' }], 2),
    el('div', {}, [el('h1', { class: 'text-2xl font-semibold', text: 'Revisión y pago' }), el('p', { class: 'text-ink-soft', text: 'Revise sus servicios y páguelos en línea: con el pago, la compra queda hecha.' })]),
    lines(d), before(person), payBox(a),
    el('div', { class: 'flex flex-wrap items-center gap-x-6 gap-y-3 border-t border-line-soft pt-4' }, [
      el('p', { class: 'text-lg lg:hidden' }, ['Total: ', el('strong', { text: formatMoney(total()) })]),
      el('a', { class: LINK, text: 'Anterior: fecha y horario', attrs: { href: '/final/paciente/servicios-horario.html' } }),
    ]),
  ];
  main.replaceChildren(el('div', { class: 'grid gap-8 lg:grid-cols-[minmax(0,1fr)_22rem]' }, [
    el('div', { class: 'flex min-w-0 flex-col gap-6' }, parts),
    el('div', { class: 'lg:sticky lg:top-4 lg:self-start' }, [purchaseSummary(d.personName, d.lines, 'Se paga en este paso, en línea.', true)]),
  ]));
}
