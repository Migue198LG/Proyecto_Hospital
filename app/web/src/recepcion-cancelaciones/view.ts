// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Draws «Cancelaciones» from the state: pending requests first, as the API sends them.
import { button, heading, message } from '../recepcion-comun/controls.js';
import { el } from '../ui/dom.js';
import { requestRow, type RowActions } from './components/request-row.js';
import { state } from './state.js';

export interface ViewActions extends Omit<RowActions, 'onStart'> {
  onStart: (requestId: number, approve: boolean) => void;
  onRetry: () => void;
}

function list(a: ViewActions): HTMLElement {
  if (state.status === 'loading') return message('loading', 'Cargando las solicitudes…');
  if (state.status === 'failed') return el('div', {}, [message('error', state.error), button('Reintentar', a.onRetry)]);
  if (!state.items.length) return message('empty', 'No hay solicitudes de cancelación.');
  return el('ul', {}, state.items.map((x) => {
    const d = state.decision?.requestId === x.requestId ? state.decision : undefined;
    return requestRow(x, d, { ...a, onStart: (approve) => a.onStart(x.requestId, approve) });
  }));
}

export function render(main: HTMLElement, a: ViewActions): void {
  const parts: HTMLElement[] = [heading('Cancelaciones', 'Un médico nunca cancela directamente: recepción aprueba o rechaza su solicitud antes del inicio de la cita.')];
  if (state.done) parts.push(message('ok', state.done));
  main.replaceChildren(...parts, list(a));
}
