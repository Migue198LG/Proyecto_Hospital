// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Reads built on the doctor's API: a small request pool, the consultation or null, and the patient's record or null. xd
import type { ConsultationDetail, DoctorPatientFile, PatientServiceResult } from '../../../../../shared/contract.js';
import { ApiClientError } from '../../../api.js';
import { doctorApi } from '../../../api-medico.js';

/** Runs `work` over the items with at most `limit` calls in flight, so a 30-day window does not open 30 requests at once. xd */
export async function pool<T>(items: T[], limit: number, work: (item: T) => Promise<void>): Promise<void> {
  let next = 0;
  const lane = async (): Promise<void> => {
    while (next < items.length) await work(items[next++]);
  };
  await Promise.all(Array.from({ length: Math.min(limit, items.length) }, lane));
}

const isCode = (error: unknown, code: string): boolean => error instanceof ApiClientError && error.code === code;

/** The consultation of an appointment, or null when it was not started (CONSULTATION_NOT_IN_PROGRESS); other failures reject. xd */
export async function consultationOrNull(folio: string): Promise<ConsultationDetail | null> {
  try {
    return await doctorApi.consultation(folio);
  } catch (error) {
    if (isCode(error, 'CONSULTATION_NOT_IN_PROGRESS')) return null;
    throw error;
  }
}

/** The patient's record, or null when this doctor may not open it now (outside the window of UI-D03, or not their appointment); other failures reject. xd */
export async function patientFileOrNull(folio: string): Promise<DoctorPatientFile | null> {
  try {
    return await doctorApi.patientFile(folio);
  } catch (error) {
    if (isCode(error, 'RECORD_NOT_OPEN') || isCode(error, 'RECORD_APPOINTMENT_NOT_FOUND')) return null;
    throw error;
  }
}

/** What «Ver otros» of the record reads: the consultations and results of one day (YYYY-MM-DD), same window and same failures as the record. xd */
export const patientFileOnDay = (folio: string, day: string): Promise<DoctorPatientFile> => doctorApi.patientFile(folio, day);

/** The text of one service result for «Ver resultado». xd */
export const serviceResultOf = (patientId: number, requestId: number): Promise<PatientServiceResult> => doctorApi.serviceResult(patientId, requestId);
