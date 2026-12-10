// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// The state of Mi perfil: the doctor's data read from the server, what the doctor typed in each form, each field's error and the outcome of each save (D-121; D-150). xd
import type { DoctorProfile } from '../../../../../shared/contract.js';

export type FieldKey = 'email' | 'phone' | 'current' | 'next' | 'confirm';

export interface Outcome {
  kind: 'ok' | 'error';
  text: string;
}

export interface ProfileState {
  /** The doctor's own data and schedule; null while unread or when the read failed. xd */
  profile: DoctorProfile | null;
  /** The Spanish message of the failed read (rule 13); empty when it did not fail. xd */
  problem: string;
  values: Record<FieldKey, string>;
  errors: Record<FieldKey, string>;
  contact: Outcome | null;
  password: Outcome | null;
}

export const MIN_PASSWORD = 8;

export const CONTACT_FIELDS: FieldKey[] = ['email', 'phone'];
export const PASSWORD_FIELDS: FieldKey[] = ['current', 'next', 'confirm'];

const EMPTY_FIELDS = (): Record<FieldKey, string> => ({ email: '', phone: '', current: '', next: '', confirm: '' });

export const state: ProfileState = { profile: null, problem: '', values: EMPTY_FIELDS(), errors: EMPTY_FIELDS(), contact: null, password: null };

export function setValue(key: FieldKey, value: string): void {
  state.values[key] = value;
}

/** Replaces the errors of the given fields and clears the others of the same form. xd */
export function setErrors(keys: FieldKey[], errors: Partial<Record<FieldKey, string>>): void {
  for (const key of keys) state.errors[key] = errors[key] ?? '';
}

/** Clears every field error and both outcomes before a save, so a leftover error of the other form never takes the focus. xd */
export function clearFeedback(): void {
  state.errors = EMPTY_FIELDS();
  state.contact = null;
  state.password = null;
}

/** After a password change the three password fields are emptied; the contact values stay. xd */
export function clearPasswordFields(): void {
  for (const key of PASSWORD_FIELDS) state.values[key] = '';
}
