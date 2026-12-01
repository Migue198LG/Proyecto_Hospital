// Owner: team admin-caja (UI-A08). Other teams change this file only through a reviewed PR. xd
// Draws the page from the state; main.ts calls it again after every change. xd
import { el } from '../ui/dom.js';
import { renderProvisional } from './components/provisional.js';
import { renderReviewTable } from './components/review-table.js';
import { errorTitle } from './errors.js';
import { state } from './state.js';

function renderFailed(onRetry: () => void): HTMLElement {
  const code = state.errorCode ?? 'INTERNAL_ERROR';
  const retry = el('button', {
    class: 'mt-3 rounded-md bg-mint px-4 py-2 text-white',
    text: 'Reintentar',
    attrs: { type: 'button' },
  });
  retry.addEventListener('click', onRetry);
  const children: Node[] = [el('p', { class: 'font-medium text-error', text: errorTitle(code) })];
  if (state.errorMessage) children.push(el('p', { class: 'mt-1 text-error', text: state.errorMessage }));
  if (code !== 'OUTSIDE_HOSPITAL_NETWORK') children.push(retry);
  return el('div', { class: 'rounded-md border border-error p-4', attrs: { role: 'alert' } }, children);
}

function renderContent(onRetry: () => void): HTMLElement {
  switch (state.status) {
    case 'loading':
      return el('p', { class: 'text-ink-soft', text: 'Cargando la revisión...' });
    case 'failed':
      return renderFailed(onRetry);
    case 'ready':
      return state.items.length === 0
        ? el('p', { class: 'rounded-md bg-mint-bg p-4', text: 'No hay elementos pendientes de revisión.' })
        : renderReviewTable(state.items);
  }
}

export function render(main: HTMLElement, onRetry: () => void): void {
  main.replaceChildren(
    el('h1', { class: 'text-2xl font-semibold', text: 'Administración' }),
    el('h2', { class: 'mt-6 mb-3 text-xl font-semibold', text: 'Revisión del administrador' }),
    renderContent(onRetry),
    renderProvisional(),
  );
}
