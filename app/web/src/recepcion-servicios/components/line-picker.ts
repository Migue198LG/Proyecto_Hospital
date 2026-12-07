// Owner: team front-recepcion (UI-R05). Other teams change this file only through a reviewed PR.
// Choose a catalog service and its start, then add it to the purchase; added lines can be removed before registering.
import { button, radios } from '../../recepcion-comun/controls.js';
import { slotPicker } from '../../recepcion-comun/slot-picker.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { state } from '../state.js';

export interface PickerActions {
  onChange: () => void;
  onDate: (value: string) => void;
  onAdd: () => void;
  onRemove: (index: number) => void;
}

function lineList(a: PickerActions): HTMLElement {
  if (!state.lines.length) return el('p', { class: state.errors.lines ? 'text-error' : 'text-ink-soft', text: state.errors.lines ?? 'Aún no hay servicios en la compra.' });
  return el('ul', {}, state.lines.map((l, i) => el('li', { class: 'flex flex-wrap items-center justify-between gap-3 border-b border-line-soft py-2' }, [
    el('div', {}, [el('p', { class: 'font-medium', text: `${l.service.name} · ${formatMoney(l.service.price)}` }),
      el('p', { class: 'text-sm text-ink-soft', text: `${l.service.laboratory} · ${formatDate(l.startAt)}, ${formatTime(l.startAt)}` })]),
    button('Quitar', () => a.onRemove(i), false),
  ])));
}

export function linePicker(a: PickerActions): HTMLElement {
  const options: [string, string][] = state.catalog.map((s) => [String(s.serviceId), `${s.name} (${s.laboratory}) · ${formatMoney(s.price)}`]);
  return el('section', { class: 'flex flex-col gap-4' }, [
    el('h2', { class: 'text-xl font-semibold', text: '2. Servicios, día y hora' }),
    el('p', { class: 'text-sm text-ink-soft', text: 'Desde el siguiente bloque de 30 minutos y hasta tres meses. Cada servicio dura una hora.' }),
    el('div', { class: 'max-h-80 max-w-xl overflow-y-auto' }, [radios<string>({ name: 'service', legend: 'Servicio', options, error: state.errors.service,
      selected: state.serviceId === undefined ? undefined : String(state.serviceId), onSelect: (v) => { state.serviceId = Number(v); a.onChange(); } })]),
    slotPicker({ id: 'svc', date: state.date, slots: state.slots, status: state.slotStatus, error: state.errors.slot ?? '', selected: state.slotStart,
      onDate: a.onDate, onSelect: (v) => { state.slotStart = v; a.onChange(); } }),
    el('div', {}, [button('Agregar a la compra', a.onAdd, false)]),
    lineList(a),
  ]);
}
