// Owner: team front-recepcion (UI-R06). Other teams change this file only through a reviewed PR.
// Entry point of «Registro del día»: mounts the frame and loads the chosen day.
import '../style.css';
import { api } from '../api.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('registro');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, { onDate: (v) => { state.date = v; }, onSearch: load }));

  function load(): void {
    if (!state.date) return;
    state.status = 'loading';
    update();
    api.arrivalRegistry(state.date)
      .then((items) => {
        state.items = items;
        state.status = 'ready';
        live.textContent = `${items.length} registros.`;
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
