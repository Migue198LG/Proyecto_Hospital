// Owner: team front-acceso (UI-C01–UI-C06). Other teams change this file only through a reviewed PR.
// Frame of the public pages: skip link, header with the hospital's name and the way back, live region and <main>.
import { el } from '../ui/dom.js';
import { BRAND, FOOTER, FOOTER_TEXT, HEADER, HEADER_ROW, PUBLIC_LINK, PUBLIC_LIST, SKIP } from '../ui/look-frame.js';

export interface PublicFrame {
  main: HTMLElement;
  live: HTMLElement;
}

export const INDEX = '/final/index.html';

/** Width of the page's column: sign-in, a short form, a notice, the registration form, or the full landing page. xd */
export type PublicWidth = 'login' | 'form' | 'notice' | 'register' | 'full';

// Forms sit on white in a readable column (no card, no band); the landing page takes the header's full width. xd
const WIDTH: Record<PublicWidth, string> = {
  login: 'max-w-115 pt-14',
  form: 'max-w-130 pt-14',
  notice: 'max-w-140 pt-14',
  register: 'max-w-198 pt-12',
  full: 'max-w-310 pt-8',
};

function header(links: [string, string][]): HTMLElement {
  return el('header', { class: HEADER }, [
    el('div', { class: HEADER_ROW }, [
      el('a', { class: BRAND, text: 'Hospital Callejas', attrs: { href: INDEX } }),
      el('nav', { class: 'ml-auto', attrs: { 'aria-label': 'Acceso' } }, [
        el('ul', { class: PUBLIC_LIST }, links.map(([text, href]) =>
          el('li', {}, [el('a', { class: PUBLIC_LINK, text, attrs: { href } })]))),
      ]),
    ]),
  ]);
}

export function mountPublicFrame(width: PublicWidth, links: [string, string][] = [['Volver al inicio', INDEX]]): PublicFrame {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  const skip = el('a', { class: SKIP, text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  const main = el('main', { class: `mx-auto w-full px-4 pb-18 ${WIDTH[width]}`, attrs: { id: 'contenido', tabindex: '-1' } });
  const footer = el('footer', { class: FOOTER }, [
    el('p', { class: FOOTER_TEXT, text: 'Hospital Callejas. Versión académica: los pagos son simulados.' }),
  ]);
  root.replaceChildren(skip, header(links), live, main, footer);
  return { main, live };
}
