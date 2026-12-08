// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Reads built on the doctor's API: a small request pool and the consultation or null. xd
import type { ConsultationDetail } from '../../../../../shared/contract.js';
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
