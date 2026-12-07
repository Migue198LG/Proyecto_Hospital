// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// Entry point of «Consulta incompleta» (D-57; D-79; D-80; D-81).
import '../style.css';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { loadRecords } from '../paciente-comun/records.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { state } from './state.js';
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
    // D-79: the server has no route yet for the patient to choose the refund, so nothing is recorded and the page says so.
    onConfirm() {
      state.confirming = false;
      state.notice = 'Por ahora la solicitud de reembolso de una consulta incompleta no se puede registrar en línea en esta versión. Su caso no cambió.';
      live.textContent = state.notice;
      update();
      focus('notice');
    },
    onBack() { state.confirming = false; update(); focus('choice-go'); },
    onRetry: load,
  };
  const update = (): void => keepFocus(main, () => render(main, actions));

  function load(): void {
    state.status = 'loading';
    update();
    loadRecords(people)
      .then((records) => { state.records = records; state.status = 'ready'; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
      .finally(update);
  }

  load();
}
