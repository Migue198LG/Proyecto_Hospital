// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Page frame of a staff role: skip link, header with the session's name, password change and sign-out, side menu, live region and <main>.
// The header, menu and skip link are hidden when printing, so a ticket or receipt prints alone.
import type { Role, SessionInfo } from '../../../shared/contract.js';
import { api, ApiClientError, CHANGE_PASSWORD_PAGE, LOGIN_PAGE } from '../api.js';
import { el } from './dom.js';
import {
  BRAND, HEADER, HEADER_ROW_WIDE, MENU, MENU_BUTTON, MENU_LINK, MENU_LIST, MENU_WHO, PAGE_MAIN, SIDE_LINK, SIDE_LIST, SIDE_NAV_COMPACT, SIGN_OUT,
  SKIP, STAFF_BODY_COMPACT, WHO_COMPACT, WHO_NAME,
} from './look-frame.js';

export interface Frame {
  main: HTMLElement;
  live: HTMLElement;
}

export interface FrameOptions<P extends string> {
  role: Role;
  area: string;
  menuLabel: string;
  pages: [P, string, string][];
  current: P;
}

function signOut(): HTMLButtonElement {
  const out = el('button', { class: SIGN_OUT, text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => {
    api.logout().finally(() => location.assign(LOGIN_PAGE));
  });
  return out;
}

const who = (session: SessionInfo): string => `${session.displayName}${session.identifier ? ` (${session.identifier})` : ''}`;

function links<P extends string>(o: FrameOptions<P>, look: string): HTMLLIElement[] {
  return o.pages.map(([id, label, href]) => {
    const a = el('a', { class: look, text: label, attrs: { href } });
    if (id === o.current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
}

/** «Menú» under 1024 px: the same pages, then who is signed in, the password change and the sign-out. xd */
function compactMenu<P extends string>(o: FrameOptions<P>, session: SessionInfo): HTMLElement {
  return el('details', { class: MENU }, [
    el('summary', { class: MENU_BUTTON, text: 'Menú' }),
    el('div', { class: MENU_LIST }, [
      el('nav', { attrs: { 'aria-label': o.menuLabel } }, [el('ul', { class: 'flex flex-col' }, links(o, MENU_LINK))]),
      el('div', { class: MENU_WHO }, [
        el('span', { class: WHO_NAME, text: who(session) }),
        el('a', { class: SIGN_OUT, text: 'Cambiar contraseña', attrs: { href: CHANGE_PASSWORD_PAGE } }),
        signOut(),
      ]),
    ]),
  ]);
}

function header<P extends string>(o: FrameOptions<P>, session: SessionInfo): HTMLElement {
  return el('header', { class: `${HEADER} relative print:hidden` }, [
    el('div', { class: HEADER_ROW_WIDE }, [
      el('p', { class: BRAND, text: `Hospital Callejas, ${o.area}` }),
      el('div', { class: WHO_COMPACT }, [
        el('span', { class: WHO_NAME, text: who(session) }),
        el('a', { class: SIGN_OUT, text: 'Cambiar contraseña', attrs: { href: CHANGE_PASSWORD_PAGE } }),
        signOut(),
      ]),
      compactMenu(o, session),
    ]),
  ]);
}

function nav<P extends string>(o: FrameOptions<P>): HTMLElement {
  return el('nav', { class: `${SIDE_NAV_COMPACT} print:hidden`, attrs: { 'aria-label': o.menuLabel } }, [el('ul', { class: SIDE_LIST }, links(o, SIDE_LINK))]);
}

// Draws the frame once the session is confirmed to belong to the role; any other session goes to the sign-in page.
export async function mountStaffFrame<P extends string>(o: FrameOptions<P>): Promise<Frame | undefined> {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  let session: SessionInfo;
  try {
    session = await api.session();
  } catch (error) {
    const text = error instanceof ApiClientError ? error.message : 'No se pudo abrir la sesión.';
    root.replaceChildren(el('main', { class: 'mx-auto max-w-3xl px-4 py-8' }, [el('p', { class: 'text-error', text })]));
    return undefined;
  }
  if (session.role !== o.role) {
    location.assign(LOGIN_PAGE);
    return undefined;
  }
  // D-150: a password set by someone else is changed before anything else.
  if (session.mustChangePassword) {
    location.assign(CHANGE_PASSWORD_PAGE);
    return undefined;
  }
  const skip = el('a', { class: `${SKIP} print:hidden`, text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const main = el('main', { class: PAGE_MAIN, attrs: { id: 'contenido', tabindex: '-1' } });
  const body = el('div', { class: STAFF_BODY_COMPACT }, [nav(o), main]);
  root.replaceChildren(skip, header(o, session), live, body);
  return { main, live };
}
