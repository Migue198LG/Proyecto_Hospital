// Owner: team front-caja (UI-K01, UI-K03). Other teams change this file only through a reviewed PR.
// Draws «Venta»: purchases waiting to be collected, then buyer, services, medications, verification, total and collection.
import type { CashierServicePurchase } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatMoney } from '../ui/format.js';
import { FIELD_ERROR } from '../ui/look-form.js';
import { STICKY_ACTS } from '../ui/look-frame.js';
import { FORM_ACTS } from '../ui/look-list.js';
import { COLS, COLS_MAIN } from '../caja-comun/look.js';
import { buyerSection, type BuyerActions } from './components/buyer.js';
import { medicationSection, type MedActions } from './components/medications.js';
import { pendingList } from './components/pending.js';
import { receiptView } from './components/receipt.js';
import { summaryAside } from './components/summary.js';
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
  // The closing bar (canvas .actions): the total only on phones (wider screens show it in the summary and in «Cobrar»), «Cobrar» and the empty-sale error; it sticks to the foot on phones xd
  const bar: HTMLElement[] = [el('p', { class: 'basis-full text-2xl font-semibold min-[700px]:hidden', text: `Total: ${formatMoney(total())}` }), pay];
  if (state.errors.lines) bar.push(el('p', { class: `${FIELD_ERROR} basis-full`, text: state.errors.lines, attrs: { role: 'alert' } }));
  const parts: (HTMLElement | undefined)[] = [buyerSection(a), serviceSection(a.onChange), medicationSection(a), verificationSection(a.onChange)];
  if (state.errors.server) parts.push(el('div', { class: 'pb-7' }, [message('error', state.errors.server)]));
  parts.push(el('div', { class: `${FORM_ACTS} ${STICKY_ACTS}` }, bar));
  return parts.filter((p): p is HTMLElement => p !== undefined);
}

export function render(main: HTMLElement, a: ViewActions): void {
  // The title names the step as the canvas does: a new sale, or the sale just collected xd
  const title = state.receipt ? (state.receipt.alreadyCollected ? 'Venta ya cobrada' : 'Venta cobrada') : 'Nueva venta';
  const intro = heading(title, 'Medicamentos y servicios que registró recepción. Las consultas se pagan en línea, no en caja.', 'staff');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.loadError), button('Reintentar', a.onRetry)); return; }
  if (state.receipt) { intro.classList.add('print:hidden'); main.replaceChildren(intro, receiptView(state.receipt, chosenServices().length, a.onNew)); return; }
  main.replaceChildren(intro, el('div', { class: COLS }, [
    el('div', { class: COLS_MAIN }, [pendingList(state.purchases, a.onCollectPurchase), ...form(a)]), summaryAside(),
  ]));
}
