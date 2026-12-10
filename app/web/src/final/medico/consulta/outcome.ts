// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Sends the closure or the incomplete declaration and tells what the server really holds afterwards: when the write fails or its answer is
// lost, the consultation is read again before saying the result (D-145). xd
import type { ConsultationDetail, ErrorCode } from '../../../../../shared/contract.js';
import type { ConfirmDialog } from '../comun/dialogo.js';
import { isUnknown, showUnread } from '../comun/envio.js';
import { errorCode, errorText, isOffNetwork } from '../comun/fallo.js';
import { consultationOrNull } from '../comun/lecturas.js';
import { busy } from '../comun/piezas.js';
import { load } from './load.js';
import { schedule } from './save.js';
import { leaveForm, state, type Page } from './state.js';

const CLOSED_CODES: readonly ErrorCode[] = ['CONSULTATION_NOT_IN_PROGRESS', 'CONSULTATION_WINDOW_CLOSED'];
const SAVE_WAIT_MS = 5000;
// True also when the first close was this tab's own and its answer was lost. xd
const CLOSED_BEFORE = 'La consulta ya se había cerrado antes, por ejemplo en otra pestaña. La receta es la de esa versión.';
const CONFLICT = 'No se cerró: hay una versión más nueva guardada en otra pestaña.';

export interface Write {
  /** The state the consultation has when the write is saved. xd */
  target: 'issued' | 'incomplete';
  busyText: string;
  send: () => Promise<unknown>;
  done: string;
  notDone: string;
  unknown: string;
}

function showOutcome(page: Page): void {
  page.redraw();
  page.frame.main.querySelector<HTMLElement>('h1')?.focus();
}

/** The write stopped the autosave timer; the form is still open, so a pending change is saved now. xd */
function resumeSave(page: Page): void {
  if (state.dirty && !state.saving && state.problem === 'none') schedule(page);
}

/** Still in progress: the form and what the doctor typed stay; only a clean form can be told to be behind another tab. xd */
function keepForm(page: Page, w: Write, c: ConsultationDetail, error: unknown): void {
  if (w.target === 'issued' && c.revision !== state.revision) state.problem = 'conflict';
  const text = state.problem === 'conflict' && w.target === 'issued' ? CONFLICT : `${w.notDone} ${errorText(error)}`;
  page.redraw({ kind: 'alert', text });
  resumeSave(page);
}

/** Reads the consultation, or undefined when its 24-hour window has just closed: the next read brings it as incomplete. xd */
async function readNow(): Promise<{ detail?: ConsultationDetail | null; windowText?: string }> {
  try {
    return { detail: await consultationOrNull(state.folio) };
  } catch (error) {
    if (errorCode(error) !== 'CONSULTATION_WINDOW_CLOSED') throw error;
    return { windowText: errorText(error) };
  }
}

/** What to say when the write failed and the consultation cannot be read either. xd */
function unreadText(w: Write, error: unknown): string {
  if (isUnknown(error)) return w.unknown;
  return CLOSED_CODES.includes(errorCode(error)) ? errorText(error) : `${w.notDone} ${errorText(error)}`;
}

/** The server refused the write because the consultation already had that outcome. xd */
const refusedText = (w: Write, error: unknown): string => (w.target === 'issued' ? CLOSED_BEFORE : errorText(error));

/** After a failed write: reads the consultation again and shows how it is now; `before` runs just before the page changes. xd */
async function settle(page: Page, w: Write, error: unknown, before: () => void): Promise<void> {
  let seen: ConsultationDetail | null | undefined;
  try {
    const { detail, windowText } = await readNow();
    seen = detail;
    if (detail?.state === 'in_progress') {
      before();
      return keepForm(page, w, detail, error);
    }
    await load();
    before();
    const reached = state.detail?.state === w.target;
    // Only a lost answer counts as this write done. When the server refused it, or the window ended, someone else got there first: say so. xd
    if (reached && !windowText && isUnknown(error)) return showOutcome(page);
    const why = windowText ?? (reached ? refusedText(w, error) : errorText(error));
    page.redraw({ kind: 'alert', text: reached ? why : `${w.notDone} ${why}` });
  } catch (reloadError) {
    before();
    // «Intentar de nuevo» reads again through here, so an unsaved draft is not replaced while the consultation is still open. xd
    const reached = seen?.state === w.target;
    const sent = reached && isUnknown(error);
    const refused = reached ? refusedText(w, error) : unreadText(w, error);
    showUnread(page.frame, { sent, text: sent ? w.done : refused, reloadError }, () => void settle(page, w, error, () => undefined));
  }
}

/** After a write that worked: the result from the server; until it can be read, the page keeps saying that it was saved. xd */
async function showSaved(page: Page, w: Write, before: () => void): Promise<void> {
  try {
    await load();
    before();
    showOutcome(page);
  } catch (reloadError) {
    before();
    showUnread(page.frame, { sent: true, text: w.done, reloadError }, () => void showSaved(page, w, () => undefined));
  }
}

/** Lets a save in flight end first (at most SAVE_WAIT_MS), so it does not reach the server after the write and fail. xd */
async function saveEnded(): Promise<void> {
  for (let waited = 0; state.saving && waited < SAVE_WAIT_MS; waited += 100) await new Promise((r) => { setTimeout(r, 100); });
  clearTimeout(state.timer);
}

async function sendAndRead(page: Page, w: Write, closeDialog: () => void): Promise<void> {
  await saveEnded();
  try {
    await w.send();
  } catch (error) {
    // Outside the network the server refused it before reading it, and the consultation cannot be read either. xd
    if (!isOffNetwork(error)) return settle(page, w, error, closeDialog);
    closeDialog();
    page.redraw({ kind: 'alert', text: `${w.notDone} ${errorText(error)}` });
    return resumeSave(page);
  }
  leaveForm();
  await showSaved(page, w, closeDialog);
}

/** Runs the write with the dialog locked; the dialog closes when the page is about to show the result. xd */
export async function runWrite(page: Page, dialog: ConfirmDialog, w: Write): Promise<void> {
  dialog.setLocked(true);
  const closeDialog = (): void => {
    dialog.setLocked(false);
    if (dialog.root.open) dialog.close();
  };
  await busy(dialog.confirm, w.busyText, () => sendAndRead(page, w, closeDialog));
}
