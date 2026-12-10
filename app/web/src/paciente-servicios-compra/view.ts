// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Draws «Comprar servicios», step 1: person, services and «Su compra».
import type { SessionPatient } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import { INTRO_PORTAL, TITLE_PORTAL } from '../ui/look-frame.js';
import { ACTION_QUIET, LINK_INLINE, MORE_SUMMARY } from '../ui/look-form.js';
import { FORM_ACTS_STICKY } from '../ui/look-list.js';
import { COLS, DOC_WRAP, FORM, MTOTAL, TOP } from '../paciente-comun/look.js';
import { moreToggle } from '../paciente-comun/look-servicios.js';
import { purchaseSummary } from '../paciente-comun/purchase.js';
import { flowSteps } from '../paciente-comun/steps.js';
import { person } from './components/person.js';
import { services } from './components/services.js';
import { chosen, keyOf, state } from './state.js';

export interface ViewActions {
  onPerson: (id: number) => void;
  onArea: (a: string) => void;
  onToggle: (key: string, on: boolean) => void;
  onGo: () => void;
  onRetry: () => void;
}

export const stepNames = (many: boolean): { name: string; href?: string }[] => [
  { name: many ? 'Persona y servicios' : 'Servicios', href: '/final/paciente/comprar-servicios.html' }, { name: 'Fecha y horario', href: '/final/paciente/servicios-horario.html' }, { name: 'Revisión y pago' },
];

export function render(main: HTMLElement, people: SessionPatient[], a: ViewActions): void {
  if (state.status === 'loading') return main.replaceChildren(message('loading', 'Cargando los servicios…'));
  if (state.status === 'failed') return main.replaceChildren(message('error', state.error), button('Intentar de nuevo', a.onRetry));
  const many = people.length > 1;
  const who = people.find((p) => p.patientId === state.person) ?? people[0];
  const picked = chosen();
  const total = picked.length ? formatMoney(picked.reduce((t, s) => t + s.price, 0)) : 'Por calcular';
  const go = button('Continuar a fecha y horario', a.onGo);
  go.id = 'services-go';
  const steps = flowSteps('Pasos para comprar servicios', stepNames(many), 0);
  const questions: Node[] = [
    el('div', { class: TOP }, [el('div', {}, [el('h1', { class: TITLE_PORTAL, text: 'Comprar servicios' }), el('p', { class: INTRO_PORTAL }, [
      'Los servicios se compran aparte de las consultas. ', el('a', { class: LINK_INLINE, text: 'Ver mis servicios', attrs: { href: '/final/paciente/servicios.html' } }),
    ])])]),
  ];
  if (many) questions.push(person(people, a.onPerson));
  questions.push(services(many ? 2 : 1, a.onArea, a.onToggle), el('div', { class: FORM_ACTS_STICKY }, [
    el('p', { class: MTOTAL }, [el('span', { text: 'Total: ' }), el('strong', { class: 'font-semibold', text: total })]),
    el('a', { class: ACTION_QUIET, text: 'Volver a mis servicios', attrs: { href: '/final/paciente/servicios.html' } }), go,
  ]));
  const lines = picked.map((s) => ({ key: keyOf(s), serviceId: s.serviceId, specialtyId: s.specialtyId, name: s.name, laboratory: s.laboratory, price: s.price, startAt: '' }));
  const aside = purchaseSummary(who?.name ?? '', lines, 'Se paga al final, en la revisión, en línea.', false);
  aside.append(el('details', { class: 'group text-base text-ink-soft' }, [
    moreToggle('Leer más sobre el pago', MORE_SUMMARY),
    el('ul', { class: 'mb-1 flex list-disc flex-col gap-1.5 pl-4.5 text-ink' }, ['En la revisión paga en línea el total; con eso la compra queda hecha.', 'No hay referencia ni plazo de pago: si el pago no se completa, no se compra nada.',
      'Los servicios no se cancelan ni se reembolsan, como un medicamento.', 'Los servicios pagados en línea no se cobran en caja.'].map((t) => el('li', { text: t }))),
  ]));
  main.replaceChildren(steps, el('div', { class: COLS }, [el('div', { class: FORM }, questions), el('div', { class: DOC_WRAP }, [aside])]));
}
