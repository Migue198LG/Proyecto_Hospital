// Owner: team front-acceso (UI-C01). Other teams change this file only through a reviewed PR.
// Draws «Iniciar sesión» from the state.
import { field } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { passwordField } from '../acceso-comun/password.js';
import { forgot } from './components/forgot.js';
import { isStaff, state, type LoginAlert } from './state.js';

export interface ViewActions {
  onAccess: (value: string) => void;
  onPassword: (value: string) => void;
  onToggle: () => void;
  onCaps: (on: boolean) => void;
  onSubmit: () => void;
}

function alertBox(a: LoginAlert): HTMLElement {
  const parts: (Node | string)[] = [el('span', { text: a.text })];
  if (a.network) parts.push(' ', el('a', { class: 'underline underline-offset-4', text: 'Ver qué hacer', attrs: { href: '/final/solo-red.html?caso=fuera' } }));
  return el('p', { class: 'mb-4 rounded-md border border-error px-3 py-2 text-error', attrs: { role: 'alert' } }, parts);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const staff = isStaff(state.access);
  const access = field({
    id: 'access',
    label: staff ? 'Identificador institucional' : 'Correo electrónico',
    value: state.access,
    error: state.errors.access,
    hint: staff ? 'Acceso de personal. Escriba su identificador institucional.' : undefined,
    autocomplete: 'username',
    inputmode: staff ? 'text' : 'email',
    placeholder: staff ? 'DOC-CAR-00001' : 'nombre@correo.com',
    attrs: { autocapitalize: staff ? 'characters' : 'off', spellcheck: 'false' },
    onInput: a.onAccess,
  });
  const password = passwordField({
    id: 'password', label: 'Contraseña', value: state.password, shown: state.shown, caps: state.caps,
    autocomplete: 'current-password', error: state.errors.password,
    onInput: a.onPassword, onToggle: a.onToggle, onCaps: a.onCaps,
  });
  const submit = el('button', {
    class: 'min-h-11 w-full rounded-md bg-mint px-4 py-2 font-medium text-white aria-disabled:opacity-60',
    text: state.busy ? 'Entrando…' : 'Iniciar sesión',
    attrs: { type: 'submit', id: 'login-submit' },
  });
  // aria-disabled instead of disabled, so the focus stays on the button while the server answers.
  submit.setAttribute('aria-disabled', String(state.busy));
  const form = el('form', { class: 'flex flex-col gap-5', attrs: { novalidate: '', 'aria-labelledby': 'login-title' } }, [access, password, forgot(), submit]);
  form.addEventListener('submit', (e) => {
    e.preventDefault();
    a.onSubmit();
  });
  const parts: (Node | string)[] = [el('h1', { class: 'mb-6 text-2xl font-semibold', text: 'Iniciar sesión', attrs: { id: 'login-title' } })];
  if (state.alert) parts.push(alertBox(state.alert));
  parts.push(form, el('p', { class: 'mt-6' }, ['¿No tiene cuenta? ', el('a', { class: 'font-medium text-mint underline underline-offset-4', text: 'Crear cuenta', attrs: { href: '/final/crear-cuenta.html' } })]));
  main.replaceChildren(el('div', { class: 'rounded-lg border border-line-soft p-6' }, parts));
}
