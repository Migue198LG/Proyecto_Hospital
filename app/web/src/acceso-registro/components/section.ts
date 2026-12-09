// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Numbered section of the registration form: a plain number, never a circle. xd
import { el } from '../../ui/dom.js';
import { QUESTION, QUESTION_N } from '../../ui/look-form.js';
import { SECTION } from '../../ui/look-list.js';

export function section(n: number, title: string, children: Node[], optional = false): HTMLElement {
  const id = `section-${n}`;
  const h2 = el('h2', { class: QUESTION, attrs: { id } }, [
    el('span', { class: QUESTION_N, text: String(n), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: 'sr-only', text: `Sección ${n}: ` }),
    el('span', { text: title }),
  ]);
  if (optional) h2.append(el('span', { class: 'text-base font-normal text-ink-soft', text: '(opcional)' }));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': id } }, [h2, ...children]);
}
