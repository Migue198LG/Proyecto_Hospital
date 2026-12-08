// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// Entry point of «Revisión y pago»: pays the purchase online, simulated (D-38; D-83; D-138; D-145).
import '../style.css';
import { api, ApiClientError } from '../api.js';
import { clearServices } from '../paciente-comun/draft.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { keepFocus } from '../ui/controls.js';
import { draft, state, total, type Phase } from './state.js';
import { render } from './view.js';

const ready = Boolean(draft && draft.lines.length && draft.lines.every((l) => l.startAt));
if (!ready) location.replace(draft?.lines.length ? '/final/paciente/servicios-horario.html' : '/final/paciente/comprar-servicios.html');
const frame = ready ? await mountPatientFrame('servicios') : undefined;

if (frame && draft) {
  const { main, live, people } = frame;
  const d = draft;
  // The payment's own errors are about the purchase (a price changed, an hour no longer valid): they are shown as they come.
  const phaseOf = (error: unknown): Phase => (error instanceof ApiClientError && error.code !== 'DB_UNAVAILABLE' && error.code !== 'INTERNAL_ERROR' ? 'changed' : 'noanswer');
  const update = (): void => keepFocus(main, () => render(main, people, d, { onPay: () => void pay(false), onDecline: () => void pay(true) }));

  async function pay(declined: boolean): Promise<void> {
    if (state.phase === 'verifying') return;
    state.phase = 'verifying';
    live.textContent = 'Verificando su pago.';
    update();
    try {
      const r = await api.purchaseServices({
        patientId: d.patientId, expectedTotal: total(), simulate: declined ? 'declined' : undefined,
        lines: d.lines.map((l) => ({ serviceId: l.serviceId, specialtyId: l.specialtyId, startAt: l.startAt })),
      }, crypto.randomUUID());
      if (r.outcome === 'matched' && r.folio) {
        clearServices();
        location.href = `/final/paciente/servicios-comprobante.html?folio=${encodeURIComponent(r.folio)}&nueva=1`;
        return;
      }
      state.phase = 'declined';
    } catch (error) {
      state.phase = phaseOf(error);
      state.message = error instanceof Error ? error.message : '';
    }
    live.textContent = '';
    update();
    document.getElementById('notice')?.focus();
  }

  update();
}
