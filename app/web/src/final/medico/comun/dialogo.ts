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
  /** While locked («Enviando…») neither «Volver» nor Escape closes the dialog. xd */
  setLocked: (on: boolean) => void;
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
  // Chrome lets a page refuse only one close request in a row, so the Escape key itself is refused too. The key is heard on the document
  // because the disabled «confirm» loses the focus. xd
  const refuse = (e: Event): void => e.preventDefault();
  const refuseEscape = (e: KeyboardEvent): void => { if (e.key === 'Escape') e.preventDefault(); };
  const cancel = button(o.cancelText ?? 'Volver', () => root.close(), false);
  const handle: ConfirmDialog = {
    root,
    confirm: button(o.confirmText, () => o.onConfirm(handle)),
    setError: (text) => { error.textContent = text; },
    setLocked: (on) => {
      cancel.disabled = on;
      if (on) {
        root.addEventListener('cancel', refuse);
        document.addEventListener('keydown', refuseEscape, true);
      } else {
        root.removeEventListener('cancel', refuse);
        document.removeEventListener('keydown', refuseEscape, true);
      }
    },
    close: () => root.close(),
  };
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
