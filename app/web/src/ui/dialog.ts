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
  /** Shows an error inside the dialog (role alert), or clears it with ''. xd */
  setError: (text: string) => void;
  close: () => void;
}

/** Opens the dialog on top of the page and returns its handle; closing it removes it from the page. xd */
export function openDialog(o: DialogOptions): ModalDialog {
  const back = document.activeElement instanceof HTMLElement ? document.activeElement : undefined;
  const titleId = `${o.id}-title`;
  const error = el('p', { class: 'text-error', attrs: { role: 'alert' } });
  const root = el('dialog', { class: DIALOG, attrs: { id: o.id, 'aria-labelledby': titleId } });
  const handle: ModalDialog = {
    root,
    confirm: button(o.confirmText, () => o.onConfirm(handle)),
    setError: (text) => { error.textContent = text; },
    close: () => root.close(),
  };
  root.append(
    el('h2', { class: DIALOG_TITLE, text: o.title, attrs: { id: titleId } }),
    el('div', { class: DIALOG_BODY }, [...o.body, error]),
    el('div', { class: DIALOG_ACTS }, [handle.confirm, button(o.cancelText, handle.close, false)]),
  );
  root.addEventListener('close', () => {
    root.remove();
    back?.focus();
  });
  document.body.append(root);
  root.showModal();
  return handle;
}
