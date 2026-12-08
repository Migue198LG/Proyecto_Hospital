// Owner: team front-acceso (UI-C04). Other teams change this file only through a reviewed PR.
// Entry point of the change of a password set by someone else (D-136; D-149; D-150): the only thing such an account may do.
import '../style.css';
import { changeTemporaryPassword, pendingChange, signOut } from '../acceso-comun/account.js';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { keepFocus } from '../ui/controls.js';
import { state, validate } from './state.js';
import { render } from './view.js';

const LOGIN = '/final/iniciar-sesion.html';
const pending = pendingChange();

if (!pending) {
  location.replace(LOGIN);
} else {
  const { main, live } = mountPublicFrame([]);
  state.account = pending.account;
  const focus = (id: string): void => document.getElementById(id)?.focus();
  const update = (): void => keepFocus(main, () => render(main, {
    onInput(key, value) {
      const hadError = Boolean(state.errors[key]);
      state.values[key] = value;
      delete state.errors[key];
      if (hadError) update();
    },
    onToggle() { state.shown = !state.shown; update(); },
    onCaps(on) { state.caps = on; update(); },
    onSubmit,
    // Signing out discards the pending change; the temporary password keeps working.
    onSignOut() { void signOut().then(() => location.assign(LOGIN)); },
  }));

  function onSubmit(): void {
    if (state.busy || !pending) return;
    state.alert = '';
    const wrong = validate();
    if (wrong) {
      update();
      focus(wrong);
      return;
    }
    state.busy = true;
    live.textContent = 'Guardando…';
    update();
    changeTemporaryPassword(pending, state.values.current, state.values.next).then((r) => {
      state.busy = false;
      if (r.ok) {
        state.home = r.home;
        update();
        focus('change-title');
        return;
      }
      if (r.kind === 'session') return location.assign(LOGIN);
      if (r.kind === 'current') state.errors.current = 'La contraseña temporal no es correcta.';
      else state.alert = r.message || 'No se pudo guardar la contraseña. Intente de nuevo en unos minutos; la temporal sigue sirviendo mientras tanto.';
      update();
      if (r.kind === 'current') focus('current');
    });
  }

  update();
}
