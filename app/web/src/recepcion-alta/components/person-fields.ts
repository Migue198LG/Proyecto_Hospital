// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// The fields every staff member has: name, CURP, employee number, hire date and contact.
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { state, type FieldName } from '../state.js';

// Fields grid of 240 px columns; becomes FIELD_GRID from ui/ when it exists xd
const FIELD_GRID = 'grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5';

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
