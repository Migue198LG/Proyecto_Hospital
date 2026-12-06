// Owner: server/DB team (project owner), UI-C01. Minimal sign-in screen: one access field and the password. xd
import '../style.css';
import { api, ApiClientError } from '../api.js';
import { homeFor } from '../shared/auth.js';
import { el } from '../ui/dom.js';

const root = document.querySelector<HTMLElement>('#app');
if (!root) throw new Error('login.html has no #app element');

// One Spanish text per code; the unknown-account and wrong-password cases share LOGIN_FAILED so nothing reveals whether the account exists (RNF-11) xd
const MESSAGES: Partial<Record<string, string>> = {
  LOGIN_FAILED: 'El correo, el identificador o la contraseña no son correctos.',
  LOGIN_FORMAT_INVALID: 'Escriba un correo válido o un identificador del personal (por ejemplo REC-00001).',
  VALIDATION_ERROR: 'Escriba su correo o identificador y su contraseña.',
  ACCOUNT_INACTIVE: 'Esta cuenta está desactivada. Comuníquese con recepción.',
  RATE_LIMITED: 'Demasiados intentos. Espere unos minutos antes de intentar de nuevo.',
  OUTSIDE_HOSPITAL_NETWORK: 'Esta cuenta solo puede entrar desde la red del hospital.',
  ORIGIN_REJECTED: 'No se pudo iniciar sesión desde esta página. Abra el sitio desde su dirección normal.',
};

// The lock message names the minutes the server still counts; without them (older answer) it keeps the generic text xd
function lockMessage(minutes: number | undefined): string {
  if (minutes === undefined) return MESSAGES.RATE_LIMITED ?? '';
  return `Demasiados intentos. Espere ${minutes === 1 ? '1 minuto' : `${minutes} minutos`} antes de intentar de nuevo.`;
}

function message(error: unknown): string {
  if (error instanceof ApiClientError) return error.code === 'RATE_LIMITED' ? lockMessage(error.retryAfterMinutes) : (MESSAGES[error.code] ?? error.message);
  return 'Ocurrió un error inesperado.';
}

const accessInput = el('input', {
  class: 'mt-1 block w-full border border-line px-3 py-2',
  attrs: { id: 'access', name: 'access', type: 'text', autocomplete: 'username', required: '', autocapitalize: 'none', spellcheck: 'false' },
});
const passwordInput = el('input', {
  class: 'mt-1 block w-full border border-line px-3 py-2',
  attrs: { id: 'password', name: 'password', type: 'password', autocomplete: 'current-password', required: '' },
});
const errorBox = el('p', { class: 'mt-4 text-error', attrs: { role: 'alert' } });
const submit = el('button', {
  class: 'mt-6 w-full bg-mint px-4 py-3 font-medium text-white disabled:opacity-60',
  text: 'Iniciar sesión',
  attrs: { type: 'submit' },
});

const form = el('form', { class: 'mt-6', attrs: { novalidate: '' } }, [
  el('label', { class: 'block font-medium', text: 'Correo o identificador', attrs: { for: 'access' } }),
  accessInput,
  el('p', { class: 'mt-1 text-sm text-ink-soft', text: 'Pacientes: su correo. Personal: su identificador institucional.' }),
  el('label', { class: 'mt-4 block font-medium', text: 'Contraseña', attrs: { for: 'password' } }),
  passwordInput,
  errorBox,
  submit,
]);

form.addEventListener('submit', (event) => {
  event.preventDefault();
  errorBox.textContent = '';
  if (accessInput.value.trim() === '' || passwordInput.value === '') {
    errorBox.textContent = MESSAGES.VALIDATION_ERROR ?? '';
    return;
  }
  submit.disabled = true;
  api
    .login({ access: accessInput.value.trim(), password: passwordInput.value })
    .then((info) => location.assign(homeFor(info.role)))
    .catch((error: unknown) => {
      errorBox.textContent = message(error);
      passwordInput.value = '';
      submit.disabled = false;
    });
});

root.append(
  el('header', { class: 'border-b-2 border-line' }, [
    el('div', { class: 'mx-auto max-w-6xl px-4 py-4' }, [el('span', { class: 'text-xl font-semibold text-ink', text: 'Hospital Callejas' })]),
  ]),
  el('main', { class: 'mx-auto max-w-md px-4 py-10' }, [el('h1', { class: 'text-2xl font-semibold', text: 'Iniciar sesión' }), form]),
);

// Already signed in: go straight to the role's screen xd
api
  .session(false)
  .then((info) => location.replace(homeFor(info.role)))
  .catch(() => accessInput.focus());
