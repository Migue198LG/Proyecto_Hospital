// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Entry point of «Cancelaciones»: loads the requests and sends reception's decision.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { checkDecision, startDecision, state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('cancelaciones');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onStart: (id, approve) => { startDecision(id, approve); update(); main.querySelector<HTMLElement>('#reason')?.focus(); },
    onReason: (v) => { if (state.decision) state.decision.reason = v; },
    onConfirm: () => { void confirm(); },
    onCancel: () => { state.decision = undefined; update(); },
    onRetry: load,
  }));

  function load(): void {
    state.status = 'loading';
    update();
    api.cancellationRequests()
      .then((items) => { state.items = items; state.status = 'ready'; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); live.textContent = state.error; })
      .finally(update);
  }

  async function confirm(): Promise<void> {
    const d = state.decision;
    if (!d) return;
    if (!checkDecision(d)) {
      update();
      focusFirstError(main);
      return;
    }
    d.sending = true;
    update();
    try {
      const reason = d.reason.trim() || undefined;
      const r = await api.decideCancellation(d.requestId, { decision: d.approve ? 'approve' : 'reject', reason });
      state.decision = undefined;
      state.done = r.state === 'approved' ? `Se aprobó: la cita ${r.folio} quedó «${r.appointmentStatus}».` : `Se rechazó la solicitud de la cita ${r.folio}.`;
      live.textContent = state.done;
      load();
    } catch (error) {
      d.sending = false;
      d.error = errorText(error);
      update();
      focusFirstError(main);
    }
  }

  load();
}
