// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Entry point of «Mis datos»: loads the health profile and wires every write (D-61; D-64; D-66). xd
import '../style.css';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { accountActions } from './account-actions.js';
import { healthActions } from './health-actions.js';
import { personalActions } from './personal-actions.js';
import type { Ctx } from './run.js';
import { rememberedEmail } from './session.js';
import { state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('datos');

if (frame) {
  const { main, live, self } = frame;
  const ctx: Ctx = {
    update: () => keepFocus(main, () => render(main, actions)),
    focus: (id) => document.getElementById(id)?.focus(),
    say: (text) => { live.textContent = text; },
  };
  const actions: ViewActions = {
    onRetry: load,
    personal: personalActions(ctx),
    health: healthActions(ctx),
    account: accountActions(ctx),
  };

  function load(): void {
    state.status = 'loading';
    ctx.update();
    api.health()
      .then((profile) => {
        state.profile = profile;
        state.name = self.name;
        state.birth = self.birthDate;
        state.email = rememberedEmail();
        state.status = 'ready';
        ctx.say('Sus datos están cargados.');
      })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); ctx.say(state.error); })
      .finally(ctx.update);
  }

  load();
}
