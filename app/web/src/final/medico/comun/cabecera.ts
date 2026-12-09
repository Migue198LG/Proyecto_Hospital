// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Header and side menu of the doctor's pages, after the pattern of ui/staff-frame.ts: brand and area as separate pieces (no middle dot),
// the signed-in name and institutional identifier, and sign-out. xd
import type { SessionInfo } from '../../../../../shared/contract.js';
import { api, LOGIN_PAGE } from '../../../api.js';
import { el } from '../../../ui/dom.js';
import { BRAND, HEADER, HEADER_ROW_WIDE, SIDE_LINK, SIDE_LIST, SIDE_NAV, SIGN_OUT, WHO_BLOCK, WHO_NAME, WHO_STAFF } from '../../../ui/look-frame.js';
import { R_TAG } from '../../../ui/look-list.js';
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

/** The page header: brand, «Médico», the doctor's name and identifier, and sign-out. xd */
export function doctorHeader(session: SessionInfo): HTMLElement {
  const who: Node[] = [el('span', { class: WHO_NAME, text: session.displayName })];
  if (session.identifier) who.push(el('span', { text: session.identifier }));
  return el('header', { class: HEADER }, [
    el('div', { class: HEADER_ROW_WIDE }, [
      el('div', { class: 'flex flex-wrap items-center gap-x-3' }, [
        el('a', { class: BRAND, text: 'Hospital Callejas', attrs: { href: doctorPage('agenda') } }),
        el('span', { class: R_TAG, text: 'Médico' }),
      ]),
      el('div', { class: WHO_STAFF }, [el('span', { class: WHO_BLOCK }, who), signOut()]),
    ]),
  ]);
}

/** The side menu (a column from 901 px, stacked above the content on narrow screens); the current page carries aria-current. xd */
export function doctorNav(current: DoctorPage): HTMLElement {
  const links = PAGES.map(([id, label, href]) => {
    const a = el('a', { class: SIDE_LINK, text: label, attrs: { href } });
    if (id === current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
  return el('nav', { class: SIDE_NAV, attrs: { 'aria-label': 'Menú del médico' } }, [el('ul', { class: SIDE_LIST }, links)]);
}
