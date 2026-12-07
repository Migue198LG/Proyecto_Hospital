// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Creates a receptionist; the system generates the identifier and a temporary password shown once (D-27; D-150).
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ONCE_TEXT } from '../../ui/validate.js';
import { state, type FieldName } from '../state.js';

const FIELDS: [FieldName, string, string?, string?][] = [
  ['firstName', 'Nombre(s) (obligatorio)'],
  ['lastNamePaternal', 'Apellido paterno (obligatorio)'],
  ['lastNameMaternal', 'Apellido materno'],
  ['curp', 'CURP (obligatorio)', 'text', '18 caracteres.'],
  ['employeeNumber', 'Número de empleado (obligatorio)'],
  ['hireDate', 'Fecha de ingreso (obligatorio)', 'date'],
  ['contactEmail', 'Correo de contacto', 'email', 'Opcional.'],
  ['phone', 'Teléfono', 'tel', 'Opcional.'],
];

export interface FormActions {
  onSubmit: () => void;
  onClose: () => void;
}

export function newForm(a: FormActions): HTMLElement {
  const c = state.created;
  if (c) {
    return el('section', { class: 'flex max-w-xl flex-col gap-2 rounded-md border border-line p-4', attrs: { role: 'status', tabindex: '-1' } }, [
      el('h2', { class: 'text-xl font-semibold', text: `Se creó la cuenta de ${c.fullName}` }),
      el('p', { text: `Identificador: ${c.identifier}` }),
      el('p', { class: 'font-mono text-lg', text: `Contraseña temporal: ${c.password}` }),
      el('p', { class: 'text-sm text-ink-soft', text: ONCE_TEXT }),
      el('div', {}, [button('Listo', a.onClose)]),
    ]);
  }
  const send = button(state.sending ? 'Creando…' : 'Crear cuenta', a.onSubmit);
  send.disabled = state.sending;
  const parts: HTMLElement[] = [
    el('h2', { class: 'text-xl font-semibold', text: 'Nueva cuenta de recepción' }),
    el('div', { class: 'grid gap-4 sm:grid-cols-2' }, FIELDS.map(([name, label, type, hint]) => field({
      id: name, label, type, hint, value: state.values[name], error: state.errors[name], onInput: (v) => { state.values[name] = v; },
    }))),
  ];
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [send, button('Cancelar', a.onClose, false)]));
  return el('section', { class: 'flex max-w-2xl flex-col gap-4 rounded-md border border-line p-4' }, parts);
}
