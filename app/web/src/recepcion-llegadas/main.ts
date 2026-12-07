// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// Entry point of «Llegadas de hoy»: mounts the frame, loads today's consultations and services and wires the check-in.
import '../style.css';
import { api } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { hospitalDay } from '../ui/format.js';
import { closeForm, openForm, state, validate } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('llegadas');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, { onOpen, onChange: update, onSubmit, onCancel, onRetry: load }));

  function load(): void {
    state.status = 'loading';
    update();
    Promise.all([api.arrivals(), api.servicesToday(hospitalDay())])
      .then(([arrivals, services]) => {
        state.arrivals = arrivals;
        state.services = services;
        state.status = 'ready';
        live.textContent = `${arrivals.length} consultas y ${services.length} servicios hoy.`;
      })
      .catch((error: unknown) => {
        state.status = 'failed';
        state.loadError = errorText(error);
        live.textContent = state.loadError;
      })
      .finally(update);
  }

  function onOpen(kind: 'consultation' | 'service', id: number): void {
    openForm(kind, id);
    update();
    main.querySelector<HTMLInputElement>('input[name="doc"]')?.focus();
    const service = state.services.find((s) => s.requestId === id);
    if (kind !== 'service' || !service) return;
    api.technicians(service.laboratory)
      .then((list) => { if (state.form) state.form.technicians = list; })
      .catch((error: unknown) => { if (state.form) state.form.errors.server = errorText(error); })
      .finally(update);
  }

  function onCancel(): void {
    closeForm();
    update();
  }

  async function onSubmit(): Promise<void> {
    const f = state.form;
    if (!f || f.docType === undefined) {
      if (f) validate(f, false);
      update();
      focusFirstError(main);
      return;
    }
    const consult = state.arrivals.find((a) => a.appointmentId === f.id);
    const isMinor = f.kind === 'consultation' && consult?.isMinor === true;
    if (!validate(f, isMinor)) {
      update();
      focusFirstError(main);
      return;
    }
    const doc = { documentType: f.docType, documentOtherName: f.docType === 'other' ? f.otherName.trim() : undefined };
    f.sending = true;
    update();
    try {
      if (f.kind === 'consultation') {
        const r = await api.registerArrival({ appointmentId: f.id, ...doc, guardianId: isMinor ? consult?.guardianId ?? undefined : undefined });
        state.done = `Se registró la llegada de ${r.patient} (${r.folio}).`;
      } else {
        const r = await api.serviceCheckIn(f.id, { technicianId: f.technicianId ?? 0, ...doc });
        state.done = `Se registró la llegada de ${r.customer} (${r.folio}); técnico: ${r.technician}.`;
      }
      closeForm();
      live.textContent = state.done;
      load();
    } catch (error) {
      f.sending = false;
      f.errors.server = errorText(error);
      live.textContent = f.errors.server;
      update();
    }
  }

  load();
}
