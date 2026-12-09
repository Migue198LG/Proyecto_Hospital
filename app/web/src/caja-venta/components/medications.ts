// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Choose a medication and its quantity in the sale unit, add it, and remove lines before collecting.
import type { CashierMedication } from '../../../../shared/contract.js';
import { button, field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatMoney } from '../../ui/format.js';
import { linkButton, listRow } from '../../ui/list-row.js';
import { EMPTY, EMPTY_LINE, ROWS, SECTION } from '../../ui/look-list.js';
import { state } from '../state.js';
import { prescriptionLookup } from './prescription.js';

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

export interface MedActions {
  onChange: () => void;
  onLookup: () => void;
  onAdd: () => void;
  onRemove: (index: number) => void;
}

function medLabel(m: CashierMedication): string {
  const marks = [m.prescriptionRequired ? 'requiere receta' : '', m.antibiotic ? 'antibiótico' : ''].filter(Boolean).join(', ');
  return `${m.name} ${m.presentation}: ${formatMoney(m.unitPrice)} por ${m.saleUnit}, ${m.stock} en existencia${marks ? `; ${marks}` : ''}`;
}

function lineList(a: MedActions): HTMLElement {
  if (!state.lines.length) return el('div', { class: EMPTY }, [el('p', { class: EMPTY_LINE, text: 'Aún no hay medicamentos en la venta.' })]); // Empty line; becomes emptyLine() from ui/ when it exists xd
  return el('ul', { class: `${ROWS} border-t-2 border-ink` }, state.lines.map((l, i) => listRow(
    `${l.quantity} × ${l.med.name} ${l.med.presentation}: ${formatMoney(l.med.unitPrice * l.quantity)}`, [],
    [linkButton(`Quitar ${l.med.name}`, () => a.onRemove(i))])));
}

export function medicationSection(a: MedActions): HTMLElement {
  const available = state.medications.filter((m) => m.stock > 0);
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: '3. Medicamentos (opcional)' }),
    prescriptionLookup(a.onLookup),
    el('div', { class: 'max-h-80 overflow-y-auto border-y border-line-soft' }, [radios<string>({ name: 'med', legend: 'Medicamento', error: state.errors.med,
      options: available.map((m) => [String(m.medicationId), medLabel(m)]), selected: state.medId === undefined ? undefined : String(state.medId),
      onSelect: (v) => { state.medId = Number(v); a.onChange(); } })]),
    el('div', { class: 'w-40' }, [field({ id: 'qty', label: 'Cantidad', type: 'number', value: state.quantity, error: state.errors.quantity, onInput: (v) => { state.quantity = v; } })]),
    el('div', {}, [button('Agregar medicamento', a.onAdd, false)]),
    lineList(a),
  ]);
}
