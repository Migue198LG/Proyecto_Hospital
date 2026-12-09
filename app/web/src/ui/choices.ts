// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Radio groups and checkboxes as option rows of the Clínica blanca look (split out of controls.ts). xd
import { el } from './dom.js';
import { FIELD_ERROR, LEGEND, OPT_META, OPT_NAME, RADIO_ROW, ROW_INPUT } from './look-form.js';

export interface RadioProps<T extends string> {
  name: string;
  legend: string;
  options: [T, string][];
  selected: T | undefined;
  error?: string;
  onSelect: (value: T) => void;
}

export function radios<T extends string>(p: RadioProps<T>): HTMLElement {
  const rows = p.options.map(([value, label]) => {
    const input = el('input', { class: ROW_INPUT, attrs: { type: 'radio', name: p.name, value } });
    input.checked = value === p.selected;
    if (p.error) {
      input.setAttribute('aria-describedby', `${p.name}-error`);
      input.setAttribute('aria-invalid', 'true');
    }
    input.addEventListener('change', () => p.onSelect(value));
    return el('label', { class: RADIO_ROW }, [input, el('span', { class: OPT_NAME, text: label })]);
  });
  const parts: Node[] = [el('legend', { class: LEGEND, text: p.legend })];
  if (p.error) parts.push(el('p', { class: FIELD_ERROR, text: p.error, attrs: { id: `${p.name}-error` } }));
  return el('fieldset', { class: 'flex min-w-0 flex-col' }, [...parts, ...rows]);
}

export interface CheckProps {
  id: string;
  label: string;
  checked: boolean;
  disabled?: boolean;
  hint?: string;
  error?: string;
  onChange: (checked: boolean) => void;
}

// A native checkbox in a label row; a fixed one (disabled) still reads its label and hint.
export function checkbox(p: CheckProps): HTMLElement {
  const input = el('input', { class: ROW_INPUT, attrs: { type: 'checkbox', id: p.id } });
  input.checked = p.checked;
  input.disabled = p.disabled ?? false;
  input.addEventListener('change', () => p.onChange(input.checked));
  const ids = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (ids) input.setAttribute('aria-describedby', ids);
  if (p.error) input.setAttribute('aria-invalid', 'true');
  const text: Node[] = [el('span', { class: OPT_NAME, text: p.label })];
  if (p.hint) text.push(el('span', { class: OPT_META, text: p.hint, attrs: { id: `${p.id}-hint` } }));
  const row = el('label', { class: RADIO_ROW, attrs: { for: p.id } }, [input, el('span', { class: 'min-w-0' }, text)]);
  return p.error ? el('div', {}, [row, el('p', { class: FIELD_ERROR, text: p.error, attrs: { id: `${p.id}-error` } })]) : row;
}
