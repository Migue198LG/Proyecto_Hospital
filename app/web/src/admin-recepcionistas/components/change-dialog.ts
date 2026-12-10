// Owner: team front-admin (UI-A02). Other teams change this file only through a reviewed PR.
// Deactivating or reactivating a receptionist in a modal (ui/dialog.ts): the existing text, the required reason, and the sending state. xd
import { field } from '../../ui/controls.js';
import { openDialog, type ModalDialog } from '../../ui/dialog.js';
import { el } from '../../ui/dom.js';
import { state, type Change } from '../state.js';

export interface ChangeDialog {
  handle: ModalDialog;
  /** Redraws the reason field with its error (aria-invalid, aria-describedby) and focuses it. xd */
  showReasonError: (text: string) => void;
  /** Redraws the reason field without an error and without moving the focus. xd */
  clearReasonError: () => void;
  /** Disables the confirm button and shows «Guardando…», or restores «<verb> cuenta». xd */
  setSending: (on: boolean) => void;
  /** Closes the dialog and resolves after its close event (at once if it is already closed), so the caller's focus is not taken back afterwards. xd */
  close: () => Promise<void>;
}

export function openChangeDialog(c: Change, onConfirm: () => void): ChangeDialog {
  const verb = c.account.isActive ? 'Desactivar' : 'Reactivar';
  const reasonField = (error?: string): HTMLElement => field({ id: 'reason', label: 'Motivo (obligatorio)', value: c.reason, error, onInput: (v) => { c.reason = v; } });
  const slot = el('div', {}, [reasonField(c.error)]);
  const handle = openDialog({
    id: 'cambio-cuenta',
    title: `${verb} ${c.account.identifier}`,
    body: [
      el('p', { text: c.account.isActive
        ? 'La persona ya no podrá entrar. Su identificador se conserva y no se reutiliza.'
        : 'La persona vuelve a entrar con el mismo identificador.' }),
      slot,
    ],
    confirmText: `${verb} cuenta`,
    cancelText: 'Cancelar',
    onConfirm: () => onConfirm(),
  });
  handle.root.addEventListener('close', () => { if (state.change === c) state.change = undefined; });
  return {
    handle,
    showReasonError: (text) => { c.error = text; slot.replaceChildren(reasonField(text)); document.getElementById('reason')?.focus(); },
    clearReasonError: () => { c.error = undefined; slot.replaceChildren(reasonField()); },
    setSending: (on) => { c.sending = on; handle.confirm.disabled = on; handle.confirm.textContent = on ? 'Guardando…' : `${verb} cuenta`; },
    close: () => (handle.root.open
      ? new Promise<void>((resolve) => { handle.root.addEventListener('close', () => resolve(), { once: true }); handle.close(); })
      : Promise.resolve()),
  };
}
