// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Draws «Compra de servicios»: buyer, services with their start, total, registration and the recent purchases.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import { STICKY_ACTS } from '../ui/look-frame.js';
import { FORM_ACTS } from '../ui/look-list.js';
import { buyerFields } from './components/buyer.js';
import { linePicker, type PickerActions } from './components/line-picker.js';
import { recentList, type RecentActions } from './components/recent.js';
import { state, total } from './state.js';

export interface ViewActions extends PickerActions, RecentActions {
  onSearch: () => void;
  onOpenWalkIn: () => void;
  onSaveWalkIn: () => void;
  onCancelWalkIn: () => void;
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
  return [el('div', { class: 'flex flex-col gap-3.5' }, [message('ok', text), el('div', { class: 'flex flex-wrap gap-3' }, [button('Ver ticket', () => a.onTicket(r.folio), false), button('Registrar otra compra', a.onNew)])])];
}

function form(a: ViewActions): HTMLElement[] {
  const send = button(state.sending ? 'Registrando…' : 'Registrar compra', a.onRegister);
  send.disabled = state.sending;
  // The closing bar: the total stays visible beside the register action, sticky on phones xd
  return [buyerFields(a), linePicker(a), ...(state.errors.server ? [message('error', state.errors.server)] : []),
    el('div', { class: `${FORM_ACTS} ${STICKY_ACTS}` }, [el('p', { class: 'text-2xl font-semibold', text: `Total: ${formatMoney(total())}` }), send])];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Compra de servicios', 'Recepción registra la compra; el cobro es en caja. Los servicios no se cancelan ni se reembolsan.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando catálogo…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.loadError), button('Reintentar', a.onRetry)); return; }
  const body = state.result ? result(a) : form(a);
  main.replaceChildren(intro, el('div', { class: 'flex flex-col gap-4' }, body), recentList(state.recent, a));
}
