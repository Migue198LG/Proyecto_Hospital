// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Entry point of «Consultas en curso»: loads both lists and sends the declaration of an incomplete consultation.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { checkDeclaration, startDeclaration, state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('seguimiento');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onStart: (folio) => { startDeclaration(folio); update(); main.querySelector<HTMLElement>('input[name="care"]')?.focus(); },
    onChange: update,
    onConfirm: () => { void confirm(); },
    onCancel: () => { state.declaration = undefined; update(); },
    onRetry: load,
  }));

  function load(): void {
    state.status = 'loading';
    update();
    Promise.all([api.inProgress(), api.followUp()])
      .then(([inProgress, followUp]) => { state.inProgress = inProgress; state.followUp = followUp; state.status = 'ready'; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); live.textContent = state.error; })
      .finally(update);
  }

  async function confirm(): Promise<void> {
    const d = state.declaration;
    if (!d) return;
    if (!checkDeclaration(d) || !d.care) {
      update();
      focusFirstError(main);
      return;
    }
    d.sending = true;
    update();
    try {
      const r = await api.declareIncomplete(d.folio, { reason: d.reason.trim(), careProvided: d.care });
      state.declaration = undefined;
      state.done = `La cita ${r.appointmentFolio} quedó «${r.appointmentStatus}» y se abrió el caso ${r.caseId}.`;
      live.textContent = state.done;
      load();
    } catch (error) {
      d.sending = false;
      d.errors.server = errorText(error);
      live.textContent = d.errors.server;
      update();
    }
  }

  load();
}
