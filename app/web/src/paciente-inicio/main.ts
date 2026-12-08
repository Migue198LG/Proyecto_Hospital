// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// Entry point of the patient's home.
import '../style.css';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { loadRecords } from '../paciente-comun/records.js';
import { errorText } from '../ui/controls.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountPatientFrame('inicio');

if (frame) {
  const { main, live, self, people } = frame;
  const update = (): void => render(main, self, people, load);

  function load(): void {
    state.status = 'loading';
    update();
    loadRecords(people)
      .then((records) => {
        state.records = records;
        state.status = 'ready';
        live.textContent = 'Inicio cargado.';
      })
      .catch((error: unknown) => {
        state.status = 'failed';
        state.error = errorText(error);
        live.textContent = state.error;
      })
      .finally(update);
  }

  load();
}
