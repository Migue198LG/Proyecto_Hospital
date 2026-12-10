// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// A modal on the native <dialog>: showModal() traps the focus, Escape closes it, and the focus returns to the control that opened it. xd
import { button } from './controls.js';
import { el } from './dom.js';
import { DIALOG, DIALOG_ACTS, DIALOG_BODY, DIALOG_TITLE } from './look-list.js';

export interface DialogOptions {
  id: string;
  title: string;
  /** Text and fields between the title and the buttons. xd */
  body: Node[];
  confirmText: string;
  cancelText: string;
  /** Runs on «confirm»; the dialog stays open, so the caller closes it on success or shows the error inside it. xd */
  onConfirm: (dialog: ModalDialog) => void;
}

export interface ModalDialog {
  root: HTMLDialogElement;
  confirm: HTMLButtonElement;
  /** With a text («Guardando…») the write is running: the button shows it and the dialog cannot be closed, so a failure always has where to show. Without it, the dialog is free again. xd */
  setBusy: (text?: string) => void;
  /** Shows an error inside the dialog (role alert), or clears it with ''. xd */
  setError: (text: string) => void;
  /** The caller closes the dialog even while it is busy; «cancel» and Escape do not. xd */
  close: () => void;
}

// The page may have been drawn again while the dialog was open: the opener is then found by its id. xd
function focusOpener(back: HTMLElement | undefined): void {
  if (!back) return;
  if (back.isConnected) back.focus();
  else if (back.id) document.getElementById(back.id)?.focus();
}

/** Opens the dialog on top of the page and returns its handle; closing it removes it from the page. xd */
export function openDialog(o: DialogOptions): ModalDialog {
  const back = document.activeElement instanceof HTMLElement ? document.activeElement : undefined;
  const titleId = `${o.id}-title`;
  const error = el('p', { class: 'text-error', attrs: { role: 'alert' } });
  const root = el('dialog', { class: DIALOG, attrs: { id: o.id, 'aria-labelledby': titleId } });
  const title = el('h2', { class: DIALOG_TITLE, text: o.title, attrs: { id: titleId } });
  let busy = false;
  const confirm = button(o.confirmText, () => { if (!busy) o.onConfirm(handle); });
  const cancel = button(o.cancelText, () => { if (!busy) root.close(); }, false);
  // Once and at once when the caller closes it, so a focus the caller sets afterwards is not taken back by the late close event. xd
  let finished = false;
  const finish = (): void => {
    if (finished) return;
    finished = true;
    root.remove();
    focusOpener(back);
  };
  const handle: ModalDialog = {
    root,
    confirm,
    // aria-disabled, not disabled: the button keeps the focus while the write runs. xd
    setBusy: (text) => {
      busy = text !== undefined;
      confirm.textContent = text ?? o.confirmText;
      for (const b of [confirm, cancel]) {
        if (busy) b.setAttribute('aria-disabled', 'true'); else b.removeAttribute('aria-disabled');
      }
    },
    setError: (text) => { error.textContent = text; },
    close: () => { busy = false; root.close(); finish(); },
  };
  root.append(
    title,
    el('div', { class: DIALOG_BODY }, [...o.body, error]),
    el('div', { class: DIALOG_ACTS }, [confirm, cancel]),
  );
  root.addEventListener('keydown', (e) => { if (busy && e.key === 'Escape') e.preventDefault(); });
  root.addEventListener('cancel', (e) => { if (busy) e.preventDefault(); });
  root.addEventListener('close', () => {
    // A browser may close it anyway (a repeated close request): while the write runs it opens again. xd
    if (busy && !finished) { root.showModal(); confirm.focus(); return; }
    finish();
  });
  document.body.append(root);
  // showModal() focuses the first control: the field, or, with no field to fill, the question instead of the button that confirms. xd
  if (!root.querySelector('input, select, textarea')) title.tabIndex = -1;
  root.showModal();
  return handle;
}
