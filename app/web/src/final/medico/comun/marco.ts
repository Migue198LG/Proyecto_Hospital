// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The doctor's page frame: one session read (role doctor; D-150 password change first), header, menu, ONE aria-live region and <main>.
// It follows ui/staff-frame.ts but is the doctor's own, so a failed session read shows the network block or the error with a retry. xd
import type { SessionInfo } from '../../../../../shared/contract.js';
import { api, LOGIN_PAGE } from '../../../api.js';
import { el } from '../../../ui/dom.js';
import { PAGE_MAIN, SKIP, STAFF_BODY_COMPACT } from '../../../ui/look-frame.js';
import { LOADING } from '../../../ui/look-list.js';
import { doctorHeader, doctorNav, type DoctorPage } from './cabecera.js';
import { showFailure } from './fallo.js';

export type { DoctorPage } from './cabecera.js';

export interface DoctorFrame {
  main: HTMLElement;
  /** The page's only aria-live region: change its textContent, never replace it. xd */
  live: HTMLElement;
  session: SessionInfo;
}

const CHANGE_PASSWORD_PAGE = '/final/cambiar-contrasena.html';

function appRoot(): HTMLElement {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  return root;
}

const liveRegion = (): HTMLElement => el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });

/** The session of this page; a failed read keeps a bare frame (no menu) and shows the failure with a retry that reads it again. xd */
async function readSession(root: HTMLElement, live: HTMLElement): Promise<SessionInfo | undefined> {
  try {
    return await api.session();
  } catch (error) {
    // SESSION_INVALID already sent the browser to the sign-in page from api.ts. xd
    const main = el('main', { class: `mx-auto w-full max-w-330 px-4 ${PAGE_MAIN}`, attrs: { id: 'contenido', tabindex: '-1' } });
    root.replaceChildren(live, main);
    showFailure(main, live, error, () => location.reload());
    return undefined;
  }
}

/**
 * Draws the frame for a doctor session and resolves its parts, with «Cargando…» in <main> (announced through `live`). Resolves undefined
 * when the page must not draw: no session or another role (the browser leaves for the sign-in page), a password to change first (D-150),
 * or a failed session read (the frame shows the failure with a retry). xd
 */
export async function mountDoctorFrame(current: DoctorPage): Promise<DoctorFrame | undefined> {
  const root = appRoot();
  const live = liveRegion();
  const session = await readSession(root, live);
  if (!session) return undefined;
  if (session.role !== 'doctor') {
    location.assign(LOGIN_PAGE);
    return undefined;
  }
  if (session.mustChangePassword) {
    location.assign(CHANGE_PASSWORD_PAGE);
    return undefined;
  }
  const skip = el('a', { class: SKIP, text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const main = el('main', { class: PAGE_MAIN, attrs: { id: 'contenido', tabindex: '-1' } }, [
    el('p', { class: LOADING, text: 'Cargando…' }),
  ]);
  const body = el('div', { class: STAFF_BODY_COMPACT }, [doctorNav(current), main]);
  root.replaceChildren(skip, doctorHeader(session, current), live, body);
  live.textContent = 'Cargando…';
  return { main, live, session };
}
