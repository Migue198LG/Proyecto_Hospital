// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Reads built on the doctor's API: a small request pool, the consultation or null, and several prescriptions at once. xd
import type { ConsultationDetail, PrescriptionView } from '../../../../../shared/contract.js';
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

/**
 * The prescriptions of several appointments, six requests at a time. One the server does not find (CONSULTATION_PRESCRIPTION_NOT_FOUND) is
 * left out, so it does not hide the others; any other failure rejects. xd
 */
export async function loadPrescriptions(folios: string[]): Promise<PrescriptionView[]> {
  const out: PrescriptionView[] = [];
  await pool(folios, 6, async (folio) => {
    try {
      out.push(await doctorApi.prescription(folio));
    } catch (error) {
      if (!isCode(error, 'CONSULTATION_PRESCRIPTION_NOT_FOUND')) throw error;
    }
  });
  return out;
}
