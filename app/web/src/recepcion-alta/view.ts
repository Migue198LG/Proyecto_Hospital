// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Draws «Registrar personal»: the form, or the result with the temporary password shown once.
import type { StaffKind } from '../../../shared/contract.js';
import { button, heading, message, radios } from '../ui/controls.js';
import { ONCE_TEXT } from '../ui/validate.js';
import { el } from '../ui/dom.js';
import { ONE_TIME_PASSWORD } from '../ui/look-doc.js';
import { ACTION_QUIET } from '../ui/look-form.js';
import { STICKY_ACTS } from '../ui/look-frame.js';
import { CRUMB_LINK, FORM_ACTS, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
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
  const out: HTMLElement[] = [el('p', { class: 'text-base font-medium text-ink', text: `Se registró a ${r.fullName}${r.identifier ? ` con el identificador ${r.identifier}` : ''}.`, attrs: { role: 'status', tabindex: '-1' } })];
  if (r.password) {
    out.push(notice('info', [el('span', { class: `my-2 block ${ONE_TIME_PASSWORD}`, text: r.password }), el('span', { class: 'block text-sm', text: ONCE_TEXT })], { title: 'Contraseña temporal' }));
  }
  out.push(button('Registrar a otra persona', a.onAgain, false));
  return out;
}

function form(a: ViewActions): HTMLElement[] {
  const send = button(state.sending ? 'Registrando…' : 'Registrar', a.onSubmit);
  send.disabled = state.sending;
  const parts: HTMLElement[] = [radios<StaffKind>({ name: 'kind', legend: 'Tipo de personal', options: KINDS, selected: state.kind, error: state.errors.kind, layout: 'columns', onSelect: a.onKind })];
  if (state.kind) parts.push(el('h2', { class: SECTION_TITLE, text: 'Datos del empleado' }), personFields(), ...roleFields(a.onChange));
  if (state.unknown) parts.push(unknownResult(state.unknown));
  if (state.errors.server) parts.push(message('error', state.errors.server));
  // «Cancelar» leaves for «Personal», a real link as the canvas draws it xd
  parts.push(el('div', { class: `${FORM_ACTS} ${STICKY_ACTS}` }, [send, el('a', { class: ACTION_QUIET, text: 'Cancelar', attrs: { href: '/recepcion-personal.html' } })]));
  return [el('div', { class: 'flex max-w-220 flex-col gap-6' }, parts)];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const back = el('p', {}, [el('a', { class: CRUMB_LINK, text: 'Volver a Personal', attrs: { href: '/recepcion-personal.html' } })]);
  const intro = 'El sistema genera el identificador institucional y, para quien tiene cuenta, una contraseña temporal.';
  main.replaceChildren(back, heading('Registrar personal', intro, 'staff'), ...(state.result ? result(state.result, a) : form(a)));
}
