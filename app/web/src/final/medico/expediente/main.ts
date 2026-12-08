// Owner: team front-medico (UI-D03). Other teams change this file only through a reviewed PR. xd
// Expediente: read-only record of a patient with a paid appointment, from 24 hours before it until its consultation closes (D-24; D-142). xd
import '../../../style.css';
import { el } from '../../../ui/dom.js';
import { showFailure } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { param } from '../comun/reglas.js';
import { loadRecord } from './state.js';
import { render } from './view.js';

async function load(frame: DoctorFrame): Promise<void> {
  frame.main.replaceChildren(el('p', { class: 'text-ink-soft', text: 'Cargando…' }));
  frame.live.textContent = 'Cargando…';
  try {
    render(frame.main, await loadRecord(param('cita'), param('dia')));
    frame.live.textContent = 'Expediente cargado.';
  } catch (error) {
    showFailure(frame.main, frame.live, error, () => void load(frame));
  }
}

const frame = await mountDoctorFrame('consultas');
if (frame) await load(frame);
