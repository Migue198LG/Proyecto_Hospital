// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Entry point of «Compra de servicios»: loads the catalog, the day's starts and the purchases, and registers a purchase.
import '../style.css';
import { api } from '../api.js';
import { formatMoney } from '../ui/format.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { mountFrame } from '../recepcion-comun/frame.js';
import { addLine, checkPurchase, checkWalkIn, emptyWalkIn, newPurchase, state, total } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('servicios');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onChange: update,
    onSearch: () => { void searchBuyers(); },
    onOpenWalkIn: () => { state.walkIn = { ...emptyWalkIn(), open: true }; update(); document.getElementById('wi-firstName')?.focus(); },
    onCancelWalkIn: () => { state.walkIn = emptyWalkIn(); update(); document.getElementById('buyer-q')?.focus(); },
    onSaveWalkIn: () => { void saveWalkIn(); },
    onTicket: (folio) => { void openTicket(folio); },
    onCloseTicket: () => { state.purchaseTicket = { folio: '', status: 'idle', ticket: undefined, error: '' }; update(); },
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

  // Finds the person by name; a late answer for a name no longer typed is discarded
  async function searchBuyers(): Promise<void> {
    const q = state.buyerQuery.trim();
    state.errors.buyerQuery = q.length >= 2 ? undefined : 'Escriba al menos 2 letras.';
    if (state.errors.buyerQuery) { update(); focusFirstError(main); return; }
    Object.assign(state, { buyerSearch: 'loading', buyerResults: [], buyerId: '', walkIn: emptyWalkIn() });
    update();
    try {
      const found = await api.buyers(q);
      if (state.buyerQuery.trim() !== q) return;
      Object.assign(state, { buyerResults: found, buyerSearch: 'ready' });
      const count = found.filter((b) => b.kind === state.buyerKind).length;
      live.textContent = count ? `${count} coincidencia(s).` : 'Sin coincidencias.';
    } catch (error) {
      if (state.buyerQuery.trim() !== q) return;
      state.buyerSearch = 'failed';
      state.errors.buyerQuery = errorText(error);
      live.textContent = state.errors.buyerQuery;
    }
    update();
  }

  // Issues the ticket of one purchase under it in «Compras registradas»; a late answer for another purchase is discarded
  async function openTicket(folio: string): Promise<void> {
    state.purchaseTicket = { folio, status: 'loading', ticket: undefined, error: '' };
    update();
    try {
      const ticket = await api.purchaseTicket(folio);
      if (state.purchaseTicket.folio !== folio) return;
      state.purchaseTicket = { folio, status: 'ready', ticket, error: '' };
      live.textContent = ticket.dueTotal > 0 ? `Ticket ${folio}: total a pagar en caja ${formatMoney(ticket.dueTotal)}.` : `Ticket ${folio}: pagado ${formatMoney(ticket.paidTotal)}.`;
    } catch (error) {
      if (state.purchaseTicket.folio !== folio) return;
      state.purchaseTicket = { folio, status: 'failed', ticket: undefined, error: errorText(error) };
      live.textContent = state.purchaseTicket.error;
    }
    update();
    document.getElementById(`ticket-${folio}`)?.focus();
  }

  // Records the new customer and leaves it chosen as the buyer
  async function saveWalkIn(): Promise<void> {
    const body = checkWalkIn();
    if (!body) { update(); focusFirstError(main); return; }
    Object.assign(state.walkIn, { sending: true, error: '' });
    update();
    try {
      const r = await api.registerWalkIn(body);
      Object.assign(state, { walkIn: emptyWalkIn(), buyerSearch: 'ready', buyerId: String(r.customerId), buyerQuery: r.fullName,
        buyerResults: [{ kind: 'walk_in', id: r.customerId, fullName: r.fullName, email: null }] });
      state.errors.buyerId = undefined;
      live.textContent = `Cliente ${r.fullName} registrado y elegido para la compra.`;
    } catch (error) {
      Object.assign(state.walkIn, { sending: false, error: errorText(error) });
      live.textContent = state.walkIn.error;
    }
    update();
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
