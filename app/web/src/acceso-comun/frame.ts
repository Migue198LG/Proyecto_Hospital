// Owner: team front-acceso (UI-C01–UI-C06). Other teams change this file only through a reviewed PR.
// Frame of the public pages: skip link, header with the hospital's name and the way back, live region and <main>.
import { el } from '../ui/dom.js';

export interface PublicFrame {
  main: HTMLElement;
  live: HTMLElement;
}

export const INDEX = '/final/index.html';

function header(links: [string, string][]): HTMLElement {
  return el('header', { class: 'border-b border-line-soft' }, [
    el('div', { class: 'mx-auto flex max-w-5xl flex-wrap items-center justify-between gap-3 px-4 py-3' }, [
      el('a', { class: 'text-lg font-semibold', text: 'Hospital Callejas', attrs: { href: INDEX } }),
      el('nav', { attrs: { 'aria-label': 'Acceso' } }, [
        el('ul', { class: 'flex flex-wrap gap-4' }, links.map(([text, href]) =>
          el('li', {}, [el('a', { class: 'inline-flex min-h-11 items-center underline underline-offset-4 hover:text-mint', text, attrs: { href } })]))),
      ]),
    ]),
  ]);
}

// `narrow` keeps forms at a readable width; the landing page uses the wide frame.
export function mountPublicFrame(links: [string, string][] = [['Volver al inicio', INDEX]], narrow = true): PublicFrame {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  const skip = el('a', { class: 'sr-only focus:not-sr-only focus:block focus:p-2', text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  const width = narrow ? 'max-w-xl' : 'max-w-5xl';
  const main = el('main', { class: `mx-auto w-full ${width} px-4 py-8`, attrs: { id: 'contenido', tabindex: '-1' } });
  const footer = el('footer', { class: 'border-t border-line-soft' }, [
    el('p', { class: 'mx-auto max-w-5xl px-4 py-4 text-sm text-ink-soft', text: 'Hospital Callejas · Versión académica: los pagos son simulados.' }),
  ]);
  root.replaceChildren(skip, header(links), live, main, footer);
  return { main, live };
}
