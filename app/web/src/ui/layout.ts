// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
// Shared header and page frame, built with el() (no HTML strings). xd
import { currentSession, ROLE_LABEL, signOut } from '../shared/auth.js';
import { el } from './dom.js';

interface NavLink {
  href: string;
  label: string;
}

const PATIENT_LINKS: NavLink[] = [
  { href: '/', label: 'Inicio' },
  { href: '/agendar.html', label: 'Agendar consulta' },
  { href: '/mis-citas.html', label: 'Mis citas' },
];

const STAFF_LINKS: NavLink[] = [
  { href: '/medico.html', label: 'Médico' },
  { href: '/recepcion.html', label: 'Recepción' },
  { href: '/caja.html', label: 'Caja' },
  { href: '/admin.html', label: 'Administración' },
];

// Stage of each screen: the booking wizard is the teammates' final deliverable (task 2); the rest is a provisional demo xd
type FrontStage = 'Provisional' | 'Final';
const FINAL_PAGES = new Set<string>(['/agendar.html']);
const STAGE_HINTS: Record<FrontStage, string> = {
  Provisional: 'Pantalla provisional para la demostración de la segunda entrega; no es la versión final.',
  Final: 'Pantalla final, entregada por el equipo.',
};

function pageStage(path: string): FrontStage {
  return FINAL_PAGES.has(path) ? 'Final' : 'Provisional';
}

// '/' and '/index.html' are both Inicio xd
function currentPath(): string {
  return location.pathname === '/index.html' ? '/' : location.pathname;
}

function navLink(link: NavLink, here: string): HTMLAnchorElement {
  const active = link.href === here;
  const node = el('a', {
    class: active ? 'font-semibold text-mint underline underline-offset-4' : 'text-ink-soft hover:text-ink',
    text: link.label,
    attrs: { href: link.href },
  });
  if (active) node.setAttribute('aria-current', 'page');
  return node;
}

function navGroup(label: string, links: NavLink[], here: string): HTMLElement {
  return el('nav', { class: 'flex flex-wrap items-center gap-x-4 gap-y-1', attrs: { 'aria-label': label } }, [
    el('span', { class: 'text-sm text-ink-soft', text: `${label}:` }),
    ...links.map((link) => navLink(link, here)),
  ]);
}

// Appends the common header (title, patient nav and staff nav) to root xd
export function renderHeader(root: HTMLElement): void {
  const here = currentPath();
  const title = el('a', { class: 'text-xl font-semibold text-ink', text: 'Hospital Callejas', attrs: { href: '/' } });
  // Stage label next to the hospital name; add a page to FINAL_PAGES when its final version ships xd
  const stageName = pageStage(here);
  const stage = el('span', {
    class: stageName === 'Final'
      ? 'rounded border border-mint bg-mint-bg px-2 py-0.5 text-sm font-medium text-mint'
      : 'rounded border border-line px-2 py-0.5 text-sm font-medium text-ink-soft',
    text: stageName,
    attrs: { title: STAGE_HINTS[stageName] },
  });
  const brand = el('div', { class: 'flex flex-wrap items-center gap-x-3 gap-y-1' }, [title, stage]);
  const header = el('header', { class: 'border-b-2 border-line' }, [
    el('div', { class: 'mx-auto flex max-w-6xl flex-wrap items-center justify-between gap-x-8 gap-y-3 px-4 py-4' }, [
      brand,
      el('div', { class: 'flex flex-col gap-1' }, [navGroup('Paciente', PATIENT_LINKS, here), navGroup('Personal', STAFF_LINKS, here)]),
    ]),
  ]);
  header.firstElementChild?.append(sessionBox());
  root.append(header);
}

// Name of the person signed in and "Cerrar sesión" (UI-C03); filled once the session answers, and a 401 sends the page to the sign-in screen xd
function sessionBox(): HTMLElement {
  const box = el('div', { class: 'flex items-center gap-3 text-sm', attrs: { 'aria-live': 'polite' } });
  currentSession()
    .then((info) => {
      const button = el('button', { class: 'font-medium text-mint underline', text: 'Cerrar sesión', attrs: { type: 'button' } });
      const note = el('span', { class: 'text-error', attrs: { role: 'alert' } });
      button.addEventListener('click', () => {
        button.disabled = true;
        signOut().catch(() => {
          button.disabled = false;
          note.textContent = 'No se pudo cerrar la sesión. Intente de nuevo.';
        });
      });
      box.append(el('span', { text: `${info.displayName} (${ROLE_LABEL[info.role]})` }), button, note);
    })
    .catch(() => undefined);
  return box;
}

// Mounts header and <main> into #app; the title goes inside <main> so pages can redraw it xd
export function renderPage(title: string, subtitle?: string): HTMLElement {
  const root = document.querySelector<HTMLElement>('#app');
  if (!root) throw new Error('The page has no #app element');
  renderHeader(root);
  const main = el('main', { class: 'mx-auto max-w-6xl px-4 py-8' }, [el('h1', { class: 'text-2xl font-semibold', text: title })]);
  if (subtitle) main.append(el('p', { class: 'mt-1 text-ink-soft', text: subtitle }));
  root.append(main);
  return main;
}
