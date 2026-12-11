// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// Start and end of a block as lists of the consultation grid (two-hour steps from the start of the shift, D-127), so reception does not type the hours.
import { el } from '../../ui/dom.js';

const SHIFTS: Array<[string, string]> = [['07:00', '14:00'], ['14:00', '21:00']];
const minutes = (t: string): number => Number(t.slice(0, 2)) * 60 + Number(t.slice(3, 5));
const hhmm = (m: number): string => `${String(Math.floor(m / 60)).padStart(2, '0')}:${String(m % 60).padStart(2, '0')}`;

/** '14:00' → '2:00 p. m.' */
export function timeLabel(t: string): string {
  const m = minutes(t);
  const h = Math.floor(m / 60);
  return `${h % 12 === 0 ? 12 : h % 12}:${String(m % 60).padStart(2, '0')} ${h < 12 ? 'a. m.' : 'p. m.'}`;
}

/** Starts every two hours from the start of each shift while a whole consultation still fits: 7, 9, 11 a. m. and 2, 4, 6 p. m. */
export function startOptions(): string[] {
  return SHIFTS.flatMap(([from, to]) => {
    const out: string[] = [];
    for (let m = minutes(from); m + 120 <= minutes(to); m += 120) out.push(hhmm(m));
    return out;
  });
}

/** Ends of a block that starts at `start`: every two hours inside its shift, and the end of the shift. */
export function endOptions(start: string): string[] {
  const shift = SHIFTS.find(([from, to]) => start >= from && start < to);
  if (!shift || !start) return [];
  const out: string[] = [];
  for (let m = minutes(start) + 120; m <= minutes(shift[1]); m += 120) out.push(hhmm(m));
  if (out[out.length - 1] !== shift[1] && minutes(shift[1]) - minutes(start) >= 120) out.push(shift[1]);
  return out;
}

export interface TimeSelectProps {
  id: string;
  label: string;
  value: string;
  options: string[];
  placeholder: string;
  onSelect: (value: string) => void;
}

/** A labeled list of hours; a value saved before that is not in the list (for example 7:30) stays as an option so nothing is lost. */
export function timeSelect(p: TimeSelectProps): HTMLElement {
  const values = p.value && !p.options.includes(p.value) ? [p.value, ...p.options] : p.options;
  const select = el('select', { class: 'min-h-11 w-full rounded-md border border-line px-3 py-2', attrs: { id: p.id } });
  select.append(el('option', { text: p.placeholder, attrs: { value: '' } }));
  for (const v of values) select.append(el('option', { text: timeLabel(v), attrs: { value: v } }));
  select.value = p.value;
  select.addEventListener('change', () => p.onSelect(select.value));
  return el('div', { class: 'flex flex-col gap-1' }, [el('label', { class: 'font-medium', text: p.label, attrs: { for: p.id } }), select]);
}
