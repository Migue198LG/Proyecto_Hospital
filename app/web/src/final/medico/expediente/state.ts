// Owner: team front-medico (UI-D03). Other teams change this file only through a reviewed PR. xd
// State of the record page: the appointment, the consultation when it is in progress, and a notice when the window just ended. xd
import type { ConsultationDetail, DoctorPatientFile } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';
import { findAppointment, forgetDays, type Appt } from '../comun/citas.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { patientFileOrNull } from '../comun/lecturas.js';
import { recordOpen, started } from '../comun/reglas.js';

export interface RecordState {
  folio: string;
  appointment: Appt | undefined;
  detail: ConsultationDetail | null;
  /** The patient's record from the server; null when it is not open for this appointment. xd */
  file: DoctorPatientFile | null;
  /** The Spanish message of a failed record read other than «not open»; empty when there was none (rule 13). xd */
  problem: string;
  /** Shown above the page when the 24-hour window ended while the page opened. xd */
  notice: string;
}

/** Reads the appointment, the patient's record while it is open and, when started, its consultation. xd */
export async function loadRecord(folio: string, day: string): Promise<RecordState> {
  const state: RecordState = { folio, appointment: await findAppointment(folio, day), detail: null, file: null, problem: '', notice: '' };
  if (state.appointment && recordOpen(state.appointment)) {
    try {
      state.file = await patientFileOrNull(folio);
    } catch (error) {
      state.problem = errorText(error);
    }
  }
  if (!state.appointment || !started(state.appointment)) return state;
  try {
    state.detail = await doctorApi.consultation(folio);
  } catch (error) {
    // The window ended: the server has just left the consultation incomplete, so the record closes; the appointment is read again. xd
    if (errorCode(error) !== 'CONSULTATION_WINDOW_CLOSED') throw error;
    state.notice = errorText(error);
    // The record was read before the window closed; it closes with it (D-24; UI-D03). xd
    state.file = null;
    state.problem = '';
    forgetDays();
    state.appointment = await findAppointment(folio, day);
  }
  return state;
}
