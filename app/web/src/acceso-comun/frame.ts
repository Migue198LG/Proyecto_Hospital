// Owner: team front-acceso (UI-C01–UI-C06). Other teams change this file only through a reviewed PR.
// Frame of the public pages: skip link, header with the hospital's name and the way back, live region and <main>.
import { el } from '../ui/dom.js';
import { ACTION_PRIMARY_SM, ACTION_QUIET_SM } from '../ui/look-form.js';
import { BRAND, FOOTER, FOOTER_TEXT, HEADER, HEADER_ROW, PUBLIC_LINK, PUBLIC_LIST, SKIP, TOP_NAV_LINK, TOP_NAV_LIST, WRAP } from '../ui/look-frame.js';

export interface PublicFrame {
  main: HTMLElement;
  live: HTMLElement;
}

export const INDEX = '/final/index.html';

/** Width of the page's column: sign-in, a short form, a notice, the registration form, or the full landing page. xd */
export type PublicWidth = 'login' | 'form' | 'notice' | 'register' | 'full';

// Forms sit on white in a readable column (no card, no band); the landing page takes the window's full width and sets its own columns. xd
const WIDTH: Record<PublicWidth, string> = {
  login: 'max-w-115 pt-14',
  form: 'max-w-130 pt-14',
  notice: 'max-w-140 pt-14',
  register: 'max-w-198 pt-12',
  full: '',
};

// With actions (the home), the section links sit next to the brand as plain grey text and the two account actions go to the right. xd
function header(links: [string, string][], actions: [string, string][]): HTMLElement {
  const nav = actions.length
    ? el('nav', { attrs: { 'aria-label': 'Acceso' } }, [
        el('ul', { class: TOP_NAV_LIST }, links.map(([text, href]) => el('li', {}, [el('a', { class: TOP_NAV_LINK, text, attrs: { href } })]))),
      ])
    : el('nav', { class: 'ml-auto', attrs: { 'aria-label': 'Acceso' } }, [
        el('ul', { class: PUBLIC_LIST }, links.map(([text, href]) =>
          el('li', {}, [el('a', { class: PUBLIC_LINK, text, attrs: { href } })]))),
      ]);
  const look = [`${ACTION_QUIET_SM} max-[481px]:flex-1`, `${ACTION_PRIMARY_SM} max-[481px]:flex-1`];
  const acts = actions.length
    ? [el('div', { class: `${PUBLIC_LIST} max-[481px]:ml-0 max-[481px]:w-full` }, actions.map(([text, href], i) =>
        el('a', { class: look[i] ?? look[0], text, attrs: { href } })))]
    : [];
  return el('header', { class: HEADER }, [
    el('div', { class: HEADER_ROW }, [
      el('a', { class: BRAND, text: 'Hospital Callejas', attrs: { href: INDEX } }),
      nav,
      ...acts,
    ]),
  ]);
}

// The home's footer: a 2 px line across the window and the text in the 1240 px column; the other pages keep the short footer. xd
function footer(width: PublicWidth): HTMLElement {
  const text = 'Hospital Callejas. Versión académica: los pagos son simulados.';
  if (width === 'full') return el('footer', { class: 'border-t-2 border-line' }, [el('p', { class: `${WRAP} pt-10 pb-14 text-base text-ink-soft`, text })]);
  return el('footer', { class: FOOTER }, [el('p', { class: FOOTER_TEXT, text })]);
}

export function mountPublicFrame(width: PublicWidth, links: [string, string][] = [['Volver al inicio', INDEX]], actions: [string, string][] = []): PublicFrame {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  const skip = el('a', { class: SKIP, text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  const main = el('main', { class: width === 'full' ? 'w-full' : `mx-auto w-full px-4 pb-18 ${WIDTH[width]}`, attrs: { id: 'contenido', tabindex: '-1' } });
  root.replaceChildren(skip, header(links, actions), live, main, footer(width));
  return { main, live };
}
