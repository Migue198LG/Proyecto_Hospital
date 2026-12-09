// Owner: team front-recepcion (UI-R03). Other teams change this file only through a reviewed PR.
// The registration fields of an adult patient; the portal account e-mail is optional.
import type { PatientGender } from '../../../../shared/contract.js';
import { field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { state, type FieldName } from '../state.js';

// Fields grid of 240 px columns; becomes FIELD_GRID from ui/ when it exists xd
const FIELD_GRID = 'grid grid-cols-[repeat(auto-fit,minmax(min(240px,100%),1fr))] gap-x-6 gap-y-4.5';

const FIELDS: [FieldName, string, string?, string?][] = [
  ['firstName', 'Nombre(s) (obligatorio)'],
  ['lastNamePaternal', 'Apellido paterno (obligatorio)'],
  ['lastNameMaternal', 'Apellido materno'],
  ['birthDate', 'Fecha de nacimiento (obligatorio)', 'date', 'Debe ser mayor de edad.'],
  ['curp', 'CURP (obligatorio)', 'text', '18 caracteres.'],
  ['phone', 'Teléfono', 'tel', 'Opcional.'],
  ['contactEmail', 'Correo de contacto', 'email', 'Opcional.'],
];

const GENDERS: [PatientGender, string][] = [['female', 'Femenino'], ['male', 'Masculino'], ['other', 'Otro'], ['undisclosed', 'Prefiere no decirlo']];

export function patientForm(onChange: () => void): HTMLElement[] {
  const input = (name: FieldName, label: string, type?: string, hint?: string) =>
    field({ id: name, label, type, hint, value: state.values[name], error: state.errors[name], onInput: (v) => { state.values[name] = v; } });
  return [
    el('div', { class: FIELD_GRID }, FIELDS.map(([n, l, t, h]) => input(n, l, t, h))),
    el('div', { class: 'max-w-md' }, [radios<PatientGender>({ name: 'gender', legend: 'Género (opcional)', options: GENDERS, selected: state.gender, onSelect: (v) => { state.gender = v; onChange(); } })]),
    el('div', { class: 'max-w-md' }, [input('loginEmail', 'Correo para la cuenta en línea', 'email',
      'Opcional. Si lo escribe, el paciente tendrá cuenta en el portal con una contraseña temporal; el correo no debe usarlo otra cuenta.')]),
  ];
}
