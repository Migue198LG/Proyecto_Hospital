// Owner: team front-acceso (UI-C01). Other teams change this file only through a reviewed PR.
// Entry point of «Iniciar sesión»: one field for the patient's e-mail or a staff identifier (D-27), recognized by its format.
import '../style.css';
import { HOME, login, type LoginResult } from '../acceso-comun/account.js';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { focusFirstError, keepFocus } from '../ui/controls.js';
import { isStaff, state, validate } from './state.js';
import { render } from './view.js';

const { main, live } = mountPublicFrame('login');

const update = (): void => keepFocus(main, () => render(main, { onAccess, onPassword, onToggle, onCaps, onSubmit }));

function onAccess(value: string): void {
  const before = isStaff(state.access);
  const hadError = Boolean(state.errors.access);
  state.access = value;
  delete state.errors.access;
  // Redraw only when the label changes or an error goes away, so typing stays smooth.
  if (before !== isStaff(value) || hadError) {
    if (isStaff(value)) live.textContent = 'Acceso de personal. Escriba su identificador institucional.';
    update();
  }
}

function onPassword(value: string): void {
  const hadError = Boolean(state.errors.password);
  state.password = value;
  delete state.errors.password;
  if (hadError) update();
}

function onToggle(): void {
  state.shown = !state.shown;
  update();
}

function onCaps(on: boolean): void {
  state.caps = on;
  update();
}

function alertFor(r: Exclude<LoginResult, { ok: true }>, staff: boolean): string {
  switch (r.kind) {
    case 'credentials':
      return staff ? 'El identificador o la contraseña no son correctos. Revíselos e intente de nuevo.' : 'El correo o la contraseña no son correctos. Revíselos e intente de nuevo.';
    case 'inactive':
      return staff ? 'Esta cuenta está desactivada y no puede entrar. Para reactivarla, acuda al hospital.' : 'Su cuenta está desactivada. Para reactivarla, acuda a recepción del hospital.';
    case 'forbidden':
      return 'Su cuenta no tiene permiso para entrar al sistema. Si cree que es un error, consulte con la administración del hospital.';
    case 'network':
      return 'Disponible solo desde la red del hospital.';
    case 'locked':
      return 'Hubo demasiados intentos fallidos con este dato. Por seguridad, espere 15 minutos e intente de nuevo.';
    case 'temporary':
    case 'other':
      return r.message || 'No se pudo iniciar sesión. Intente de nuevo en unos minutos.';
  }
}

function onSubmit(): void {
  if (state.busy) return;
  state.alert = undefined;
  if (!validate()) {
    update();
    focusFirstError(main);
    return;
  }
  const staff = isStaff(state.access);
  state.busy = true;
  live.textContent = 'Entrando…';
  update();
  login(state.access, state.password)
    .then((r) => {
      if (r.ok) return location.assign(HOME[r.role]);
      // D-136, D-149 and D-150: with a password set by someone else the account can only change it.
      if (r.kind === 'temporary') return location.assign('/final/cambiar-contrasena.html');
      if (r.kind === 'credentials') state.password = '';
      state.alert = { text: alertFor(r, staff), network: r.kind === 'network' };
      live.textContent = state.alert.text;
    })
    .finally(() => {
      state.busy = false;
      update();
    });
}

update();
