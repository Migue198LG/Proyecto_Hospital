// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// State of one prescription page: the prescription read, or null when this doctor has none with that folio. xd
import type { ErrorCode, PrescriptionView } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';
import { errorCode } from '../comun/fallo.js';

export interface PrescriptionState {
  folio: string;
  prescription: PrescriptionView | null;
}

// «Not yours or not there»: the page says so instead of failing. Any other code is a real failure and is thrown again. xd
function isMissing(code: ErrorCode): boolean {
  switch (code) {
    case 'VALIDATION_ERROR':
    case 'NOT_FOUND':
    case 'APPOINTMENT_NOT_FOUND':
    case 'CONSULTATION_PRESCRIPTION_NOT_FOUND':
      return true;
    default:
      return false;
  }
}

/** Reads the prescription (the folio may be the prescription's or the appointment's). xd */
export async function loadPrescription(folio: string): Promise<PrescriptionState> {
  try {
    return { folio, prescription: await doctorApi.prescription(folio) };
  } catch (error) {
    if (!isMissing(errorCode(error))) throw error;
    return { folio, prescription: null };
  }
}
