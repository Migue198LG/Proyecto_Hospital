// Owner: team front-paciente (UI-P08). Other teams change this file only through a reviewed PR.
// Entry point of «Seguimiento de reembolsos». Refunds are processed online, never at the cash desk (D-04).
import '../style.css';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { loadRecords } from '../paciente-comun/records.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { FILTER, state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('citas');

if (frame) {
  const { main, live, people } = frame;
  const actions: ViewActions = {
    onOrigin(value) {
      const found = FILTER.find(([v]) => v === value);
      if (found) state.origin = found[0];
      update();
    },
    onOpen(id) {
      state.selected = id;
      state.view = 'detail';
      update();
      document.getElementById('refund-title')?.focus();
    },
    onList() { state.view = 'list'; update(); },
    onRetry: load,
  };
  const update = (): void => keepFocus(main, () => render(main, actions));

  function load(): void {
    state.status = 'loading';
    update();
    loadRecords(people)
      .then((records) => {
        state.records = records;
        state.status = 'ready';
        if (state.selected !== undefined && !records.refunds.some((r) => r.refundId === state.selected)) state.view = 'list';
        live.textContent = `${records.refunds.length} reembolsos.`;
      })
      .catch((error: unknown) => { state.status = 'failed'; state.error = errorText(error); })
      .finally(() => {
        update();
        if (state.view === 'detail') document.getElementById('refund-title')?.focus();
      });
  }

  load();
}
