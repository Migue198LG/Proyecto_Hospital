// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Closing the consultation (explicit and atomic, creates the final prescription) and declaring it incomplete. A save that failed or is
// pending blocks the closure, and so does any incomplete line or missing required text (D-30; RN-45; D-112). xd
import { doctorApi } from '../../../api-medico.js';
import { openCloseDialog } from './components/close-dialog.js';
import { openIncompleteDialog } from './components/incomplete-dialog.js';
import { hasHalfLines, missingForClose } from './draft.js';
import { runWrite } from './outcome.js';
import { state, type Page } from './state.js';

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

export function askClose(page: Page): void {
  if (!state.draft || !state.appt) return;
  const reason = blocker();
  if (reason) return alertOf(page, reason);
  openCloseDialog(state.savedAt, (dialog) => void runWrite(page, dialog, {
    target: 'issued',
    busyText: 'Cerrando…',
    send: () => doctorApi.closeConsultation(state.folio, { revision: state.revision }),
    done: 'La consulta se cerró y se emitió la receta.',
    notDone: 'No se cerró la consulta.',
    unknown: 'No hubo respuesta del servidor y no se sabe si la consulta se cerró. Vuelva a cargarla antes de intentarlo otra vez.',
  }));
}

export function askIncomplete(page: Page): void {
  openIncompleteDialog((dialog, request) => void runWrite(page, dialog, {
    target: 'incomplete',
    busyText: 'Guardando…',
    send: () => doctorApi.declareIncomplete(state.folio, request),
    done: 'La consulta se declaró incompleta.',
    notDone: 'No se pudo declarar incompleta.',
    unknown: 'No hubo respuesta del servidor y no se sabe si la consulta se declaró incompleta. Vuelva a cargarla antes de intentarlo otra vez.',
  }));
}
