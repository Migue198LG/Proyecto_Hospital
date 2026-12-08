// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Draws «Crear cuenta de paciente» from the state: the form, «Active su cuenta» or the account created.
import { el } from '../ui/dom.js';
import type { RegisterActions } from './actions.js';
import { health } from './components/health.js';
import { loginData } from './components/login-data.js';
import { activatePrompt, serverError, summary } from './components/notices.js';
import { personal } from './components/personal.js';
import { activateStep, doneStep } from './components/steps.js';
import { state } from './state.js';

const TITLE = { form: 'Crear cuenta de paciente', activate: 'Active su cuenta', done: 'Cuenta creada' };
const LEAD = {
  form: 'Para agendar consultas y ver sus resultados.',
  activate: 'Si fue menor vinculado a un tutor y ya cumplió 18 años, escriba su CURP para crear su cuenta con su expediente.',
  done: '',
};

function form(a: RegisterActions): HTMLElement {
  const submit = el('button', {
    class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white aria-disabled:opacity-60',
    text: state.busy ? 'Creando…' : 'Crear cuenta',
    attrs: { type: 'submit', id: 'register-submit', 'aria-disabled': String(state.busy) },
  });
  const parts: Node[] = [activatePrompt(a)];
  const boxes = [summary(), serverError()];
  for (const box of boxes) if (box) parts.push(box);
  parts.push(personal(a), loginData(a), health(a), el('div', { class: 'border-t border-line pt-6' }, [submit]),
    el('p', { class: 'text-ink-soft' }, ['¿Ya tiene cuenta? ', el('a', { class: 'font-medium text-mint underline underline-offset-4', text: 'Iniciar sesión', attrs: { href: '/final/iniciar-sesion.html' } })]));
  const node = el('form', { class: 'flex flex-col gap-4', attrs: { novalidate: '', 'aria-labelledby': 'register-title' } }, parts);
  node.addEventListener('submit', (e) => {
    e.preventDefault();
    a.onSubmit();
  });
  return node;
}

export function render(main: HTMLElement, a: RegisterActions): void {
  const head: Node[] = [el('h1', { class: 'text-2xl font-semibold', text: TITLE[state.step], attrs: { id: 'register-title', tabindex: '-1' } })];
  if (LEAD[state.step]) head.push(el('p', { class: 'mt-1 text-ink-soft', text: LEAD[state.step] }));
  const body = state.step === 'form' ? form(a) : state.step === 'activate' ? activateStep(a) : doneStep();
  main.replaceChildren(el('div', { class: 'flex flex-col gap-6' }, [el('div', {}, head), body]));
}
