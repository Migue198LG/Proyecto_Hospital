// Frame of the doctor's pages (UI-D01–UI-D07): session check, staff header with side menu, the hospital-network block,
// the demonstration footer, and the Spanish date formats of the «Médico» canvas.
import { DOW, MON, clock } from '../paciente/fechas';
import { esc, ICON } from '../paciente/portal';
import { STATUS, doctor, patient as patientOf, recordOpen, resetDemo, toClose, type Appointment } from './mock';

export { esc, ICON };
export type Page = 'agenda' | 'consultas' | 'recetas' | 'bitacora' | 'solicitudes' | 'perfil';

const SESSION = 'portal.sesion';
const OFF = 'medico.fueraRed';

/** Doctor pages open only with a doctor session (set by «Iniciar sesión»); without one they go to sign-in. */
function requireSession(): boolean {
  const s = sessionStorage.getItem(SESSION);
  if (!s || JSON.parse(s).role !== 'medico') { location.replace('../iniciar-sesion.html'); return false; }
  return true;
}

/** Simulated position of the computer: D-122 and D-134 block every doctor function outside the hospital network. */
export const offNetwork = (): boolean => !!sessionStorage.getItem(OFF);

/**
 * Draws the header, the side menu, and the footer. Returns false when the page must not draw its content
 * (no session, or the computer left the hospital network: then the network message is shown instead).
 */
export function frame(current: Page): boolean {
  if (!requireSession()) return false;
  const d = doctor();
  const items: [Page, string, string][] = [
    ['agenda', 'Agenda', 'agenda.html'], ['consultas', 'Consultas', 'consultas.html'], ['recetas', 'Recetas', 'recetas.html'],
    ['bitacora', 'Bitácora de citas', 'bitacora.html'], ['solicitudes', 'Solicitudes de cancelación', 'solicitudes.html'], ['perfil', 'Mi perfil', 'perfil.html'],
  ];
  const links = items.map(([id, label, href]) => `<a href="${href}"${id === current ? ' aria-current="page"' : ''}>${label}</a>`).join('');
  const off = offNetwork();
  const bar = document.querySelector<HTMLElement>('header.bar')!;
  bar.innerHTML = `<div class="wrap wide">
    <a class="brand" href="agenda.html">Hospital Callejas</a>
    <span class="role">Médico</span>
    <div class="swho"><span class="me"><b>${esc(d.name)}</b><span>${esc(d.id)}</span></span><button type="button" class="linkbtn" data-salir>Cerrar sesión</button></div>
    ${off ? '' : `<details class="menu"><summary>Menú</summary><nav class="menu-list" aria-label="Menú principal">${links}<button type="button" data-salir>Cerrar sesión</button></nav></details>`}
  </div>`;
  bar.querySelectorAll('[data-salir]').forEach((b) => b.addEventListener('click', () => {
    sessionStorage.removeItem(SESSION);
    location.href = '../index.html';
  }));

  const main = document.querySelector<HTMLElement>('main')!;
  if (!off) {
    const nav = document.createElement('nav');
    nav.className = 'snav';
    nav.setAttribute('aria-label', 'Menú principal');
    nav.innerHTML = links;
    const shell = document.createElement('div');
    shell.className = 'shell';
    main.before(shell);
    shell.append(nav, main);
  } else {
    main.innerHTML = `<div class="netpage">
      <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8 10.5V7.5a4 4 0 0 1 8 0v3"/></svg>
      <h1>Disponible solo desde la red del hospital</h1>
      <p>Su sesión se abrió en el hospital, pero el equipo ya no está conectado a su red. Por eso se bloqueó esta función.</p>
      <p class="soft">Vuelva a conectarse a la red del hospital e intente de nuevo. No se perdió lo que ya estaba guardado.</p>
      <div class="acts"><button type="button" class="btn primary" id="net-retry">Intentar de nuevo</button></div>
      <p class="soft" role="status" id="net-msg"></p>
    </div>`;
    let tries = 0;
    main.querySelector('#net-retry')!.addEventListener('click', () => {
      if (!offNetwork()) return location.reload();
      main.querySelector('#net-msg')!.textContent = `Todavía no hay conexión con la red del hospital. Intento ${++tries}.`;
    });
  }

  // Demonstration footer: the data are simulated; the network position can be simulated too.
  const foot = document.createElement('footer');
  foot.className = 'wrap wide demo-foot';
  foot.innerHTML = `<p>Versión académica: datos de ejemplo. Hoy en la demostración: martes 17 de noviembre de 2026, 10:02 a.&nbsp;m.
    <button type="button" class="linkbtn" data-red>${off ? 'Volver a conectar a la red del hospital' : 'Simular equipo fuera de la red del hospital'}</button>
    <button type="button" class="linkbtn" data-reset>Reiniciar datos de ejemplo</button></p>`;
  foot.querySelector('[data-red]')!.addEventListener('click', () => {
    if (off) sessionStorage.removeItem(OFF); else sessionStorage.setItem(OFF, '1');
    location.reload();
  });
  foot.querySelector('[data-reset]')!.addEventListener('click', () => { resetDemo(); location.reload(); });
  document.body.appendChild(foot);
  return !off;
}

// ---- Dates as the canvas writes them ------------------------------------------------------------------------------------------
const d = (iso: string | Date): Date => (typeof iso === 'string' ? new Date(iso) : iso);
export const hm = (iso: string | Date): string => { const t = d(iso); return clock(t.getHours() * 60 + t.getMinutes()); };
/** «martes 17 de noviembre» (+ « de 2026») */
export const day = (iso: string | Date, year = false): string => { const t = d(iso); return `${DOW[t.getDay()]} ${t.getDate()} de ${MON[t.getMonth()]}${year ? ` de ${t.getFullYear()}` : ''}`; };
export const Day = (iso: string | Date, year = false): string => { const s = day(iso, year); return s.charAt(0).toUpperCase() + s.slice(1); };
/** «12:00 p. m. a 2:00 p. m.» for a two-hour consultation */
export const block = (iso: string): string => { const t = d(iso); const m = t.getHours() * 60 + t.getMinutes(); return `${clock(m)} a ${clock(m + 120)}`; };
/** «17 nov 2026, 9:56 a. m.» */
export const short = (iso: string): string => { const t = d(iso); return `${t.getDate()} ${MON[t.getMonth()].slice(0, 3)} ${t.getFullYear()}, ${hm(t)}`; };
export const sameDay = (a: string | Date, b: string | Date): boolean => d(a).toDateString() === d(b).toDateString();
export const age = (birth: string, on: Date): number => {
  const [y, m, dd] = birth.split('-').map(Number);
  return on.getFullYear() - y - (on.getMonth() + 1 < m || (on.getMonth() + 1 === m && on.getDate() < dd) ? 1 : 0);
};
export const birthText = (birth: string): string => { const [y, m, dd] = birth.split('-').map(Number); return `${dd} de ${MON[m - 1]} de ${y}`; };

export const param = (name: string): string => new URLSearchParams(location.search).get(name) ?? '';
export const note = (html: string, kind: '' | 'warn' = '') => `<div class="note${kind ? ' ' + kind : ''}">${kind === 'warn' ? ICON.warn : ICON.info}<div><p>${html}</p></div></div>`;
export const alertBox = (html: string) => `<div class="alert" role="alert" tabindex="-1">${ICON.error}<div><p>${html}</p></div></div>`;
export const status = (text: string, cls = '') => `<span class="status sm ${cls}">${esc(text)}</span>`;

/** A modal dialog with Escape and a focus trap; returns a function that closes it. */
export function dialog(html: string, onClose?: () => void): { root: HTMLElement; close: () => void } {
  const back = document.activeElement as HTMLElement | null;
  const scrim = document.createElement('div');
  scrim.className = 'scrim';
  scrim.innerHTML = `<section class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t">${html}</section>`;
  document.body.appendChild(scrim);
  const root = scrim.querySelector<HTMLElement>('.dlg')!;
  const close = () => { scrim.remove(); onClose?.(); back?.focus(); };
  root.addEventListener('keydown', (e) => {
    if (e.key === 'Escape') { e.preventDefault(); close(); }
    if (e.key !== 'Tab') return;
    const f = [...root.querySelectorAll<HTMLElement>('button, a[href], input, textarea, select')].filter((x) => !x.hasAttribute('disabled'));
    if (!f.length) return;
    if (e.shiftKey && document.activeElement === f[0]) { e.preventDefault(); f[f.length - 1].focus(); }
    else if (!e.shiftKey && document.activeElement === f[f.length - 1]) { e.preventDefault(); f[0].focus(); }
  });
  const h = root.querySelector<HTMLElement>('#dlg-t');
  h?.setAttribute('tabindex', '-1');
  h?.focus();
  return { root, close };
}

// ---- Appointment pieces shared by Agenda and Consultas ---------------------------------------------------------------------------
const CLS: Record<number, string> = { 1: '', 2: 'paid', 3: 'cancel', 4: 'cancel', 5: 'cancel', 6: 'done', 7: 'bad', 8: 'warn' };
/** Status as the doctor reads it: «Por cerrar», «En consulta», «Llegó» refine status 2. */
export function apptStatus(a: Appointment): string {
  if (a.status === 2) {
    if (a.consult?.state === 'progress') return toClose(a) ? status('Por cerrar', 'warn') : status('En consulta', 'paid');
    if (a.checkIn) return status(`Llegó ${hm(a.checkIn.at)}`, 'paid');
  }
  return status(STATUS[a.status], CLS[a.status]);
}
export function apptActions(a: Appointment): string {
  const out: string[] = [];
  if (a.status === 2 && (a.checkIn || a.consult)) out.push(`<a class="lnk" href="consulta.html?cita=${a.folio}">${a.consult ? 'Continuar consulta' : 'Ir a la consulta'}</a>`);
  if (recordOpen(a)) out.push(`<a class="lnk" href="expediente.html?cita=${a.folio}">Ver expediente</a>`);
  if (a.consult?.state === 'closed') out.push(`<a class="lnk" href="receta.html?folio=${a.consult.rx}">Ver receta</a>`);
  if (a.request?.decision === 'pendiente') out.push(`<a class="lnk" href="solicitud.html?cita=${a.folio}">Cancelación solicitada</a>`);
  return out.join('');
}
export function apptRow(a: Appointment, opts: { next?: boolean; date?: boolean } = {}): string {
  const p = patientOf(a.patientId);
  const pc = toClose(a);
  return `<li class="appt-row${opts.next ? ' next' : ''}${pc ? ' pc' : ''}">
    <div><span class="t">${opts.date || pc ? esc(Day(a.start)) + '<br>' : ''}${esc(block(a.start))}</span></div>
    <div><span class="n">${esc(p.name)}</span> ${opts.next ? '<span class="next-tag">Siguiente</span>' : ''} ${a.free ? '<span class="free">Sin costo</span>' : ''}
      <span class="m" style="display:block">Paciente ${esc(p.id)} · ${esc(a.folio)}${pc ? ` · cierre a más tardar ${esc(hm(new Date(new Date(a.start).getTime() + 86_400_000)))} de hoy` : ''}</span></div>
    <div class="e">${apptStatus(a)}${apptActions(a)}</div>
  </li>`;
}
