// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Entry point of Solicitudes: doctor frame, loads the requests and the day lists of today and the next 30 days, then draws the lists. xd
import '../../../style.css';
import { loadDays } from '../comun/citas.js';
import { AHEAD_DAYS } from '../comun/constantes.js';
import { showFailure } from '../comun/fallo.js';
import { dayRange, todayKey } from '../comun/fechas.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { loadRequests, requests } from '../comun/solicitudes.js';
import { filterMessage, matches, selectFilter, type RequestFilter } from './state.js';
import { render } from './view.js';

function draw(frame: DoctorFrame, message: string): void {
  render(frame.main, (filter: RequestFilter) => {
    selectFilter(filter);
    draw(frame, filterMessage(requests().filter(matches).length));
    document.getElementById('filtro-estado')?.focus();
  });
  frame.live.textContent = message;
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
