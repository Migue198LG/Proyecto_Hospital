// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// State of «Registrar personal»: the kind, the form values and errors, and the answer shown once (D-136).
import type { Specialty, StaffKind } from '../../../shared/contract.js';
import { curpError, optionalEmailError, required, optionalPhoneError } from '../ui/validate.js';

export type FieldName = 'firstName' | 'lastNamePaternal' | 'lastNameMaternal' | 'curp' | 'employeeNumber' | 'hireDate' | 'contactEmail' | 'phone' | 'license';

export interface Result {
  fullName: string;
  identifier: string | null;
  password: string | null;
}

export interface AltaState {
  kind: StaffKind | undefined;
  values: Record<FieldName, string>;
  specialtyId: number | undefined;
  attendsMinors: boolean;
  laboratory: 'general' | 'specialty' | undefined;
  specialties: Specialty[];
  errors: Partial<Record<FieldName | 'kind' | 'specialty' | 'laboratory' | 'server', string>>;
  sending: boolean;
  // D-145: what is known after a registration that got no answer; '' when nothing is pending xd
  unknown: string;
  result: Result | undefined;
}

const EMPTY: Record<FieldName, string> = { firstName: '', lastNamePaternal: '', lastNameMaternal: '', curp: '', employeeNumber: '', hireDate: '', contactEmail: '', phone: '', license: '' };

export const state: AltaState = {
  kind: undefined, values: { ...EMPTY }, specialtyId: undefined, attendsMinors: false, laboratory: undefined, specialties: [], errors: {}, sending: false, result: undefined, unknown: '',
};

export function resetForm(): void {
  Object.assign(state, { values: { ...EMPTY }, specialtyId: undefined, attendsMinors: false, laboratory: undefined, errors: {}, sending: false, result: undefined, unknown: '' });
}

export function validate(): boolean {
  const v = state.values;
  const e: AltaState['errors'] = {
    kind: state.kind ? undefined : 'Elija el tipo de personal.',
    firstName: required(v.firstName, 'Escriba el nombre.'),
    lastNamePaternal: required(v.lastNamePaternal, 'Escriba el apellido paterno.'),
    curp: curpError(v.curp),
    employeeNumber: required(v.employeeNumber, 'Escriba el número de empleado.'),
    hireDate: required(v.hireDate, 'Escriba la fecha de ingreso.'),
    contactEmail: optionalEmailError(v.contactEmail),
    phone: optionalPhoneError(v.phone),
  };
  if (state.kind === 'doctor') {
    e.license = /^\d{7,8}$/.test(v.license.trim()) ? undefined : 'Escriba la cédula: 7 u 8 dígitos.';
    e.specialty = state.specialtyId === undefined ? 'Elija la especialidad.' : undefined;
  }
  if (state.kind === 'technician') {
    e.laboratory = state.laboratory ? undefined : 'Elija el laboratorio.';
    e.specialty = state.laboratory === 'specialty' && state.specialtyId === undefined ? 'Elija la especialidad del laboratorio.' : undefined;
  }
  state.errors = Object.fromEntries(Object.entries(e).filter(([, m]) => m !== undefined));
  return Object.keys(state.errors).length === 0;
}
