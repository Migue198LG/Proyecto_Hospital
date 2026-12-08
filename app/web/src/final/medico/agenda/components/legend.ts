// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// Legend of the states an agenda row can show, with what each one asks of the doctor. xd
import { el } from '../../../../ui/dom.js';
import { PENDING_STATES, STATE_INFO, TONE_CLASS } from '../../comun/estado.js';

export function renderLegend(): HTMLElement {
  const rows = PENDING_STATES.map((key) => {
    const info = STATE_INFO[key];
    return el('div', { class: 'border-b border-line-soft py-2 sm:flex sm:gap-4' }, [
      el('dt', { class: `text-sm font-medium sm:w-64 sm:shrink-0 ${TONE_CLASS[info.tone]}`, text: info.text }),
      el('dd', { class: 'text-sm text-ink-soft', text: info.meaning }),
    ]);
  });
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': 'agenda-leyenda' } }, [
    el('h2', { class: 'mb-2 text-lg font-semibold', text: 'Estados de las citas', attrs: { id: 'agenda-leyenda' } }),
    el('dl', {}, rows),
  ]);
}
