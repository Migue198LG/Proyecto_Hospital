// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// «Correo y contraseña»: two forms, each asking for the current password (D-64). xd
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { state, type PasswordKey } from '../state.js';
import { notice, section, submit } from './parts.js';

export interface AccountActions {
  onMailInput: (key: 'email' | 'password', value: string) => void;
  onMailSave: () => void;
  onPassInput: (key: PasswordKey, value: string) => void;
  onPassSave: () => void;
}

function form(id: 'mail' | 'pass', title: string, intro: Node, fields: Node[], result: Node[], button: string, onSave: () => void): HTMLElement {
  const node = el('form', { class: 'flex flex-col gap-4', attrs: { novalidate: '', 'aria-labelledby': `${id}-title` } }, [
    el('h3', { class: 'text-lg font-medium', text: title, attrs: { id: `${id}-title` } }), intro, ...fields, ...result, el('div', {}, [submit(button, id)]),
  ]);
  node.addEventListener('submit', (e) => { e.preventDefault(); onSave(); });
  return node;
}

function mailForm(a: AccountActions): HTMLElement {
  const m = state.mail;
  return form('mail', 'Cambiar correo', el('p', {}, ['Correo actual: ', el('strong', { text: state.email || 'No disponible en esta sesión' })]), [
    field({ id: 'mail-new', label: 'Correo nuevo', value: m.email, type: 'email', inputmode: 'email', autocomplete: 'email', placeholder: 'nombre@correo.com', attrs: { maxlength: '254' }, error: m.errors.email, onInput: (v) => a.onMailInput('email', v) }),
    field({ id: 'mail-password', label: 'Contraseña actual', value: m.password, type: 'password', autocomplete: 'current-password', attrs: { maxlength: '256' }, error: m.errors.password, onInput: (v) => a.onMailInput('password', v) }),
  ], notice(m.notice, 'mail-notice'), 'Guardar correo', a.onMailSave);
}

function passForm(a: AccountActions): HTMLElement {
  const p = state.pass;
  const f = (key: PasswordKey, label: string, auto: string, hint?: string): HTMLElement =>
    field({ id: `pass-${key}`, label, value: p.values[key], type: 'password', autocomplete: auto, hint, attrs: { maxlength: '256' }, error: p.errors[key], onInput: (v) => a.onPassInput(key, v) });
  return form('pass', 'Cambiar contraseña', el('p', { class: 'text-ink-soft', text: 'Use una contraseña que no use en otros sitios. Debe tener al menos 8 caracteres.' }), [
    f('current', 'Contraseña actual', 'current-password'), f('next', 'Nueva contraseña', 'new-password'), f('repeat', 'Confirmar nueva contraseña', 'new-password'),
  ], notice(p.notice, 'pass-notice'), 'Guardar contraseña', a.onPassSave);
}

export function account(a: AccountActions): HTMLElement {
  return section('account-title', 'Correo y contraseña', [
    el('p', { class: 'text-ink-soft', text: 'Su correo es su usuario para iniciar sesión. Para cambiar cualquiera de los dos se pide su contraseña actual.' }),
    el('div', { class: 'grid gap-8 md:grid-cols-2' }, [mailForm(a), passForm(a)]),
  ]);
}
