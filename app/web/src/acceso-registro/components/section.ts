// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Numbered section of the registration form.
import { el } from '../../ui/dom.js';

export function section(n: number, title: string, children: Node[], optional = false): HTMLElement {
  const id = `section-${n}`;
  const h2 = el('h2', { class: 'flex items-center gap-3 text-xl font-semibold', attrs: { id } }, [
    el('span', { class: 'flex size-8 items-center justify-center rounded-full bg-mint-bg text-mint', text: String(n), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: 'sr-only', text: `Sección ${n}: ` }),
    el('span', { text: title }),
  ]);
  if (optional) h2.append(el('span', { class: 'text-base font-normal text-ink-soft', text: '(opcional)' }));
  return el('section', { class: 'flex flex-col gap-4 border-t border-line-soft py-6', attrs: { 'aria-labelledby': id } }, [h2, ...children]);
}
