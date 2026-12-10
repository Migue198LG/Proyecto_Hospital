// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR. xd
// Payment by línea de captura of a consultation that reception booked for a patient without an account (D-139). No session: the folio and the reference
// go together in the body of two POST requests, and the page shows only amount, deadline and status. The payment is simulated (D-38) and carries one key per attempt. xd
import '../style.css';
import { api, needsReread } from '../api.js';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { cleanFolio, cleanReference, holds, reset, sameLine, state, validate, type LineState } from './state.js';
import { ALREADY_PAID, render } from './view.js';

const { main, live } = mountPublicFrame('form');
const focus = (id: string): void => document.getElementById(id)?.focus();
// An answer takes the focus to its result, unless the person is already writing other data: the announcement is enough then. xd
const focusAfter = (pair: LineState['pair'], id: string): void => {
  if (document.activeElement instanceof HTMLInputElement && !holds(pair)) return;
  focus(id);
};

const NOT_APPLIED = 'El pago no se aplicó a la cita.';
const LATE = 'Si el pago llegó después del plazo, la cita no se reactiva y se le reembolsa el 100 %.';
const CANCELED = 'La cita está cancelada. Si el pago se recibió, no la reactiva y se le reembolsa el 100 %.';
const UNKNOWN = 'No sabemos si el pago se aplicó. Vuelva a consultar la cita antes de pagar de nuevo.';

function fail(error: unknown): void {
  state.alert = errorText(error);
  live.textContent = state.alert;
}

// Reads the line again after a payment whose result is unknown (D-145) and announces once: paid, closed, still pending (with the error of the attempt), or unknown. xd
function reread(pair: { folio: string; reference: string }, mine: number, failure: string): Promise<void> {
  return api.lookupPublicPayment(pair)
    .then((status) => {
      if (mine !== state.attempt) return;
      state.status = status;
      state.unknown = false;
      // A payment refunded in full leaves the line expired or canceled, so the page cannot tell whether one arrived: it says what happens if it did. xd
      state.alert = { paid: '', pending: failure, expired: LATE, canceled: CANCELED }[status.status];
      live.textContent = state.alert || 'Pago registrado.';
    })
    .catch(() => {
      if (mine !== state.attempt) return;
      state.unknown = true;
      state.alert = UNKNOWN;
      live.textContent = UNKNOWN;
    });
}

const update = (): void => keepFocus(main, () => render(main, {
  onInput(key, value) {
    const hadError = Boolean(state.errors[key]);
    const same = sameLine();
    state.values[key] = value;
    delete state.errors[key];
    // The payment goes away as soon as the form names another line, and comes back if the data are restored. xd
    if (hadError || (state.status && same !== sameLine())) update();
  },
  onSearch() {
    if (state.busy) return;
    state.alert = '';
    state.result = undefined;
    state.unknown = false;
    state.tried = false;
    // The form stays on screen: a new search drops the line shown before, so it never reads as the new one's xd
    state.status = undefined;
    state.pair = undefined;
    // A new line is a new payment attempt: it never reuses the key of the line paid before (D-138) xd
    state.key = crypto.randomUUID();
    if (validate().length) { update(); focusFirstError(main); return; }
    const pair = { folio: cleanFolio(state.values.folio), reference: cleanReference(state.values.reference) };
    const mine = ++state.attempt;
    state.busy = 'search';
    update();
    api.lookupPublicPayment(pair)
      .then((status) => { if (mine !== state.attempt) return; state.pair = pair; state.status = status; live.textContent = `Cita ${pair.folio} encontrada.`; })
      .catch((error: unknown) => { if (mine === state.attempt) fail(error); })
      .finally(() => { if (mine !== state.attempt) return; state.busy = undefined; update(); focusAfter(pair, state.status ? 'line-title' : 'alert'); });
  },
  onPay(declined) {
    const pair = state.pair;
    if (state.busy || !pair || !sameLine()) return;
    state.alert = '';
    state.result = undefined;
    state.unknown = false;
    state.tried = true;
    const mine = ++state.attempt;
    state.busy = 'pay';
    update();
    api.payPublicPayment({ ...pair, simulate: declined ? 'declined' : undefined }, state.key)
      .then((result) => {
        if (mine !== state.attempt) return;
        state.result = result;
        // The server's answer carries the real status of the line, also after a decline (D-145) xd
        if (state.status) state.status = { ...state.status, status: result.status };
        // A declined attempt wrote nothing: the next one is a new attempt with a new key (D-138) xd
        if (result.outcome === 'declined') state.key = crypto.randomUUID();
        live.textContent = result.outcome === 'duplicate' ? ALREADY_PAID : result.outcome !== 'late' && result.status === 'paid' ? 'Pago registrado.' : NOT_APPLIED;
      })
      // Lost answer, 5xx or 409: the real state is read again before anything is announced, never the old pending one (D-145) xd
      .catch((error: unknown) => {
        if (mine !== state.attempt) return undefined;
        if (needsReread(error)) return reread(pair, mine, errorText(error));
        fail(error);
        return undefined;
      })
      .finally(() => { if (mine !== state.attempt) return; state.busy = undefined; update(); focusAfter(pair, state.alert ? 'alert' : 'line-title'); });
  },
  onRecheck() {
    const pair = state.pair;
    if (state.busy || !pair) return;
    state.alert = '';
    const mine = ++state.attempt;
    state.busy = 'recheck';
    update();
    reread(pair, mine, NOT_APPLIED).finally(() => { if (mine !== state.attempt) return; state.busy = undefined; update(); focusAfter(pair, state.alert ? 'alert' : 'line-title'); });
  },
  onAnother() {
    if (state.busy) return;
    reset();
    update();
    focus('folio');
  },
}));

update();
