// Owner: team front-admin (UI-A09). Other teams change this file only through a reviewed PR.
// Entry point of «Expedientes»: opens a patient's record by number.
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
    onSearch: () => { void open(); },
  }));

  async function open(): Promise<void> {
    const id = Number(state.patientId);
    state.patientError = Number.isInteger(id) && id > 0 ? undefined : 'Escriba el número de paciente.';
    if (state.patientError) { update(); focusFirstError(main); return; }
    Object.assign(state, { status: 'loading', record: undefined });
    update();
    try {
      state.record = await api.patientRecord(id);
      state.status = 'ready';
      live.textContent = `Expediente de ${state.record.header.fullName}.`;
    } catch (error) {
      state.status = 'failed';
      state.error = errorText(error);
      live.textContent = state.error;
    }
    update();
  }

  update();
}
