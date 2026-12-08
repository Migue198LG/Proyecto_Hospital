// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The page flows around the state: draw, reload, start and the actions the views call. xd
import { doctorApi } from '../../../api-medico.js';
import { forgetDays } from '../comun/citas.js';
import { errorText, showFailure } from '../comun/fallo.js';
import type { DoctorFrame } from '../comun/marco.js';
import { busy } from '../comun/piezas.js';
import { askClose, askIncomplete } from './close.js';
import { load } from './load.js';
import { save, schedule } from './save.js';
import { state, type Actions, type Notice, type Page } from './state.js';
import { render } from './view.js';

const RELOADED: Notice = { kind: 'warn', text: 'Se cargó la versión guardada más reciente. Revise sus últimos cambios antes de seguir.' };

export function createPage(frame: DoctorFrame): Page {
  const actions: Actions = {
    start: async (button) => {
      try {
        await busy(button, 'Iniciando…', () => doctorApi.startConsultation(state.folio));
      } catch (error) {
        return page.redraw({ kind: 'alert', text: `No se pudo iniciar la consulta. ${errorText(error)}` });
      }
      // Started: the form is read again from the server; a failed read shows the page error, never a false «no se pudo iniciar». xd
      return page.reloadQuietly();
    },
    edited: () => {
      if (state.problem === 'bad_number') state.problem = 'none';
      state.dirty = true;
      state.bar?.update();
      schedule(page);
    },
    retrySave: () => void save(page),
    reloadSaved: async () => {
      clearTimeout(state.timer);
      try {
        await load();
      } catch (error) {
        return showFailure(frame.main, frame.live, error, () => void page.reloadQuietly());
      }
      return page.redraw(RELOADED);
    },
    askClose: () => askClose(page),
    askIncomplete: () => askIncomplete(page),
  };

  const page: Page = {
    frame,
    redraw: (notice) => {
      state.notice = notice;
      render(frame, actions);
      if (notice?.kind === 'alert') frame.main.querySelector<HTMLElement>('[role="alert"]')?.focus();
    },
    reloadWith: async (error) => {
      clearTimeout(state.timer);
      try {
        const extra = await load();
        page.redraw({ kind: 'alert', text: [errorText(error), extra?.text].filter(Boolean).join(' ') });
      } catch (failure) {
        showFailure(frame.main, frame.live, failure, () => void page.reloadQuietly());
      }
    },
    reloadQuietly: async () => {
      forgetDays();
      try {
        page.redraw(await load());
      } catch (error) {
        showFailure(frame.main, frame.live, error, () => void page.reloadQuietly());
      }
    },
  };
  return page;
}
