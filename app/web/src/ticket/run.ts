// Owner: front teams (reception and administration). Changes through a reviewed PR.
// Runs «Ticket del paciente» inside a role's frame: finds the patient by name, issues the ticket of the one chosen and moves the focus to it.
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { formatMoney } from '../ui/format.js';
import type { Frame } from '../ui/staff-frame.js';
import { state } from './state.js';
import { render } from './view.js';

export function runTicket({ main, live }: Frame): void {
  const update = (): void => keepFocus(main, () => render(main, {
    onQuery: (v) => { state.query = v; },
    onSearch: () => { void search(); },
    onPick: (key) => { void issue(key); },
  }));

  // A late answer for a name no longer typed is discarded
  async function search(): Promise<void> {
    const q = state.query.trim();
    state.error = q.length >= 2 ? undefined : 'Escriba al menos 2 letras del nombre.';
    if (state.error) { update(); focusFirstError(main); return; }
    Object.assign(state, { search: 'loading', found: [], chosen: undefined, status: 'idle', ticket: undefined });
    update();
    try {
      const found = await api.ticketCustomers(q);
      if (state.query.trim() !== q) return;
      Object.assign(state, { found, search: 'ready' });
      live.textContent = found.length ? `${found.length} coincidencia(s).` : 'Sin coincidencias.';
    } catch (error) {
      if (state.query.trim() !== q) return;
      Object.assign(state, { search: 'failed', error: errorText(error) });
      live.textContent = state.error ?? '';
    }
    update();
  }

  // A patient's ticket or a customer without an account's ticket (D-151); a late answer for another person is discarded
  async function issue(key: string): Promise<void> {
    Object.assign(state, { chosen: key, status: 'loading', ticket: undefined });
    update();
    const [kind, id] = [key.split(':')[0], Number(key.split(':')[1])];
    try {
      const ticket = kind === 'walk_in' ? await api.walkInTicket(id) : await api.patientTicket(id);
      if (state.chosen !== key) return;
      Object.assign(state, { ticket, status: 'ready' });
      live.textContent = `Ticket emitido: total ${formatMoney(ticket.total)}.`;
    } catch (error) {
      if (state.chosen !== key) return;
      Object.assign(state, { status: 'failed', loadError: errorText(error) });
      live.textContent = state.loadError;
    }
    update();
    if (state.status === 'ready') document.getElementById('ticket')?.focus();
  }

  update();
}
