// Owner: team front-paciente (UI-P04). Other teams change this file only through a reviewed PR.
// Entry point of «Comprobante de cita»: reads the appointment and pays it online, simulated (D-38; D-138; D-145).
import '../style.css';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { announcePdf, appointmentPdf } from '../paciente-comun/pdf.js';
import { findAppointment } from '../paciente-comun/records.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { folio, phaseOf, state, type Phase } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('agendar');

if (frame) {
  const { main, live, people } = frame;
  // Read through a call: the awaits below change the phase, which TypeScript's narrowing cannot see.
  const now = (): Phase => state.phase;
  const update = (): void => keepFocus(main, () => render(main, people, actions));
  const actions: ViewActions = {
    onPay() { void pay(false); },
    onDecline() { void pay(true); },
    onCopy() {
      navigator.clipboard.writeText(state.appointment?.paymentReference ?? '')
        .then(() => { state.copied = 'ok'; }, () => { state.copied = 'no'; })
        .finally(update);
    },
    onPdf() { if (state.appointment) announcePdf(appointmentPdf(state.appointment.folio, state.appointment.person.patientId), state.appointment.folio, live, update); },
    onRetry: load,
  };

  async function readPaidAt(): Promise<void> {
    const a = state.appointment;
    if (!a || state.phase !== 'paid' || state.paidAt) return;
    state.paidAt = (await api.paymentDetail(a.folio, a.person.patientId).catch(() => undefined))?.paidAt ?? undefined;
  }

  // Reads the stored appointment again: only its status says whether it was paid (D-145).
  async function reread(): Promise<void> {
    const a = await findAppointment(people, folio);
    state.appointment = a;
    const phase = a ? phaseOf(a) : 'missing';
    if (a && !phase) {
      location.replace(`/final/paciente/citas.html?folio=${encodeURIComponent(folio)}`);
      return;
    }
    state.phase = phase ?? 'missing';
    await readPaidAt();
  }

  async function pay(declined: boolean): Promise<void> {
    const a = state.appointment;
    if (!a || state.phase === 'verifying') return;
    state.phase = 'verifying';
    live.textContent = 'Verificando su pago.';
    update();
    try {
      const r = await api.payAppointment(a.folio, { patientId: a.person.patientId, simulate: declined ? 'declined' : undefined }, crypto.randomUUID());
      if (r.outcome === 'declined') state.phase = 'declined';
      else if (r.outcome === 'late') state.phase = 'expired';
      else {
        await reread();
        state.paidAt = r.paidAt ?? state.paidAt;
        state.justPaid = now() === 'paid';
      }
    } catch {
      await reread().catch(() => undefined);
      if (now() === 'pending' || now() === 'verifying') state.phase = 'noanswer';
    }
    live.textContent = now() === 'paid' ? 'Pago verificado. Su cita está en estado Pagada pendiente por atender.' : '';
    update();
    document.getElementById(now() === 'paid' ? 'title' : now() === 'expired' ? 'notice' : 'due-title')?.focus();
  }

  function load(): void {
    state.phase = 'loading';
    update();
    reread()
      .catch((error: unknown) => { state.phase = 'failedLoad'; state.error = errorText(error); })
      .finally(update);
  }

  load();
}
