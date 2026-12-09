// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// The fields every staff member has: name, CURP, employee number, hire date and contact.
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { FIELD_GRID } from '../../ui/look-form.js';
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

export function personFields(): HTMLElement {
  return el('div', { class: FIELD_GRID }, FIELDS.map(([name, label, type, hint]) => field({
    id: name, label, type, hint, value: state.values[name], error: state.errors[name], onInput: (v) => { state.values[name] = v; },
  })));
}
