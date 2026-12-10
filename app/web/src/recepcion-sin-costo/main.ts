// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Entry point of «Citas sin costo»: finds the patient's benefits and books one for a doctor, day and start.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('sin-costo');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onPatient: (v) => { state.patientId = v; },
    onSearch: () => { void search(); },
  }));

  // Only the latest search is drawn; a late answer for another patient is discarded xd
  let seq = 0;
  async function search(): Promise<void> {
    const id = Number(state.patientId);
    state.patientError = Number.isInteger(id) && id > 0 ? undefined : 'Escriba el número de paciente.';
    if (state.patientError) { update(); focusFirstError(main); return; }
    state.status = 'loading';
    update();
    const mine = ++seq;
    try {
      const benefits = await api.freeBenefits(id);
      if (mine !== seq) return;
      state.benefits = benefits;
      state.status = 'ready';
      live.textContent = `${state.benefits.length} resultado(s).`;
    } catch (error) {
      if (mine !== seq) return;
      state.status = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    update();
  }

  // «Volver a Citas sin costo» returns here with the patient number in the address xd
  const wanted = new URLSearchParams(location.search).get('paciente') ?? '';
  if (wanted) { state.patientId = wanted; void search(); } else update();
}
