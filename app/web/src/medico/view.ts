// Owner: team front-staff (Médico). Other teams change this file only through a reviewed PR. xd
// Draws the result area (loading, error, empty or table) from the state. xd
import { el } from '../ui/dom.js';
import { createAgendaTable } from './components/agenda-table.js';
import { state } from './state.js';

function notice(text: string, extra = ''): HTMLElement {
  return el('p', { class: `mt-4 rounded border-2 border-line-soft p-4 ${extra}`.trim(), text });
}

// Replaces the content of the result region and the status text of the live region. xd
export function render(result: HTMLElement, live: HTMLElement): void {
  result.replaceChildren();
  switch (state.status) {
    case 'idle':
      live.textContent = '';
      result.append(notice('Elige una especialidad, un médico y una fecha para ver la agenda.', 'text-ink-soft'));
      return;
    case 'loading':
      live.textContent = 'Cargando la agenda…';
      result.append(notice('Cargando la agenda…', 'text-ink-soft'));
      return;
    case 'error': {
      const error = state.error;
      live.textContent = error ? error.title : '';
      if (!error) return;
      const box = el('div', { class: 'mt-4 rounded border-2 border-error p-4', attrs: { role: 'alert', id: 'agenda-error' } }, [
        el('p', { class: 'font-semibold text-error', text: error.title }),
        el('p', { class: 'mt-1', text: error.message }),
      ]);
      result.append(box);
      return;
    }
    case 'ready':
      if (state.items.length === 0) {
        live.textContent = 'No hay citas en esa fecha.';
        result.append(notice('No hay citas para este médico en esa fecha.'));
        return;
      }
      live.textContent = `${state.items.length} citas en la agenda.`;
      result.append(createAgendaTable(state.items));
  }
}
