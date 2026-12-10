// Owner: team front-medico (UI-D04). Other teams change this file only through a reviewed PR. xd
// Recetas: every prescription this doctor issued (D-122; D-142), newest first, searched and paged by the server. xd
import '../../../style.css';
import { el } from '../../../ui/dom.js';
import { LOADING } from '../../../ui/look-list.js';
import { errorText, showFailure } from '../comun/fallo.js';
import { mountDoctorFrame, type DoctorFrame } from '../comun/marco.js';
import { loadPage, setPage, setQuery, state } from './state.js';
import { countText, failed, render, results, searching, type ListActions } from './view.js';

function wire(frame: DoctorFrame): void {
  const actions: ListActions = {
    onSearch: (text) => { setQuery(text); void refresh(false); },
    onPage: (page) => { setPage(page); void refresh(true); },
  };
  const area = render(frame.main, actions);

  // Redraws only the results; a late answer to an older search is dropped by loadPage. After a page change the focus goes to the count, because
  // the pressed button is gone. xd
  async function refresh(paged: boolean): Promise<void> {
    area.replaceChildren(searching());
    frame.live.textContent = 'Buscando…';
    try {
      if (!(await loadPage())) return;
      area.replaceChildren(results(actions));
      frame.live.textContent = countText(state.result?.total ?? 0);
      if (paged) area.querySelector<HTMLElement>('#recetas-total')?.focus();
    } catch (error) {
      const box = failed(errorText(error));
      area.replaceChildren(box);
      frame.live.textContent = errorText(error);
      box.focus();
    }
  }
}

async function load(frame: DoctorFrame): Promise<void> {
  frame.main.replaceChildren(el('p', { class: LOADING, text: 'Cargando…' }));
  frame.live.textContent = 'Cargando…';
  try {
    await loadPage();
    wire(frame);
    frame.live.textContent = 'Recetas cargadas.';
  } catch (error) {
    showFailure(frame.main, frame.live, error, () => void load(frame));
  }
}

const frame = await mountDoctorFrame('recetas');
if (frame) await load(frame);
