// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Draws «Información del menor»: data, health, appointments and services, or why nothing is shown. xd
import type { MinorItem } from '../../../shared/contract.js';
import { button, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { allergies, type AllergyActions } from './components/allergies.js';
import { back, data, header } from './components/data.js';
import { measure, type MeasureActions } from './components/measure.js';
import { LINK } from './components/parts.js';
import { appointments, conditions, services } from './components/records.js';
import { firstName, state } from './state.js';

export interface ViewActions extends MeasureActions, AllergyActions {
  onResult: (requestId: number) => void;
  onRetry: () => void;
}

// Once the link ended, nothing of the record is shown (D-133). xd
function ended(): HTMLElement {
  return el('div', { class: 'mx-auto flex max-w-3xl flex-col gap-3' }, [
    back(),
    el('h1', { class: 'text-2xl font-semibold', text: 'El acceso a este expediente terminó', attrs: { id: 'page-title', tabindex: '-1' } }),
    el('p', { text: 'Esta persona ya no está vinculada a su cuenta, o nunca lo estuvo. Su expediente y su historial médico se conservan.' }),
    el('p', { class: 'text-ink-soft', text: 'No se muestra su información: datos, citas, servicios ni resultados.' }),
  ]);
}

function health(m: MinorItem, canEdit: boolean, a: ViewActions): HTMLElement {
  const n = state.notice;
  const parts: Node[] = [el('h2', { class: 'text-xl font-semibold', text: 'Datos de salud', attrs: { id: 'health-title' } })];
  const intro = canEdit
    ? 'Cada dato indica quién lo registró y cuándo. Lo que usted reporte no cambia lo que registró su médico, y los valores anteriores se conservan.'
    : `${firstName(m)} ya cumplió 18 años: usted puede consultar sus datos de salud, pero ya no reportarlos.`;
  parts.push(el('p', { class: 'text-sm text-ink-soft', text: intro }));
  // The frame's live region already announced it; the paragraph keeps it visible and takes the focus. xd
  if (n) parts.push(el('p', { class: n.kind === 'ok' ? 'text-mint' : 'text-error', text: n.text, attrs: { id: 'notice', tabindex: '-1' } }));
  parts.push(measure('height', canEdit, a), measure('weight', canEdit, a), allergies(m, canEdit, a), conditions(state.health?.conditions ?? []));
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'health-title' } }, parts);
}

function bookingLinks(m: MinorItem): HTMLElement {
  return el('div', { class: 'flex flex-wrap gap-x-6' }, [
    el('a', { class: LINK, text: `Agendar consulta para ${firstName(m)}`, attrs: { href: '/final/paciente/agendar.html' } }),
    el('a', { class: LINK, text: `Agendar servicio para ${firstName(m)}`, attrs: { href: '/final/paciente/comprar-servicios.html' } }),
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
  main.replaceChildren(el('div', { class: 'mx-auto flex max-w-3xl flex-col gap-6' }, parts));
}
