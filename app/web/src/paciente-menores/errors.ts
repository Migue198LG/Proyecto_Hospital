// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Where each link error shows: the exact ErrorCode of the API decides the field and the Spanish text (D-67). xd
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';
import type { FormKey } from './state.js';

export interface LinkProblem {
  field: FormKey | undefined;
  text: string;
}

export function linkProblem(code: ErrorCode, apiMessage: string): LinkProblem {
  switch (code) {
    case 'MINOR_ADULT':
      return { field: 'curp', text: 'Esta persona es mayor de edad. Solo puede vincular a menores de 18 años.' };
    case 'MINOR_OTHER_GUARDIAN':
      return { field: 'curp', text: 'Este menor ya está vinculado a otro tutor. Para cambiarlo, el tutor actual debe desvincularlo primero.' };
    case 'MINOR_ALREADY_LINKED':
      return { field: 'curp', text: 'Este menor ya está vinculado a su cuenta.' };
    case 'MINOR_NOT_LINKABLE':
      return { field: 'curp', text: apiMessage };
    case 'MINOR_BIRTH_MISMATCH':
      return { field: 'birthDate', text: 'La fecha de nacimiento no coincide con la registrada para esta CURP. Revísela.' };
    default:
      // Any other code (MINOR_INVALID, MINOR_LINK_RACE, network, 5xx) keeps the message the API or the client already wrote. xd
      return { field: undefined, text: apiMessage };
  }
}

export const errorCode = (error: unknown): ErrorCode => (error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR');
