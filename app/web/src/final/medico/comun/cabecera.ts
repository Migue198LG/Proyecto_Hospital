// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Header and side menu of the doctor's pages, after the pattern of ui/staff-frame.ts: brand and area as separate pieces (no middle dot),
// the signed-in name and institutional identifier, and sign-out; under 1024 px a «Menú» button holds the pages and who is signed in. xd
import type { SessionInfo } from '../../../../../shared/contract.js';
import { api, LOGIN_PAGE } from '../../../api.js';
import { el } from '../../../ui/dom.js';
import {
  BRAND, HEADER, HEADER_ROW_WIDE, MENU, MENU_BUTTON, MENU_LINK, MENU_LIST, MENU_WHO, SIDE_LINK, SIDE_LIST, SIDE_NAV_COMPACT, SIGN_OUT, WHO_BLOCK,
  WHO_COMPACT, WHO_NAME,
} from '../../../ui/look-frame.js';
import { doctorPage } from './reglas.js';

export type DoctorPage = 'agenda' | 'consultas' | 'recetas' | 'bitacora' | 'solicitudes' | 'perfil';

/** The doctor's menu in the wired order: page id, label and address. xd */
export const PAGES: [DoctorPage, string, string][] = [
  ['agenda', 'Agenda', doctorPage('agenda')],
  ['consultas', 'Consultas', doctorPage('consultas')],
  ['recetas', 'Recetas', doctorPage('recetas')],
  ['bitacora', 'Bitácora de citas', doctorPage('bitacora')],
  ['solicitudes', 'Solicitudes de cancelación', doctorPage('solicitudes')],
  ['perfil', 'Mi perfil', doctorPage('perfil')],
];

// Sign-out leaves for the sign-in page even when the server cannot be reached: the tab forgets the person anyway. xd
function signOut(): HTMLButtonElement {
  const out = el('button', { class: SIGN_OUT, text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => {
    out.disabled = true;
    api.logout().catch(() => undefined).finally(() => location.assign(LOGIN_PAGE));
  });
  return out;
}

// The menu entries, one link per page; the current page carries aria-current. xd
function links(current: DoctorPage, look: string): HTMLLIElement[] {
  return PAGES.map(([id, label, href]) => {
    const a = el('a', { class: look, text: label, attrs: { href } });
    if (id === current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
}

const who = (session: SessionInfo): Node[] => [
  el('span', { class: WHO_NAME, text: session.displayName }),
  ...(session.identifier ? [el('span', { class: 'tracking-[0.02em]', text: session.identifier })] : []),
];

// «Menú» under 1024 px: the same pages, then who is signed in and sign-out (the doctor changes the password in «Mi perfil»). xd
function compactMenu(session: SessionInfo, current: DoctorPage): HTMLElement {
  return el('details', { class: MENU }, [
    el('summary', { class: MENU_BUTTON, text: 'Menú' }),
    el('div', { class: MENU_LIST }, [
      el('nav', { attrs: { 'aria-label': 'Menú del médico' } }, [el('ul', { class: 'flex flex-col' }, links(current, MENU_LINK))]),
      el('div', { class: MENU_WHO }, [...who(session), signOut()]),
    ]),
  ]);
}

/** The page header: brand, «Médico», the doctor's name and identifier, and sign-out (the «Menú» button under 1024 px). xd */
export function doctorHeader(session: SessionInfo, current: DoctorPage): HTMLElement {
  return el('header', { class: `${HEADER} relative print:hidden` }, [
    el('div', { class: HEADER_ROW_WIDE }, [
      el('div', { class: 'flex flex-wrap items-center gap-x-3' }, [
        el('a', { class: BRAND, text: 'Hospital Callejas', attrs: { href: doctorPage('agenda') } }),
        el('span', { class: 'flex min-h-11 items-center border-l border-line-mid pl-4 text-base font-medium text-ink', text: 'Médico' }),
      ]),
      el('div', { class: WHO_COMPACT }, [el('span', { class: WHO_BLOCK }, who(session)), signOut()]),
      compactMenu(session, current),
    ]),
  ]);
}

/** The side menu (a column from 1024 px; under it «Menú» in the header replaces it); the current page carries aria-current. xd */
export function doctorNav(current: DoctorPage): HTMLElement {
  return el('nav', { class: `${SIDE_NAV_COMPACT} print:hidden`, attrs: { 'aria-label': 'Menú del médico' } }, [el('ul', { class: SIDE_LIST }, links(current, SIDE_LINK))]);
}
