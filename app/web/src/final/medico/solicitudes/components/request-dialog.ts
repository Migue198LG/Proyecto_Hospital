// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The cancellation request as a modal on the Solicitudes page: the appointment, the required reason, «Enviar solicitud» and «Volver» (D-122). xd
import { el } from '../../../../ui/dom.js';
import { type Appt } from '../../comun/citas.js';
import { openDialog, type ConfirmDialog } from '../../comun/dialogo.js';
import type { SendResult } from '../../comun/envio.js';
import { dateInSentence, timeRange } from '../../comun/fechas.js';
import { reasonError, reasonField } from '../../comun/motivo.js';
import { busy } from '../../comun/piezas.js';

export interface RequestDialogProps {
  send: (reason: string) => Promise<SendResult>;
  /** True when, with the lists just read, the request can be sent again. xd */
  canRetry: () => boolean;
  /** The dialog is closed and the page shows the result. xd */
  onSettled: (r: SendResult) => void;
}

// The reason of a request that was not sent, by appointment folio: the dialog opens again with it while the page is open. xd
const unsent = new Map<string, string>();

export function openRequestDialog(a: Appt, p: RequestDialogProps): void {
  let reason = unsent.get(a.folio) ?? '';
  const field = reasonField({ id: 'motivo', rows: 3, value: reason, error: '', onInput: (v) => { reason = v; } });

  async function submit(d: ConfirmDialog): Promise<void> {
    const text = reason.trim();
    const error = reasonError(text);
    field.setError(error);
    if (error) {
      field.textarea.focus();
      return;
    }
    d.setError('');
    d.setLocked(true);
    const result = await busy(d.confirm, 'Enviando…', () => p.send(text)).finally(() => d.setLocked(false));
    if (result.sent) unsent.delete(a.folio);
    else unsent.set(a.folio, text);
    // The dialog keeps the reason for another try; when there is nothing to retry, or it was closed anyway, the page tells the result. xd
    if (d.root.open && !result.sent && result.reloadError === undefined && p.canRetry()) {
      d.setError(result.text);
      d.confirm.focus();
      return;
    }
    if (d.root.open) d.close();
    p.onSettled(result);
  }

  openDialog({
    id: 'pedir-cancelacion',
    title: `¿Enviar la solicitud de cancelación de la cita de ${a.patient}?`,
    // The hour already ends in «m.», so the sentence adds no period. xd
    body: [el('p', { text: `Cita ${a.folio}, ${dateInSentence(a.start)}, ${timeRange(a.start, a.end)}` }), field.root],
    confirmText: 'Enviar solicitud',
    onConfirm: (d) => void submit(d),
  });
}
