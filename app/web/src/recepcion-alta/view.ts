// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Draws «Registrar personal»: the form, or the result with the temporary password shown once.
import type { StaffKind } from '../../../shared/contract.js';
import { button, heading, message, radios } from '../ui/controls.js';
import { ONCE_TEXT } from '../ui/validate.js';
import { el } from '../ui/dom.js';
import { unknownResult } from '../ui/unknown.js';
import { personFields } from './components/person-fields.js';
import { roleFields } from './components/role-fields.js';
import { state, type Result } from './state.js';

export interface ViewActions {
  onKind: (kind: StaffKind) => void;
  onChange: () => void;
  onSubmit: () => void;
  onAgain: () => void;
}

const KINDS: [StaffKind, string][] = [['doctor', 'Médico'], ['receptionist', 'Recepcionista'], ['cashier', 'Cajero'], ['technician', 'Técnico (sin cuenta)']];

function result(r: Result, a: ViewActions): HTMLElement[] {
  const out: HTMLElement[] = [el('p', { class: 'text-mint', text: `Se registró a ${r.fullName}${r.identifier ? ` con el identificador ${r.identifier}` : ''}.`, attrs: { role: 'status', tabindex: '-1' } })];
  if (r.password) {
    out.push(el('div', { class: 'my-4 border-l-4 border-amber p-4' }, [
      el('p', { class: 'font-medium', text: 'Contraseña temporal' }),
      el('p', { class: 'my-2 font-mono text-xl', text: r.password }),
      el('p', { class: 'text-sm text-ink-soft', text: ONCE_TEXT }),
    ]));
  }
  out.push(button('Registrar a otra persona', a.onAgain, false));
  return out;
}

function form(a: ViewActions): HTMLElement[] {
  const send = button(state.sending ? 'Registrando…' : 'Registrar', a.onSubmit);
  send.disabled = state.sending;
  const parts: HTMLElement[] = [radios<StaffKind>({ name: 'kind', legend: 'Tipo de personal', options: KINDS, selected: state.kind, error: state.errors.kind, onSelect: a.onKind })];
  if (state.kind) parts.push(personFields(), ...roleFields(a.onChange));
  if (state.unknown) parts.push(unknownResult(state.unknown));
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', {}, [send]));
  return [el('div', { class: 'flex max-w-3xl flex-col gap-6' }, parts)];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const back = el('p', { class: 'mb-2' }, [el('a', { class: 'text-mint underline underline-offset-4', text: 'Volver a Personal', attrs: { href: '/recepcion-personal.html' } })]);
  const intro = 'El sistema genera el identificador institucional y, para quien tiene cuenta, una contraseña temporal.';
  main.replaceChildren(back, heading('Registrar personal', intro, 'staff'), ...(state.result ? result(state.result, a) : form(a)));
}
