// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Creates a receptionist; the system generates the identifier and a temporary password shown once (D-27; D-150).
import { button, field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { FORM_ACTS, INLINE_TITLE, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { FIELD_GRID_WIDE } from '../../ui/look-form.js';
import { ONE_TIME_PASSWORD } from '../../ui/look-doc.js';
import { STICKY_ACTS } from '../../ui/look-frame.js';
import { ONCE_TEXT } from '../../ui/validate.js';
import { state, type FieldName } from '../state.js';

const FIELDS: [FieldName, string, string?, string?][] = [
  ['firstName', 'Nombre(s) (obligatorio)'],
  ['lastNamePaternal', 'Primer apellido (obligatorio)'],
  ['lastNameMaternal', 'Segundo apellido'],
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
    return el('section', { class: `${SECTION} max-w-xl`, attrs: { role: 'status', tabindex: '-1' } }, [
      icon('check-circle', { size: 28, class: 'text-ink' }),
      el('h2', { class: SECTION_TITLE, text: `Se creó la cuenta de ${c.fullName}` }),
      el('p', { class: 'text-md font-medium', text: `Identificador institucional: ${c.identifier}` }),
      el('p', { class: ONE_TIME_PASSWORD, text: `Contraseña temporal: ${c.password}` }),
      el('p', { class: 'text-base text-ink-soft', text: ONCE_TEXT }),
      el('div', { class: FORM_ACTS }, [button('Listo', a.onClose)]),
    ]);
  }
  const send = button(state.sending ? 'Creando…' : 'Crear cuenta', a.onSubmit);
  send.disabled = state.sending;
  const parts: HTMLElement[] = [
    el('h2', { class: SECTION_TITLE, text: 'Crear cuenta de recepción' }),
    // The canvas sub-title over the person's fields xd
    el('h3', { class: INLINE_TITLE, text: 'Datos de la persona' }),
    el('div', { class: `${FIELD_GRID_WIDE} max-w-220` }, FIELDS.map(([name, label, type, hint]) => field({
      id: name, label, type, hint, value: state.values[name], error: state.errors[name], onInput: (v) => { state.values[name] = v; },
    }))),
  ];
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', { class: `${FORM_ACTS} ${STICKY_ACTS}` }, [send, button('Cancelar', a.onClose, false)]));
  return el('section', { class: SECTION }, parts);
}
