// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// One editable block of the new weekly schedule: day, start and end from the lists of two-hour steps, and room; a room another doctor holds on that day and at those hours says so (D-73).
import type { RoomOption } from '../../../../shared/contract.js';
import { button, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { roomLabel, WEEKDAYS, type DraftBlock } from '../state.js';
import { endOptions, startOptions, timeSelect } from './time-select.js';

export function blockEditor(b: DraftBlock, i: number, rooms: RoomOption[], onChange: () => void, onRemove: () => void): HTMLElement {
  const days: [string, string][] = WEEKDAYS.map((d, n) => [String(n + 1), d]);
  return el('li', { class: '@container flex flex-col gap-4 border-t border-line-mid pt-4' }, [
    el('h3', { class: 'text-lg font-semibold', text: `Bloque ${i + 1}` }),
    el('div', { class: 'grid grid-cols-1 gap-4 @min-[641px]:grid-cols-3' }, [
      radios<string>({ name: `day-${i}`, legend: 'Día', options: days, selected: b.weekday === undefined ? undefined : String(b.weekday),
        onSelect: (v) => { b.weekday = Number(v); onChange(); } }),
      el('div', { class: 'flex flex-col gap-4' }, [
        timeSelect({ id: `start-${i}`, label: 'Inicio', value: b.startTime, options: startOptions(), placeholder: 'Elija la hora',
          onSelect: (v) => {
            b.startTime = v;
            // A new start keeps the end only when it is still one of its ends; otherwise the block takes one consultation (two hours)
            if (!endOptions(v).includes(b.endTime)) b.endTime = endOptions(v)[0] ?? '';
            onChange();
          } }),
        timeSelect({ id: `end-${i}`, label: 'Fin', value: b.endTime, options: endOptions(b.startTime), placeholder: b.startTime ? 'Elija la hora' : 'Primero elija el inicio',
          onSelect: (v) => { b.endTime = v; onChange(); } }),
      ]),
      radios<string>({ name: `room-${i}`, legend: 'Consultorio', options: rooms.map((r) => [String(r.roomId), roomLabel(r, b)]),
        selected: b.roomId === undefined ? undefined : String(b.roomId), onSelect: (v) => { b.roomId = Number(v); onChange(); } }),
    ]),
    el('div', {}, [button(`Quitar bloque ${i + 1}`, onRemove, false)]),
  ]);
}
