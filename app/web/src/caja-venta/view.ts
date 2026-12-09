// Owner: team front-caja (UI-K01, UI-K03). Other teams change this file only through a reviewed PR.
// Draws «Venta»: purchases waiting to be collected, then buyer, services, medications, verification, total and collection.
import type { CashierServicePurchase } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import { FIELD_ERROR } from '../ui/look-form.js';
import { ACTS, SECTION } from '../ui/look-list.js';
import { buyerSection, type BuyerActions } from './components/buyer.js';
import { medicationSection, type MedActions } from './components/medications.js';
import { pendingList } from './components/pending.js';
import { receiptView } from './components/receipt.js';
import { serviceSection } from './components/service-lines.js';
import { verificationSection } from './components/verification.js';
import { chosenServices, state, total } from './state.js';

export interface ViewActions extends BuyerActions, MedActions {
  onCollectPurchase: (p: CashierServicePurchase) => void;
  onPay: () => void;
  onNew: () => void;
  onRetry: () => void;
}

function form(a: ViewActions): HTMLElement[] {
  const pay = button(state.sending ? 'Cobrando…' : `Cobrar ${formatMoney(total())}`, a.onPay);
  pay.disabled = state.sending;
  // The closing block: total, errors and the collect action under one line xd
  const closing: HTMLElement[] = [el('p', { class: 'text-2xl font-semibold', text: `Total: ${formatMoney(total())}` })];
  if (state.errors.lines) closing.push(el('p', { class: FIELD_ERROR, text: state.errors.lines, attrs: { role: 'alert' } }));
  if (state.errors.server) closing.push(message('error', state.errors.server));
  closing.push(el('div', { class: ACTS }, [pay]));
  const parts: (HTMLElement | undefined)[] = [
    buyerSection(a), serviceSection(a.onChange), medicationSection(a), verificationSection(a.onChange),
    el('div', { class: SECTION }, closing),
  ];
  return parts.filter((p): p is HTMLElement => p !== undefined);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Venta', 'Medicamentos y servicios que registró recepción. Las consultas se pagan en línea, no en caja.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.loadError), button('Reintentar', a.onRetry)); return; }
  if (state.receipt) { main.replaceChildren(intro, receiptView(state.receipt, chosenServices().length, a.onNew)); return; }
  main.replaceChildren(intro, el('div', { class: 'flex max-w-170 flex-col' }, [pendingList(state.purchases, a.onCollectPurchase), ...form(a)]));
}
