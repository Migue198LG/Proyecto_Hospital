// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Entry point of «Personal»: loads one kind of staff and sends activation changes.
import '../style.css';
import { api, ApiClientError } from '../api.js';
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
      state.change = { employeeId, active, reason: '', error: '', folios: [], sending: false };
      update();
      main.querySelector<HTMLElement>('#reason')?.focus();
    },
    onReason: (v) => { if (state.change) state.change.reason = v; },
    onConfirm: () => { void confirm(); },
    onCancel: () => { state.change = undefined; update(); },
    onRetry: load,
  }));

  function load(): void {
    state.status = 'loading';
    update();
    api.staff(state.kind)
      .then((items) => { state.items = items; state.status = 'ready'; live.textContent = `${items.length} registros.`; })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); live.textContent = state.error; })
      .finally(update);
  }

  async function confirm(): Promise<void> {
    const c = state.change;
    if (!c) return;
    c.error = c.reason.trim() ? '' : 'Escriba el motivo.';
    c.folios = [];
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
      c.sending = false;
      c.error = errorText(error);
      c.folios = error instanceof ApiClientError ? error.folios : [];
      update();
      focusFirstError(main);
    }
  }

  load();
}
