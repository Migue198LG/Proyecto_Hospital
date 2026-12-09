// Owner: team front-paciente (UI-P01–UI-P16). Other teams change this file only through a reviewed PR.
// Frame of the patient portal: skip link, header with the main menu and sign-out, live region, <main> and the demo footer line.
import type { SessionInfo, SessionPatient } from '../../../shared/contract.js';
import { signOut } from '../acceso-comun/account.js';
import { api, CHANGE_PASSWORD_PAGE, LOGIN_PAGE } from '../api.js';
import { el } from '../ui/dom.js';
import {
  BRAND, FOOTER, FOOTER_TEXT, HEADER, HEADER_ROW, PORTAL_MAIN, SIGN_OUT, SKIP, TOP_NAV, TOP_NAV_LINK, TOP_NAV_LIST, WHO_PORTAL,
} from '../ui/look-frame.js';

export type PatientPage = 'inicio' | 'agendar' | 'citas' | 'servicios' | 'menores' | 'datos';

export interface PatientFrame {
  main: HTMLElement;
  live: HTMLElement;
  session: SessionInfo;
  self: SessionPatient;
  /** The own record first, then the linked people (minors, or former minors who turned 18). */
  people: SessionPatient[];
}

const PAGES: [PatientPage, string, string][] = [
  ['inicio', 'Inicio', 'inicio.html'], ['agendar', 'Agendar consulta', 'agendar.html'], ['citas', 'Citas', 'citas.html'],
  ['servicios', 'Servicios', 'servicios.html'], ['menores', 'Mis menores', 'menores.html'], ['datos', 'Mis datos', 'mis-datos.html'],
];

function header(f: Omit<PatientFrame, 'main' | 'live'>, current: PatientPage): HTMLElement {
  const links = PAGES.filter(([id]) => id !== 'menores' || f.people.length > 1).map(([id, label, href]) => {
    const a = el('a', { class: TOP_NAV_LINK, text: label, attrs: { href: `/final/paciente/${href}` } });
    if (id === current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
  const out = el('button', { class: SIGN_OUT, text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => void signOut().then(() => location.assign('/final/index.html')));
  // The DOM order stays brand, who, menu; the classes put the menu in the header row from 1140 px. xd
  return el('header', { class: `${HEADER} print:hidden` }, [
    el('div', { class: HEADER_ROW }, [
      el('a', { class: BRAND, text: 'Hospital Callejas', attrs: { href: '/final/paciente/inicio.html' } }),
      el('div', { class: WHO_PORTAL }, [el('span', { text: f.self.name }), out]),
      el('nav', { class: TOP_NAV, attrs: { 'aria-label': 'Menú principal' } }, [el('ul', { class: TOP_NAV_LIST }, links)]),
    ]),
  ]);
}

// Draws the frame once the session is confirmed to be a patient's; any other session goes to the sign-in page.
export async function mountPatientFrame(current: PatientPage): Promise<PatientFrame | undefined> {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  let session: SessionInfo;
  try {
    session = await api.session();
  } catch {
    location.assign(LOGIN_PAGE);
    return undefined;
  }
  const self = session.patients.find((p) => p.isOwn) ?? session.patients[0];
  if (session.role !== 'patient' || !self) {
    location.assign(LOGIN_PAGE);
    return undefined;
  }
  // D-150: a password set by someone else is changed before anything else.
  if (session.mustChangePassword) {
    location.assign(CHANGE_PASSWORD_PAGE);
    return undefined;
  }
  const people = [self, ...session.patients.filter((p) => p !== self)];
  const skip = el('a', { class: `${SKIP} print:hidden`, text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  const main = el('main', { class: PORTAL_MAIN, attrs: { id: 'contenido', tabindex: '-1' } });
  // D-38: the data come from the hospital database; payments are simulated.
  const footer = el('footer', { class: `${FOOTER} print:hidden` }, [
    el('p', { class: FOOTER_TEXT, text: 'Versión académica: datos de la base del hospital y pagos simulados.' }),
  ]);
  root.replaceChildren(skip, header({ session, self, people }, current), live, main, footer);
  return { main, live, session, self, people };
}
