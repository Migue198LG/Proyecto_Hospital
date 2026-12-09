// Owner: front teams (access, patient, reception, cashier and administration). Changes through a reviewed PR.
// Labeled native <select> with the same error and hint wiring as `field`.
import { labelOf } from './controls.js';
import { el } from './dom.js';
import { FIELD_ERROR, FIELD_WRAP, HINT, SELECT } from './look-form.js';

export interface SelectProps {
  id: string;
  label: string;
  value: string;
  options: [string, string][];
  error?: string;
  hint?: string;
  autocomplete?: string;
  /** Draws «(opcional)» after the label, grey and weight 400. xd */
  optional?: boolean;
  onChange: (value: string) => void;
}

export function select(p: SelectProps): HTMLElement {
  const node = el('select', { class: SELECT, attrs: { id: p.id, autocomplete: p.autocomplete ?? 'off' } },
    p.options.map(([value, text]) => el('option', { text, attrs: { value } })));
  node.value = p.value;
  node.addEventListener('change', () => p.onChange(node.value));
  const described = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (described) node.setAttribute('aria-describedby', described);
  if (p.error) node.setAttribute('aria-invalid', 'true');
  const parts: Node[] = [labelOf(p.id, p.label, p.optional)];
  if (p.hint) parts.push(el('p', { class: HINT, text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(node);
  if (p.error) parts.push(el('p', { class: FIELD_ERROR, text: p.error, attrs: { id: `${p.id}-error` } }));
  return el('div', { class: FIELD_WRAP }, parts);
}
