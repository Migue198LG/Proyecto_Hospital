// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws «Revisión y pago»: lines, what to know, the payment and «Su compra».
import type { SessionPatient } from '../../../shared/contract.js';
import { el } from '../ui/dom.js';
import { heading } from '../ui/controls.js';
import { formatMoney } from '../ui/format.js';
import { ACTION_QUIET } from '../ui/look-form.js';
import { FORM_ACTS_STICKY } from '../ui/look-list.js';
import { COLS, DOC_WRAP, FORM, MTOTAL, TOP } from '../paciente-comun/look.js';
import type { ServicesDraft } from '../paciente-comun/draft.js';
import { purchaseSummary } from '../paciente-comun/purchase.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { before, lines } from './components/lines.js';
import { payBox, type PayActions } from './components/pay.js';
import { total } from './state.js';

export function render(main: HTMLElement, people: SessionPatient[], d: ServicesDraft, a: PayActions): void {
  const first = people.length > 1 ? 'Persona y servicios' : 'Servicios';
  const person = people.find((p) => p.patientId === d.patientId);
  const steps = flowSteps('Pasos para comprar servicios', [{ name: first, href: '/final/paciente/comprar-servicios.html' }, { name: 'Fecha y horario', href: '/final/paciente/servicios-horario.html' }, { name: 'Revisión y pago' }], 2);
  const parts: Node[] = [
    el('div', { class: TOP }, [heading('Revisión y pago', 'Revise sus servicios y páguelos en línea: con el pago, la compra queda hecha.', 'portal')]),
    lines(d), before(person), payBox(a),
    el('div', { class: FORM_ACTS_STICKY }, [
      el('p', { class: MTOTAL }, [el('span', { text: 'Total: ' }), el('strong', { class: 'font-semibold', text: formatMoney(total()) })]),
      el('a', { class: ACTION_QUIET, text: 'Anterior: fecha y horario', attrs: { href: '/final/paciente/servicios-horario.html' } }),
    ]),
  ];
  const aside = purchaseSummary(d.personName, d.lines, 'Se paga en este paso, en línea.', true);
  main.replaceChildren(steps, el('div', { class: COLS }, [el('div', { class: FORM }, parts), el('div', { class: DOC_WRAP }, [aside])]));
}
