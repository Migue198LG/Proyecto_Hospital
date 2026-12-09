// Owner: team front-acceso (UI-C04). Other teams change this file only through a reviewed PR.
// Draws «Cambie su contraseña temporal» (D-136; D-149; D-150) from the state.
import { field } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { TITLE_PORTAL } from '../ui/look-frame.js';
import { ACTION_PRIMARY, LINK_ACTION } from '../ui/look-form.js';
import { notice } from '../ui/notice.js';
import { passwordField } from '../acceso-comun/password.js';
import { state, type PasswordField } from './state.js';

export interface ViewActions {
  onInput: (key: PasswordField, value: string) => void;
  onToggle: () => void;
  onCaps: (on: boolean) => void;
  onSubmit: () => void;
  onSignOut: () => void;
}

function done(home: string): HTMLElement[] {
  return [
    notice('info', [el('strong', { text: 'Su contraseña quedó cambiada.' }), ` Desde ahora entre con ella; la ${state.forced ? 'temporal' : 'anterior'} ya no sirve.`], { attrs: { role: 'status' } }),
    el('a', { class: ACTION_PRIMARY, text: 'Continuar', attrs: { href: home } }),
  ];
}

function form(a: ViewActions): HTMLElement[] {
  const v = state.values;
  const submit = el('button', {
    class: ACTION_PRIMARY,
    text: state.busy ? 'Guardando…' : 'Guardar contraseña',
    attrs: { type: 'submit', id: 'change-submit', 'aria-disabled': String(state.busy) },
  });
  const node = el('form', { class: 'flex flex-col gap-4', attrs: { novalidate: '', 'aria-labelledby': 'change-title' } }, [
    field({ id: 'current', label: state.forced ? 'Contraseña temporal' : 'Contraseña actual', type: 'password', value: v.current, error: state.errors.current, autocomplete: 'current-password', large: true,
      hint: state.forced ? 'La que le entregaron y con la que acaba de entrar.' : 'Con la que entró hoy.', onInput: (x) => a.onInput('current', x) }),
    passwordField({ id: 'next', label: 'Contraseña nueva', value: v.next, shown: state.shown, caps: state.caps, autocomplete: 'new-password', large: true,
      error: state.errors.next, hint: `Al menos 8 caracteres. No puede ser igual a la contraseña ${state.forced ? 'temporal' : 'actual'}.`,
      onInput: (x) => a.onInput('next', x), onToggle: a.onToggle, onCaps: a.onCaps }),
    field({ id: 'next2', label: 'Confirmar contraseña nueva', type: state.shown ? 'text' : 'password', value: v.next2, error: state.errors.next2,
      autocomplete: 'new-password', large: true, onInput: (x) => a.onInput('next2', x) }),
    submit,
  ]);
  node.addEventListener('submit', (e) => {
    e.preventDefault();
    a.onSubmit();
  });
  const out = el('button', { class: `${LINK_ACTION} self-start`, text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', a.onSignOut);
  const parts: HTMLElement[] = [
    el('p', { class: 'text-md text-ink-soft', text: state.forced
      ? 'Entró con una contraseña temporal que le dieron en el hospital. Para usar el sistema, escriba una contraseña nueva; la temporal dejará de servir.'
      : 'Escriba su contraseña actual y la nueva. Al guardarla se cierran sus otras sesiones abiertas.' }),
    el('p', { class: 'text-md text-ink-soft' }, ['Cuenta: ', el('strong', { class: 'font-semibold text-ink', text: state.account })]),
  ];
  if (state.alert) parts.push(notice('error', [state.alert], { attrs: { role: 'alert' } }));
  parts.push(node);
  if (state.forced) parts.push(el('p', { class: 'text-sm text-ink-soft', text: 'Mientras no la cambie, el sistema no le permite hacer nada más.' }), out);
  return parts;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const title = el('h1', { class: TITLE_PORTAL, text: state.home ? 'Contraseña cambiada' : state.forced ? 'Cambie su contraseña temporal' : 'Cambiar contraseña', attrs: { id: 'change-title', tabindex: '-1' } });
  main.replaceChildren(el('div', { class: 'flex flex-col gap-5' }, [title, ...(state.home ? done(state.home) : form(a))]));
}
