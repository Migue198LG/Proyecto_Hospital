// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Section 2 «Datos para entrar»: the e-mail is the user name; the password is typed twice.
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { passwordField } from '../../acceso-comun/password.js';
import type { RegisterActions } from '../actions.js';
import { state } from '../state.js';
import { section } from './section.js';

export function loginData(a: RegisterActions): HTMLElement {
  const f = state.form;
  return section(2, 'Datos para entrar', [
    field({
      id: 'email', label: 'Correo electrónico', type: 'email', value: f.email, error: state.errors.email, hint: 'Será su usuario para iniciar sesión.',
      placeholder: 'nombre@correo.com', autocomplete: 'email', inputmode: 'email', onInput: (v) => a.onField('email', v),
    }),
    // The two passwords side by side when the form is wider than 520 px. xd
    el('div', { class: 'grid grid-cols-1 gap-x-5 gap-y-4 @min-[521px]:grid-cols-2' }, [passwordField({
      id: 'password', label: 'Contraseña', value: f.password, shown: state.shown, caps: state.caps, autocomplete: 'new-password', controls: 'password2',
      error: state.errors.password, onInput: (v) => a.onField('password', v), onToggle: a.onToggle, onCaps: a.onCaps,
    }),
    field({
      id: 'password2', label: 'Confirmar contraseña', type: state.shown ? 'text' : 'password', value: f.password2, error: state.errors.password2,
      autocomplete: 'new-password', onInput: (v) => a.onField('password2', v),
    })]),
  ]);
}
