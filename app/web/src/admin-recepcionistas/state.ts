// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// State of «Recepcionistas»: the accounts, a state change with its reason, and the creation of a receptionist (D-47; D-71; D-150).
import type { ReceptionistAccountItem } from '../../../shared/contract.js';
import { curpError, optionalEmailError, required, optionalPhoneError } from '../ui/validate.js';

export type FieldName = 'firstName' | 'lastNamePaternal' | 'lastNameMaternal' | 'curp' | 'employeeNumber' | 'hireDate' | 'contactEmail' | 'phone';

export interface Change {
  account: ReceptionistAccountItem;
  reason: string;
  error: string | undefined;
  sending: boolean;
}

export interface Created {
  fullName: string;
  identifier: string;
  password: string;
}

export interface AccountsState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  accounts: ReceptionistAccountItem[];
  change: Change | undefined;
  done: string;
  creating: boolean;
  values: Record<FieldName, string>;
  errors: Partial<Record<FieldName | 'server', string>>;
  sending: boolean;
  created: Created | undefined;
  // D-145: what the reload found after a write that got no answer; '' when there is nothing to say xd
  unknown: string;
}

const EMPTY: Record<FieldName, string> = { firstName: '', lastNamePaternal: '', lastNameMaternal: '', curp: '', employeeNumber: '', hireDate: '', contactEmail: '', phone: '' };

export const state: AccountsState = {
  status: 'loading', error: '', accounts: [], change: undefined, done: '', creating: false, values: { ...EMPTY }, errors: {}, sending: false, created: undefined, unknown: '',
};

export function openForm(): void {
  Object.assign(state, { creating: true, values: { ...EMPTY }, errors: {}, sending: false, created: undefined, done: '', change: undefined, unknown: '' });
}

export function validate(): boolean {
  const v = state.values;
  const e: AccountsState['errors'] = {
    firstName: required(v.firstName, 'Escriba el nombre.'),
    lastNamePaternal: required(v.lastNamePaternal, 'Escriba el apellido paterno.'),
    curp: curpError(v.curp),
    employeeNumber: required(v.employeeNumber, 'Escriba el número de empleado.'),
    hireDate: required(v.hireDate, 'Escriba la fecha de ingreso.'),
    contactEmail: optionalEmailError(v.contactEmail),
    phone: optionalPhoneError(v.phone),
  };
  state.errors = Object.fromEntries(Object.entries(e).filter(([, m]) => m !== undefined));
  return Object.keys(state.errors).length === 0;
}
