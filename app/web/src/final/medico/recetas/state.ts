// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// State of the list of prescriptions: one page of everything the doctor issued, newest first, and the search text (D-122; D-142). xd
import type { DoctorPrescriptionListItem, LogPage } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';

export interface ListState {
  result: LogPage<DoctorPrescriptionListItem> | undefined;
  query: string;
  page: number;
}

export const state: ListState = { result: undefined, query: '', page: 1 };

// Only the newest request may change the list: an older answer that arrives late is dropped. xd
let latest = 0;

/** Reads the current page for the current search; false when a newer request replaced this one. xd */
export async function loadPage(): Promise<boolean> {
  const mine = ++latest;
  try {
    const result = await doctorApi.prescriptionList(state.query, state.page);
    if (mine !== latest) return false;
    state.result = result;
    return true;
  } catch (error) {
    if (mine !== latest) return false;
    throw error;
  }
}

export function setQuery(text: string): void {
  state.query = text.trim();
  state.page = 1;
}

export function setPage(page: number): void {
  state.page = page;
}
