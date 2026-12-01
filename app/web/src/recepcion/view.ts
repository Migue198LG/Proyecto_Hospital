// Owner: team front-staff (Recepción). Other teams change this file only through a reviewed PR. xd
// Draws the result area (loading, error, empty or table) from the state. xd
import { el } from '../ui/dom.js';
import { createFollowUpTable } from './components/follow-up-table.js';
import { state } from './state.js';

function notice(text: string, extra = ''): HTMLElement {
  return el('p', { class: `mt-4 rounded border-2 border-line-soft p-4 ${extra}`.trim(), text });
}

// Retry button for every error except the hospital-network one, which a retry cannot fix xd
function retryButton(onRetry: () => void): HTMLButtonElement {
  const button = el('button', { class: 'mt-3 rounded-md bg-mint px-4 py-2 text-white', text: 'Reintentar', attrs: { type: 'button' } });
  button.addEventListener('click', onRetry);
  return button;
}

// Replaces the content of the result region and the status text of the live region. xd
export function render(result: HTMLElement, live: HTMLElement, onRetry: () => void): void {
  result.replaceChildren();
  switch (state.status) {
    case 'loading':
      live.textContent = 'Cargando el seguimiento…';
      result.append(notice('Cargando el seguimiento…', 'text-ink-soft'));
      return;
    case 'error': {
      const error = state.error;
      live.textContent = error ? error.title : '';
      if (!error) return;
      result.append(
        el('div', { class: 'mt-4 rounded border-2 border-error p-4', attrs: { role: 'alert' } }, [
          el('p', { class: 'font-semibold text-error', text: error.title }),
          el('p', { class: 'mt-1', text: error.message }),
          ...(error.code === 'OUTSIDE_HOSPITAL_NETWORK' ? [] : [retryButton(onRetry)]),
        ]),
      );
      return;
    }
    case 'ready':
      if (state.items.length === 0) {
        live.textContent = 'No hay citas pendientes de seguimiento.';
        result.append(notice('No hay citas pendientes de seguimiento.'));
        return;
      }
      live.textContent = `${state.items.length} citas con seguimiento.`;
      result.append(createFollowUpTable(state.items));
  }
}
