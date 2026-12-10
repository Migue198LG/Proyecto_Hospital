// Owner: team front-recepcion (UI-R01, UI-R06). Other teams change this file only through a reviewed PR.
// The canvas row of the arrivals (.rows.arr): a 104 px start-time column, the name with its lines, and the end column; one column under 641 px. xd
import { el } from '../ui/dom.js';
import { ROW_META, ROW_NAME, statusChip, type Tone } from '../ui/look-list.js';

const ARR_ROW = 'grid grid-cols-1 items-start gap-x-5 gap-y-1.5 border-b border-line-soft py-3.5 @min-[641px]:grid-cols-[104px_minmax(0,1fr)_auto]';
const ARR_TIME = 'pt-0.5 pr-3 text-md font-semibold [overflow-wrap:anywhere]';
const ARR_END = 'flex flex-col items-start gap-1.5 @min-[641px]:max-w-105 @min-[641px]:items-end';
/** A small grey line under the chip. xd */
export const ARR_EXTRA = 'text-sm text-ink-soft @min-[641px]:text-right';

/** A status chip that may wrap: the longest text, «Atención incompleta. Llegó 12:30 p. m.», does not fit in 320 px. xd */
export function wrapChip(text: string, tone: Tone): HTMLElement {
  const chip = statusChip(text, tone);
  chip.classList.replace('whitespace-nowrap', 'whitespace-normal');
  return chip;
}

/** One <li>; put ROWS on the <ul>. extra is a form that opens under the row, across its columns. xd */
export function arrivalRow(time: string, name: string, lines: string[], end: Node[], extra?: HTMLElement): HTMLLIElement {
  const parts: Node[] = [
    el('p', { class: ARR_TIME, text: time }),
    el('div', { class: 'min-w-0' }, [el('p', { class: ROW_NAME, text: name }), ...lines.map((l) => el('p', { class: ROW_META, text: l }))]),
    el('div', { class: ARR_END }, end),
  ];
  if (extra) parts.push(el('div', { class: 'col-span-full min-w-0' }, [extra]));
  return el('li', { class: ARR_ROW }, parts);
}
