// Owner: team front-acceso (UI-C05). Other teams change this file only through a reviewed PR.
// Payment by línea de captura of a consultation that reception booked for a patient without an account (D-139; 041). No session: the folio and the
// reference go together, and the page shows only amount, deadline and status. The payment is simulated (D-38) and carries one key per attempt.
import '../style.css';
import { api } from '../api.js';
import { mountPublicFrame } from '../acceso-comun/frame.js';
import { errorText, focusFirstError, keepFocus } from '../ui/controls.js';
import { cleanFolio, cleanReference, state, validate } from './state.js';
import { render } from './view.js';

const { main, live } = mountPublicFrame();
const focus = (id: string): void => document.getElementById(id)?.focus();
const pair = (): [string, string] => [cleanFolio(state.values.folio), cleanReference(state.values.reference)];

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
    state.busy = true;
    update();
    api.publicLine(...pair())
      .then((line) => { state.line = line; live.textContent = `Cita ${line.folio} encontrada.`; })
      .catch(fail)
      .finally(() => { state.busy = false; update(); focus(state.line ? 'line-title' : 'alert'); });
  },
  onPay() {
    if (state.busy || !state.line) return;
    state.alert = '';
    state.busy = true;
    update();
    api.payPublicLine(...pair(), state.key)
      .then((paid) => { state.paid = paid; live.textContent = paid.outcome === 'matched' ? 'Pago registrado.' : 'El pago no se aplicó a la cita.'; })
      .catch(fail)
      .finally(() => { state.busy = false; update(); focus(state.alert ? 'alert' : 'line-title'); });
  },
  onAnother() {
    Object.assign(state, { line: undefined, paid: undefined, alert: '', errors: {}, values: { folio: '', reference: '' }, key: crypto.randomUUID() });
    update();
    focus('folio');
  },
}));

update();
