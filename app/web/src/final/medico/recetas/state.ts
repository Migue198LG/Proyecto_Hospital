// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// State of the list of prescriptions: the doctor's issued prescriptions, newest first, and the search text. xd
import type { PrescriptionView } from '../../../../../shared/contract.js';
import { PAST_DAYS } from '../comun/constantes.js';
import { appointments, loadDays } from '../comun/citas.js';
import { dayRange, todayKey } from '../comun/fechas.js';
import { loadPrescriptions } from '../comun/lecturas.js';

export interface ListState {
  all: PrescriptionView[];
  query: string;
}

export const state: ListState = { all: [], query: '' };

/**
 * The API has no list of the doctor's prescriptions: the closed consultations of today and the previous PAST_DAYS days are read, and each
 * prescription is asked by its appointment folio. xd
 */
export async function loadAll(): Promise<void> {
  const today = todayKey();
  await loadDays([today, ...dayRange(today, -PAST_DAYS)]);
  const closed = appointments().filter((a) => a.state === 'closed');
  state.all = (await loadPrescriptions(closed.map((a) => a.folio))).sort((a, b) => b.issuedAt.localeCompare(a.issuedAt));
}

export function setQuery(text: string): void {
  state.query = text.trim().toLowerCase();
}

/** The prescriptions whose folio, appointment folio or patient contains the search text. xd */
export function visible(): PrescriptionView[] {
  const q = state.query;
  if (!q) return state.all;
  return state.all.filter(
    (r) => r.prescriptionFolio.toLowerCase().includes(q) || r.appointmentFolio.toLowerCase().includes(q) || r.patient.toLowerCase().includes(q),
  );
}
