// Owner: team front-caja (UI-K01, UI-K03). Other teams change this file only through a reviewed PR.
// Draws «Venta»: purchases waiting to be collected, then buyer, services, medications, verification, total and collection.
import type { CashierServicePurchase } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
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
  const parts: (HTMLElement | undefined)[] = [
    buyerSection(a), serviceSection(a.onChange), medicationSection(a), verificationSection(a.onChange),
    el('p', { class: 'text-lg font-semibold', text: `Total: ${formatMoney(total())}` }),
  ];
  if (state.errors.lines) parts.push(el('p', { class: 'text-error', text: state.errors.lines, attrs: { role: 'alert' } }));
  if (state.errors.server) parts.push(message('error', state.errors.server));
  parts.push(el('div', {}, [pay]));
  return parts.filter((p): p is HTMLElement => p !== undefined);
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Venta', 'Medicamentos y servicios que registró recepción. Las consultas se pagan en línea, no en caja.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.loadError), button('Reintentar', a.onRetry)); return; }
  if (state.receipt) { main.replaceChildren(intro, receiptView(state.receipt, chosenServices().length, a.onNew)); return; }
  main.replaceChildren(intro, el('div', { class: 'flex flex-col gap-10' }, [pendingList(state.purchases, a.onCollectPurchase), ...form(a)]));
}
