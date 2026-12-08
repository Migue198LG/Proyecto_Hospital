// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// State of «Mis menores»: the linked minors, the unlink confirmation and the add form. xd
import type { MinorItem, PatientAppointment, PatientGender } from '../../../shared/contract.js';

export interface AddForm {
  curp: string;
  names: string;
  lastName1: string;
  lastName2: string;
  birthDate: string;
  gender: string;
  relationship: string;
}

export type FormKey = keyof AddForm;

export interface MinorsState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  minors: MinorItem[];
  /** Next pending appointment of each minor, by patient id. xd */
  next: Record<number, PatientAppointment | undefined>;
  /** The minor whose unlink is being confirmed. xd */
  confirmId: number | undefined;
  /** Name of the minor just unlinked, shown as the success notice. xd */
  doneName: string;
  sending: boolean;
  addOpen: boolean;
  addOk: string;
  form: AddForm;
  errors: Partial<Record<FormKey, string>>;
  formError: string;
  /** Failure of an unlink, shown above the list. xd */
  listError: string;
}

export const EMPTY_FORM: AddForm = { curp: '', names: '', lastName1: '', lastName2: '', birthDate: '', gender: '', relationship: '' };

export const state: MinorsState = {
  status: 'loading', error: '', minors: [], next: {}, confirmId: undefined, doneName: '', sending: false,
  addOpen: false, addOk: '', form: { ...EMPTY_FORM }, errors: {}, formError: '', listError: '',
};

export const fullName = (m: Pick<MinorItem, 'names' | 'lastName1' | 'lastName2'>): string =>
  [m.names, m.lastName1, m.lastName2].filter(Boolean).join(' ');

export const pronoun = (m: MinorItem): string => (m.gender === 'female' ? 'ella' : 'él');

const GENDERS: PatientGender[] = ['female', 'male', 'other', 'undisclosed'];
export const toGender = (value: string): PatientGender | undefined => GENDERS.find((g) => g === value);
