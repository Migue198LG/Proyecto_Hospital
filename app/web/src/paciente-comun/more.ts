// Owner: team front-paciente (UI-P01–UI-P13). Other teams change this file only through a reviewed PR. xd
// «Leer más / Leer menos» as the canvases draw it: a <details> whose summary text switches when it opens. xd
import { el } from '../ui/dom.js';
import { MORE_BODY, MORE_SUMMARY, MORE_TEXT } from '../ui/look-form.js';
import { SECTION_HELP_INDENT } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';

/** Makes the summary show `open` while the details are closed and `close` while they are open. xd */
export function switchText(box: HTMLDetailsElement, summary: HTMLElement, open: string, close: string): void {
  box.addEventListener('toggle', () => { summary.textContent = box.open ? close : open; });
}

/** A disclosure with its text body; `box` and `summary` replace the default classes. xd */
export function more(open: string, close: string, body: Node[], o: { box?: string; summary?: string } = {}): HTMLDetailsElement {
  const summary = el('summary', { class: o.summary ?? MORE_SUMMARY, text: open });
  const box = el('details', { class: o.box ?? MORE_TEXT }, [summary, el('div', { class: MORE_BODY }, body)]);
  switchText(box, summary, open, close);
  return box;
}

/** The help of a numbered question: one line (plus an optional middle line) and «Leer más», which shows the rest under the same indent. xd */
export function readMore(first: string, rest: string, middle?: Node): HTMLElement {
  return el('div', { class: 'flex flex-col' }, [
    el('p', { class: SECTION_HELP_INDENT, text: first }),
    ...(middle ? [middle] : []),
    more('Leer más', 'Leer menos', [el('p', { text: rest })], { box: `${MORE_TEXT} pl-10` }),
  ]);
}

// Inside an info box the disclosure takes the box's own text color (.note .more). xd
const NOTE_SUMMARY = 'inline-flex min-h-11 cursor-pointer items-center underline underline-offset-3';

/** An info box with a bold first line and «Leer más» for the rest. xd */
export function noteMore(title: string, rest: string): HTMLElement {
  const box = notice('info', [], { title });
  box.lastElementChild?.append(more('Leer más', 'Leer menos', [el('p', { text: rest })], { box: 'text-sm -mt-1', summary: NOTE_SUMMARY }));
  return box;
}
