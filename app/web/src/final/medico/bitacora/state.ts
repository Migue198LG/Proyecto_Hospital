// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// State of the Bitácora de citas: how the patient is searched, the text, the page and the result of the last search. xd
import type { DoctorPatientLogItem, LogPage } from '../../../../../shared/contract.js';
import { doctorApi, type PatientLogFilter } from '../../../api-medico.js';

export type SearchBy = 'name' | 'number';

export interface LogState {
  by: SearchBy;
  text: string;
  error: string | undefined;
  /** The filter of the search on screen; undefined before the first search. xd */
  filter: PatientLogFilter | undefined;
  page: number;
  result: LogPage<DoctorPatientLogItem> | undefined;
}

export const state: LogState = { by: 'name', text: '', error: undefined, filter: undefined, page: 1, result: undefined };

/** Checks the text as the server does (a name of 3 to 200 characters, or a patient number) and keeps the filter; false with an error. xd */
export function prepareSearch(): boolean {
  const text = state.text.trim();
  if (state.by === 'number') {
    const ok = /^\d{1,9}$/.test(text) && Number(text) >= 1;
    state.error = ok ? undefined : 'Escriba el número de paciente, solo dígitos.';
    if (ok) state.filter = { patientId: Number(text) };
  } else {
    const ok = text.length >= 3 && text.length <= 200;
    state.error = ok ? undefined : 'Escriba al menos 3 letras del nombre del paciente.';
    if (ok) state.filter = { name: text };
  }
  if (state.error) return false;
  state.page = 1;
  return true;
}

// Only the newest request may change the result: an older answer that arrives late is dropped. xd
let latest = 0;

/** Reads the current page of the current filter; false when a newer request replaced this one. xd */
export async function loadPage(): Promise<boolean> {
  const filter = state.filter;
  if (!filter) return false;
  const mine = ++latest;
  try {
    const result = await doctorApi.patientLog(filter, state.page);
    if (mine !== latest) return false;
    state.result = result;
    return true;
  } catch (error) {
    if (mine !== latest) return false;
    throw error;
  }
}
