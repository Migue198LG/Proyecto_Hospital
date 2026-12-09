// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// One row of the prescription as a term and its description: a paragraph, or a list of lines with a text when there are none. xd
import { el } from '../../../../ui/dom.js';
import { DD, DL_ROW, DT } from '../../../../ui/look-list.js';

export function textRow(term: string, text: string): HTMLElement {
  return el('div', { class: DL_ROW }, [el('dt', { class: DT, text: term }), el('dd', { class: `${DD} whitespace-pre-line`, text })]);
}

export function listRow(term: string, lines: string[], none: string): HTMLElement {
  const body = lines.length
    ? el('ul', { class: 'flex list-disc flex-col gap-1.5 pl-5 font-normal' }, lines.map((line) => el('li', { text: line })))
    : el('span', { class: 'text-md text-ink-soft', text: none });
  return el('div', { class: DL_ROW }, [el('dt', { class: DT, text: term }), el('dd', { class: DD }, [body])]);
}
