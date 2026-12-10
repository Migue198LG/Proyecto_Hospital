// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Entry point of Solicitudes: doctor frame, loads the requests and the day lists of today and the next 30 days, then draws the lists. xd
import '../../../style.css';
import { appointment, forgetDays, loadDays, type Appt } from '../comun/citas.js';
import { AHEAD_DAYS } from '../comun/constantes.js';
import { sendRequest, showUnread, type SendResult } from '../comun/envio.js';
import { showFailure } from '../comun/fallo.js';
import { dayRange, todayKey } from '../comun/fechas.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { cancellable } from '../comun/reglas.js';
import { loadRequests, requestOf, requests } from '../comun/solicitudes.js';
import { message } from '../../../ui/controls.js';
import { openRequestDialog } from './components/request-dialog.js';
import { filterMessage, matches, selectFilter, type RequestFilter } from './state.js';
import { render } from './view.js';

async function reload(): Promise<void> {
  forgetDays();
  const today = todayKey();
  await Promise.all([loadRequests(), loadDays([today, ...dayRange(today, AHEAD_DAYS)])]);
}

function canRetry(folio: string): boolean {
  const a = appointment(folio);
  return a !== undefined && cancellable(a) && !requestOf(folio);
}

function draw(frame: DoctorFrame, message: string): void {
  render(
    frame.main,
    (filter: RequestFilter) => {
      selectFilter(filter);
      draw(frame, filterMessage(requests().filter(matches).length));
      document.getElementById('filtro-estado')?.focus();
    },
    (a: Appt) => openRequestDialog(a, {
      send: (reason) => sendRequest(a.folio, reason, reload),
      canRetry: () => canRetry(a.folio),
      onSettled: (r) => settled(frame, r),
    }),
  );
  frame.live.textContent = message;
}

// The lists were read after the send, so the page shows what the server holds; the opener button may be gone, so the focus goes to the
// sent requests, or to the error. xd
function settled(frame: DoctorFrame, r: SendResult): void {
  if (r.reloadError !== undefined) return showUnread(frame, r, () => load(frame));
  draw(frame, r.text);
  const heading = document.getElementById('solicitudes-enviadas');
  const box = message(r.sent ? 'ok' : 'error', r.text);
  heading?.after(box);
  (r.sent ? heading : box)?.focus();
}

function load(frame: DoctorFrame): void {
  frame.live.textContent = 'Cargando…';
  reload()
    .then(() => draw(frame, 'Solicitudes cargadas.'))
    .catch((error: unknown) => showFailure(frame.main, frame.live, error, () => load(frame)));
}

const frame = await mountDoctorFrame('solicitudes');
if (frame) load(frame);
