// Owner: team front-recepcion (UI-R03). Other teams change this file only through a reviewed PR.
// Draws «Registrar paciente»: the form, or the result with the temporary password shown once.
import { button, heading, message } from '../ui/controls.js';
import { ONCE_TEXT } from '../ui/validate.js';
import { el } from '../ui/dom.js';
import { unknownResult } from '../ui/unknown.js';
import { patientForm } from './components/patient-form.js';
import { state } from './state.js';

export interface ViewActions {
  onChange: () => void;
  onSubmit: () => void;
  onAgain: () => void;
}

function result(a: ViewActions): HTMLElement[] {
  const r = state.result;
  if (!r) return [];
  const out: HTMLElement[] = [el('p', { class: 'text-mint', text: `Se registró a ${r.fullName} con el número de paciente ${r.patientId}${r.hasAccount ? ', con cuenta en línea' : ', sin cuenta en línea'}.`, attrs: { role: 'status', tabindex: '-1' } })];
  if (r.initialPassword) {
    out.push(el('div', { class: 'my-4 border-l-4 border-amber p-4' }, [
      el('p', { class: 'font-medium', text: 'Contraseña temporal del portal' }),
      el('p', { class: 'my-2 font-mono text-xl', text: r.initialPassword }),
      el('p', { class: 'text-sm text-ink-soft', text: ONCE_TEXT }),
    ]));
  }
  out.push(button('Registrar a otro paciente', a.onAgain, false));
  return out;
}

function form(a: ViewActions): HTMLElement[] {
  const send = button(state.sending ? 'Registrando…' : 'Registrar paciente', a.onSubmit);
  send.disabled = state.sending;
  const parts: HTMLElement[] = patientForm(a.onChange);
  if (state.unknown) parts.push(unknownResult(state.unknown));
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', {}, [send]));
  return [el('div', { class: 'flex max-w-3xl flex-col gap-6' }, parts)];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = 'Un adulto que quiere consulta. Una persona tiene un solo registro: si la CURP ya existe, el sistema lo rechaza.';
  main.replaceChildren(heading('Registrar paciente', intro, 'staff'), ...(state.result ? result(a) : form(a)));
}
