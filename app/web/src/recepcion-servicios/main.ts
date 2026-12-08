// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Entry point of «Compra de servicios»: loads the catalog, the day's starts and the purchases, and registers a purchase.
import '../style.css';
import { api } from '../api.js';
import { formatMoney } from '../ui/format.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { addLine, checkPurchase, newPurchase, state, total } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('servicios');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onChange: update,
    onDate: (value) => { void loadSlots(value); },
    onAdd: () => {
      if (addLine()) { live.textContent = `Servicio agregado. Total ${formatMoney(total())}.`; update(); return; }
      update();
      focusFirstError(main);
    },
    onRemove: (i) => { state.lines.splice(i, 1); live.textContent = 'Servicio quitado.'; update(); },
    onRegister: () => { void register(); },
    onNew: () => { newPurchase(); update(); main.querySelector<HTMLElement>('input[name="buyer"]')?.focus(); },
    onRetry: load,
  }));

  function load(): void {
    state.status = 'loading';
    update();
    Promise.all([api.serviceCatalog(), api.servicePurchases()])
      .then(([catalog, recent]) => { state.catalog = catalog; state.recent = recent; state.status = 'ready'; })
      .catch((error: unknown) => { state.status = 'failed'; state.loadError = errorText(error); live.textContent = state.loadError; })
      .finally(update);
  }

  async function loadSlots(date: string): Promise<void> {
    Object.assign(state, { date, slotStart: undefined, slots: [], slotStatus: date ? 'loading' : 'idle' });
    state.errors.slot = undefined;
    update();
    if (!date) return;
    // A late answer for a date no longer chosen is discarded xd
    try {
      const slots = await api.serviceSlots(date);
      if (state.date !== date) return;
      state.slots = slots;
      state.slotStatus = 'ready';
    } catch (error) {
      if (state.date !== date) return;
      state.slotStatus = 'failed';
      state.errors.slot = errorText(error);
    }
    if (state.date === date) { update(); document.getElementById('svc-day')?.focus(); }
  }

  async function register(): Promise<void> {
    if (!checkPurchase()) { update(); focusFirstError(main); return; }
    const id = Number(state.buyerId);
    state.sending = true;
    state.errors.server = undefined;
    update();
    try {
      state.result = await api.registerPurchase({
        registrationKey: state.key,
        ...(state.buyerKind === 'patient' ? { patientId: id } : { walkInCustomerId: id }),
        lines: state.lines.map((l) => ({ serviceId: l.service.serviceId, startAt: l.startAt, ...(l.service.specialtyId ? { specialtyId: l.service.specialtyId } : {}) })),
        expectedTotal: total(),
      });
      live.textContent = `Compra ${state.result.folio} registrada.`;
      state.recent = await api.servicePurchases();
    } catch (error) {
      state.errors.server = errorText(error);
      live.textContent = state.errors.server;
    }
    state.sending = false;
    update();
    if (state.errors.server) focusFirstError(main);
  }

  load();
}
