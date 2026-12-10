// Owner: team front-paciente. Other teams change this file only through a reviewed PR. xd
// The modal that asks for a mandatory reason before withdrawing an allergy, for oneself or for a minor (D-61; D-66). xd
import { field } from '../ui/controls.js';
import { openDialog, type ModalDialog } from '../ui/dialog.js';
import { el } from '../ui/dom.js';

// Length the server accepts (routes/healthProfile.ts). xd
const MAX_REASON = 300;

/** D-145: neither the write nor the read that follows it got an answer. xd */
export const UNKNOWN_RESULT = 'No hubo respuesta y no se sabe si se guardó. Revise su conexión y vuelva a cargar la página.';

export interface ReasonDialogOptions {
  title: string;
  text: string;
  placeholder: string;
  /** Shown next to the field when the reason is missing or too long. xd */
  invalid: string;
  /** Runs with a valid reason; the caller closes the dialog on success or shows the error inside it. xd */
  onConfirm: (reason: string, dialog: ModalDialog) => void;
}

export function openReasonDialog(o: ReasonDialogOptions): ModalDialog {
  let reason = '';
  const reasonField = (error?: string): HTMLElement => field({
    id: 'reason', label: 'Motivo (obligatorio)', value: reason, placeholder: o.placeholder, error,
    attrs: { maxlength: String(MAX_REASON) }, onInput: (v) => { reason = v; },
  });
  const slot = el('div', {}, [reasonField()]);
  const dialog = openDialog({
    id: 'remove-dialog',
    title: o.title,
    body: [el('p', { text: o.text }), slot],
    confirmText: 'Eliminar',
    cancelText: 'Cancelar',
    onConfirm: (d) => {
      const value = reason.trim();
      const valid = value !== '' && value.length <= MAX_REASON;
      d.setError('');
      slot.replaceChildren(reasonField(valid ? undefined : o.invalid));
      if (!valid) { document.getElementById('reason')?.focus(); return; }
      d.confirm.focus();
      o.onConfirm(value, d);
    },
  });
  // Enter in the reason confirms, as the submit of a form does. xd
  dialog.root.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && e.target instanceof HTMLInputElement) { e.preventDefault(); dialog.confirm.click(); }
  });
  return dialog;
}
