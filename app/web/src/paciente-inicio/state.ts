// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// State of the patient's home: the appointments and cases of the account and its minors.
import type { Records } from '../paciente-comun/records.js';

export interface HomeState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  records: Records;
}

export const state: HomeState = { status: 'loading', error: '', records: { appointments: [], cases: [], replacements: [], refunds: [] } };
