// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Entry point of «Recepcionistas»: loads the accounts, changes one's state with a reason, and creates a receptionist.
import '../style.css';
import { api, isLost } from '../api.js';
import { mountFrame } from '../admin-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { orNull } from '../ui/validate.js';
import { openChangeDialog, type ChangeDialog } from './components/change-dialog.js';
import { openForm, state, validate, type Change } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('recepcionistas');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onOpen: () => { openForm(); update(); document.getElementById('firstName')?.focus(); },
    onClose: () => { state.creating = false; state.created = undefined; update(); },
    onSubmit: () => { void create(); },
    onStart: (account) => {
      const c: Change = { account, reason: '', error: undefined, sending: false };
      state.done = ''; state.unknown = ''; state.change = c;
      update();
      // Focus the fresh row link first, so the dialog stores it as its opener xd
      main.querySelector<HTMLElement>(`#cuenta-${account.accountId} button`)?.focus();
      const d: ChangeDialog = openChangeDialog(c, () => { void confirm(c, d); });
    },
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

  async function confirm(c: Change, d: ChangeDialog): Promise<void> {
    if (c.sending) return;
    if (!c.reason.trim()) { d.showReasonError('Escriba el motivo.'); return; }
    d.clearReasonError(); // an earlier error must not stay next to the sending state or a server error xd
    d.handle.setError('');
    d.setSending(true);
    try {
      const r = await api.setReceptionistState(c.account.accountId, !c.account.isActive, c.reason.trim());
      state.done = `La cuenta ${c.account.identifier} quedó ${r.isActive ? 'activa' : 'desactivada'}.`;
      state.change = undefined;
      live.textContent = state.done;
      await d.close();
      await load();
      // The row was drawn again: the focus goes back to its action xd
      main.querySelector<HTMLElement>(`#cuenta-${c.account.accountId} button`)?.focus();
      return;
    } catch (error) {
      if (isLost(error)) {
        // D-145: unknown result; reload and show the account as the server has it xd
        state.change = undefined;
        state.unknown = 'La lista ya se recargó: revise el estado de la cuenta antes de intentarlo otra vez.';
        live.textContent = 'No se sabe si se guardó; se recargó la lista.';
        await d.close(); // the dialog's own refocus happens before ours xd
        await load();
        main.querySelector<HTMLElement>('[data-unknown]')?.focus();
        return;
      }
      c.error = errorText(error);
      d.setSending(false);
      d.handle.setError(c.error);
      live.textContent = c.error;
      document.getElementById('reason')?.focus();
    }
  }

  async function create(): Promise<void> {
    if (!validate()) { update(); focusFirstError(main); return; }
    const v = state.values;
    state.sending = true;
    state.unknown = ''; // a notice from an earlier attempt without answer no longer applies xd
    update();
    let created = false;
    try {
      const r = await api.registerReceptionist({
        firstName: v.firstName.trim(), lastNamePaternal: v.lastNamePaternal.trim(), lastNameMaternal: orNull(v.lastNameMaternal), curp: v.curp.trim().toUpperCase(),
        employeeNumber: v.employeeNumber.trim(), hireDate: v.hireDate, contactEmail: orNull(v.contactEmail), phone: orNull(v.phone),
      });
      state.created = { fullName: r.fullName, identifier: r.identifier, password: r.initialPassword };
      live.textContent = `Se creó la cuenta ${r.identifier}.`;
      created = true;
    } catch (error) {
      if (isLost(error)) await afterLostCreate();
      else state.errors.server = errorText(error);
      live.textContent = state.unknown || (state.errors.server ?? '');
    }
    // The refresh is apart from the creation: if it fails, the temporary password stays on screen, since it is shown only once (D-136; D-150) xd
    if (created) state.accounts = await api.receptionistAccounts().catch(() => state.accounts);
    state.sending = false;
    update();
    main.querySelector<HTMLElement>('[role="status"], [data-unknown], [role="alert"]')?.focus();
  }

  // D-145: the creation got no answer, so the list is read again to see whether a new account appeared before allowing another attempt xd
  async function afterLostCreate(): Promise<void> {
    const before = new Set(state.accounts.map((x) => x.accountId));
    try {
      state.accounts = await api.receptionistAccounts();
    } catch {
      state.unknown = 'Tampoco se pudo recargar la lista: recargue la página antes de intentarlo otra vez.';
      return;
    }
    const added = state.accounts.find((x) => !before.has(x.accountId));
    state.unknown = added
      ? `La cuenta ${added.identifier} sí se creó, pero la contraseña temporal no llegó a esta pantalla. No la cree otra vez.`
      : 'La lista ya se recargó y no aparece una cuenta nueva: puede enviar el formulario otra vez.';
    if (added) state.creating = false;
  }

  void load();
}
