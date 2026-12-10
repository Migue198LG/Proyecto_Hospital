// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The server-side autosave with the optimistic revision check: a failed or stale save stays visible and blocks the closure (D-30; RN-45). xd
import type { ErrorCode } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';
import { isUnknown } from '../comun/envio.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { toSaveRequest } from './draft.js';
import { findLostSave, readAgain, type Found } from './lost-save.js';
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

/** After a lost answer: adopts the save when it is there, or leaves the reason for the bar; closing stays blocked unless everything is saved. xd */
async function checkLost(page: Page): Promise<Found> {
  const found = await findLostSave(page);
  if (found === 'conflict' || found === 'unknown' || found === 'off_network') state.problem = found;
  return found;
}

/** Sends the draft as it is now; a stale revision answers 409 and nothing is written. Returns 'closed' when the page was read again. xd */
async function send(page: Page): Promise<Found> {
  const body = state.draft && toSaveRequest(state.draft, state.revision);
  if (!body) return 'not_saved';
  const sent = JSON.stringify(state.draft);
  try {
    const saved = await doctorApi.saveConsultation(state.folio, body);
    // The consultation was closed or declared incomplete meanwhile: there is no form to mark as changed. xd
    if (!state.draft) return 'closed';
    state.revision = saved.revision;
    state.savedAt = saved.savedAt;
    state.lost = [];
    state.dirty = JSON.stringify(state.draft) !== sent;
    return 'saved';
  } catch (error) {
    if (CLOSED_CODES.includes(errorCode(error))) return readAgain(page, error);
    if (isUnknown(error)) state.lost.push(body);
    // A stale revision right after a lost answer may be this tab's own save, arrived late. xd
    const maybeOwn = isUnknown(error) || (errorCode(error) === 'CONSULTATION_STALE_REVISION' && state.lost.length > 0);
    const found = maybeOwn ? await checkLost(page) : 'not_saved';
    if (found === 'not_saved') fail(error);
    return found;
  }
}

/** Saves the draft. While it is not known whether the last save entered, the consultation is read first (D-145). xd */
export async function save(page: Page): Promise<void> {
  if (!state.appt || !state.draft || state.saving || state.problem === 'conflict') return;
  if (!toSaveRequest(state.draft, state.revision)) {
    state.problem = 'bad_number';
    state.bar?.update();
    return;
  }
  const unknown = state.problem === 'unknown';
  state.saving = true;
  state.problem = 'none';
  state.problemText = '';
  state.bar?.update();
  let found: Found = 'not_saved';
  try {
    if (unknown) found = await checkLost(page);
    if (found === 'not_saved' || (found === 'saved' && state.dirty)) found = await send(page);
  } finally {
    state.saving = false;
  }
  // The page was read again, or shows that it could not be: nothing is retried behind it. xd
  if (found === 'closed') return;
  if (state.draft && state.dirty && state.problem === 'none') schedule(page);
  state.bar?.update();
}
