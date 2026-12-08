// Owner: team front-medico (UI-D04, UI-D08). Other teams change this file only through a reviewed PR. xd
// One titled section of the prescription: a paragraph, or a list of lines with a text when there are none. xd
import { el } from '../../../../ui/dom.js';

const H3 = 'mt-6 text-lg font-semibold';

export function textSection(title: string, text: string): HTMLElement {
  return el('section', {}, [el('h3', { class: H3, text: title }), el('p', { class: 'mt-1 whitespace-pre-line', text })]);
}

export function listSection(title: string, lines: string[], none: string): HTMLElement {
  const body = lines.length
    ? el('ul', { class: 'mt-1 list-disc pl-6' }, lines.map((line) => el('li', { text: line })))
    : el('p', { class: 'mt-1 text-ink-soft', text: none });
  return el('section', {}, [el('h3', { class: H3, text: title }), body]);
}
