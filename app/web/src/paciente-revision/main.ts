// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Entry point of «Revisión»: confirms the appointment, or the free follow-up of a case (D-80), and opens its receipt.
import '../style.css';
import { api, ApiClientError } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { clearBooking, saveBooking } from '../paciente-comun/draft.js';
import { keepFocus } from '../ui/controls.js';
import { backHref, startAt, state, type Outcome } from './state.js';
import { render } from './view.js';

const d = state.draft;
if (!d || d.start < 0) location.replace(backHref(d));

const frame = d && d.start >= 0 ? await mountPatientFrame('agendar') : undefined;

if (frame && d) {
  const { main, live, people } = frame;
  const draft = d;
  const outcomeOf = (error: unknown): Outcome => {
    const code = error instanceof ApiClientError ? error.code : undefined;
    if (code === 'SLOT_TAKEN' || code === 'OUTSIDE_DOCTOR_SCHEDULE' || code === 'TOO_SOON_48H') return 'taken';
    return code === 'PENDING_WITH_SAME_DOCTOR' ? 'pending' : 'failed';
  };
  const update = (): void => keepFocus(main, () => render(main, people, d, {
    onConfirm() { void confirm(); },
    // The taken hour is dropped so «Agendar consulta» asks for another one.
    onOtherHour() { saveBooking({ ...d, start: -1 }); },
  }));

  async function confirm(): Promise<void> {
    if (state.sending) return;
    state.sending = true;
    state.outcome = '';
    update();
    try {
      const { caseId, patientId, doctorId, specialtyId } = draft;
      const folio = caseId
        ? (await api.bookFreeOwn(caseId, { patientId, doctorId, startAt: startAt(draft) })).folio
        : (await api.bookAppointment({ patientId, doctorId, specialtyId, startAt: startAt(draft) })).folio;
      clearBooking();
      location.href = `/final/paciente/agendar-comprobante.html?folio=${encodeURIComponent(folio)}&nueva=1`;
    } catch (error) {
      state.sending = false;
      state.outcome = outcomeOf(error);
      update();
      live.textContent = 'No se creó la cita.';
      document.getElementById('notice')?.focus();
    }
  }

  update();
}
