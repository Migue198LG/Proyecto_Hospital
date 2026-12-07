// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// State of «Expedientes»: the patient number and the record read (D-35; D-42; D-120). Read-only: no action edits anything.
import type { PatientRecord } from '../../../shared/contract.js';

export interface RecordState {
  patientId: string;
  error: string | undefined;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  loadError: string;
  record: PatientRecord | undefined;
}

export const state: RecordState = { patientId: '', error: undefined, status: 'idle', loadError: '', record: undefined };
