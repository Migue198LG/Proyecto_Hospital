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

  // Only the latest day asked for is drawn; a late answer is discarded xd
  let seq = 0;
  function load(): void {
    if (!state.date) return;
    const mine = ++seq;
    state.status = 'loading';
    update();
    api.arrivalRegistry(state.date)
      .then((items) => {
        if (mine !== seq) return;
        state.items = items;
        state.status = 'ready';
        live.textContent = `${items.length} registros.`;
      })
      .catch((error: unknown) => {
        if (mine !== seq) return;
        state.status = 'failed';
        state.error = errorText(error);
        live.textContent = state.error;
      })
      .finally(() => { if (mine === seq) update(); });
  }

  load();
}
