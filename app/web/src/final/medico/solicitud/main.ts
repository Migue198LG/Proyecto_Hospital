// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Entry point of one cancellation request: doctor frame, finds the appointment and the request, and sends the reason (D-122). xd
import '../../../style.css';
import { findAppointment, forgetDays } from '../comun/citas.js';
import { sendRequest, showUnread } from '../comun/envio.js';
import { showFailure } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { busy } from '../comun/piezas.js';
import { reasonError } from '../comun/motivo.js';
import { param } from '../comun/reglas.js';
import { loadRequests } from '../comun/solicitudes.js';
import { state } from './state.js';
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
  state.error = reasonError(reason);
  if (state.error) return draw(frame, state.error);
  const r = await busy(button, 'Enviando…', () => sendRequest(folio, reason, reload));
  if (r.sent) state.reason = '';
  // Once the lists are read again, the page itself says whether the request is there. xd
  if (r.reloadError !== undefined) return showUnread(frame, r, () => void start(frame));
  state.outcome = { kind: r.sent ? 'ok' : 'error', text: r.text };
  draw(frame, r.text);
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
