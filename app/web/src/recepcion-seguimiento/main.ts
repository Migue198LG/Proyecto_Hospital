// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Entry point of «Consultas en curso»: loads both lists and sends the declaration of an incomplete consultation.
import '../style.css';
import type { DeclareIncompleteRequest, ReceptionInProgressItem } from '../../../shared/contract.js';
import { api, isBadInput, isUnknownResult } from '../api.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import type { ModalDialog } from '../ui/dialog.js';
import { openDeclareDialog } from './components/declare-dialog.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('seguimiento');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, { onDeclare, onRetry: load }));

  // Only the latest load is drawn; a late answer is discarded xd
  let seq = 0;
  function load(): void {
    const mine = ++seq;
    state.status = 'loading';
    update();
    Promise.all([api.inProgress(), api.followUp()])
      .then(([inProgress, followUp]) => { if (mine === seq) Object.assign(state, { inProgress, followUp, status: 'ready' }); })
      .catch((error: unknown) => {
        if (mine !== seq) return;
        state.status = 'failed';
        state.error = errorText(error);
        live.textContent = state.error;
      })
      .finally(() => {
        if (mine !== seq) return;
        update();
        main.querySelector<HTMLElement>('[data-unknown], [data-done], [role="alert"]')?.focus();
      });
  }

  function onDeclare(x: ReceptionInProgressItem): void {
    Object.assign(state, { done: '', unknown: false, failure: '' });
    update();
    openDeclareDialog(x, (request, dialog) => { void declare(x.folio, request, dialog); });
  }

  async function declare(folio: string, request: DeclareIncompleteRequest, dialog: ModalDialog): Promise<void> {
    dialog.setBusy('Guardando…');
    try {
      const r = await api.declareIncomplete(folio, request);
      state.done = `La cita ${r.appointmentFolio} quedó «${r.appointmentStatus}» y se abrió el caso ${r.caseId}.`;
      live.textContent = state.done;
    } catch (error) {
      if (isBadInput(error)) {
        dialog.setBusy();
        dialog.setError(errorText(error));
        return;
      }
      // D-145: unknown or rejected by the current data; close the question and read the lists again before any new attempt xd
      state.unknown = isUnknownResult(error);
      state.failure = state.unknown ? '' : errorText(error);
      live.textContent = state.failure || 'No se sabe si se declaró incompleta; se recargaron las listas.';
    }
    dialog.close();
    load();
  }

  load();
}
