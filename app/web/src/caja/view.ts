// Owner: team admin-caja (UI-K03). Other teams change this file only through a reviewed PR. xd
// Draws the provisional sale screen. xd
import { el } from '../ui/dom.js';
import { renderBanner } from './components/banner.js';
import { renderSaleTable } from './components/sale-table.js';
import { SAMPLE_LINES } from './state.js';

export function render(main: HTMLElement): void {
  main.replaceChildren(
    el('h1', { class: 'text-2xl font-semibold', text: 'Caja: venta' }),
    renderBanner(),
    renderSaleTable(SAMPLE_LINES),
  );
}
