// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Small pieces of the doctor's pages built with el(): title, notes, alerts, status labels, links, «Leer más» and a busy button. xd
import { el } from '../../../ui/dom.js';
import { LINK_ACTION, MORE_SUMMARY, MORE_TEXT } from '../../../ui/look-form.js';
import { INTRO_STAFF, TITLE_STAFF } from '../../../ui/look-frame.js';
import { STATUS_CHIP } from '../../../ui/look-list.js';
import { NOTICE } from '../../../ui/notice.js';
import { UNAVAILABLE } from './constantes.js';
import type { StatusText } from './estado.js';

// Notes keep their margin inside a section; as a direct child of <main> the frame's gap spaces them instead (PAGE_MAIN). xd
const SPACED = 'my-4';

/** The page title (h1) with one line of introduction. xd */
export function pageTitle(title: string, intro?: string): HTMLElement {
  const parts: Node[] = [el('h1', { class: TITLE_STAFF, text: title })];
  if (intro) parts.push(el('p', { class: INTRO_STAFF, text: intro }));
  return el('div', {}, parts);
}

/** A note box: 'info' is the blue note, 'warn' keeps the amber as text on paper. Children may mix text and elements (bold parts). xd */
export function note(children: (Node | string)[], kind: 'info' | 'warn' = 'info'): HTMLElement {
  return el('div', { class: `${SPACED} ${NOTICE[kind]}` }, [el('p', { class: kind === 'warn' ? 'text-amber' : '' }, children)]);
}

/** An error the person must read; focusable so a page can move the focus to it. xd */
export const alertBox = (text: string): HTMLElement =>
  el('p', { class: `${SPACED} ${NOTICE.error}`, text, attrs: { role: 'alert', tabindex: '-1' } });

/** A status chip in its tone (never mint). xd */
export const statusLabel = (s: StatusText): HTMLElement => el('span', { class: STATUS_CHIP[s.tone], text: s.text });

/** A navigation link styled as an action; a list row passes its smaller class. xd */
export const link = (text: string, href: string, cls = LINK_ACTION): HTMLAnchorElement => el('a', { class: cls, text, attrs: { href } });

/** A section whose data have no endpoint yet; it never shows simulated data. xd */
export function unavailableSection(title: string, id: string): HTMLElement {
  return el('section', { class: 'mt-8', attrs: { 'aria-labelledby': id } }, [
    el('h2', { class: 'text-lg font-semibold', text: title, attrs: { id } }),
    el('p', { class: 'text-ink-soft', text: UNAVAILABLE }),
  ]);
}

/** Help longer than two lines: one line and «Leer más / Leer menos», which shows or hides the rest. xd */
export function readMore(first: string, rest: string, id: string): HTMLElement {
  const more = el('span', { text: ` ${rest}`, attrs: { id } });
  more.hidden = true;
  const toggle = el('button', {
    class: `ml-1 ${MORE_SUMMARY}`,
    text: 'Leer más',
    attrs: { type: 'button', 'aria-expanded': 'false', 'aria-controls': id },
  });
  toggle.addEventListener('click', () => {
    more.hidden = !more.hidden;
    toggle.textContent = more.hidden ? 'Leer más' : 'Leer menos';
    toggle.setAttribute('aria-expanded', String(!more.hidden));
  });
  return el('p', { class: MORE_TEXT }, [first, more, toggle]);
}

/** Disables a button while `work` runs and shows `label` on it; restores it afterwards, whatever happens. xd */
export async function busy<T>(button: HTMLButtonElement, label: string, work: () => Promise<T>): Promise<T> {
  const old = button.textContent ?? '';
  button.disabled = true;
  button.textContent = label;
  try {
    return await work();
  } finally {
    button.disabled = false;
    button.textContent = old;
  }
}
