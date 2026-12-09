// Owner: team front-acceso (UI-C04). Other teams change this file only through a reviewed PR.
// Entry point of the password change: forced for a password set by someone else (D-136; D-149; D-150), the only thing such an account may do,
// or voluntary from the staff header. The account comes from the server's session, never from sessionStorage.
import '../style.css';
import { changeTemporaryPassword, pendingChange, signOut } from '../acceso-comun/account.js';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { keepFocus } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { SIGN_OUT } from '../ui/look-frame.js';
import { state, validate } from './state.js';
import { render } from './view.js';

const LOGIN = '/final/iniciar-sesion.html';
// A voluntary change goes back to where it was opened from.
const HOME_BACK = document.referrer && new URL(document.referrer).origin === location.origin ? document.referrer : '/final/index.html';
const pending = await pendingChange();

if (!pending) {
  location.replace(LOGIN);
} else {
  // Signing out discards the pending change; the temporary password keeps working. In the forced case it sits in the header (canvas C04). xd
  const out = el('button', { class: SIGN_OUT, text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => { void signOut().then(() => location.assign(LOGIN)); });
  const { main, live } = mountPublicFrame('form', pending.forced ? [] : [['Volver', HOME_BACK]], [], pending.forced ? [out] : []);
  state.account = pending.account;
  state.forced = pending.forced;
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
      if (r.kind === 'current') state.errors.current = state.forced ? 'La contraseña temporal no es correcta.' : 'La contraseña actual no es correcta.';
      else state.alert = r.message || 'No se pudo guardar la contraseña. Intente de nuevo en unos minutos; la temporal sigue sirviendo mientras tanto.';
      update();
      if (r.kind === 'current') focus('current');
    });
  }

  update();
}
