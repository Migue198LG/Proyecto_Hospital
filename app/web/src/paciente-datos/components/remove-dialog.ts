// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// The modal that confirms withdrawing an allergy and asks for its mandatory reason (D-61; D-66). xd
import { field } from '../../ui/controls.js';
import { openDialog, type ModalDialog } from '../../ui/dialog.js';
import { el } from '../../ui/dom.js';

/** The reason is read when the person confirms; the caller closes the dialog on success or shows the error inside it. xd */
export function openRemoveDialog(name: string, onConfirm: (reason: string, dialog: ModalDialog) => void): ModalDialog {
  let reason = '';
  const dialog = openDialog({
    id: 'remove-dialog',
    title: `¿Eliminar la alergia «${name}»?`,
    body: [
      el('p', { text: 'Dejará de aparecer entre sus alergias. No se borra: queda en su historial con el motivo que escriba.' }),
      field({ id: 'remove-reason', label: 'Motivo (obligatorio)', value: '', placeholder: 'Por ejemplo: ya no la tengo', attrs: { maxlength: '300' }, onInput: (v) => { reason = v; dialog.setError(''); } }),
    ],
    confirmText: 'Eliminar',
    cancelText: 'Cancelar',
    onConfirm: (d) => onConfirm(reason, d),
  });
  // Enter in the reason confirms, as the submit of the earlier inline form did. xd
  dialog.root.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && e.target instanceof HTMLInputElement) { e.preventDefault(); dialog.confirm.click(); }
  });
  return dialog;
}
