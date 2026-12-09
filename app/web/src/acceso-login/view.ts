// Owner: team front-acceso (UI-C01). Other teams change this file only through a reviewed PR.
// Draws «Iniciar sesión» from the state.
import { field } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { TITLE_PORTAL } from '../ui/look-frame.js';
import { ACTION_PRIMARY, LINK_ACTION_STRONG } from '../ui/look-form.js';
import { notice } from '../ui/notice.js';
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
  if (a.network) parts.push(' ', el('a', { class: 'inline-flex min-h-12 items-center', text: 'Ver qué hacer', attrs: { href: '/final/solo-red.html?caso=fuera' } }));
  return notice('error', parts, { attrs: { role: 'alert' } });
}

export function render(main: HTMLElement, a: ViewActions): void {
  const staff = isStaff(state.access);
  const access = field({
    id: 'access',
    label: staff ? 'Identificador institucional' : 'Correo electrónico',
    value: state.access,
    error: state.errors.access,
    hint: staff ? 'Acceso de personal. Escriba su identificador institucional.' : undefined,
    large: true,
    icon: staff ? 'id-card' : 'mail',
    inputClass: staff ? 'uppercase tracking-[0.04em] pr-28' : undefined,
    autocomplete: 'username',
    inputmode: staff ? 'text' : 'email',
    placeholder: staff ? 'DOC-CAR-00001' : 'nombre@correo.com',
    attrs: { autocapitalize: staff ? 'characters' : 'off', spellcheck: 'false' },
    onInput: a.onAccess,
  });
  // With a staff identifier the canvas marks the field «Personal» at its right; decoration only (the mode is announced in the live region). xd
  if (staff) access.querySelector('input')?.parentElement?.append(el('span', {
    class: 'pointer-events-none absolute top-1/2 right-3 -translate-y-1/2 rounded-sm bg-mint-bg px-2 py-0.5 text-sm font-semibold text-mint-deep',
    text: 'Personal', attrs: { 'aria-hidden': 'true' },
  }));
  const password = passwordField({
    id: 'password', label: 'Contraseña', value: state.password, shown: state.shown, caps: state.caps, large: true, lock: true,
    autocomplete: 'current-password', error: state.errors.password,
    onInput: a.onPassword, onToggle: a.onToggle, onCaps: a.onCaps,
  });
  const submit = el('button', {
    class: `${ACTION_PRIMARY} mt-1`,
    text: state.busy ? 'Entrando…' : 'Iniciar sesión',
    attrs: { type: 'submit', id: 'login-submit' },
  });
  // aria-disabled instead of disabled, so the focus stays on the button while the server answers.
  submit.setAttribute('aria-disabled', String(state.busy));
  const form = el('form', { class: 'flex flex-col gap-4', attrs: { novalidate: '', 'aria-labelledby': 'login-title' } }, [access, password, forgot(), submit]);
  form.addEventListener('submit', (e) => {
    e.preventDefault();
    a.onSubmit();
  });
  const parts: (Node | string)[] = [el('h1', { class: TITLE_PORTAL, text: 'Iniciar sesión', attrs: { id: 'login-title' } })];
  if (state.alert) parts.push(alertBox(state.alert));
  parts.push(form, el('p', { class: 'text-center text-base text-ink-soft' }, ['¿No tiene cuenta? ', el('a', { class: LINK_ACTION_STRONG, text: 'Crear cuenta', attrs: { href: '/final/crear-cuenta.html' } })]));
  main.replaceChildren(el('div', { class: 'flex flex-col gap-5' }, parts));
}
