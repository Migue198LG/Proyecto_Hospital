// Owner: team front-recepcion (UI-R07, UI-R08). Other teams change this file only through a reviewed PR.
// A day field and the free starts of that day as radio rows; used for services and for free appointments.
import { el } from '../ui/dom.js';
import { formatTime } from '../ui/format.js';
import { emptyLine } from '../ui/list-row.js';
import { field, message, radios } from '../ui/controls.js';

export interface SlotOption {
  startAt: string;
  endAt: string;
}

export interface SlotPickerProps {
  id: string;
  date: string;
  slots: SlotOption[];
  status: 'idle' | 'loading' | 'ready' | 'failed';
  error: string;
  selected: string | undefined;
  onDate: (value: string) => void;
  onSelect: (startAt: string) => void;
}

function slotList(p: SlotPickerProps): HTMLElement {
  switch (p.status) {
    case 'idle':
      return message('empty', 'Elija un día para ver los horarios.');
    case 'loading':
      return message('loading', 'Cargando horarios…');
    case 'failed':
      return message('error', p.error);
    case 'ready':
      if (!p.slots.length) return emptyLine('No hay horarios ese día. Elija otro.', 'calendar');
      return radios<string>({ name: `${p.id}-slot`, legend: 'Horario', layout: 'tiles', selected: p.selected, error: p.error || undefined, onSelect: p.onSelect,
        options: p.slots.map((s) => [s.startAt, formatTime(s.startAt), `a ${formatTime(s.endAt)}`]) });
  }
}

export function slotPicker(p: SlotPickerProps): HTMLElement {
  return el('div', { class: 'flex flex-col gap-3' }, [
    el('div', { class: 'w-56' }, [field({ id: `${p.id}-day`, label: 'Día', type: 'date', value: p.date, onInput: p.onDate })]),
    el('div', { class: 'max-h-80 overflow-y-auto' }, [slotList(p)]),
  ]);
}
