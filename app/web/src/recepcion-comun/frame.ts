// Owner: team front-recepcion (UI-R01–UI-R08). Other teams change this file only through a reviewed PR.
// Page frame of reception: skip link, header with the session's name and sign-out, side menu, live region and <main>.
import type { SessionInfo } from '../../../shared/contract.js';
import { api, ApiClientError, LOGIN_PAGE } from '../api.js';
import { el } from '../ui/dom.js';

export type PageId = 'llegadas' | 'registro' | 'servicios' | 'seguimiento' | 'sin-costo' | 'cancelaciones' | 'personal' | 'horarios' | 'paciente';

const PAGES: [PageId, string, string][] = [
  ['llegadas', 'Llegadas de hoy', '/recepcion-llegadas.html'],
  ['registro', 'Registro del día', '/recepcion-registro.html'],
  ['servicios', 'Compra de servicios', '/recepcion-servicios.html'],
  ['seguimiento', 'Consultas en curso', '/recepcion-seguimiento.html'],
  ['sin-costo', 'Citas sin costo', '/recepcion-sin-costo.html'],
  ['cancelaciones', 'Cancelaciones', '/recepcion-cancelaciones.html'],
  ['personal', 'Personal', '/recepcion-personal.html'],
  ['horarios', 'Horarios de médicos', '/recepcion-horarios.html'],
  ['paciente', 'Registrar paciente', '/recepcion-paciente.html'],
];

export interface Frame {
  main: HTMLElement;
  live: HTMLElement;
}

function header(session: SessionInfo): HTMLElement {
  const out = el('button', { class: 'underline underline-offset-4 hover:text-mint', text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => {
    api.logout().finally(() => location.assign(LOGIN_PAGE));
  });
  return el('header', { class: 'border-b border-line-soft' }, [
    el('div', { class: 'mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-3' }, [
      el('p', { class: 'font-semibold', text: 'Hospital Callejas · Recepción' }),
      el('div', { class: 'flex flex-wrap items-center gap-4 text-sm' }, [
        el('span', { text: `${session.displayName}${session.identifier ? ` (${session.identifier})` : ''}` }),
        out,
      ]),
    ]),
  ]);
}

function nav(current: PageId): HTMLElement {
  const links = PAGES.map(([id, label, href]) => {
    const a = el('a', { class: 'block border-l-4 px-3 py-2 hover:bg-mint-bg', text: label, attrs: { href } });
    a.classList.add(id === current ? 'border-mint' : 'border-transparent');
    if (id === current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
  return el('nav', { class: 'md:w-56 md:shrink-0', attrs: { 'aria-label': 'Menú de recepción' } }, [el('ul', { class: 'flex flex-col gap-1' }, links)]);
}

// Draws the frame once the session is confirmed to be a receptionist's; any other session goes to the sign-in page.
export async function mountFrame(current: PageId): Promise<Frame | undefined> {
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
  if (session.role !== 'receptionist') {
    location.assign(LOGIN_PAGE);
    return undefined;
  }
  const skip = el('a', { class: 'sr-only focus:not-sr-only focus:block focus:p-2', text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const main = el('main', { class: 'min-w-0 flex-1', attrs: { id: 'contenido', tabindex: '-1' } });
  const body = el('div', { class: 'mx-auto flex max-w-6xl flex-col gap-6 px-4 py-6 md:flex-row' }, [nav(current), main]);
  root.replaceChildren(skip, header(session), live, body);
  return { main, live };
}
