// Owner: front teams (access, patient, reception, cashier and administration). Changes through a reviewed PR.
// Labeled native <select> with the same error and hint wiring as `field`.
import { el } from './dom.js';

export interface SelectProps {
  id: string;
  label: string;
  value: string;
  options: [string, string][];
  error?: string;
  hint?: string;
  autocomplete?: string;
  onChange: (value: string) => void;
}

export function select(p: SelectProps): HTMLElement {
  const node = el('select', { class: 'min-h-11 w-full rounded-md border border-line bg-white px-3 py-2', attrs: { id: p.id, autocomplete: p.autocomplete ?? 'off' } },
    p.options.map(([value, text]) => el('option', { text, attrs: { value } })));
  node.value = p.value;
  node.addEventListener('change', () => p.onChange(node.value));
  const described = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (described) node.setAttribute('aria-describedby', described);
  if (p.error) node.setAttribute('aria-invalid', 'true');
  const parts: Node[] = [el('label', { class: 'font-medium', text: p.label, attrs: { for: p.id } })];
  if (p.hint) parts.push(el('p', { class: 'text-sm text-ink-soft', text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(node);
  if (p.error) parts.push(el('p', { class: 'text-sm text-error', text: p.error, attrs: { id: `${p.id}-error` } }));
  return el('div', { class: 'flex flex-col gap-1' }, parts);
}
