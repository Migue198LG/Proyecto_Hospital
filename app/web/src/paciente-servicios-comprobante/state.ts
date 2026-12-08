// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// State of the service purchase receipt: the lines of one folio and who they belong to.
import type { PatientServiceItem, SessionPatient } from '../../../shared/contract.js';

const params = new URLSearchParams(location.search);
export const folio = params.get('folio') ?? '';
export const fresh = params.get('nueva') === '1';

export interface ReceiptState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  person: SessionPatient | undefined;
  lines: PatientServiceItem[];
}

export const state: ReceiptState = { status: 'loading', error: '', person: undefined, lines: [] };
