// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Entry point of «Horarios de médicos»: loads specialties and rooms, the chosen doctor's blocks, and saves a new weekly schedule.
import '../style.css';
import { api, ApiClientError } from '../api.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { checkDraft, emptyBlock, startDraft, state } from './state.js';
import { formatBirthDate } from '../ui/format.js';
import { render } from './view.js';

const frame = await mountFrame('horarios');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onSpecialty: (id) => { void pickSpecialty(id); },
    onDoctor: (id) => { void pickDoctor(id); },
    onEdit: () => { startDraft(); update(); main.querySelector<HTMLElement>('#start-0, button')?.focus(); },
    onChange: update,
    onAdd: () => {
      const d = state.draft;
      if (!d) return;
      d.push(emptyBlock());
      update();
      main.querySelector<HTMLElement>(`input[name="day-${d.length - 1}"]`)?.focus();
    },
    onRemove: (i) => { state.draft?.splice(i, 1); live.textContent = `Bloque ${i + 1} quitado.`; update(); },
    onSave: () => { void save(); },
    onCancel: () => { state.draft = undefined; update(); },
    onRetry: load,
  }));

  function load(): void {
    state.status = 'loading';
    update();
    Promise.all([api.specialties(), api.rooms(), api.roomOccupancy()])
      .then(([specialties, rooms, occupancy]) => { Object.assign(state, { specialties, rooms, occupancy, status: 'ready' }); })
      .catch((error: unknown) => { state.status = 'failed'; state.loadError = errorText(error); live.textContent = state.loadError; })
      .finally(update);
  }

  async function pickSpecialty(id: number): Promise<void> {
    Object.assign(state, { specialtyId: id, doctorId: undefined, doctors: [], blocks: [], blocksStatus: 'idle', draft: undefined, done: '' });
    update();
    // A late answer for a specialty no longer chosen is discarded xd
    try {
      const doctors = await api.doctors(id);
      if (state.specialtyId === id) state.doctors = doctors;
    } catch (error) {
      if (state.specialtyId !== id) return;
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    if (state.specialtyId === id) update();
  }

  async function pickDoctor(id: number): Promise<void> {
    Object.assign(state, { doctorId: id, blocksStatus: 'loading', draft: undefined, done: '' });
    update();
    try {
      const blocks = await api.schedule(id);
      if (state.doctorId !== id) return;
      state.blocks = blocks;
      state.blocksStatus = 'ready';
    } catch (error) {
      if (state.doctorId !== id) return;
      state.blocksStatus = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    if (state.doctorId === id) update();
  }

  async function save(): Promise<void> {
    const d = state.draft;
    const doctorId = state.doctorId;
    if (!d || doctorId === undefined) return;
    if (!checkDraft(d)) { update(); focusFirstError(main); return; }
    state.sending = true;
    update();
    try {
      const r = await api.changeSchedule(doctorId, {
        effectiveFrom: state.effectiveFrom,
        blocks: d.map((b) => ({ weekday: b.weekday ?? 0, startTime: b.startTime, endTime: b.endTime, roomId: b.roomId ?? 0 })),
        ...(state.reason.trim() ? { reason: state.reason.trim() } : {}),
      });
      state.blocks = r.blocks;
      state.draft = undefined;
      // The saved blocks now hold their rooms for the next doctor; a failed refresh only leaves the marks as they were
      state.occupancy = await api.roomOccupancy().catch(() => state.occupancy);
      state.done = `Horario guardado desde el ${formatBirthDate(r.effectiveFrom)}: ${r.openedBlocks} bloque(s) nuevos y ${r.closedBlocks} cerrados.`;
      live.textContent = state.done;
    } catch (error) {
      state.errors.server = errorText(error);
      state.folios = error instanceof ApiClientError ? error.folios : [];
      live.textContent = state.errors.server;
    }
    state.sending = false;
    update();
    if (state.errors.server) focusFirstError(main);
  }

  load();
}
