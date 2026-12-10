// Owner: team front-caja (UI-K04). Other teams change this file only through a reviewed PR.
// Entry point of «Recibos»: loads the receipts, filters them as the cashier types, and opens one (also from #VTA-… in the address).
import '../style.css';
import { api } from '../api.js';
import { mountFrame } from '../caja-comun/frame.js';
import { errorText, keepFocus } from '../ui/controls.js';
import { state, type Opened } from './state.js';
import { render } from './view.js';

const frame = await mountFrame('recibos');

if (frame) {
  const { main, live } = frame;
  const update = (): void => keepFocus(main, () => render(main, {
    onFilter: (v) => { state.filter = v; update(); },
    onOpen: (folio) => { void open(folio); },
    onClose: () => { const f = state.opened?.folio; state.opened = undefined; update(); main.querySelector<HTMLElement>(`#${f} button`)?.focus(); },
    onRetry: () => { void load(); },
  }));

  async function load(): Promise<void> {
    state.status = 'loading';
    update();
    try {
      state.receipts = await api.cashierReceipts();
      state.status = 'ready';
    } catch (error) {
      state.status = 'failed';
      state.error = errorText(error);
      live.textContent = state.error;
    }
    update();
    const folio = decodeURIComponent(location.hash.slice(1));
    if (state.status === 'ready' && /^VTA-\d{4}-\d{6}$/.test(folio)) void open(folio);
  }

  async function open(folio: string): Promise<void> {
    const o: Opened = { folio, status: 'loading', error: '', detail: undefined, services: [] };
    state.opened = o;
    update();
    try {
      o.detail = await api.cashierReceipt(folio);
      o.services = o.detail.lines.some((l) => l.itemKind === 'service') ? await api.cashierReceiptServices(folio) : [];
      o.status = 'ready';
      live.textContent = `Recibo ${folio} abierto.`;
    } catch (error) {
      o.status = 'failed';
      o.error = errorText(error);
    }
    if (state.opened === o) {
      update();
      const node = document.getElementById('recibo-abierto');
      node?.scrollIntoView({ block: 'nearest' });
      node?.querySelector<HTMLElement>('h3')?.setAttribute('tabindex', '-1');
      node?.querySelector<HTMLElement>('h3')?.focus();
    }
  }

  void load();
}
