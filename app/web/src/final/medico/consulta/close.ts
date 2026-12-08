// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Closing the consultation (explicit and atomic, creates the final prescription) and declaring it incomplete. A save that failed or is
// pending blocks the closure, and so does any incomplete line or missing required text (D-30; RN-45; D-112). xd
import type { ErrorCode } from '../../../../../shared/contract.js';
import { doctorApi } from '../../../api-medico.js';
import { openCloseDialog } from './components/close-dialog.js';
import { openIncompleteDialog } from './components/incomplete-dialog.js';
import type { ConfirmDialog } from '../comun/dialogo.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { busy } from '../comun/piezas.js';
import { hasHalfLines, missingForClose } from './draft.js';
import { state, type Page } from './state.js';

const CLOSED_CODES: readonly ErrorCode[] = ['CONSULTATION_NOT_IN_PROGRESS', 'CONSULTATION_WINDOW_CLOSED'];

const alertOf = (page: Page, text: string): void => page.redraw({ kind: 'alert', text });

/** Why the closure cannot start yet, or undefined when the form is ready. xd */
function blocker(): string | undefined {
  const draft = state.draft;
  if (!draft) return undefined;
  if (state.problem === 'conflict') return 'No puede cerrar: hay una versión más nueva guardada en otra pestaña. Cárguela primero.';
  if (state.problem === 'bad_number') return 'No puede cerrar: corrija el peso o la estatura para que se guarden.';
  if (state.saving || state.dirty || state.problem !== 'none') {
    return 'No puede cerrar mientras haya cambios sin guardar o un guardado fallido. Espere a que diga «Guardado» o reintente.';
  }
  if (hasHalfLines(draft)) return 'No puede cerrar con un medicamento o servicio incompleto: escriba su nombre y su indicación, o quítelo.';
  const missing = missingForClose(draft);
  return missing.length ? `Para cerrar falta ${missing.join(', ')}.` : undefined;
}

/** After a change that worked the page reads again, so the issued prescription or the incomplete case shows. xd */
async function finished(page: Page, dialog: ConfirmDialog): Promise<void> {
  dialog.close();
  clearTimeout(state.timer);
  await page.reloadQuietly();
  page.frame.main.querySelector<HTMLElement>('h1')?.focus();
}

async function confirmClose(page: Page, dialog: ConfirmDialog): Promise<void> {
  try {
    await busy(dialog.confirm, 'Cerrando…', () => doctorApi.closeConsultation(state.folio, { revision: state.revision }));
  } catch (error) {
    dialog.close();
    const code = errorCode(error);
    if (CLOSED_CODES.includes(code)) return page.reloadWith(error);
    if (code === 'CONSULTATION_STALE_REVISION') {
      state.problem = 'conflict';
      return alertOf(page, 'No se cerró: hay una versión más nueva guardada en otra pestaña.');
    }
    return alertOf(page, `No se cerró la consulta. ${errorText(error)}`);
  }
  await finished(page, dialog);
}

export function askClose(page: Page): void {
  if (!state.draft || !state.appt) return;
  const reason = blocker();
  if (reason) return alertOf(page, reason);
  openCloseDialog(state.savedAt, (dialog) => void confirmClose(page, dialog));
}

export function askIncomplete(page: Page): void {
  openIncompleteDialog((dialog, request) => {
    void (async () => {
      try {
        await busy(dialog.confirm, 'Guardando…', () => doctorApi.declareIncomplete(state.folio, request));
      } catch (error) {
        dialog.close();
        if (CLOSED_CODES.includes(errorCode(error))) return page.reloadWith(error);
        return alertOf(page, `No se pudo declarar incompleta. ${errorText(error)}`);
      }
      await finished(page, dialog);
    })();
  });
}
