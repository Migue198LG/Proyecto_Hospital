// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// Entry point of Agenda: doctor frame, loads this week and the next one (Monday to Sunday) and wires the tabs. xd
import '../../../style.css';
import { loadDays } from '../comun/citas.js';
import { showFailure } from '../comun/fallo.js';
import { dayRange, todayKey, weekStart } from '../comun/fechas.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { loadRequests } from '../comun/solicitudes.js';
import { selectTab, type AgendaTab } from './state.js';
import { render } from './view.js';

function draw(frame: DoctorFrame): void {
  render(frame.main, (tab: AgendaTab) => {
    selectTab(tab);
    draw(frame);
  });
}

function load(frame: DoctorFrame): void {
  frame.live.textContent = 'Cargando…';
  Promise.all([loadDays(dayRange(weekStart(todayKey()), 14)), loadRequests()])
    .then(() => {
      draw(frame);
      frame.live.textContent = 'Agenda cargada.';
    })
    .catch((error: unknown) => showFailure(frame.main, frame.live, error, () => load(frame)));
}

const frame = await mountDoctorFrame('agenda');
if (frame) {
  load(frame);
}
