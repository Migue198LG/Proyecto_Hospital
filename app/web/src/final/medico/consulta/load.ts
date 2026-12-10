// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Reads the appointment, its consultation and, while it is in progress, the patient's record from the server into the page state. xd
import type { ConsultationDetail, ErrorCode } from '../../../../../shared/contract.js';
import { findAppointment, forgetDays, type Appt } from '../comun/citas.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { consultationOrNull, patientFileOrNull } from '../comun/lecturas.js';
import { STATUS_PAID } from '../comun/reglas.js';
import { draftOf } from './draft.js';
import { leaveForm, state, type Notice } from './state.js';

const STATUS_ATTENDED = 6;
const STATUS_INCOMPLETE = 8;
const NOT_FOUND_CODES: readonly ErrorCode[] = ['APPOINTMENT_NOT_FOUND', 'VALIDATION_ERROR', 'NOT_FOUND'];

const apptState = (c: ConsultationDetail): Appt['state'] => {
  if (c.state === 'issued') return 'closed';
  if (c.state === 'incomplete') return 'incomplete';
  return c.toClose ? 'to_close' : 'in_progress';
};

/** What the screen needs of an appointment when the folio is older than the loaded window: taken from the consultation itself. xd */
function apptFromDetail(c: ConsultationDetail): Appt {
  const status = c.state === 'issued' ? STATUS_ATTENDED : c.state === 'incomplete' ? STATUS_INCOMPLETE : STATUS_PAID;
  return {
    folio: c.folio, patient: c.patient, isMinor: c.ageYears < 18, start: c.startAt, end: c.endAt, localDate: '', room: c.room,
    status, statusText: '', free: false, arrivedAt: c.arrivedAt, state: apptState(c),
  };
}

/** Keeps the form only while the consultation is in progress. xd */
function adoptDetail(c: ConsultationDetail): void {
  if (c.state !== 'in_progress') return leaveForm();
  state.draft = draftOf(c);
  state.revision = c.revision;
  state.savedAt = c.lastSavedAt;
  state.lost = [];
  state.dirty = false;
  state.problem = 'none';
}

async function readFresh(): Promise<ConsultationDetail | null> {
  forgetDays();
  state.appt = await findAppointment(state.folio, state.dayHint);
  return consultationOrNull(state.folio);
}

/** The record is read only while the consultation is in progress. Only «not open» and «not found» mean no record; any other failure shows its Spanish message and never blocks writing the consultation. xd */
async function loadRecord(): Promise<void> {
  state.file = null;
  state.fileProblem = '';
  if (state.detail?.state !== 'in_progress') return;
  try {
    state.file = await patientFileOrNull(state.folio);
  } catch (error) {
    state.fileProblem = errorText(error);
  }
}

/** Reads again; a closed 24-hour window is applied by the server on the first read, so the second read shows the result. xd */
export async function load(): Promise<Notice | undefined> {
  let notice: Notice | undefined;
  try {
    state.detail = await readFresh();
  } catch (error) {
    // Another doctor's folio, or one that does not exist, is «not found», never a page error. xd
    if (NOT_FOUND_CODES.includes(errorCode(error))) {
      state.detail = null;
      leaveForm();
      return undefined;
    }
    if (errorCode(error) !== 'CONSULTATION_WINDOW_CLOSED') throw error;
    notice = { kind: 'alert', text: errorText(error) };
    state.detail = await readFresh();
  }
  if (!state.appt && state.detail) state.appt = apptFromDetail(state.detail);
  if (state.detail) adoptDetail(state.detail);
  else leaveForm();
  await loadRecord();
  return notice;
}
