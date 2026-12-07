// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Page frame of a staff role: skip link, header with the session's name and sign-out, side menu, live region and <main>.
import type { Role, SessionInfo } from '../../../shared/contract.js';
import { api, ApiClientError, LOGIN_PAGE } from '../api.js';
import { el } from './dom.js';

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

function header(session: SessionInfo, area: string): HTMLElement {
  const out = el('button', { class: 'underline underline-offset-4 hover:text-mint', text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => {
    api.logout().finally(() => location.assign(LOGIN_PAGE));
  });
  return el('header', { class: 'border-b border-line-soft' }, [
    el('div', { class: 'mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-3' }, [
      el('p', { class: 'font-semibold', text: `Hospital Callejas · ${area}` }),
      el('div', { class: 'flex flex-wrap items-center gap-4 text-sm' }, [
        el('span', { text: `${session.displayName}${session.identifier ? ` (${session.identifier})` : ''}` }),
        out,
      ]),
    ]),
  ]);
}

function nav<P extends string>(o: FrameOptions<P>): HTMLElement {
  const links = o.pages.map(([id, label, href]) => {
    const a = el('a', { class: 'block border-l-4 px-3 py-2 hover:bg-mint-bg', text: label, attrs: { href } });
    a.classList.add(id === o.current ? 'border-mint' : 'border-transparent');
    if (id === o.current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
  return el('nav', { class: 'md:w-56 md:shrink-0', attrs: { 'aria-label': o.menuLabel } }, [el('ul', { class: 'flex flex-col gap-1' }, links)]);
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
  const skip = el('a', { class: 'sr-only focus:not-sr-only focus:block focus:p-2', text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const main = el('main', { class: 'min-w-0 flex-1', attrs: { id: 'contenido', tabindex: '-1' } });
  const body = el('div', { class: 'mx-auto flex max-w-6xl flex-col gap-6 px-4 py-6 md:flex-row' }, [nav(o), main]);
  root.replaceChildren(skip, header(session, o.area), live, body);
  return { main, live };
}
