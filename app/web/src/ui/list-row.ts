// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// The list row of the canvases (.rows): name and grey lines at the left, state and text actions at the right, stacked below 521 px.
// Put the class ROWS on the <ul> so the container query works. xd
import { el } from './dom.js';
import { icon, type IconName } from './icon.js';
import { LINK_ROW } from './look-form.js';
import { EMPTY, EMPTY_LINE, ROW, ROW_END, ROW_META, ROW_NAME } from './look-list.js';

/** A row action drawn as the canvas link (.lnk): mint, underlined, 44 px, still a real <button type="button">. xd */
export function linkButton(text: string, onClick: () => void): HTMLButtonElement {
  const b = el('button', { class: LINK_ROW, text, attrs: { type: 'button' } });
  b.addEventListener('click', onClick);
  return b;
}

/** One <li> row. end holds the state chip and the actions; extra is a form that opens under the row, across both columns. xd */
export function listRow(name: string, lines: string[], end: Node[], extra?: HTMLElement): HTMLLIElement {
  const left = el('div', { class: 'min-w-0' }, [
    el('p', { class: ROW_NAME, text: name }),
    ...lines.map((line) => el('p', { class: ROW_META, text: line })),
  ]);
  const parts: Node[] = [left];
  if (end.length > 0) parts.push(el('div', { class: ROW_END }, end));
  if (extra) parts.push(el('div', { class: 'col-span-full' }, [extra]));
  return el('li', { class: ROW }, parts);
}

/** An empty list as the canvas draws it: one quiet line with a line below, no box. xd */
export function emptyLine(text: string, iconName?: IconName): HTMLDivElement {
  const line = el('p', { class: EMPTY_LINE, text });
  return el('div', { class: EMPTY }, iconName ? [icon(iconName, { size: 28, class: 'text-ink-soft' }), line] : [line]);
}
