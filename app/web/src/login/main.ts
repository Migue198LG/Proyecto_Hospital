// Owner: server/DB team (project owner), UI-C01 and UI-C05. Minimal sign-in screen (one access field and the password) plus the change-password form for a forced first change or ?cambiar=1 (D-119). xd
import '../style.css';
import { api, ApiClientError } from '../api.js';
import type { ChangePasswordRequest, Role, SessionInfo } from '../../../shared/contract.js';
import { homeFor, signOut } from '../shared/auth.js';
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
    .then((info) => {
      // A voluntary change asked with ?cambiar=1 before signing in is kept after the sign-in xd
      if (info.mustChangePassword || new URLSearchParams(location.search).get('cambiar') === '1') {
        passwordInput.value = '';
        submit.disabled = false;
        showChangeForm(info, info.mustChangePassword);
      } else location.assign(homeFor(info.role));
    })
    .catch((error: unknown) => {
      errorBox.textContent = message(error);
      passwordInput.value = '';
      submit.disabled = false;
    });
});

const main = el('main', { class: 'mx-auto max-w-md px-4 py-10' }, [el('h1', { class: 'text-2xl font-semibold', text: 'Iniciar sesión' }), form]);

root.append(
  el('header', { class: 'border-b-2 border-line' }, [
    el('div', { class: 'mx-auto max-w-6xl px-4 py-4' }, [el('span', { class: 'text-xl font-semibold text-ink', text: 'Hospital Callejas' })]),
  ]),
  main,
);

// Back to the sign-in form (the session ended while UI-C05 was open): the button works again and the old password is gone xd
function showSignIn(notice = ''): void {
  passwordInput.value = '';
  submit.disabled = false;
  errorBox.textContent = notice;
  main.replaceChildren(el('h1', { class: 'text-2xl font-semibold', text: 'Iniciar sesión' }), form);
  accessInput.focus();
}

// Small local helper: api.ts has no method for the password change (team-owned); same-origin cookie session xd
async function sendPasswordChange(role: Role, body: ChangePasswordRequest): Promise<void> {
  const path = role === 'patient' ? '/api/me/password' : '/api/staff/me/password';
  let response: Response;
  try {
    response = await fetch(path, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json' },
      credentials: 'same-origin',
      body: JSON.stringify(body),
    });
  } catch {
    throw new Error('No se pudo conectar. Revise su conexión e intente de nuevo.');
  }
  if (response.status === 204) return;
  let code = '';
  let serverMessage = '';
  let minutes: number | undefined;
  try {
    const data = (await response.json()) as { code?: string; message?: string; retryAfterMinutes?: number };
    code = data.code ?? '';
    serverMessage = data.message ?? '';
    minutes = typeof data.retryAfterMinutes === 'number' ? data.retryAfterMinutes : undefined;
  } catch {
    // Not JSON: fall through to the generic text xd
  }
  if (minutes === undefined) {
    const seconds = Number(response.headers.get('Retry-After'));
    if (Number.isFinite(seconds) && seconds > 0) minutes = Math.max(1, Math.ceil(seconds / 60));
  }
  if (code === 'SESSION_INVALID') {
    showSignIn('Su sesión venció. Inicie sesión de nuevo.');
    throw new Error('');
  }
  const texts: Partial<Record<string, string>> = {
    CURRENT_PASSWORD_WRONG: 'La contraseña actual no es correcta.',
    VALIDATION_ERROR: 'Revise la contraseña nueva: de 8 a 256 caracteres, igual a la confirmación y distinta de la actual.',
    RATE_LIMITED: lockMessage(minutes),
    OUTSIDE_HOSPITAL_NETWORK: 'Esta cuenta solo puede cambiar su contraseña desde la red del hospital.',
  };
  throw new Error(texts[code] ?? (serverMessage || 'Ocurrió un error inesperado.'));
}

// UI-C05: change-password form; "forced" adds the explanatory line (D-119) xd
function showChangeForm(info: SessionInfo, forced: boolean): void {
  const field = (id: string, label: string, autocomplete: string, first: boolean) => {
    const input = el('input', {
      class: 'mt-1 block w-full border border-line px-3 py-2',
      attrs: { id, name: id, type: 'password', autocomplete, required: '' },
    });
    return { input, nodes: [el('label', { class: `${first ? '' : 'mt-4 '}block font-medium`, text: label, attrs: { for: id } }), input] };
  };
  const current = field('current-password', 'Contraseña actual', 'current-password', true);
  const next = field('new-password', 'Contraseña nueva', 'new-password', false);
  const confirm = field('confirm-password', 'Confirme la contraseña nueva', 'new-password', false);
  const error = el('p', { class: 'mt-4 text-error', attrs: { role: 'alert' } });
  const button = el('button', {
    class: 'mt-6 w-full bg-mint px-4 py-3 font-medium text-white disabled:opacity-60',
    text: 'Cambiar contraseña',
    attrs: { type: 'submit' },
  });
  const logout = el('button', {
    class: 'mt-3 w-full border border-line px-4 py-3 font-medium disabled:opacity-60',
    text: 'Cerrar sesión',
    attrs: { type: 'button' },
  });
  const changeForm = el('form', { class: 'mt-6', attrs: { novalidate: '' } }, [...current.nodes, ...next.nodes, ...confirm.nodes, error, button, logout]);

  const fail = (text: string): void => {
    error.textContent = text;
    for (const input of [current.input, next.input, confirm.input]) input.value = '';
    current.input.focus();
  };
  changeForm.addEventListener('submit', (event) => {
    event.preventDefault();
    error.textContent = '';
    const currentValue = current.input.value;
    const nextValue = next.input.value;
    const confirmValue = confirm.input.value;
    if (currentValue === '' || nextValue === '' || confirmValue === '') {
      error.textContent = 'Complete todos los campos.';
      return;
    }
    if (nextValue.length < 8) {
      error.textContent = 'La contraseña nueva debe tener al menos 8 caracteres.';
      return;
    }
    if (nextValue.length > 256) {
      error.textContent = 'La contraseña nueva puede tener como máximo 256 caracteres.';
      return;
    }
    if (nextValue !== confirmValue) {
      error.textContent = 'Las contraseñas nuevas no coinciden.';
      return;
    }
    if (nextValue === currentValue) {
      error.textContent = 'La contraseña nueva debe ser distinta de la actual.';
      return;
    }
    button.disabled = true;
    sendPasswordChange(info.role, { currentPassword: currentValue, newPassword: nextValue, confirmPassword: confirmValue })
      .then(() => location.assign(homeFor(info.role)))
      .catch((e: unknown) => {
        button.disabled = false;
        // An empty message means the session is gone and the sign-in form is already showing xd
        if (e instanceof Error && e.message === '') return;
        fail(e instanceof Error ? e.message : 'Ocurrió un error inesperado.');
      });
  });
  logout.addEventListener('click', () => {
    logout.disabled = true;
    signOut().catch(() => {
      logout.disabled = false;
      error.textContent = 'No se pudo cerrar la sesión. Intente de nuevo.';
    });
  });

  main.replaceChildren(
    el('h1', { class: 'text-2xl font-semibold', text: 'Cambiar contraseña' }),
    ...(forced ? [el('p', { class: 'mt-2 text-ink-soft', text: 'Su contraseña fue asignada por el hospital. Cámbiela para continuar.' })] : []),
    changeForm,
  );
  current.input.focus();
}

// Already signed in: go straight to the role's screen xd
api
  .session(false)
  .then((info) => {
    if (info.mustChangePassword || new URLSearchParams(location.search).get('cambiar') === '1') showChangeForm(info, info.mustChangePassword);
    else location.replace(homeFor(info.role));
  })
  .catch(() => accessInput.focus());
