// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Choose a medication and its quantity in the sale unit, add it, and remove lines before collecting.
import type { CashierMedication } from '../../../../shared/contract.js';
import { button, field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { state } from '../state.js';
import { prescriptionLookup } from './prescription.js';

export interface MedActions {
  onChange: () => void;
  onLookup: () => void;
  onAdd: () => void;
  onRemove: (index: number) => void;
}

function medLabel(m: CashierMedication): string {
  const marks = [m.prescriptionRequired ? 'requiere receta' : '', m.antibiotic ? 'antibiótico' : ''].filter(Boolean).join(', ');
  return `${m.name} ${m.presentation} · ${formatMoney(m.unitPrice)} por ${m.saleUnit} · ${m.stock} en existencia${marks ? ` · ${marks}` : ''}`;
}

function lineList(a: MedActions): HTMLElement {
  if (!state.lines.length) return el('p', { class: 'text-ink-soft', text: 'Aún no hay medicamentos en la venta.' });
  return el('ul', {}, state.lines.map((l, i) => el('li', { class: 'flex flex-wrap items-center justify-between gap-3 border-b border-line-soft py-2' }, [
    el('p', { text: `${l.quantity} × ${l.med.name} ${l.med.presentation} · ${formatMoney(l.med.unitPrice * l.quantity)}` }),
    button(`Quitar ${l.med.name}`, () => a.onRemove(i), false),
  ])));
}

export function medicationSection(a: MedActions): HTMLElement {
  const available = state.medications.filter((m) => m.stock > 0);
  return el('section', { class: 'flex max-w-xl flex-col gap-4' }, [
    el('h2', { class: 'text-xl font-semibold', text: '3. Medicamentos (opcional)' }),
    prescriptionLookup(a.onLookup),
    el('div', { class: 'max-h-80 overflow-y-auto' }, [radios<string>({ name: 'med', legend: 'Medicamento', error: state.errors.med,
      options: available.map((m) => [String(m.medicationId), medLabel(m)]), selected: state.medId === undefined ? undefined : String(state.medId),
      onSelect: (v) => { state.medId = Number(v); a.onChange(); } })]),
    el('div', { class: 'w-40' }, [field({ id: 'qty', label: 'Cantidad', type: 'number', value: state.quantity, error: state.errors.quantity, onInput: (v) => { state.quantity = v; } })]),
    el('div', {}, [button('Agregar medicamento', a.onAdd, false)]),
    lineList(a),
  ]);
}
