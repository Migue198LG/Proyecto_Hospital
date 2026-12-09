// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Draws «Cancelaciones» from the state: pending requests first, as the API sends them.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { emptyLine } from '../ui/list-row.js';
import { ROWS, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { recentSection } from './components/recent.js';
import { requestRow, type RowActions } from './components/request-row.js';
import { unknownResult } from '../ui/unknown.js';
import { state } from './state.js';

export interface ViewActions extends Omit<RowActions, 'onStart'> {
  onStart: (requestId: number, approve: boolean) => void;
  onRetry: () => void;
  onRetryRecent: () => void;
}

function list(a: ViewActions): HTMLElement {
  if (state.status === 'loading') return message('loading', 'Cargando las solicitudes…');
  if (state.status === 'failed') return el('div', { class: 'flex flex-col gap-3.5' }, [message('error', state.error), button('Reintentar', a.onRetry)]);
  if (!state.items.length) return emptyLine('No hay solicitudes de cancelación.', 'file-text');
  return el('ul', { class: ROWS }, state.items.map((x) => {
    const d = state.decision?.requestId === x.requestId ? state.decision : undefined;
    return requestRow(x, d, { ...a, onStart: (approve) => a.onStart(x.requestId, approve) });
  }));
}

export function render(main: HTMLElement, a: ViewActions): void {
  const parts: HTMLElement[] = [heading('Cancelaciones', 'Un médico nunca cancela directamente: recepción aprueba o rechaza su solicitud antes del inicio de la cita.', 'staff')];
  if (state.unknown) parts.push(unknownResult('La lista ya se recargó: revise si la decisión quedó antes de intentarlo otra vez.'));
  if (state.done) parts.push(message('ok', state.done));
  main.replaceChildren(...parts, el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: 'Solicitudes de cancelación de médicos' }), list(a)]), recentSection(a.onRetryRecent));
}
