// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// Recetas: only the prescriptions this doctor issued (D-142), newest first, searchable by patient or folio. xd
import '../../../style.css';
import { el } from '../../../ui/dom.js';
import { showFailure } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { loadAll } from './state.js';
import { render } from './view.js';

async function load(frame: DoctorFrame): Promise<void> {
  frame.main.replaceChildren(el('p', { class: 'text-ink-soft', text: 'Cargando…' }));
  frame.live.textContent = 'Cargando…';
  try {
    await loadAll();
    render(frame.main, frame.live);
    frame.live.textContent = 'Recetas cargadas.';
  } catch (error) {
    showFailure(frame.main, frame.live, error, () => void load(frame));
  }
}

const frame = await mountDoctorFrame('recetas');
if (frame) await load(frame);
