// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// One editable block of the new weekly schedule: day, start, end and room.
import type { RoomOption } from '../../../../shared/contract.js';
import { button, field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { WEEKDAYS, type DraftBlock } from '../state.js';

export function blockEditor(b: DraftBlock, i: number, rooms: RoomOption[], onChange: () => void, onRemove: () => void): HTMLElement {
  const days: [string, string][] = WEEKDAYS.map((d, n) => [String(n + 1), d]);
  return el('li', { class: '@container flex flex-col gap-4 border-t border-line-mid pt-4' }, [
    el('h3', { class: 'text-lg font-semibold', text: `Bloque ${i + 1}` }),
    el('div', { class: 'grid grid-cols-1 gap-4 @min-[641px]:grid-cols-3' }, [
      radios<string>({ name: `day-${i}`, legend: 'Día', options: days, selected: b.weekday === undefined ? undefined : String(b.weekday),
        onSelect: (v) => { b.weekday = Number(v); onChange(); } }),
      el('div', { class: 'flex flex-col gap-4' }, [
        field({ id: `start-${i}`, label: 'Inicio', type: 'time', hint: 'En punto o y media', value: b.startTime, onInput: (v) => { b.startTime = v; } }),
        field({ id: `end-${i}`, label: 'Fin', type: 'time', hint: 'En punto o y media', value: b.endTime, onInput: (v) => { b.endTime = v; } }),
      ]),
      radios<string>({ name: `room-${i}`, legend: 'Consultorio', options: rooms.map((r) => [String(r.roomId), r.name]),
        selected: b.roomId === undefined ? undefined : String(b.roomId), onSelect: (v) => { b.roomId = Number(v); onChange(); } }),
    ]),
    el('div', {}, [button(`Quitar bloque ${i + 1}`, onRemove, false)]),
  ]);
}
