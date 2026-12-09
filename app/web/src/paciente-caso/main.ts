// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// Entry point of «Consulta incompleta» (D-57; D-79; D-80; D-81).
import '../style.css';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { loadRecords } from '../paciente-comun/records.js';
import { ApiClientError, api, isLost } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { current, state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('citas');

if (frame) {
  const { main, live, people } = frame;
  const focus = (id: string): void => document.getElementById(id)?.focus();
  const actions: ViewActions = {
    onPick(p) { state.pick = p; state.tried = false; update(); },
    onRefund() {
      if (!state.pick) {
        state.tried = true;
        update();
        focusFirstError(main);
        return;
      }
      state.confirming = true;
      update();
      focus('confirm-title');
    },
    // D-79: the server closes the case and creates the 100% refund; a repeat of the choice (replayed) is also a success. The page reloads the case, which then shows «Reembolso en proceso». xd
    onConfirm() {
      const c = current();
      if (!c || state.sending) return;
      state.sending = true;
      update();
      api.chooseIncompleteRefund(c.item.folio)
        .then(() => { state.confirming = false; state.failed = false; state.notice = 'Listo: su reembolso quedó en proceso y el caso se cerró.'; return load(); })
        // Lost answer, 5xx or 409 (case no longer awaiting): the case is read again and the panel closes (D-145) xd
        .catch((error: unknown) => {
          state.failed = true;
          state.notice = errorText(error);
          if (isLost(error) || (error instanceof ApiClientError && (error.code === 'INTERNAL_ERROR' || error.code === 'INCOMPLETE_CASE_NOT_AWAITING'))) {
            state.confirming = false;
            return load().then(() => {
              // The refund was in fact created: the real state replaces the error (D-145) xd
              if (current()?.item.state === 'refund_chosen') { state.failed = false; state.notice = 'Listo: su reembolso quedó en proceso y el caso se cerró.'; }
            });
          }
        })
        .finally(() => {
          state.sending = false;
          update();
          live.textContent = state.status === 'failed' ? state.error : state.notice;
          // The failed view has no #notice: the focus goes to its alert xd
          if (document.getElementById('notice')) focus('notice'); else focusFirstError(main);
        });
    },
    onBack() { state.confirming = false; update(); focus('choice-go'); },
    onRetry: load,
  };
  const update = (): void => keepFocus(main, () => render(main, actions));

  function load(): Promise<void> {
    state.status = 'loading';
    update();
    return loadRecords(people)
      .then((records) => { state.records = records; state.status = 'ready'; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
      .finally(update);
  }

  load();
}
