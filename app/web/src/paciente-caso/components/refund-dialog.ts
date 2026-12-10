// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR. xd
// The confirmation of the refund as a modal <dialog> (D-79): same title and text as the canvas, errors shown inside it. xd
import type { FreeBenefitItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { openDialog, type ModalDialog } from '../../ui/dialog.js';
import { formatMoney } from '../../ui/format.js';

/** Opens the confirmation; `onConfirm` runs on the button and the caller closes the dialog or shows the error inside it. xd */
export function openRefundDialog(c: FreeBenefitItem, price: number, followOpen: boolean, onConfirm: (dialog: ModalDialog) => void): ModalDialog {
  const tail = followOpen ? ' Ya no podrá agendar la cita de seguimiento sin costo.' : '';
  return openDialog({
    id: 'refund-dialog',
    title: `¿Solicitar el reembolso del caso ${c.folio}?`,
    body: [el('p', { text: `Se le reembolsan ${formatMoney(price)} (100% del pago de la consulta) en línea y el caso se cierra.${tail}` })],
    confirmText: 'Solicitar reembolso',
    cancelText: 'Volver',
    onConfirm,
  });
}
