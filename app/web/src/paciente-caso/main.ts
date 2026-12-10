// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// Entry point of «Consulta incompleta» (D-57; D-79; D-80; D-81).
import '../style.css';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { loadRecords } from '../paciente-comun/records.js';
import { api, needsReread } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import type { ModalDialog } from '../ui/dialog.js';
import { followOpen } from './components/choice.js';
import { openRefundDialog } from './components/refund-dialog.js';
import { appointment, current, state } from './state.js';
import { render, type ViewActions } from './view.js';

const DONE = 'Listo: su reembolso quedó en proceso y el caso se cerró.';
const UNKNOWN = 'No sabemos si su reembolso se solicitó. Pulse «Intentar de nuevo» para volver a consultar el caso.';
const frame = await mountPatientFrame('citas');

if (frame) {
  const { main, live, people } = frame;
  const focus = (id: string): void => document.getElementById(id)?.focus();
  const actions: ViewActions = {
    onPick(p) { state.pick = p; state.tried = false; update(); },
    onRefund() {
      const c = current();
      if (!state.pick) {
        state.tried = true;
        update();
        focusFirstError(main);
        return;
      }
      if (!c || state.confirming || state.sending) return;
      state.confirming = true;
      const dialog = openRefundDialog(c.item, appointment(c.item.folio)?.price ?? 0, followOpen(c.item), submit);
      dialog.root.addEventListener('close', () => { state.confirming = dialog.root.open; });
    },
    // After a lost answer, a retry that works also decides what really happened with the refund (D-145) xd
    onRetry() { void reread().then(() => { if (state.notice) announce(); }); },
  };
  // D-79: the server closes the case and creates the 100% refund; a repeat of the choice (replayed) is also a success. The page reloads the case, which then shows «Reembolso en proceso». xd
  const submit = (dialog: ModalDialog): void => {
    const c = current();
    if (!c || state.sending) return;
    state.sending = true;
    dialog.setError('');
    dialog.setBusy('Enviando…');
    let shown = false;
    api.chooseIncompleteRefund(c.item.folio)
      .then(() => { dialog.close(); state.failed = false; state.notice = DONE; shown = true; return load(); })
      // Lost answer, 5xx or 409 (case no longer awaiting): the dialog closes and the case is read again (D-145) xd
      .catch((error: unknown) => {
        if (needsReread(error)) {
          dialog.close();
          state.failed = true;
          state.notice = errorText(error);
          shown = true;
          return reread();
        }
        // The case still awaits the choice: the error stays inside the dialog, which cannot be closed while it sends xd
        dialog.setBusy();
        dialog.setError(errorText(error));
      })
      .finally(() => {
        state.sending = false;
        if (shown) announce();
      });
  };
  const announce = (): void => {
    update();
    live.textContent = state.status === 'failed' ? state.error : state.notice;
    // The failed view has no #notice: the focus goes to its alert xd
    if (document.getElementById('notice')) focus('notice'); else focusFirstError(main);
  };
  // The refund was in fact created: the real state replaces the error (D-145) xd
  const reread = (): Promise<void> => load().then(() => {
    if (state.failed && state.status === 'ready' && current()?.item.state === 'refund_chosen') { state.failed = false; state.notice = DONE; }
  });
  const update = (): void => keepFocus(main, () => render(main, actions));

  function load(): Promise<void> {
    state.status = 'loading';
    update();
    return loadRecords(people, true)
      .then((records) => { state.records = records; state.status = 'ready'; })
      .catch((error: unknown) => {
        state.status = 'failed';
        // A refund still without a known result: the page says so, because the retry only reads the case again (D-145) xd
        state.error = state.failed ? `${errorText(error)} ${UNKNOWN}` : errorText(error);
      })
      .finally(update);
  }

  load();
}
