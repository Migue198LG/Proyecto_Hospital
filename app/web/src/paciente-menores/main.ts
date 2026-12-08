// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Entry point of «Mis menores»: the linked minors, with link, relink and unlink (D-34; D-67; D-133). xd
import '../style.css';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { createActions, readMinors, type Ui } from './actions.js';
import { state } from './state.js';
import { render } from './view.js';

const frame = await mountPatientFrame('menores');

const countText = (n: number): string => (n === 0 ? 'No tiene menores vinculados.' : n === 1 ? 'Tiene 1 menor vinculado.' : `Tiene ${n} menores vinculados.`);

if (frame) {
  const ui: Ui = { main: frame.main, live: frame.live };
  const update = (): void => keepFocus(ui.main, () => render(ui.main, actions));
  const actions = createActions(ui, update, load);

  function load(): void {
    state.status = 'loading';
    update();
    readMinors()
      .then(() => { state.status = 'ready'; ui.live.textContent = countText(state.minors.length); })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); ui.live.textContent = state.error; })
      .finally(update);
  }

  load();
}
