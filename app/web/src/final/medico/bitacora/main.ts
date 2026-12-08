// Owner: team front-medico (D-114; D-117). Other teams change this file only through a reviewed PR. xd
// Bitácora de citas of the doctor: every status change of a patient's appointments with the rubric columns, searched by name or number. xd
import '../../../style.css';
import { focusFirstError, keepFocus } from '../../../ui/controls.js';
import { errorText } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { searchForm } from './components/search-form.js';
import { loadPage, prepareSearch, state } from './state.js';
import { countText, failed, render, results, searching, type LogActions } from './view.js';

function wire(frame: DoctorFrame): void {
  const actions: LogActions = {
    onBy: (by) => {
      Object.assign(state, { by, text: '', error: undefined });
      keepFocus(areas.form, () => areas.form.replaceChildren(searchForm(actions)));
    },
    onSearch: () => {
      const ok = prepareSearch();
      areas.form.replaceChildren(searchForm(actions));
      if (!ok) {
        frame.live.textContent = state.error ?? '';
        focusFirstError(areas.form);
        return;
      }
      void refresh();
    },
    onPage: (page) => { state.page = page; void refresh(); },
  };
  const areas = render(frame.main, actions);

  // Redraws only the results; a late answer to an older search is dropped by loadPage. The focus goes to the count (the pressed control is gone). xd
  async function refresh(): Promise<void> {
    areas.area.replaceChildren(searching());
    frame.live.textContent = 'Buscando…';
    try {
      if (!(await loadPage())) return;
      areas.area.replaceChildren(results(actions));
      frame.live.textContent = countText(state.result?.total ?? 0);
      areas.area.querySelector<HTMLElement>('#bitacora-total')?.focus();
    } catch (error) {
      const box = failed(errorText(error));
      areas.area.replaceChildren(box);
      frame.live.textContent = errorText(error);
      box.focus();
    }
  }
}

const frame = await mountDoctorFrame('bitacora');
if (frame) {
  wire(frame);
  frame.live.textContent = 'Bitácora de citas.';
}
