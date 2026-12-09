// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// A modal confirmation on the native <dialog>: showModal() traps the focus, Escape closes it, and the focus returns where it was. xd
import { button } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { FIELD_ERROR } from '../../../ui/look-form.js';
import { DIALOG, DIALOG_ACTS, DIALOG_BODY, DIALOG_TITLE } from '../../../ui/look-list.js';

export interface DialogOptions {
  id: string;
  title: string;
  /** Text and fields between the title and the buttons. xd */
  body: Node[];
  confirmText: string;
  cancelText?: string;
  /** Runs on «confirm»; the dialog stays open, so the caller closes it on success or shows the error inside it. xd */
  onConfirm: (dialog: ConfirmDialog) => void;
}

export interface ConfirmDialog {
  root: HTMLDialogElement;
  confirm: HTMLButtonElement;
  /** Shows an error inside the dialog (role alert), or clears it with ''. xd */
  setError: (text: string) => void;
  close: () => void;
}

/** Opens the dialog on top of the page and returns its handle; closing it removes it from the page. xd */
export function openDialog(o: DialogOptions): ConfirmDialog {
  const back = document.activeElement instanceof HTMLElement ? document.activeElement : undefined;
  const titleId = `${o.id}-title`;
  const error = el('p', { class: FIELD_ERROR, attrs: { role: 'alert' } });
  const root = el('dialog', {
    class: `${DIALOG} max-[521px]:px-4 max-[521px]:pt-5 max-[521px]:pb-3`,
    attrs: { id: o.id, 'aria-labelledby': titleId },
  });
  const handle: ConfirmDialog = {
    root,
    confirm: button(o.confirmText, () => o.onConfirm(handle)),
    setError: (text) => { error.textContent = text; },
    close: () => root.close(),
  };
  const cancel = button(o.cancelText ?? 'Volver', handle.close, false);
  root.append(
    el('h2', { class: DIALOG_TITLE, text: o.title, attrs: { id: titleId } }),
    el('div', { class: DIALOG_BODY }, [...o.body, error]),
    el('div', { class: DIALOG_ACTS }, [handle.confirm, cancel]),
  );
  root.addEventListener('close', () => {
    root.remove();
    back?.focus();
  });
  document.body.append(root);
  root.showModal();
  return handle;
}
