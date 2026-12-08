// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Header and side menu of the doctor's pages, after the pattern of ui/staff-frame.ts: brand and area as separate pieces (no middle dot),
// the signed-in name and institutional identifier, and sign-out. xd
import type { SessionInfo } from '../../../../../shared/contract.js';
import { api, LOGIN_PAGE } from '../../../api.js';
import { el } from '../../../ui/dom.js';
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
  const out = el('button', { class: 'underline underline-offset-4 hover:text-mint', text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => {
    out.disabled = true;
    api.logout().catch(() => undefined).finally(() => location.assign(LOGIN_PAGE));
  });
  return out;
}

/** The page header: brand, «Médico», the doctor's name and identifier, and sign-out. xd */
export function doctorHeader(session: SessionInfo): HTMLElement {
  const who: Node[] = [el('span', { class: 'font-medium', text: session.displayName })];
  if (session.identifier) who.push(el('span', { class: 'text-ink-soft', text: session.identifier }));
  return el('header', { class: 'border-b border-line-soft' }, [
    el('div', { class: 'mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-3' }, [
      el('div', { class: 'flex flex-wrap items-baseline gap-3' }, [
        el('a', { class: 'font-semibold', text: 'Hospital Callejas', attrs: { href: doctorPage('agenda') } }),
        el('span', { class: 'text-ink-soft', text: 'Médico' }),
      ]),
      el('div', { class: 'flex flex-wrap items-center gap-4 text-sm' }, [el('span', { class: 'flex flex-col' }, who), signOut()]),
    ]),
  ]);
}

/** The side menu (a column from 768 px, stacked above the content on narrow screens); the current page carries aria-current. xd */
export function doctorNav(current: DoctorPage): HTMLElement {
  const links = PAGES.map(([id, label, href]) => {
    const a = el('a', { class: 'block border-l-4 px-3 py-2 hover:bg-mint-bg', text: label, attrs: { href } });
    a.classList.add(id === current ? 'border-mint' : 'border-transparent');
    if (id === current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
  return el('nav', { class: 'md:w-56 md:shrink-0', attrs: { 'aria-label': 'Menú del médico' } }, [el('ul', { class: 'flex flex-col gap-1' }, links)]);
}
