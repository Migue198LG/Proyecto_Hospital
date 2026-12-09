// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The cancellation request as a modal on the Solicitudes page: the appointment, the required reason, «Enviar solicitud» and «Volver» (D-122). xd
import { el } from '../../../../ui/dom.js';
import { type Appt } from '../../comun/citas.js';
import { openDialog, type ConfirmDialog } from '../../comun/dialogo.js';
import { errorText } from '../../comun/fallo.js';
import { dateInSentence, timeRange } from '../../comun/fechas.js';
import { reasonError, reasonField } from '../../comun/motivo.js';
import { busy } from '../../comun/piezas.js';

export interface RequestDialogProps {
  send: (reason: string) => Promise<void>;
  onSent: () => void;
}

export function openRequestDialog(a: Appt, p: RequestDialogProps): void {
  let reason = '';
  const field = reasonField({ id: 'motivo', rows: 3, value: '', error: '', onInput: (v) => { reason = v; } });

  async function submit(d: ConfirmDialog): Promise<void> {
    const text = reason.trim();
    const error = reasonError(text);
    field.setError(error);
    if (error) {
      field.textarea.focus();
      return;
    }
    d.setError('');
    // Escape must not close the dialog while the send runs, or a failure would have nowhere to show. xd
    const keepOpen = (e: Event): void => e.preventDefault();
    d.root.addEventListener('cancel', keepOpen);
    try {
      await busy(d.confirm, 'Enviando…', () => p.send(text));
      d.root.removeEventListener('cancel', keepOpen);
      d.close();
      p.onSent();
    } catch (e) {
      d.root.removeEventListener('cancel', keepOpen);
      d.setError(`No se envió la solicitud. ${errorText(e)}`);
    }
  }

  openDialog({
    id: 'pedir-cancelacion',
    title: `¿Enviar la solicitud de cancelación de la cita de ${a.patient}?`,
    body: [el('p', { text: `Cita ${a.folio}, ${dateInSentence(a.start)}, ${timeRange(a.start, a.end)}.` }), field.root],
    confirmText: 'Enviar solicitud',
    onConfirm: (d) => void submit(d),
  });
}
