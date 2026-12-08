// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Small pieces of the doctor's pages built with el(): title, notes, alerts, status labels, links, «Leer más» and a busy button. xd
import { el } from '../../../ui/dom.js';
import { UNAVAILABLE } from './constantes.js';
import { TONE_CLASS, type StatusText } from './estado.js';

/** The page title (h1) with one line of introduction. xd */
export function pageTitle(title: string, intro?: string): HTMLElement {
  const parts: Node[] = [el('h1', { class: 'text-2xl font-semibold', text: title })];
  if (intro) parts.push(el('p', { class: 'mt-1 text-ink-soft', text: intro }));
  return el('div', { class: 'mb-6' }, parts);
}

/** A quiet note with a left rule; 'warn' uses the amber token. Children may mix text and elements (bold parts). xd */
export function note(children: (Node | string)[], kind: 'info' | 'warn' = 'info'): HTMLElement {
  const cls = kind === 'warn' ? 'border-amber text-amber' : 'border-line-soft text-ink';
  return el('div', { class: `my-4 border-l-4 py-1 pl-4 ${cls}` }, [el('p', {}, children)]);
}

/** An error the person must read; focusable so a page can move the focus to it. xd */
export const alertBox = (text: string): HTMLElement =>
  el('p', { class: 'my-4 border-l-4 border-error py-1 pl-4 text-error', text, attrs: { role: 'alert', tabindex: '-1' } });

/** A status label in its tone (never mint). xd */
export const statusLabel = (s: StatusText): HTMLElement => el('span', { class: `text-sm font-medium ${TONE_CLASS[s.tone]}`, text: s.text });

/** A navigation link styled as an action. xd */
export const link = (text: string, href: string): HTMLAnchorElement =>
  el('a', { class: 'text-mint underline underline-offset-4 hover:no-underline', text, attrs: { href } });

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
    class: 'ml-1 text-mint underline underline-offset-4',
    text: 'Leer más',
    attrs: { type: 'button', 'aria-expanded': 'false', 'aria-controls': id },
  });
  toggle.addEventListener('click', () => {
    more.hidden = !more.hidden;
    toggle.textContent = more.hidden ? 'Leer más' : 'Leer menos';
    toggle.setAttribute('aria-expanded', String(!more.hidden));
  });
  return el('p', { class: 'text-ink-soft' }, [first, more, toggle]);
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
