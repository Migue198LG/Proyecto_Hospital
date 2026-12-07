// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// Entry point of «Expedientes»: reads one patient's record by number.
import '../style.css';
import { api } from '../api.js';
import { mountFrame } from '../admin-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('expedientes');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onPatient: (v) => { state.patientId = v; },
    onSearch: () => { void search(); },
  }));

  async function search(): Promise<void> {
    const id = Number(state.patientId);
    state.error = Number.isInteger(id) && id > 0 ? undefined : 'Escriba el número de paciente.';
    if (state.error) { update(); focusFirstError(main); return; }
    state.status = 'loading';
    update();
    try {
      state.record = await api.patientRecord(id);
      state.status = 'ready';
      live.textContent = `Expediente de ${state.record.header.fullName}.`;
    } catch (error) {
      state.status = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    update();
    if (state.status === 'ready') document.getElementById('expediente')?.focus();
  }

  update();
}
