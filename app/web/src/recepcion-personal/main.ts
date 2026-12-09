// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Entry point of «Personal»: loads one kind of staff and sends activation changes.
import '../style.css';
import { api, ApiClientError, isLost } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('personal');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onKind: (kind) => { state.kind = kind; state.change = undefined; load(); },
    onStart: (employeeId, active) => {
      state.done = '';
      state.unknown = false;
      state.change = { employeeId, active, reason: '', error: '', folios: [], serverError: '', sending: false };
      update();
      main.querySelector<HTMLElement>('#reason')?.focus();
    },
    onReason: (v) => { if (state.change) state.change.reason = v; },
    onConfirm: () => { void confirm(); },
    onCancel: () => { state.change = undefined; update(); },
    onRetry: load,
  }));

  // Only the latest load is drawn: a late answer for another kind is discarded xd
  let seq = 0;
  function load(): void {
    const mine = ++seq;
    state.status = 'loading';
    update();
    api.staff(state.kind)
      .then((items) => { if (mine === seq) { state.items = items; state.status = 'ready'; live.textContent = `${items.length} registros.`; } })
      .catch((error: unknown) => { if (mine === seq) { state.status = 'failed'; state.error = errorText(error); live.textContent = state.error; } })
      .finally(() => {
        if (mine !== seq) return;
        update();
        main.querySelector<HTMLElement>('[data-unknown], tbody [role="alert"]')?.focus();
      });
  }

  async function confirm(): Promise<void> {
    const c = state.change;
    if (!c) return;
    c.error = c.reason.trim() ? '' : 'Escriba el motivo.';
    c.folios = [];
    c.serverError = '';
    if (c.error) {
      update();
      focusFirstError(main);
      return;
    }
    c.sending = true;
    update();
    try {
      const r = await api.setStaffState(c.employeeId, { active: c.active, reason: c.reason.trim() });
      state.change = undefined;
      state.done = r.isActive ? 'Se reactivó la cuenta.' : 'Se desactivó la cuenta.';
      live.textContent = state.done;
      load();
    } catch (error) {
      if (isLost(error)) {
        // D-145: unknown result; close the form and show the list as the server has it now xd
        state.change = undefined;
        state.unknown = true;
        live.textContent = 'No se sabe si se guardó; se recargó la lista.';
        load();
        return;
      }
      // D-126: a rejection is the server's answer, not a problem of the reason; the list reloads to show the current state xd
      c.sending = false;
      c.serverError = errorText(error);
      c.folios = error instanceof ApiClientError ? error.folios : [];
      live.textContent = c.serverError;
      load();
    }
  }

  load();
}
