// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Creates a receptionist; the system generates the identifier and a temporary password shown once (D-27; D-150).
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ACTS, SECTION } from '../../ui/look-list.js';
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

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';
// Fields grid of 280 px columns; becomes FIELD_GRID from ui/ when it exists xd
const FIELD_GRID = 'grid max-w-220 grid-cols-[repeat(auto-fit,minmax(min(100%,280px),1fr))] gap-x-6 gap-y-5';

export interface FormActions {
  onSubmit: () => void;
  onClose: () => void;
}

export function newForm(a: FormActions): HTMLElement {
  const c = state.created;
  if (c) {
    return el('section', { class: `${SECTION} max-w-xl`, attrs: { role: 'status', tabindex: '-1' } }, [
      el('h2', { class: SECTION_TITLE, text: `Se creó la cuenta de ${c.fullName}` }),
      el('p', { class: 'text-md font-medium', text: `Identificador: ${c.identifier}` }),
      // One-time password look; becomes oneTimePassword()/ONCE_BOX from ui/ when it exists xd
      el('p', { class: 'font-mono text-lg font-semibold tracking-[0.04em]', text: `Contraseña temporal: ${c.password}` }),
      el('p', { class: 'text-base text-ink-soft', text: ONCE_TEXT }),
      el('div', {}, [button('Listo', a.onClose)]),
    ]);
  }
  const send = button(state.sending ? 'Creando…' : 'Crear cuenta', a.onSubmit);
  send.disabled = state.sending;
  const parts: HTMLElement[] = [
    el('h2', { class: SECTION_TITLE, text: 'Nueva cuenta de recepción' }),
    el('div', { class: FIELD_GRID }, FIELDS.map(([name, label, type, hint]) => field({
      id: name, label, type, hint, value: state.values[name], error: state.errors[name], onInput: (v) => { state.values[name] = v; },
    }))),
  ];
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', { class: ACTS }, [send, button('Cancelar', a.onClose, false)]));
  return el('section', { class: SECTION }, parts);
}
