// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Draws «Compra de servicios»: buyer, services with their start, total, registration and the recent purchases.
import { button, heading, message } from '../recepcion-comun/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import { buyerFields } from './components/buyer.js';
import { linePicker, type PickerActions } from './components/line-picker.js';
import { recentList } from './components/recent.js';
import { state, total } from './state.js';

export interface ViewActions extends PickerActions {
  onRegister: () => void;
  onNew: () => void;
  onRetry: () => void;
}

function result(a: ViewActions): HTMLElement[] {
  const r = state.result;
  if (!r) return [];
  const text = r.alreadyRegistered
    ? `La compra ${r.folio} ya estaba registrada; no se duplicó.`
    : `Compra ${r.folio} registrada para ${r.customer}: ${formatMoney(r.total)}. La persona paga en caja antes de la hora del servicio.`;
  return [message('ok', text), el('div', {}, [button('Registrar otra compra', a.onNew)])];
}

function form(a: ViewActions): HTMLElement[] {
  const send = button(state.sending ? 'Registrando…' : 'Registrar compra', a.onRegister);
  send.disabled = state.sending;
  const parts: HTMLElement[] = [buyerFields(a.onChange), linePicker(a),
    el('p', { class: 'text-lg font-semibold', text: `Total: ${formatMoney(total())}` })];
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', {}, [send]));
  return parts;
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Compra de servicios', 'Recepción registra la compra; el cobro es en caja. Los servicios no se cancelan ni se reembolsan.');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando catálogo…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.loadError), button('Reintentar', a.onRetry)); return; }
  const body = state.result ? result(a) : form(a);
  main.replaceChildren(intro, el('div', { class: 'flex flex-col gap-8' }, body), recentList(state.recent));
}
