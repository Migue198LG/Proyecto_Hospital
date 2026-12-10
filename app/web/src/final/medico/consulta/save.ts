// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The server-side autosave with the optimistic revision check: a failed or stale save stays visible and blocks the closure (D-30; RN-45). xd
import type { ErrorCode } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { toSaveRequest } from './draft.js';
import { state, type Page } from './state.js';

const AUTOSAVE_MS = 1500;
// The consultation is no longer open to edit: the page reads again and says why. xd
const CLOSED_CODES: readonly ErrorCode[] = ['CONSULTATION_NOT_IN_PROGRESS', 'CONSULTATION_WINDOW_CLOSED', 'CONSULTATION_WRONG_STATUS'];

/** Waits a moment after the last change, then saves; each change restarts the wait. xd */
export function schedule(page: Page): void {
  clearTimeout(state.timer);
  state.timer = window.setTimeout(() => void save(page), AUTOSAVE_MS);
}

function fail(error: unknown): void {
  const code = errorCode(error);
  if (code === 'CONSULTATION_STALE_REVISION') state.problem = 'conflict';
  else if (code === 'OUTSIDE_HOSPITAL_NETWORK') state.problem = 'off_network';
  else {
    state.problem = 'failed';
    state.problemText = errorText(error);
  }
}

/** Saves the draft with the revision the server gave; a stale revision answers 409 and nothing is written. xd */
export async function save(page: Page): Promise<void> {
  const draft = state.draft;
  if (!state.appt || !draft || state.saving || state.problem === 'conflict') return;
  const body = toSaveRequest(draft, state.revision);
  if (!body) {
    state.problem = 'bad_number';
    state.bar?.update();
    return;
  }
  const sent = JSON.stringify(draft);
  state.saving = true;
  state.problem = 'none';
  state.problemText = '';
  state.bar?.update();
  try {
    const saved = await doctorApi.saveConsultation(state.folio, body);
    // The consultation was closed or declared incomplete meanwhile: there is no form to mark as changed. xd
    if (!state.draft) return;
    state.revision = saved.revision;
    state.savedAt = saved.savedAt;
    state.dirty = JSON.stringify(state.draft) !== sent;
    if (state.dirty) schedule(page);
  } catch (error) {
    state.saving = false;
    if (CLOSED_CODES.includes(errorCode(error))) return page.reloadWith(error);
    fail(error);
  } finally {
    state.saving = false;
  }
  state.bar?.update();
}
