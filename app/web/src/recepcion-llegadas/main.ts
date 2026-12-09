// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// Entry point of «Llegadas de hoy»: mounts the frame, loads today's consultations and services and wires the check-in.
import '../style.css';
import { api, isLost } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { hospitalDay } from '../ui/format.js';
import { closeForm, openForm, state, validate } from './state.js';
import { confirmMove, moveDate, openMove, type MoveHooks } from './move.js';
import { render } from './view.js';

const frame = await mountFrame('llegadas');

if (frame) {
  const { main, live } = frame;
  const hooks: MoveHooks = { update: () => update(), reload: () => load(), say: (t) => { live.textContent = t; } };
  const update = (): void => keepFocus(main, () => render(main, {
    onOpen, onChange: update, onSubmit, onCancel, onRetry: load,
    onMove: (id) => { openMove(id, hooks); main.querySelector<HTMLElement>('#move-day')?.focus(); },
    onMoveDate: (d) => { void moveDate(d, hooks); },
    onMoveSlot: (t) => { if (state.move) { state.move.slotStart = t; state.move.error = ''; } update(); },
    onMoveConfirm: () => { void confirmMove(hooks); },
    onMoveCancel: () => { state.move = undefined; update(); },
  }));

  // Only the latest load is drawn; a late answer is discarded xd
  let seq = 0;
  function load(): void {
    const mine = ++seq;
    state.status = 'loading';
    update();
    Promise.all([api.arrivals(), api.servicesToday(hospitalDay())])
      .then(([arrivals, services]) => {
        if (mine !== seq) return;
        state.arrivals = arrivals;
        state.services = services;
        state.status = 'ready';
        live.textContent = `${arrivals.length} consultas y ${services.length} servicios hoy.`;
      })
      .catch((error: unknown) => {
        if (mine !== seq) return;
        state.status = 'failed';
        state.loadError = errorText(error);
        live.textContent = state.loadError;
      })
      .finally(() => {
        if (mine !== seq) return;
        update();
        main.querySelector<HTMLElement>('[data-unknown]')?.focus();
        openWanted();
      });
  }

  function onOpen(kind: 'consultation' | 'service', id: number): void {
    openForm(kind, id);
    update();
    main.querySelector<HTMLInputElement>('input[name="doc"]')?.focus();
    const service = state.services.find((s) => s.requestId === id);
    if (kind !== 'service' || !service) return;
    // The answer belongs to this form only: a form closed or opened for another service ignores it xd
    const form = state.form;
    api.technicians(service.laboratory)
      .then((list) => { if (form) form.technicians = list; })
      .catch((error: unknown) => { if (form) form.errors.server = errorText(error); })
      .finally(() => { if (form) form.techniciansLoading = false; if (state.form === form) update(); });
  }

  // «Registrar llegada» from «Registro del día» opens here with ?cita=<appointmentId> xd
  const wanted = Number(new URLSearchParams(location.search).get('cita'));
  let opened = false;
  function openWanted(): void {
    if (opened || !wanted || state.status !== 'ready') return;
    opened = true;
    if (state.arrivals.some((a) => a.appointmentId === wanted)) onOpen('consultation', wanted);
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
    const service = state.services.find((s) => s.requestId === f.id);
    // D-128: a minor arrives with the guardian, for a consultation or a service xd
    const isMinor = f.kind === 'consultation' ? consult?.isMinor === true : service?.isMinor === true;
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
        const r = await api.serviceCheckIn(f.id, { technicianId: f.technicianId ?? 0, ...doc, guardianId: isMinor ? service?.guardianId ?? undefined : undefined });
        state.done = `Se registró la llegada de ${r.customer} (${r.folio}); técnico: ${r.technician}.`;
      }
      closeForm();
      live.textContent = state.done;
      load();
    } catch (error) {
      if (isLost(error)) {
        // D-145: unknown result; close the form and reload before any new attempt xd
        closeForm();
        state.unknown = true;
        live.textContent = 'No se sabe si se registró la llegada; se recargaron las listas.';
        load();
        return;
      }
      f.sending = false;
      f.errors.server = errorText(error);
      live.textContent = f.errors.server;
      update();
      focusFirstError(main);
    }
  }

  load();
}
