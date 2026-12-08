// Owner: team front-caja (UI-K01, UI-K03). Other teams change this file only through a reviewed PR.
// Entry point of «Venta»: loads stock and pending purchases, finds the buyer and the prescription, and collects the sale once.
import '../style.css';
import type { CashierBuyer, CashierSaleResponse } from '../../../shared/contract.js';
import { api } from '../api.js';
import { mountFrame } from '../caja-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { addMedication, checkSale, chooseServices, chosenServices, hasAntibiotic, hospitalPrescription, needsPrescription, newSale, state, total } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('venta');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onCollectPurchase: (p) => {
      newSale();
      const kind = p.customerKind;
      const id = kind === 'patient' ? p.patientId : p.customerId;
      if (id === null) return;
      state.mode = 'registered';
      void pickBuyer({ kind, id, fullName: p.customer, email: null }, p.folio);
    },
    onMode: (mode) => { Object.assign(state, { mode, buyer: undefined, results: [], resultStatus: 'idle', services: [], chosen: new Set<number>() }); update(); },
    onSearch: () => { void search(); },
    onBuyer: (b) => { void pickBuyer(b); },
    onChange: update,
    onLookup: () => { void lookup(); },
    onAdd: () => { if (addMedication()) { live.textContent = 'Medicamento agregado.'; update(); } else { update(); focusFirstError(main); } },
    onRemove: (i) => { state.lines.splice(i, 1); live.textContent = 'Medicamento quitado.'; update(); },
    onPay: () => { void pay(); },
    onNew: () => { newSale(); void load(); },
    onRetry: () => { void load(); },
  }));

  async function load(): Promise<void> {
    state.status = 'loading';
    update();
    try {
      [state.medications, state.purchases] = await Promise.all([api.cashierMedications(), api.cashierServicePurchases()]);
      state.status = 'ready';
    } catch (error) {
      state.status = 'failed';
      state.loadError = errorText(error);
      live.textContent = state.loadError;
    }
    update();
  }

  async function search(): Promise<void> {
    const q = state.query.trim();
    state.errors.query = q.length < 2 ? 'Escriba al menos dos letras.' : undefined;
    if (state.errors.query) { update(); focusFirstError(main); return; }
    Object.assign(state, { resultStatus: 'loading', buyer: undefined });
    update();
    try {
      state.results = await api.cashierBuyers(q);
      state.resultStatus = 'ready';
      live.textContent = `${state.results.length} resultado(s).`;
    } catch (error) {
      state.resultStatus = 'failed';
      state.errors.query = errorText(error);
    }
    update();
  }

  // With a purchase folio, that purchase's lines come already marked.
  async function pickBuyer(b: CashierBuyer, folio?: string): Promise<void> {
    Object.assign(state, { buyer: b, serviceStatus: 'loading', services: [], chosen: new Set<number>() });
    state.errors.buyer = undefined;
    update();
    try {
      chooseServices(await api.cashierServiceLines(b.kind === 'patient' ? { patientId: b.id } : { walkInCustomerId: b.id }));
      for (const l of state.services) if (l.folio === folio) state.chosen.add(l.requestId);
      state.serviceStatus = 'ready';
    } catch (error) {
      state.serviceStatus = 'failed';
      state.serviceError = errorText(error);
      live.textContent = `No se pudieron cargar los servicios por cobrar. ${state.serviceError}`;
    }
    if (state.buyer === b) update();
  }

  async function lookup(): Promise<void> {
    const folio = state.lookupFolio.trim();
    if (!folio) return;
    state.lookupStatus = 'loading';
    update();
    try {
      state.lookup = await api.cashierPrescription(folio);
      state.lookupStatus = 'ready';
    } catch (error) {
      state.lookup = undefined;
      state.lookupStatus = 'failed';
      state.lookupError = errorText(error);
    }
    update();
  }

  // The verification fields go only when the sale needs them; an antibiotic adds only its register entry (035_retirar_anulaciones_incidencias_venta.sql; D-119 point 3).
  function verification() {
    if (!needsPrescription() || !state.source) return {};
    return {
      prescriptionSource: state.source, prescriptionConfirmed: state.confirmed,
      ...(state.source === 'hospital' ? { prescriptionFolio: state.folio.trim() } : {}),
      ...(hasAntibiotic() ? { antibioticRecorded: state.antibioticRecorded } : {}),
    };
  }

  // With a hospital prescription the server takes the prescription's patient as the buyer; only a chosen patient is sent, and it must be that one (D-119 point 3).
  function buyerFields() {
    const b = state.buyer;
    if (hospitalPrescription()) return state.mode === 'registered' && b?.kind === 'patient' ? { patientId: b.id } : {};
    return state.mode === 'name' || !b ? { buyerName: state.buyerName.trim() } : b.kind === 'patient' ? { patientId: b.id } : { walkInCustomerId: b.id };
  }

  async function pay(): Promise<void> {
    if (!checkSale()) { update(); focusFirstError(main); return; }
    const buyer = buyerFields();
    const meds = state.lines.map((l) => ({ medicationId: l.med.medicationId, quantity: l.quantity }));
    const common = { collectionToken: state.token, expectedTotal: total(), ...buyer, ...verification() };
    state.sending = true;
    state.errors.server = undefined;
    update();
    try {
      const services = chosenServices();
      const receipt: CashierSaleResponse = services.length
        ? await api.cashierServiceSale({ ...common, lines: [...meds, ...services.map((s) => ({ requestId: s.requestId }))] })
        : await api.cashierSale({ ...common, lines: meds });
      state.receipt = receipt;
      live.textContent = `Venta ${receipt.folio} cobrada.`;
    } catch (error) {
      state.errors.server = errorText(error);
      live.textContent = state.errors.server;
    }
    state.sending = false;
    update();
    if (state.receipt) main.focus();
    else focusFirstError(main);
  }

  void load();
}
