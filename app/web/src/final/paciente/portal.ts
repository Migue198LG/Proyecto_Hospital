// Shared pieces of the patient portal: session check, header with the main menu, HTML escaping and icons.
import { hasMinors, personById, resetDemo } from './mock';

export type Page = 'inicio' | 'agendar' | 'citas' | 'servicios' | 'menores' | 'datos';

const SESSION = 'portal.sesion';

/** The patient portal opens only with a patient session (set by «Iniciar sesión»); without one it goes to sign-in. */
export function requireSession(): void {
  const s = sessionStorage.getItem(SESSION);
  if (!s || JSON.parse(s).role !== 'paciente') location.replace('../iniciar-sesion.html');
}

export function signOut(): void {
  sessionStorage.removeItem(SESSION);
  location.href = '../index.html';
}

/** Escapes text placed inside an HTML template. */
export function esc(v: unknown): string {
  return String(v ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!);
}

export function renderHeader(current: Page): void {
  requireSession();
  const who = personById('lucia').name.split(' ').slice(0, 2).join(' ');
  const items: [Page, string, string][] = [
    ['inicio', 'Inicio', 'inicio.html'], ['agendar', 'Agendar consulta', 'agendar.html'], ['citas', 'Citas', 'citas.html'],
    ['servicios', 'Servicios', 'servicios.html'], ['menores', 'Mis menores', 'menores.html'], ['datos', 'Mis datos', 'mis-datos.html'],
  ];
  const links = items
    .filter(([id]) => id !== 'menores' || hasMinors())
    .map(([id, label, href]) => `<a href="${href}"${id === current ? ' aria-current="page"' : ''}>${label}</a>`)
    .join('');
  const bar = document.querySelector<HTMLElement>('header.bar')!;
  bar.innerHTML = `<div class="wrap">
    <a class="brand" href="inicio.html">Hospital Callejas</a>
    <nav class="nav" aria-label="Menú principal">${links}</nav>
    <div class="who"><span>${esc(who)}</span><button type="button" class="linkbtn" data-salir>Cerrar sesión</button></div>
    <details class="menu"><summary>Menú</summary><nav class="menu-list" aria-label="Menú principal">${links}<button type="button" data-salir>Cerrar sesión (${esc(who)})</button></nav></details>
  </div>`;
  bar.querySelectorAll('[data-salir]').forEach((b) => b.addEventListener('click', signOut));
  // Footer line of the demonstration: the data are simulated and can be reset.
  const foot = document.createElement('footer');
  foot.className = 'wrap demo-foot';
  foot.innerHTML = `<p>Versión académica: datos de ejemplo y pagos simulados. Hoy en la demostración: martes 17 de noviembre de 2026, 9:30 a.&nbsp;m. <button type="button" class="linkbtn">Reiniciar datos de ejemplo</button></p>`;
  foot.querySelector('button')!.addEventListener('click', () => { resetDemo(); location.reload(); });
  document.body.appendChild(foot);
}

/** Query-string value. */
export const param = (name: string): string => new URLSearchParams(location.search).get(name) ?? '';

/** Moves focus to an element after a re-render (for errors and new content). */
export function focusLater(sel: string): void {
  setTimeout(() => {
    const el = document.querySelector<HTMLElement>(sel);
    if (!el) return;
    if (!el.matches('input,select,textarea,button,a,[tabindex]')) el.setAttribute('tabindex', '-1');
    el.focus();
  }, 0);
}

export const ICON = {
  info: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 8v5M12 16.5v.01"/></svg>',
  error: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7.5v6M12 16.5v.01"/></svg>',
  warn: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 3.5 2.5 20h19L12 3.5z"/><path d="M12 10v4.5M12 17.5v.01"/></svg>',
  ok: '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="m8 12.5 2.8 2.8L16.5 9.5"/></svg>',
  fieldErr: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="M12 7.5v6M12 16.5v.01"/></svg>',
  check: '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg>',
  clock: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="13" r="7.5"/><path d="M12 9.5V13l2.5 1.8M4.5 4.5 2.5 6.5M19.5 4.5l2 2"/></svg>',
  pin: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/></svg>',
  paid: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="m8 12.5 2.8 2.8L16 10"/></svg>',
  empty: '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/></svg>',
};

export const fieldErr = (text: string, id = '') => `<p class="field-err"${id ? ` id="${id}"` : ''}>${ICON.fieldErr}${esc(text)}</p>`;
export const note = (html: string, kind: '' | 'warn' = '') => `<div class="note${kind ? ' ' + kind : ''}">${kind === 'warn' ? ICON.warn : ICON.info}<div><p>${html}</p></div></div>`;
export const alertBox = (html: string) => `<div class="alert" tabindex="-1">${ICON.error}<div><p>${html}</p></div></div>`;

/** Minimal step bar of a flow; done steps with an href are links back. */
export function steps(label: string, list: { name: string; href?: string }[], now: number, allDone = false): string {
  return `<nav aria-label="${esc(label)}"><ol class="steps" style="--n:${list.length}">${list
    .map((s, i) => {
      if (allDone || i < now) return `<li class="is-done">${s.href && !allDone ? `<a href="${s.href}"><span class="step-k">Paso ${i + 1}<span class="sr">, hecho</span></span><span class="step-name">${esc(s.name)}</span></a>` : `<span class="step-k">Paso ${i + 1}, hecho</span><span class="step-name">${esc(s.name)}</span>`}</li>`;
      if (i === now) return `<li class="is-now" aria-current="step"><span class="step-k">Paso ${i + 1} de ${list.length}</span><span class="step-name">${esc(s.name)}</span></li>`;
      return `<li><span class="step-k">Paso ${i + 1}, pendiente</span><span class="step-name">${esc(s.name)}</span></li>`;
    })
    .join('')}</ol></nav>`;
}

/** Booking choices carried from «Agendar consulta» to «Revisión». */
export const DRAFT = 'agendar.borrador';
export type Draft = { personId: string; espId: string; docId: string; day: string; start: number; caseId?: string };

/** Service purchase choices carried through «Comprar servicios», «Fecha y horario» and «Revisión y pago». */
export const SVC_DRAFT = 'servicios.borrador';
export type SvcDraft = { personId: string; svcIds: string[]; slots: Record<string, { day: string; start: number }> };
export function readSvcDraft(): SvcDraft | null {
  try { return JSON.parse(sessionStorage.getItem(SVC_DRAFT) ?? 'null'); } catch { return null; }
}
