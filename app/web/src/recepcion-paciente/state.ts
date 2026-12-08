// Owner: team front-recepcion (UI-R03). Other teams change this file only through a reviewed PR.
// State of «Registrar paciente»: an adult registered by reception (D-124), with an optional portal account (D-137).
import type { PatientGender, RegisterPatientByReceptionResponse } from '../../../shared/contract.js';
import { hospitalDay } from '../ui/format.js';
import { curpError, optionalEmailError, optionalPhoneError, required, yearsOld } from '../ui/validate.js';

export type FieldName = 'firstName' | 'lastNamePaternal' | 'lastNameMaternal' | 'birthDate' | 'curp' | 'phone' | 'contactEmail' | 'loginEmail';

export interface PatientState {
  values: Record<FieldName, string>;
  gender: PatientGender | undefined;
  errors: Partial<Record<FieldName | 'server', string>>;
  sending: boolean;
  // D-145: what is known after a registration that got no answer; '' when nothing is pending xd
  unknown: string;
  result: RegisterPatientByReceptionResponse | undefined;
}

const EMPTY: Record<FieldName, string> = { firstName: '', lastNamePaternal: '', lastNameMaternal: '', birthDate: '', curp: '', phone: '', contactEmail: '', loginEmail: '' };

export const state: PatientState = { values: { ...EMPTY }, gender: undefined, errors: {}, sending: false, result: undefined, unknown: '' };

export function resetForm(): void {
  Object.assign(state, { values: { ...EMPTY }, gender: undefined, errors: {}, sending: false, result: undefined, unknown: '' });
}

export function validate(): boolean {
  const v = state.values;
  const e: PatientState['errors'] = {
    firstName: required(v.firstName, 'Escriba el nombre.'),
    lastNamePaternal: required(v.lastNamePaternal, 'Escriba el apellido paterno.'),
    // D-124: reception registers adults here; a minor is linked by the guardian (D-67) xd
    birthDate: !v.birthDate ? 'Escriba la fecha de nacimiento.' : v.birthDate > hospitalDay() ? 'La fecha de nacimiento no puede ser futura.'
      : yearsOld(v.birthDate, hospitalDay()) < 18 ? 'Aquí se registra a mayores de 18 años; un menor se vincula desde la cuenta de su tutor.' : undefined,
    curp: curpError(v.curp),
    phone: optionalPhoneError(v.phone),
    contactEmail: optionalEmailError(v.contactEmail),
    loginEmail: optionalEmailError(v.loginEmail),
  };
  state.errors = Object.fromEntries(Object.entries(e).filter(([, m]) => m !== undefined));
  return Object.keys(state.errors).length === 0;
}
