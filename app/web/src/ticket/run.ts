// Owner: front teams (reception and administration). Changes through a reviewed PR.
// Runs «Ticket del paciente» inside a role's frame: checks the number, asks the API and moves the focus to the ticket.
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { formatMoney } from '../ui/format.js';
import type { Frame } from '../ui/staff-frame.js';
import { state } from './state.js';
import { render } from './view.js';

export function runTicket({ main, live }: Frame): void {
  const update = (): void => keepFocus(main, () => render(main, {
    onPatient: (v) => { state.patientId = v; },
    onIssue: () => { void issue(); },
  }));

  async function issue(): Promise<void> {
    const id = Number(state.patientId);
    state.error = Number.isInteger(id) && id > 0 ? undefined : 'Escriba el número de paciente.';
    if (state.error) { update(); focusFirstError(main); return; }
    state.status = 'loading';
    update();
    try {
      state.ticket = await api.patientTicket(id);
      state.status = 'ready';
      live.textContent = `Ticket emitido: total ${formatMoney(state.ticket.total)}.`;
    } catch (error) {
      state.status = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    update();
    if (state.status === 'ready') document.getElementById('ticket')?.focus();
  }

  update();
}
