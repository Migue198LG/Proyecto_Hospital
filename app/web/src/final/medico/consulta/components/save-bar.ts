// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The autosave status bar: saved, saving, unsaved, or the visible failure with its way out (D-30). It never lets a failed save pass unseen. xd
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import { dateInSentence } from '../../comun/fechas.js';
import { hasHalfLines } from '../draft.js';
import { state } from '../state.js';

export interface SaveBar {
  root: HTMLElement;
  /** Redraws the text and the action from the state; announces a changed text in the page's live region. xd */
  update: () => void;
}

interface BarView {
  bad: boolean;
  warn: boolean;
  text: string;
  action?: [string, () => void];
}

function view(retry: () => void, reload: () => void): BarView {
  switch (state.problem) {
    case 'failed':
      return { bad: true, warn: false, text: `No se pudo guardar el último cambio. ${state.problemText}`, action: ['Reintentar ahora', retry] };
    case 'unknown':
      return { bad: true, warn: false, text: 'No hubo respuesta del servidor y no se sabe si se guardó el último cambio.', action: ['Comprobar ahora', retry] };
    case 'conflict':
      return {
        bad: true, warn: false, action: ['Cargar la versión guardada', reload],
        text: 'Esta consulta se guardó en otra pestaña o equipo después de abrirla aquí. Para no sobrescribirla, aquí ya no se guarda.',
      };
    case 'off_network':
      return { bad: true, warn: false, text: 'El equipo salió de la red del hospital: no se guardó el último cambio.', action: ['Reintentar', retry] };
    case 'bad_number':
      return { bad: true, warn: false, text: 'No se guardó: el peso (kg) y la estatura (m) deben ser números mayores que cero, como 72.5 y 1.68.' };
    case 'none':
      break;
  }
  if (state.saving) return { bad: false, warn: false, text: 'Guardando…' };
  if (state.dirty) return { bad: false, warn: true, text: 'Cambios sin guardar: se guardan solos en unos segundos.' };
  if (state.draft && hasHalfLines(state.draft)) {
    return { bad: false, warn: true, text: 'Un medicamento o servicio está incompleto: se guarda cuando tenga nombre e indicación.' };
  }
  return { bad: false, warn: false, text: `Guardado el ${dateInSentence(state.savedAt)} a las ${formatTime(state.savedAt)}` };
}

export function saveBar(live: HTMLElement, retry: () => void, reload: () => void): SaveBar {
  const status = el('span', { class: 'font-medium' });
  const action = el('span');
  const deadline = state.detail?.windowEndsAt;
  const limit = deadline ? `Cierre a más tardar el ${dateInSentence(deadline)}, ${formatTime(deadline)}` : '';
  // z-3, like the sticky action bar of ui/: over the form, under the open «Menú» (z-4). xd
  const root = el('div', { class: 'sticky top-0 z-3 flex flex-wrap items-center gap-x-4 gap-y-1 border-y border-line-soft bg-white py-2' }, [
    status, action, el('span', { class: 'ml-auto text-sm text-ink-soft', text: limit }),
  ]);
  let last = '';
  const update = (): void => {
    const v = view(retry, reload);
    status.className = `font-medium ${v.bad ? 'text-error' : v.warn ? 'text-amber' : 'text-ink'}`;
    status.textContent = v.text;
    action.replaceChildren(...(v.action ? [button(v.action[0], v.action[1], false)] : []));
    if (v.text !== last) live.textContent = v.text;
    last = v.text;
  };
  update();
  return { root, update };
}
