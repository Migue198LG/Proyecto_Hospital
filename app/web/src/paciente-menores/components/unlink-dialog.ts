// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// The modal that confirms unlinking a minor from the guardian's account (D-133). xd
import type { MinorItem } from '../../../../shared/contract.js';
import { openDialog, type ModalDialog } from '../../ui/dialog.js';
import { el } from '../../ui/dom.js';
import { fullName, pronoun } from '../state.js';

/** The caller closes the dialog on success or shows the error inside it. xd */
export function openUnlinkDialog(m: MinorItem, onConfirm: (dialog: ModalDialog) => void): ModalDialog {
  const name = fullName(m);
  return openDialog({
    id: 'unlink-dialog',
    title: `¿Desvincular a ${name} de su cuenta?`,
    body: [
      el('p', { text: `${name} dejará de aparecer en Mis menores y usted ya no podrá ver su información ni agendar por ${pronoun(m)}. Su expediente y su historial médico se conservan: no se borra nada.` }),
      el('p', { text: 'Si lo desvincula por error, puede volver a vincularlo escribiendo su CURP en «Agregar o vincular menor».' }),
    ],
    confirmText: 'Desvincular',
    cancelText: 'Cancelar',
    onConfirm,
  });
}
