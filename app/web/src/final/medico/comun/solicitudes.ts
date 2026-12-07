// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Per-page cache of the doctor's cancellation requests (SPEC-014; D-122). xd
import type { DoctorCancellationRequestItem } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';

let list: DoctorCancellationRequestItem[] = [];

/** Loads every request of this doctor (GET /api/staff/doctor/cancellation-requests). xd */
export async function loadRequests(): Promise<void> {
  list = await doctorApi.cancellationRequests();
}

/** Every request of this doctor, newest first, as the server orders them; empty before loadRequests. xd */
export const requests = (): DoctorCancellationRequestItem[] => list;

/** The newest request of an appointment. xd */
export const requestOf = (folio: string): DoctorCancellationRequestItem | undefined => list.find((r) => r.folio === folio);
