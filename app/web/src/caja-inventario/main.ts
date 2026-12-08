// Owner: team front-caja (UI-K06). Other teams change this file only through a reviewed PR.
// Entry point of «Existencias»: loads the medications and filters them as the cashier types.
import '../style.css';
import { api } from '../api.js';
import { mountFrame } from '../caja-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('inventario');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onFilter: (v) => { state.filter = v; update(); },
    onRetry: () => { void load(); },
  }));

  async function load(): Promise<void> {
    state.status = 'loading';
    update();
    try {
      state.medications = await api.cashierMedications();
      state.status = 'ready';
    } catch (error) {
      state.status = 'failed';
      state.error = errorText(error);
      live.textContent = state.error;
    }
    update();
  }

  void load();
}
