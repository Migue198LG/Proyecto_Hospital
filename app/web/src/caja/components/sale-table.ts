// Owner: team admin-caja (UI-K03). Other teams change this file only through a reviewed PR. xd
// Read-only sample sale: search box (disabled), lines and the total. xd
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { type SampleLine, saleTotal } from '../state.js';

const CELL = 'border-b border-line-soft px-3 py-3';

function renderSearch(): HTMLElement {
  const input = el('input', {
    class: 'w-full rounded-md border border-line px-3 py-2 disabled:bg-mint-bg disabled:text-ink-soft',
    attrs: { id: 'sale-search', type: 'search', placeholder: 'Buscar medicamento o servicio' },
  });
  input.disabled = true;
  return el('div', { class: 'mt-6' }, [
    el('label', { class: 'mb-1 block font-medium', text: 'Buscar medicamento o servicio', attrs: { for: 'sale-search' } }),
    input,
  ]);
}

function renderRow(line: SampleLine): HTMLElement {
  return el('tr', {}, [
    el('td', { class: CELL, text: line.name }),
    el('td', { class: `${CELL} text-right`, text: String(line.quantity) }),
    el('td', { class: `${CELL} text-right`, text: formatMoney(line.unitPrice) }),
    el('td', { class: `${CELL} text-right`, text: formatMoney(line.unitPrice * line.quantity) }),
  ]);
}

export function renderSaleTable(lines: SampleLine[]): HTMLElement {
  const head = el('tr', {}, ['Concepto', 'Cantidad', 'Precio unitario', 'Importe'].map((name, index) =>
    el('th', {
      class: `border-b-2 border-line px-3 py-2 font-medium ${index === 0 ? 'text-left' : 'text-right'}`,
      text: name,
      attrs: { scope: 'col' },
    }),
  ));
  const total = el('tr', {}, [
    el('th', { class: 'px-3 py-3 text-right font-semibold', text: 'Total', attrs: { scope: 'row', colspan: '3' } }),
    el('td', { class: 'px-3 py-3 text-right font-semibold', text: formatMoney(saleTotal(lines)) }),
  ]);
  const table = el('table', { class: 'w-full min-w-[32rem] border-collapse text-base' }, [
    el('caption', { class: 'mb-2 text-left text-ink-soft', text: 'Venta de ejemplo (solo lectura)' }),
    el('thead', {}, [head]),
    el('tbody', {}, lines.map(renderRow)),
    el('tfoot', {}, [total]),
  ]);
  return el('section', {}, [renderSearch(), el('div', { class: 'mt-4 overflow-x-auto' }, [table])]);
}
