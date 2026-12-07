// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Entry point of one cancellation request: doctor frame, finds the appointment and the request, and sends the reason (D-122). xd
import '../../../style.css';
import { doctorApi } from '../../../api-medico.js';
import { findAppointment, forgetDays } from '../comun/citas.js';
import { errorText, showFailure } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { busy } from '../comun/piezas.js';
import { param } from '../comun/reglas.js';
import { loadRequests } from '../comun/solicitudes.js';
import { MAX_REASON, state } from './state.js';
import { render } from './view.js';

const folio = param('cita');

async function reload(): Promise<void> {
  forgetDays();
  // An address without a folio has nothing to look for: the page says the appointment was not found, without reading 60 days. xd
  if (!folio) {
    state.appt = undefined;
    return;
  }
  const [appt] = await Promise.all([findAppointment(folio, param('dia')), loadRequests()]);
  state.appt = appt;
}

function draw(frame: DoctorFrame, message: string): void {
  render(frame.main, folio, {
    onInput: (value) => { state.reason = value; },
    onSubmit: (button) => void send(frame, button),
  });
  frame.live.textContent = message;
  const target = state.error ? 'textarea' : '[role="alert"], [tabindex="-1"]';
  frame.main.querySelector<HTMLElement>(target)?.focus();
}

// Sends the request, then reads the appointment and the requests again so the page shows what the server holds. xd
async function send(frame: DoctorFrame, button: HTMLButtonElement): Promise<void> {
  const reason = state.reason.trim();
  state.outcome = null;
  state.error = reason ? '' : 'Escriba el motivo.';
  if (reason.length > MAX_REASON) state.error = `El motivo admite hasta ${MAX_REASON} caracteres.`;
  if (state.error) return draw(frame, state.error);
  try {
    await busy(button, 'Enviando…', () => doctorApi.requestCancellation({ folio, reason }));
    state.outcome = { kind: 'ok', text: 'Solicitud enviada a recepción.' };
    state.reason = '';
  } catch (error) {
    state.outcome = { kind: 'error', text: `No se envió la solicitud. ${errorText(error)}` };
  }
  try {
    await reload();
  } catch (error) {
    return showFailure(frame.main, frame.live, error, () => void start(frame));
  }
  draw(frame, state.outcome.text);
}

async function start(frame: DoctorFrame): Promise<void> {
  frame.live.textContent = 'Cargando…';
  try {
    await reload();
  } catch (error) {
    return showFailure(frame.main, frame.live, error, () => void start(frame));
  }
  draw(frame, 'Solicitud cargada.');
}

const frame = await mountDoctorFrame('solicitudes');
if (frame) await start(frame);
