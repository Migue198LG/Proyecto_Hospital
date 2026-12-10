// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The server-side autosave with the optimistic revision check: a failed or stale save stays visible and blocks the closure (D-30; RN-45). xd
import type { ErrorCode } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';
import { isUnknown } from '../comun/envio.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { toSaveRequest } from './draft.js';
import { findLostSave } from './lost-save.js';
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

/** After a lost answer: adopts the save when it is there, or shows what is known; closing stays blocked unless everything is saved. xd */
async function settleLost(page: Page, error: unknown): Promise<void> {
  const found = await findLostSave(page);
  if (found === 'conflict' || found === 'unknown') state.problem = found;
  else if (found === 'not_saved') fail(error);
}

/** Sends the draft as it is now; a stale revision answers 409 and nothing is written. xd */
async function send(page: Page): Promise<void> {
  const body = state.draft && toSaveRequest(state.draft, state.revision);
  if (!body) return;
  const sent = JSON.stringify(state.draft);
  try {
    const saved = await doctorApi.saveConsultation(state.folio, body);
    // The consultation was closed or declared incomplete meanwhile: there is no form to mark as changed. xd
    if (!state.draft) return;
    state.revision = saved.revision;
    state.savedAt = saved.savedAt;
    state.lost = [];
    state.dirty = JSON.stringify(state.draft) !== sent;
  } catch (error) {
    if (CLOSED_CODES.includes(errorCode(error))) return page.reloadWith(error);
    if (isUnknown(error)) state.lost.push(body);
    // A stale revision right after a lost answer may be this tab's own save, arrived late. xd
    const maybeOwn = isUnknown(error) || (errorCode(error) === 'CONSULTATION_STALE_REVISION' && state.lost.length > 0);
    if (maybeOwn) await settleLost(page, error);
    else fail(error);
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
  try {
    const found = unknown ? await findLostSave(page) : 'not_saved';
    if (found === 'conflict' || found === 'unknown') state.problem = found;
    else if (found === 'not_saved' || (found === 'saved' && state.dirty)) await send(page);
  } finally {
    state.saving = false;
  }
  if (state.draft && state.dirty && state.problem === 'none') schedule(page);
  state.bar?.update();
}
