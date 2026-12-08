// Owner: team front-paciente (UI-P01–UI-P16). Other teams change this file only through a reviewed PR.
// Frame of the patient portal: skip link, header with the main menu and sign-out, live region, <main> and the demo footer line.
import type { SessionInfo, SessionPatient } from '../../../shared/contract.js';
import { signOut } from '../acceso-comun/account.js';
import { api, CHANGE_PASSWORD_PAGE, LOGIN_PAGE } from '../api.js';
import { el } from '../ui/dom.js';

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
    const a = el('a', { class: 'inline-flex min-h-11 items-center border-b-4 px-1', text: label, attrs: { href: `/final/paciente/${href}` } });
    a.classList.add(id === current ? 'border-mint' : 'border-transparent');
    if (id === current) a.setAttribute('aria-current', 'page');
    return el('li', {}, [a]);
  });
  const out = el('button', { class: 'min-h-11 underline underline-offset-4 hover:text-mint', text: 'Cerrar sesión', attrs: { type: 'button' } });
  out.addEventListener('click', () => void signOut().then(() => location.assign('/final/index.html')));
  return el('header', { class: 'border-b border-line-soft print:hidden' }, [
    el('div', { class: 'mx-auto flex max-w-5xl flex-wrap items-center justify-between gap-x-6 gap-y-2 px-4 py-2' }, [
      el('a', { class: 'text-lg font-semibold', text: 'Hospital Callejas', attrs: { href: '/final/paciente/inicio.html' } }),
      el('div', { class: 'flex flex-wrap items-center gap-4 text-sm' }, [el('span', { text: f.self.name }), out]),
      el('nav', { class: 'w-full', attrs: { 'aria-label': 'Menú principal' } }, [el('ul', { class: 'flex flex-wrap gap-x-5' }, links)]),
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
  const skip = el('a', { class: 'sr-only focus:not-sr-only focus:block focus:p-2 print:hidden', text: 'Saltar al contenido', attrs: { href: '#contenido' } });
  const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
  const main = el('main', { class: 'mx-auto w-full max-w-5xl px-4 py-6', attrs: { id: 'contenido', tabindex: '-1' } });
  // D-38: the data come from the hospital database; payments are simulated.
  const footer = el('footer', { class: 'border-t border-line-soft print:hidden' }, [
    el('p', { class: 'mx-auto max-w-5xl px-4 py-4 text-sm text-ink-soft', text: 'Versión académica: datos de la base del hospital y pagos simulados.' }),
  ]);
  root.replaceChildren(skip, header({ session, self, people }, current), live, main, footer);
  return { main, live, session, self, people };
}
