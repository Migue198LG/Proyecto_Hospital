// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Entry point of Solicitudes: doctor frame, loads the requests and the day lists of today and the next 30 days, then draws the lists. xd
import '../../../style.css';
import { forgetDays, loadDays, type Appt } from '../comun/citas.js';
import { AHEAD_DAYS } from '../comun/constantes.js';
import { showFailure } from '../comun/fallo.js';
import { dayRange, todayKey } from '../comun/fechas.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { loadRequests, requests } from '../comun/solicitudes.js';
import { message } from '../../../ui/controls.js';
import { doctorApi } from '../../../api-medico.js';
import { openRequestDialog } from './components/request-dialog.js';
import { filterMessage, matches, selectFilter, type RequestFilter } from './state.js';
import { render } from './view.js';

function draw(frame: DoctorFrame, message: string): void {
  render(
    frame.main,
    (filter: RequestFilter) => {
      selectFilter(filter);
      draw(frame, filterMessage(requests().filter(matches).length));
      document.getElementById('filtro-estado')?.focus();
    },
    (a: Appt) => openRequestDialog(a, {
      send: async (reason) => { await doctorApi.requestCancellation({ folio: a.folio, reason }); },
      onSent: () => void afterSend(frame),
    }),
  );
  frame.live.textContent = message;
}

// Reads the requests and the days again so the lists show what the server holds; the opener button is gone after the redraw, so the focus
// goes to the sent requests. xd
async function afterSend(frame: DoctorFrame): Promise<void> {
  forgetDays();
  const today = todayKey();
  try {
    await Promise.all([loadRequests(), loadDays([today, ...dayRange(today, AHEAD_DAYS)])]);
  } catch (error) {
    return showFailure(frame.main, frame.live, error, () => load(frame));
  }
  draw(frame, 'Solicitud enviada a recepción.');
  document.getElementById('solicitudes-enviadas')?.after(message('ok', 'Solicitud enviada a recepción.'));
  document.getElementById('solicitudes-enviadas')?.focus();
}

function load(frame: DoctorFrame): void {
  frame.live.textContent = 'Cargando…';
  const today = todayKey();
  Promise.all([loadRequests(), loadDays([today, ...dayRange(today, AHEAD_DAYS)])])
    .then(() => draw(frame, 'Solicitudes cargadas.'))
    .catch((error: unknown) => showFailure(frame.main, frame.live, error, () => load(frame)));
}

const frame = await mountDoctorFrame('solicitudes');
if (frame) load(frame);
