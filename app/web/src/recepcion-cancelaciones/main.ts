// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Entry point of «Cancelaciones»: loads the requests and sends reception's decision.
import '../style.css';
import { api, isLost } from '../api.js';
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
    onRetryRecent: loadRecent,
  }));

  // Only the latest load is drawn; a late answer is discarded xd
  let seq = 0;
  function load(): void {
    const mine = ++seq;
    state.status = 'loading';
    update();
    api.cancellationRequests()
      .then((items) => { if (mine === seq) { state.items = items; state.status = 'ready'; } })
      .catch((error: unknown) => { if (mine === seq) { state.status = 'failed'; state.error = errorText(error); live.textContent = state.error; } })
      .finally(() => {
        if (mine !== seq) return;
        update();
        main.querySelector<HTMLElement>('[data-unknown], li [role="alert"]')?.focus();
      });
  }

  let recentSeq = 0;
  function loadRecent(): void {
    const mine = ++recentSeq;
    state.recent.status = 'loading';
    update();
    api.recentCancellations()
      .then((items) => { if (mine === recentSeq) Object.assign(state.recent, { items, status: 'ready' }); })
      .catch((error: unknown) => { if (mine === recentSeq) Object.assign(state.recent, { status: 'failed', error: errorText(error) }); })
      .finally(() => { if (mine === recentSeq) update(); });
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
      loadRecent();
    } catch (error) {
      if (isLost(error)) {
        // D-145: unknown result; close the form and show the requests as the server has them now xd
        state.decision = undefined;
        state.unknown = true;
        live.textContent = 'No se sabe si se guardó; se recargó la lista.';
      } else {
        // The server's rejection (for example, the appointment already started) is not a problem of the reason xd
        d.sending = false;
        d.serverError = errorText(error);
        live.textContent = d.serverError;
      }
      load();
      loadRecent();
    }
  }

  load();
  loadRecent();
}
