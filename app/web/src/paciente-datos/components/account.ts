// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// «Correo y contraseña»: two forms, each asking for the current password (D-64). xd
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { SECTION_SUB } from '../../paciente-comun/look-servicios.js';
import { state, type PasswordKey } from '../state.js';
import { notice, section, submit } from './parts.js';

export interface AccountActions {
  onMailInput: (key: 'email' | 'password', value: string) => void;
  onMailSave: () => void;
  onPassInput: (key: PasswordKey, value: string) => void;
  onPassSave: () => void;
}

function form(id: 'mail' | 'pass', title: string, intro: Node, fields: Node[], result: Node[], button: string, onSave: () => void): HTMLElement {
  const node = el('form', { class: 'flex min-w-0 flex-col gap-3.5 border-t-2 border-line pt-5', attrs: { novalidate: '', 'aria-labelledby': `${id}-title` } }, [
    el('h3', { class: 'text-xl font-semibold', text: title, attrs: { id: `${id}-title` } }), intro, ...fields, ...result, el('div', {}, [submit(button, id)]),
  ]);
  node.addEventListener('submit', (e) => { e.preventDefault(); onSave(); });
  return node;
}

function mailForm(a: AccountActions): HTMLElement {
  const m = state.mail;
  return form('mail', 'Cambiar correo', el('p', { class: 'text-base text-ink-soft' }, ['Correo actual: ', el('strong', { class: 'font-medium text-ink', text: state.email || 'No disponible en esta sesión' })]), [
    field({ id: 'mail-new', label: 'Correo nuevo', value: m.email, type: 'email', inputmode: 'email', autocomplete: 'email', placeholder: 'nombre@correo.com', attrs: { maxlength: '254' }, error: m.errors.email, onInput: (v) => a.onMailInput('email', v) }),
    field({ id: 'mail-password', label: 'Contraseña actual', value: m.password, type: 'password', autocomplete: 'current-password', attrs: { maxlength: '256' }, error: m.errors.password, onInput: (v) => a.onMailInput('password', v) }),
  ], notice(m.notice, 'mail-notice'), 'Guardar correo', a.onMailSave);
}

function passForm(a: AccountActions): HTMLElement {
  const p = state.pass;
  const f = (key: PasswordKey, label: string, auto: string, hint?: string): HTMLElement =>
    field({ id: `pass-${key}`, label, value: p.values[key], type: 'password', autocomplete: auto, hint, attrs: { maxlength: '256' }, error: p.errors[key], onInput: (v) => a.onPassInput(key, v) });
  return form('pass', 'Cambiar contraseña', el('p', { class: SECTION_SUB, text: 'Use una contraseña que no use en otros sitios. Debe tener al menos 8 caracteres.' }), [
    f('current', 'Contraseña actual', 'current-password'), f('next', 'Nueva contraseña', 'new-password'), f('repeat', 'Confirmar nueva contraseña', 'new-password'),
  ], notice(p.notice, 'pass-notice'), 'Guardar contraseña', a.onPassSave);
}

export function account(a: AccountActions): HTMLElement {
  return section('account-title', 'Correo y contraseña', [
    el('p', { class: SECTION_SUB, text: 'Su correo es su usuario para iniciar sesión. Para cambiar cualquiera de los dos se pide su contraseña actual.' }),
    el('div', { class: 'grid grid-cols-1 gap-6 min-[761px]:grid-cols-2' }, [mailForm(a), passForm(a)]),
  ]);
}
