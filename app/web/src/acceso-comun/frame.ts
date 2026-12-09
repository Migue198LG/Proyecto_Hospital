// Owner: team front-acceso (UI-C01–UI-C06). Other teams change this file only through a reviewed PR.
// Frame of the public pages: skip link, header with the hospital's name and the way back, live region and <main>.
import { ACCESS_MAIN, accessBackdrop } from '../ui/access-backdrop.js';
import { el } from '../ui/dom.js';
import { DOC_REF } from '../ui/look-list.js';
import { ACTION_PRIMARY_SM, ACTION_QUIET_SM, LINK_INLINE } from '../ui/look-form.js';
import { BRAND, FOOTER, FOOTER_TEXT, HEADER, HEADER_ROW, PUBLIC_LINK, PUBLIC_LIST, SKIP, TOP_NAV_LINK, TOP_NAV_LIST, WRAP } from '../ui/look-frame.js';

export interface PublicFrame {
  main: HTMLElement;
  live: HTMLElement;
}

export const INDEX = '/final/index.html';

/** Width of the page's column: sign-in, a short form, a notice, the registration form, or the full landing page. xd */
export type PublicWidth = 'login' | 'form' | 'notice' | 'register' | 'full';

// Forms sit on white in a readable column (no card, no band); the landing page takes the window's full width and sets its own columns. xd
// The card's column (owner exception: the access pages C01–C05 put the form in a white card on the band, as the canvas). xd
const WIDTH: Record<PublicWidth, string> = {
  login: 'max-w-115 pt-14 pb-18',
  form: 'max-w-130 pt-14 pb-18',
  notice: 'max-w-140 pt-14 pb-18',
  register: 'max-w-190 pt-12 pb-18',
  full: '',
};

// Under 820 px the home's section links fold into «Menú», a disclosure whose list drops below the header (the canvas .menu). xd
function menu(links: [string, string][]): HTMLElement {
  return el('details', { class: 'group hidden max-[821px]:block' }, [
    el('summary', { class: 'flex min-h-12 cursor-pointer list-none items-center rounded-md border border-line px-4 font-medium [&::-webkit-details-marker]:hidden', text: 'Menú' }),
    el('nav', { class: 'absolute inset-x-0 top-full z-4 hidden flex-col border-b border-line-soft bg-paper px-4 pt-2 pb-4 group-open:flex', attrs: { 'aria-label': 'Acceso' } }, [
      el('ul', { class: 'flex flex-col' }, links.map(([text, href]) =>
        el('li', {}, [el('a', { class: 'flex min-h-13 items-center border-b border-line-soft text-ink', text, attrs: { href } })]))),
    ]),
  ]);
}

// With actions (the home), the section links sit next to the brand as plain grey text and the two account actions go to the right. xd
function header(links: [string, string][], actions: [string, string][], extra: Node[]): HTMLElement {
  const nav = actions.length
    ? el('nav', { class: 'max-[821px]:hidden', attrs: { 'aria-label': 'Acceso' } }, [
        el('ul', { class: TOP_NAV_LIST }, links.map(([text, href]) => el('li', {}, [el('a', { class: TOP_NAV_LINK, text, attrs: { href } })]))),
      ])
    : links.length
      ? el('nav', { class: 'ml-auto', attrs: { 'aria-label': 'Acceso' } }, [
          el('ul', { class: PUBLIC_LIST }, links.map(([text, href]) =>
            el('li', {}, [el('a', { class: PUBLIC_LINK, text, attrs: { href } })]))),
        ])
      : undefined;
  const look = [`${ACTION_QUIET_SM} max-[481px]:flex-1`, `${ACTION_PRIMARY_SM} max-[481px]:flex-1`];
  const acts = actions.length
    ? [el('div', { class: `${PUBLIC_LIST} max-[481px]:ml-0 max-[481px]:w-full` }, actions.map(([text, href], i) =>
        el('a', { class: look[i] ?? look[0], text, attrs: { href } })))]
    : [];
  return el('header', { class: actions.length ? `relative ${HEADER}` : HEADER }, [
    el('div', { class: HEADER_ROW }, [
      el('a', { class: BRAND, text: 'Hospital Callejas', attrs: { href: INDEX } }),
      ...(nav ? [nav] : []),
      ...acts,
      ...(actions.length ? [menu(links)] : []),
      // Header controls a page passes in (the forced password change puts «Cerrar sesión» here, as the canvas does). xd
      ...(extra.length ? [el('div', { class: 'ml-auto flex items-center gap-4' }, extra)] : []),
    ]),
  ]);
}

const FOOT_H = 'mb-1.5 text-base font-semibold text-ink';
const FOOT_LINK = `flex min-h-12 items-center ${LINK_INLINE}`;

// The home's footer (canvas .foot, approved by the owner): a 2 px line across the window and four columns (two under 820 px, one under 480 px). xd
function homeFooter(text: string): HTMLElement {
  const links = (id: string, items: [string, string][]): HTMLElement =>
    el('nav', { attrs: { 'aria-labelledby': id } }, items.map(([t, href]) => el('a', { class: FOOT_LINK, text: t, attrs: { href } })));
  return el('footer', { class: 'border-t-2 border-line' }, [
    el('div', { class: `${WRAP} grid grid-cols-1 gap-x-10 gap-y-6 pt-10 pb-14 text-base text-ink-soft min-[481px]:grid-cols-2 min-[821px]:grid-cols-4` }, [
      el('div', {}, [el('h2', { class: FOOT_H, text: 'Visítenos' }), el('span', { class: DOC_REF, text: 'Dirección y teléfono: por definir' })]),
      el('div', {}, [el('h2', { class: FOOT_H, text: 'Horarios' }), 'Consultas de 7:00 a. m. a 9:00 p. m. Servicios y caja, 24 horas.']),
      el('div', {}, [el('h2', { class: FOOT_H, text: 'Pacientes', attrs: { id: 'f-p' } }), links('f-p', [
        ['Iniciar sesión', '/final/iniciar-sesion.html'], ['Crear cuenta', '/final/crear-cuenta.html'],
        ['Pagar con línea de captura', '/final/pagar-linea-captura.html'], ['Preguntas frecuentes', '#preguntas'],
      ])]),
      el('div', {}, [el('h2', { class: FOOT_H, text: 'Personal del hospital', attrs: { id: 'f-s' } }), links('f-s', [['Entrar con su identificador', '/final/iniciar-sesion.html']])]),
      el('p', { class: 'col-span-full text-sm', text }),
    ]),
  ]);
}

function footer(width: PublicWidth): HTMLElement {
  const text = 'Hospital Callejas. Versión académica: los pagos son simulados.';
  if (width === 'full') return homeFooter(text);
  return el('footer', { class: FOOTER }, [el('p', { class: FOOTER_TEXT, text })]);
}

export function mountPublicFrame(width: PublicWidth, links: [string, string][] = [['Volver al inicio', INDEX]], actions: [string, string][] = [], extra: Node[] = []): PublicFrame {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  const skip = el('a', { class: SKIP, text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  const main = el('main', { class: width === 'full' ? 'w-full' : ACCESS_MAIN, attrs: { id: 'contenido', tabindex: '-1' } });
  root.replaceChildren(skip, header(links, actions, extra), live, main, footer(width));
  // The pages draw into the card; the home draws into <main>. xd
  if (width !== 'full') return { main: accessBackdrop(main, WIDTH[width]), live };
  return { main, live };
}
