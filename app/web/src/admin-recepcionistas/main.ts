// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Entry point of «Recepcionistas»: loads the accounts, changes one's state with a reason, and creates a receptionist.
import '../style.css';
import { api } from '../api.js';
import { mountFrame } from '../admin-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { orNull } from '../ui/validate.js';
import { openForm, state, validate } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('recepcionistas');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onOpen: () => { openForm(); update(); document.getElementById('firstName')?.focus(); },
    onClose: () => { state.creating = false; state.created = undefined; update(); },
    onSubmit: () => { void create(); },
    onStart: (account) => { state.done = ''; state.change = { account, reason: '', error: undefined, sending: false }; update(); document.getElementById('reason')?.focus(); },
    onConfirm: () => { void confirm(); },
    onCancel: () => { const id = state.change?.account.accountId; state.change = undefined; update(); main.querySelector<HTMLElement>(`#cuenta-${id} button`)?.focus(); },
    onRetry: () => { void load(); },
  }));

  async function load(): Promise<void> {
    try {
      state.accounts = await api.receptionistAccounts();
      state.status = 'ready';
    } catch (error) {
      state.status = 'failed';
      state.error = errorText(error);
      live.textContent = state.error;
    }
    update();
  }

  async function confirm(): Promise<void> {
    const c = state.change;
    if (!c) return;
    c.error = c.reason.trim() ? undefined : 'Escriba el motivo.';
    if (c.error) { update(); focusFirstError(main); return; }
    c.sending = true;
    update();
    try {
      const r = await api.setReceptionistState(c.account.accountId, !c.account.isActive, c.reason.trim());
      state.done = `La cuenta ${c.account.identifier} quedó ${r.isActive ? 'activa' : 'desactivada'}.`;
      state.change = undefined;
      live.textContent = state.done;
      await load();
      return;
    } catch (error) {
      c.error = errorText(error);
      c.sending = false;
      live.textContent = c.error;
    }
    update();
    focusFirstError(main);
  }

  async function create(): Promise<void> {
    if (!validate()) { update(); focusFirstError(main); return; }
    const v = state.values;
    state.sending = true;
    update();
    try {
      const r = await api.registerReceptionist({
        firstName: v.firstName.trim(), lastNamePaternal: v.lastNamePaternal.trim(), lastNameMaternal: orNull(v.lastNameMaternal), curp: v.curp.trim().toUpperCase(),
        employeeNumber: v.employeeNumber.trim(), hireDate: v.hireDate, contactEmail: orNull(v.contactEmail), phone: orNull(v.phone),
      });
      state.created = { fullName: r.fullName, identifier: r.identifier, password: r.initialPassword };
      live.textContent = `Se creó la cuenta ${r.identifier}.`;
      state.accounts = await api.receptionistAccounts();
    } catch (error) {
      state.errors.server = errorText(error);
      live.textContent = state.errors.server;
    }
    state.sending = false;
    update();
    main.querySelector<HTMLElement>('[role="status"]')?.focus();
  }

  void load();
}
