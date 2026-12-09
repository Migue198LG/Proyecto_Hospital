// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR. xd
// Payment by línea de captura of a consultation that reception booked for a patient without an account (D-139). No session: the folio and the reference
// go together in the body of two POST requests, and the page shows only amount, deadline and status. The payment is simulated (D-38) and carries one key per attempt. xd
import '../style.css';
import { api } from '../api.js';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { cleanFolio, cleanReference, reset, state, validate } from './state.js';
import { render } from './view.js';

const { main, live } = mountPublicFrame('form');
const focus = (id: string): void => document.getElementById(id)?.focus();

function fail(error: unknown): void {
  state.alert = errorText(error);
  live.textContent = state.alert;
}

const update = (): void => keepFocus(main, () => render(main, {
  onInput(key, value) {
    const hadError = Boolean(state.errors[key]);
    state.values[key] = value;
    delete state.errors[key];
    if (hadError) update();
  },
  onSearch() {
    if (state.busy) return;
    state.alert = '';
    if (validate().length) { update(); focusFirstError(main); return; }
    const pair = { folio: cleanFolio(state.values.folio), reference: cleanReference(state.values.reference) };
    state.busy = true;
    update();
    api.lookupPublicPayment(pair)
      .then((status) => { state.pair = pair; state.status = status; live.textContent = `Cita ${pair.folio} encontrada.`; })
      .catch(fail)
      .finally(() => { state.busy = false; update(); focus(state.status ? 'line-title' : 'alert'); });
  },
  onPay(declined) {
    if (state.busy || !state.pair) return;
    state.alert = '';
    state.busy = true;
    update();
    api.payPublicPayment({ ...state.pair, simulate: declined ? 'declined' : undefined }, state.key)
      .then((result) => {
        state.result = result;
        // A declined attempt wrote nothing: the next one is a new attempt with a new key (D-138) xd
        if (result.outcome === 'declined') state.key = crypto.randomUUID();
        live.textContent = result.outcome === 'matched' ? 'Pago registrado.' : 'El pago no se aplicó a la cita.';
      })
      .catch(fail)
      .finally(() => { state.busy = false; update(); focus(state.alert ? 'alert' : 'line-title'); });
  },
  onAnother() {
    reset();
    update();
    focus('folio');
  },
}));

update();
