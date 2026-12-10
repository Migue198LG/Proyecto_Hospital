// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// The modal that confirms withdrawing a minor's allergy and asks for its mandatory reason (D-61). xd
import type { HealthAllergy, MinorItem } from '../../../../shared/contract.js';
import { field } from '../../ui/controls.js';
import { openDialog, type ModalDialog } from '../../ui/dialog.js';
import { el } from '../../ui/dom.js';
import { firstName } from '../state.js';

// Length the server accepts (routes/healthProfile.ts). xd
const MAX_REASON = '300';

/** The reason is read when the guardian confirms; the caller closes the dialog on success or shows the error inside it. xd */
export function openRemoveDialog(a: HealthAllergy, m: MinorItem, onConfirm: (reason: string, dialog: ModalDialog) => void): ModalDialog {
  let reason = '';
  const dialog = openDialog({
    id: 'remove-dialog',
    title: `¿Eliminar la alergia «${a.description}»?`,
    body: [
      el('p', { text: `Dejará de aparecer entre las alergias de ${firstName(m)}. No se borra: queda en su historial con el motivo que escriba.` }),
      field({ id: 'reason', label: 'Motivo (obligatorio)', value: '', placeholder: 'Por ejemplo: ya no la tiene', attrs: { maxlength: MAX_REASON }, onInput: (v) => { reason = v; dialog.setError(''); } }),
    ],
    confirmText: 'Eliminar',
    cancelText: 'Cancelar',
    onConfirm: (d) => onConfirm(reason, d),
  });
  // Enter in the reason confirms. xd
  dialog.root.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && e.target instanceof HTMLInputElement) { e.preventDefault(); dialog.confirm.click(); }
  });
  return dialog;
}
