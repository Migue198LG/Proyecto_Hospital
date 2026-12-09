// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// Legend of the states an agenda row can show, drawn with the rows' status chips, with what each one asks of the doctor. xd
import { el } from '../../../../ui/dom.js';
import { statusChip } from '../../../../ui/look-list.js';
import { PENDING_STATES, STATE_INFO } from '../../comun/estado.js';

export function renderLegend(): HTMLElement {
  const rows = PENDING_STATES.map((key) => {
    const info = STATE_INFO[key];
    return el('div', { class: 'border-b border-line-soft py-2 sm:flex sm:gap-4' }, [
      el('dt', { class: 'sm:w-64 sm:shrink-0' }, [statusChip(info.text, info.tone)]),
      el('dd', { class: 'text-sm text-ink-soft', text: info.meaning }),
    ]);
  });
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': 'agenda-leyenda' } }, [
    el('h2', { class: 'mb-2 text-lg font-semibold', text: 'Estados de las citas', attrs: { id: 'agenda-leyenda' } }),
    el('dl', {}, rows),
  ]);
}
