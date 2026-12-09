// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Draws «Información del menor»: data, health, appointments and services, or why nothing is shown. xd
import type { MinorItem } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { icon } from '../ui/icon.js';
import { INTRO_PORTAL, TITLE_PORTAL } from '../ui/look-frame.js';
import { LINK_ACTION } from '../ui/look-form.js';
import { SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { COLS, FORM, TOP } from '../paciente-comun/look.js';
import { noticeOk, SECTION_SUB } from '../paciente-comun/look-servicios.js';
import { allergies, type AllergyActions } from './components/allergies.js';
import { back, data, header } from './components/data.js';
import { measure, type MeasureActions } from './components/measure.js';
import { appointments, conditions, services } from './components/records.js';
import { firstName, state } from './state.js';

export interface ViewActions extends MeasureActions, AllergyActions {
  onResult: (requestId: number) => void;
  onRetry: () => void;
}

// Once the link ended, nothing of the record is shown (D-133). xd
function ended(): HTMLElement {
  return el('div', { class: COLS }, [el('div', { class: FORM }, [
    back(),
    el('div', { class: TOP }, [el('div', {}, [
      el('h1', { class: TITLE_PORTAL, text: 'El acceso a este expediente terminó', attrs: { id: 'page-title', tabindex: '-1' } }),
      el('p', { class: INTRO_PORTAL, text: 'Esta persona ya no está vinculada a su cuenta, o nunca lo estuvo. Su expediente y su historial médico se conservan.' }),
    ])]),
    el('div', { class: 'flex max-w-[62ch] flex-col gap-3 border-t-2 border-line pt-7' }, [
      icon('lock', { size: 28, class: 'text-ink-soft' }),
      el('p', { class: 'text-ink-soft', text: 'No se muestra su información: datos, citas, servicios ni resultados.' }),
    ]),
  ])]);
}

function health(m: MinorItem, canEdit: boolean, a: ViewActions): HTMLElement {
  const n = state.notice;
  const parts: Node[] = [el('h2', { class: SECTION_TITLE, text: 'Datos de salud', attrs: { id: 'health-title' } })];
  const intro = canEdit
    ? 'Cada dato indica quién lo registró y cuándo. Lo que usted reporte no cambia lo que registró su médico, y los valores anteriores se conservan.'
    : `${firstName(m)} ya cumplió 18 años: usted puede consultar sus datos de salud, pero ya no reportarlos.`;
  parts.push(el('p', { class: SECTION_SUB, text: intro }));
  // The frame's live region already announced it; the notice keeps it visible and takes the focus. xd
  if (n) parts.push(n.kind === 'ok' ? noticeOk(n.text, { id: 'notice', tabindex: '-1' }) : notice('error', [n.text], { attrs: { id: 'notice', tabindex: '-1' } }));
  parts.push(measure('height', canEdit, a), measure('weight', canEdit, a), allergies(m, canEdit, a), conditions(state.health?.conditions ?? []));
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'health-title' } }, parts);
}

function bookingLinks(m: MinorItem): HTMLElement {
  return el('div', { class: 'flex flex-wrap items-center gap-x-6' }, [
    el('a', { class: LINK_ACTION, text: `Agendar consulta para ${firstName(m)}`, attrs: { href: '/final/paciente/agendar.html' } }),
    el('a', { class: LINK_ACTION, text: `Agendar servicio para ${firstName(m)}`, attrs: { href: '/final/paciente/comprar-servicios.html' } }),
  ]);
}

export function render(main: HTMLElement, self: string, a: ViewActions): void {
  if (state.status === 'ended') return main.replaceChildren(ended());
  if (state.status === 'loading') return main.replaceChildren(back(), message('loading', 'Cargando su información…'));
  const m = state.minor;
  if (state.status === 'failed' || !m) {
    const retry = button('Intentar de nuevo', a.onRetry);
    retry.id = 'retry';
    return main.replaceChildren(back(), message('error', `No se pudo cargar su información. ${state.error}`), retry);
  }
  const canEdit = state.health?.canReport === true;
  const parts: Node[] = [header(m), data(m, self), health(m, canEdit, a), appointments(state.appointments), services(state.services, a.onResult)];
  // Booking for the person stops once they turn 18 (D-34). xd
  if (m.canBook) parts.push(bookingLinks(m));
  main.replaceChildren(el('div', { class: COLS }, [el('div', { class: FORM }, parts)]));
}
