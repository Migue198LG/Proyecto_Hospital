// Owner: team front-paciente (UI-P06). Other teams change this file only through a reviewed PR.
// Entry point of «Cancelar cita». Services are not cancelable (D-78).
import '../style.css';
import { api, ApiClientError } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { findAppointment } from '../paciente-comun/records.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { folio, state } from './state.js';
import { render } from './view.js';

const frame = await mountPatientFrame('citas');

if (frame) {
  const { main, live, people } = frame;
  const update = (): void => keepFocus(main, () => render(main, onCancel));

  async function load(): Promise<void> {
    const a = await findAppointment(people, folio);
    if (!a) return void (state.status = 'missing');
    const pid = a.person.patientId;
    const [preview, detail] = await Promise.all([api.cancellationPreview(a.folio, pid), api.paymentDetail(a.folio, pid).catch(() => undefined)]);
    Object.assign(state, { appointment: a, preview, paidAt: detail?.paidAt ?? '', status: 'ready' });
  }

  function onCancel(): void {
    const a = state.appointment;
    if (!a || state.sending) return;
    state.sending = true;
    state.failed = '';
    update();
    api.cancelAppointment(a.folio, a.person.patientId)
      .then(async (r) => {
        const refunds = r.refundAmount > 0 ? await api.patientRefunds(a.person.patientId).catch(() => []) : [];
        state.done = { percent: r.refundPercent, amount: r.refundAmount, refundId: refunds.find((x) => x.folio === a.folio)?.refundId };
        live.textContent = `La cita ${a.folio} quedó cancelada.`;
      })
      .catch((error: unknown) => {
        const code = error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR';
        state.failed = code === 'CANCEL_AFTER_START' ? 'No se puede cancelar: la cita ya empezó. No se cambió nada.'
          : code === 'INTERNAL_ERROR' ? 'No se pudo cancelar la cita. Revise su conexión. Antes de intentar de nuevo, revise en «Citas» si la cita ya quedó cancelada.'
            : 'Esta cita ya no se puede cancelar. Su estado cambió; revísela en «Citas».';
      })
      .finally(() => {
        state.sending = false;
        update();
        document.getElementById(state.done ? 'done-msg' : 'failed')?.focus();
      });
  }

  update();
  load()
    .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
    .finally(update);
}
