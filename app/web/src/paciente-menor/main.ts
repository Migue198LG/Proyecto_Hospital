// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Entry point of «Información del menor» (D-34; D-67; D-133): loads the person and wires every write with its visible error. xd
import '../style.css';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { healthActions, type Ctx } from './actions.js';
import { accessEnded } from './errors.js';
import { minorId, state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('menores');

if (frame) {
  const { main, live, self } = frame;
  // Without a valid ?id the page shows the ended state and never asks the API; the id 0 is never sent. xd
  const id = minorId ?? 0;
  const update = (): void => keepFocus(main, () => render(main, self.name, actions));
  const focus = (target: string): void => document.getElementById(target)?.focus();
  const say = (text: string): void => { live.textContent = text; };

  function end(): void {
    state.status = 'ended';
    state.busy = false;
    say('El acceso a este expediente terminó.');
    update();
    focus('page-title');
  }

  function reload(): void {
    update();
    Promise.all([api.minors(), api.health(id)])
      .then(([minors, profile]) => {
        state.minor = minors.find((m) => m.patientId === id);
        state.health = profile;
        if (!state.minor) state.status = 'ended';
      })
      .catch((error: unknown) => { if (accessEnded(error)) state.status = 'ended'; })
      .finally(() => {
        if (state.status === 'ended') return end();
        update();
        focus('notice');
      });
  }

  const ctx: Ctx = { id, update, focus, say, reload, end };

  // A result is read once; a second click hides it, and after a failure the same button reads it again. xd
  function onResult(requestId: number): void {
    const known = state.results[requestId];
    if (state.showing === requestId && known?.kind !== 'failed') {
      state.showing = undefined;
      update();
      return;
    }
    state.showing = requestId;
    if (known?.kind === 'ready' || known?.kind === 'loading') return update();
    state.results[requestId] = { kind: 'loading' };
    say('Cargando el resultado…');
    update();
    api.serviceResult(requestId, id)
      .then((result) => {
        state.results[requestId] = { kind: 'ready', result };
        say(`Resultado de ${result.service}: ${result.summary ?? 'disponible.'}`);
      })
      .catch((error: unknown) => {
        if (accessEnded(error)) return end();
        state.results[requestId] = { kind: 'failed', text: errorText(error) };
        say(`No se pudo cargar el resultado. ${errorText(error)}`);
      })
      .finally(() => { if (state.status !== 'ended') update(); });
  }

  const actions: ViewActions = { ...healthActions(ctx), onResult, onRetry: () => load(true) };

  function load(moveFocus: boolean): void {
    state.status = 'loading';
    update();
    Promise.all([api.minors(), api.health(id), api.patientAppointments(id), api.patientServices(id)])
      .then(([minors, health, appointments, services]) => {
        state.minor = minors.find((m) => m.patientId === id);
        state.health = health;
        state.appointments = appointments;
        state.services = services;
        // The own record or anyone not in «Mis menores» is not a linked person (D-133). xd
        state.status = state.minor ? 'ready' : 'ended';
      })
      .catch((error: unknown) => {
        state.status = accessEnded(error) ? 'ended' : 'failed';
        state.error = errorText(error);
      })
      .finally(() => {
        if (state.status === 'ended') return end();
        say(state.status === 'ready' ? 'Información cargada.' : `No se pudo cargar la información. ${state.error}`);
        update();
        if (moveFocus) focus(state.status === 'ready' ? 'page-title' : 'retry');
      });
  }

  if (minorId === undefined) end();
  else load(false);
}
