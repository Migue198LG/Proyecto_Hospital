// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Per-page cache of the doctor's day lists: each day is asked once, then the page reads appointments synchronously. xd
import type { DoctorConsultationItem } from '../../../../../shared/contract.js';
import { ApiClientError } from '../../../api.js';
import { doctorApi } from '../../../api-medico.js';
import { AHEAD_DAYS, PAST_DAYS } from './constantes.js';
import { dayRange, isDayKey, todayKey } from './fechas.js';
import { pool } from './lecturas.js';

/** One appointment of the doctor as the day list gives it (vw_consultas_doctor). xd */
export interface Appt {
  folio: string;
  patient: string;
  isMinor: boolean;
  start: string;
  end: string;
  localDate: string;
  room: string | null;
  status: number;
  statusText: string;
  free: boolean;
  arrivedAt: string | null;
  state: DoctorConsultationItem['consultationState'];
}

const toAppt = (x: DoctorConsultationItem): Appt => ({
  folio: x.folio, patient: x.patient, isMinor: x.isMinor, start: x.startAt, end: x.endAt, localDate: x.localDate, room: x.room,
  status: Number(x.statusCode), statusText: x.status, free: x.isFree, arrivedAt: x.arrivedAt, state: x.consultationState,
});

const days = new Map<string, Appt[]>();
const byFolio = new Map<string, Appt>();

/** Loads the given days once each (GET /api/staff/doctor/consultations?date=); a day already loaded is not asked again. xd */
export async function loadDays(keys: string[]): Promise<void> {
  const missing = [...new Set(keys)].filter((k) => !days.has(k));
  await pool(missing, 6, async (key) => {
    const list = (await doctorApi.consultations(key)).map(toAppt);
    days.set(key, list);
    // Today's list carries yesterday's «Por cerrar» rows too: the folio index keeps one row per appointment. xd
    for (const a of list) byFolio.set(a.folio, a);
  });
}

/** Forgets the loaded days, after a change made on the page (start, close, request). xd */
export function forgetDays(): void {
  days.clear();
  byFolio.clear();
}

/** Every loaded appointment once, by start and then folio. xd */
export const appointments = (): Appt[] =>
  [...byFolio.values()].sort((a, b) => a.start.localeCompare(b.start) || a.folio.localeCompare(b.folio));

export const appointment = (folio: string): Appt | undefined => byFolio.get(folio);

/** Appointments of one loaded day by their own local date (yesterday's carried-over «Por cerrar» rows are not today's). xd */
export const appointmentsOn = (key: string): Appt[] => appointments().filter((a) => a.localDate === key);

/**
 * Finds an appointment of this doctor by folio: first in the day named by the link (`dayHint`), then in the whole window the pages read
 * (PAST_DAYS back to AHEAD_DAYS ahead). Undefined when it is not there. xd
 */
export async function findAppointment(folio: string, dayHint: string): Promise<Appt | undefined> {
  if (isDayKey(dayHint)) {
    try {
      await loadDays([dayHint]);
    } catch (error) {
      // A day the server refuses (such as 2026-13-45 typed in the link) is only a hint: the whole window is read instead. xd
      if (!(error instanceof ApiClientError && error.code === 'VALIDATION_ERROR')) throw error;
    }
  }
  const found = byFolio.get(folio);
  if (found) return found;
  const today = todayKey();
  await loadDays([today, ...dayRange(today, AHEAD_DAYS), ...dayRange(today, -PAST_DAYS)]);
  return byFolio.get(folio);
}
