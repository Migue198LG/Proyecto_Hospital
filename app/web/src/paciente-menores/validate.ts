// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Checks the form that links a minor before it is sent, with one error per field (D-67). xd
import { hospitalDay } from '../ui/format.js';
import { state, toGender } from './state.js';

const CURP = /^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/;

export function validate(): boolean {
  const f = state.form;
  const e: typeof state.errors = {};
  if (!CURP.test(f.curp.trim())) e.curp = 'Escriba la CURP completa de 18 caracteres, por ejemplo HEOM180622HDFRRT06.';
  if (!f.names.trim()) e.names = 'Escriba el nombre o los nombres del menor.';
  if (!f.lastName1.trim()) e.lastName1 = 'Escriba el primer apellido del menor.';
  if (!f.birthDate) e.birthDate = 'Escriba la fecha de nacimiento.';
  else if (f.birthDate > hospitalDay()) e.birthDate = 'La fecha de nacimiento no puede ser posterior a hoy.';
  if (!toGender(f.gender)) e.gender = 'Elija el género.';
  if (!f.relationship) e.relationship = 'Elija el parentesco.';
  state.errors = e;
  return Object.keys(e).length === 0;
}
