// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Entry point of «Citas»: the appointments of the patient and of their minors, with filters and the detail of the chosen one.
import '../style.css';
import { announcePdf, appointmentPdf } from '../paciente-comun/pdf.js';
import { api } from '../api.js';
import { mountPatientFrame } from '../paciente-comun/frame.js';
import { loadRecords } from '../paciente-comun/records.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { NO_FILTERS, state } from './state.js';
import { render, type ViewActions } from './view.js';

const frame = await mountPatientFrame('citas');

if (frame) {
  const { main, live, self, people } = frame;
  const focus = (id: string): void => document.getElementById(id)?.focus();

  // The list has no payment instant: it comes from the payment detail of the chosen appointment (D-89).
  function readPaidAt(): void {
    const all = state.records.appointments;
    const a = all.find((x) => x.folio === state.selected) ?? [...all].reverse().find((x) => x.statusNo <= 2);
    if (!a || a.price === 0 || state.paidAt[a.folio] !== undefined || ![2, 4, 5, 6, 7, 8].includes(a.statusNo)) return;
    api.paymentDetail(a.folio, a.person.patientId)
      .then((d) => { if (d.paidAt) { state.paidAt[a.folio] = d.paidAt; update(); } })
      .catch(() => undefined);
  }

  const actions: ViewActions = {
    onSelect(folio) { state.selected = folio; update(); focus('detail-title'); readPaidAt(); },
    onOriginal(folio) { state.filters = { ...NO_FILTERS }; actions.onSelect(folio); },
    onFilter(key, value) { state.filters[key] = value; update(); },
    onClear() { state.filters = { ...NO_FILTERS }; update(); },
    onPdf(a) { announcePdf(appointmentPdf(a.folio, a.person.patientId), a.folio, live, update); },
    onRetry: load,
  };

  function update(): void {
    keepFocus(main, () => render(main, self, people, actions));
  }

  function load(): void {
    state.status = 'loading';
    update();
    loadRecords(people)
      .then((records) => {
        state.records = records;
        state.status = 'ready';
        live.textContent = `${records.appointments.length} citas.`;
      })
      .catch((error: unknown) => {
        state.status = 'failed';
        state.error = errorText(error);
        live.textContent = state.error;
      })
      .finally(() => {
        update();
        readPaidAt();
      });
  }

  load();
}
