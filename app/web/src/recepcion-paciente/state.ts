// Owner: team front-recepcion (UI-R03). Other teams change this file only through a reviewed PR.
// State of «Registrar paciente»: an adult registered by reception (D-124), with an optional portal account (D-137).
import type { PatientGender, RegisterPatientByReceptionResponse } from '../../../shared/contract.js';
import { curpError, optionalEmailError, required } from '../recepcion-comun/validate.js';

export type FieldName = 'firstName' | 'lastNamePaternal' | 'lastNameMaternal' | 'birthDate' | 'curp' | 'phone' | 'contactEmail' | 'loginEmail';

export interface PatientState {
  values: Record<FieldName, string>;
  gender: PatientGender | undefined;
  errors: Partial<Record<FieldName | 'server', string>>;
  sending: boolean;
  result: RegisterPatientByReceptionResponse | undefined;
}

const EMPTY: Record<FieldName, string> = { firstName: '', lastNamePaternal: '', lastNameMaternal: '', birthDate: '', curp: '', phone: '', contactEmail: '', loginEmail: '' };

export const state: PatientState = { values: { ...EMPTY }, gender: undefined, errors: {}, sending: false, result: undefined };

export function resetForm(): void {
  Object.assign(state, { values: { ...EMPTY }, gender: undefined, errors: {}, sending: false, result: undefined });
}

export function validate(): boolean {
  const v = state.values;
  const e: PatientState['errors'] = {
    firstName: required(v.firstName, 'Escriba el nombre.'),
    lastNamePaternal: required(v.lastNamePaternal, 'Escriba el apellido paterno.'),
    birthDate: required(v.birthDate, 'Escriba la fecha de nacimiento.'),
    curp: curpError(v.curp),
    contactEmail: optionalEmailError(v.contactEmail),
    loginEmail: optionalEmailError(v.loginEmail),
  };
  state.errors = Object.fromEntries(Object.entries(e).filter(([, m]) => m !== undefined));
  return Object.keys(state.errors).length === 0;
}
