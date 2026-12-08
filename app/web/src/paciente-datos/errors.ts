// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// What each failed write shows: the exact codes a form answers by field, the API message in a notice for anything else. xd
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';
import { errorText } from '../ui/controls.js';

// api.ts turns network failures into INTERNAL_ERROR and already sends an expired session (SESSION_INVALID) back to the sign-in page. xd
export const codeOf = (error: unknown): ErrorCode => (error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR');

/** field undefined: the text goes to the notice of the section. xd */
export interface Failure<F extends string> {
  field: F | undefined;
  text: string;
}

const notice = (error: unknown): Failure<never> => ({ field: undefined, text: errorText(error) });

export function emailFailure(error: unknown): Failure<'email' | 'password'> {
  switch (codeOf(error)) {
    case 'CURRENT_PASSWORD_WRONG': return { field: 'password', text: 'La contraseña actual no es correcta.' };
    case 'EMAIL_TAKEN': return { field: 'email', text: 'Ya existe una cuenta con este correo. Escriba otro.' };
    case 'VALIDATION_ERROR': return { field: 'email', text: 'Escriba un correo completo, por ejemplo nombre@correo.com.' };
    default: return notice(error);
  }
}

export function passwordFailure(error: unknown): Failure<'current' | 'next'> {
  switch (codeOf(error)) {
    case 'CURRENT_PASSWORD_WRONG': return { field: 'current', text: 'La contraseña actual no es correcta.' };
    case 'VALIDATION_ERROR': return { field: 'next', text: 'La nueva contraseña debe tener al menos 8 caracteres y ser distinta de la actual.' };
    default: return notice(error);
  }
}

// A write with one input (phone, gender, a measure, an allergy, a reason): only VALIDATION_ERROR belongs to that input. xd
export function inputFailure(error: unknown, invalid: string): Failure<'input'> {
  return codeOf(error) === 'VALIDATION_ERROR' ? { field: 'input', text: invalid } : notice(error);
}

// The allergy is no longer there or can no longer be withdrawn (a doctor's, or withdrawn in another tab): the list is read again. xd
export function allergyGone(error: unknown): boolean {
  switch (codeOf(error)) {
    case 'ALLERGY_NOT_FOUND':
    case 'ALLERGY_NOT_WITHDRAWABLE':
      return true;
    default:
      return false;
  }
}
