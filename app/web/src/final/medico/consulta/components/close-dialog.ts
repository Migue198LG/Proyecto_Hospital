// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The confirmation before the explicit, atomic closure that issues the final prescription (D-30; RN-45; D-120). xd
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import { openDialog, type ConfirmDialog } from '../../comun/dialogo.js';
import { dateInSentence } from '../../comun/fechas.js';

/** `savedAt` is the saved version the prescription will be issued from. xd */
export function openCloseDialog(savedAt: string, onConfirm: (dialog: ConfirmDialog) => void): ConfirmDialog {
  return openDialog({
    id: 'close-dialog',
    title: '¿Cerrar la consulta?',
    body: [
      el('p', { text: `Se emite la receta final con lo guardado (la versión del ${dateInSentence(savedAt)} a las ${formatTime(savedAt)}). Después ya no se puede corregir ni agregar nada.` }),
      el('p', { class: 'text-ink-soft', text: 'Después imprímala y entréguesela al paciente: no la ve en su portal.' }),
    ],
    confirmText: 'Cerrar y emitir receta',
    cancelText: 'Seguir editando',
    onConfirm,
  });
}
