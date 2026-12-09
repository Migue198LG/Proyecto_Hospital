// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Choose a catalog service and its start, then add it to the purchase; added lines can be removed before registering.
import { button, radios } from '../../ui/controls.js';
import { slotPicker } from '../../recepcion-comun/slot-picker.js';
import { el } from '../../ui/dom.js';
import { formatDate, formatMoney, formatTime } from '../../ui/format.js';
import { linkButton, listRow } from '../../ui/list-row.js';
import { FIELD_ERROR } from '../../ui/look-form.js';
import { ROWS, SECTION, SECTION_HELP } from '../../ui/look-list.js';
import { state } from '../state.js';

export interface PickerActions {
  onChange: () => void;
  onDate: (value: string) => void;
  onAdd: () => void;
  onRemove: (index: number) => void;
}

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

function lineList(a: PickerActions): HTMLElement {
  if (!state.lines.length) return el('p', { class: state.errors.lines ? FIELD_ERROR : 'text-ink-soft', text: state.errors.lines ?? 'Aún no hay servicios en la compra.' });
  return el('ul', { class: ROWS }, state.lines.map((l, i) => listRow(`${l.service.name}, ${formatMoney(l.service.price)}`,
    [`${l.service.laboratory}; ${formatDate(l.startAt)}, ${formatTime(l.startAt)}`], [linkButton('Quitar', () => a.onRemove(i))])));
}

export function linePicker(a: PickerActions): HTMLElement {
  const options: [string, string][] = state.catalog.map((s) => [String(s.serviceId), `${s.name} (${s.laboratory}), ${formatMoney(s.price)}`]);
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: '2. Servicios, día y hora' }),
    el('p', { class: SECTION_HELP, text: 'Desde el siguiente bloque de 30 minutos y hasta tres meses. Cada servicio dura una hora.' }),
    el('div', { class: 'max-h-80 max-w-xl overflow-y-auto border-y border-line-soft' }, [radios<string>({ name: 'service', legend: 'Servicio', options, error: state.errors.service,
      selected: state.serviceId === undefined ? undefined : String(state.serviceId), onSelect: (v) => { state.serviceId = Number(v); a.onChange(); } })]),
    slotPicker({ id: 'svc', date: state.date, slots: state.slots, status: state.slotStatus, error: state.errors.slot ?? '', selected: state.slotStart,
      onDate: a.onDate, onSelect: (v) => { state.slotStart = v; a.onChange(); } }),
    el('div', {}, [button('Agregar a la compra', a.onAdd, false)]),
    lineList(a),
  ]);
}
