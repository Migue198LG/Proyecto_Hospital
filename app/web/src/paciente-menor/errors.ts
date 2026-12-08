// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// What each failure shows: the exact ErrorCode of the API decides it, and the text is always the API's Spanish message. xd
import type { ErrorCode } from '../../../shared/contract.js';
import { ApiClientError } from '../api.js';
import { errorText } from '../ui/controls.js';

export const codeOf = (error: unknown): ErrorCode => (error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR');

// ended: the link is gone (D-133), so nothing of the record is shown any more. xd
// reload: the record changed under the page (turned 18, allergy withdrawn or written by the doctor); read it again. xd
// field: the open form keeps its data and shows the message next to the field. xd
export type WriteFailure = { kind: 'ended' } | { kind: 'reload'; text: string } | { kind: 'field'; text: string };

export function writeFailure(error: unknown): WriteFailure {
  switch (codeOf(error)) {
    case 'PATIENT_ACCESS_DENIED':
      return { kind: 'ended' };
    case 'HEALTH_REPORT_NOT_ALLOWED':
    case 'ALLERGY_NOT_FOUND':
    case 'ALLERGY_NOT_WITHDRAWABLE':
      return { kind: 'reload', text: errorText(error) };
    default:
      // VALIDATION_ERROR, HEALTH_RECORD_BUSY, DB_UNAVAILABLE, INTERNAL_ERROR and any other code keep the form open with the API message. xd
      return { kind: 'field', text: errorText(error) };
  }
}

/** A read that fails with PATIENT_ACCESS_DENIED means the person is not linked to this account (D-133). xd */
export const accessEnded = (error: unknown): boolean => codeOf(error) === 'PATIENT_ACCESS_DENIED';
