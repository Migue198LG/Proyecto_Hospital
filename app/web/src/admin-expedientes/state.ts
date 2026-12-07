// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// State of «Expedientes»: the patient number searched and the record read (read-only; D-35; D-42).
import type { PatientRecord } from '../../../shared/contract.js';

export interface RecordState {
  patientId: string;
  patientError: string | undefined;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  error: string;
  record: PatientRecord | undefined;
}

export const state: RecordState = { patientId: '', patientError: undefined, status: 'idle', error: '', record: undefined };
