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

/**
 * Checks the text as the server does (a patient number, or the full name of 3 to 200 characters, which the server matches whole, ignoring
 * accents and case) and keeps the filter; false with an error. A name needs at least the first name and a surname. xd
 */
export function prepareSearch(): boolean {
  const text = state.text.trim();
  if (state.by === 'number') {
    const ok = /^\d{1,9}$/.test(text) && Number(text) >= 1;
    state.error = ok ? undefined : 'Escriba el número de paciente, solo dígitos.';
    if (ok) state.filter = { patientId: Number(text) };
  } else {
    const name = text.replace(/\s+/g, ' ');
    const ok = name.length >= 3 && name.length <= 200 && name.includes(' ');
    state.error = ok ? undefined : 'Escriba el nombre completo del paciente, con sus apellidos.';
    if (ok) state.filter = { name };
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
