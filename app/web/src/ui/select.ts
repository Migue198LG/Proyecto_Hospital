// Owner: front teams (access, patient, reception, cashier and administration). Changes through a reviewed PR.
// Labeled native <select> with the same error and hint wiring as `field`.
import { labelOf } from './controls.js';
import { el } from './dom.js';
import { icon } from './icon.js';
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
  /** The canvas's bare selector: no border or background, 22 px weight 600, the label only for screen readers, a mint chevron. xd */
  bare?: boolean;
  onChange: (value: string) => void;
}

/** The bare selector (.esp-pick select): 48 px, no border, 22 px weight 600, room for the chevron at its right. xd */
export const SELECT_BARE =
  'min-h-12 max-w-full cursor-pointer appearance-none rounded-sm bg-transparent pr-8.5 text-2xl font-semibold text-ink hover:text-mint ' +
  'focus-visible:outline-3 focus-visible:outline-offset-4 focus-visible:outline-ink';

export function select(p: SelectProps): HTMLElement {
  const node = el('select', { class: p.bare ? SELECT_BARE : SELECT, attrs: { id: p.id, autocomplete: p.autocomplete ?? 'off' } },
    p.options.map(([value, text]) => el('option', { text, attrs: { value } })));
  node.value = p.value;
  node.addEventListener('change', () => p.onChange(node.value));
  const described = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (described) node.setAttribute('aria-describedby', described);
  if (p.error) node.setAttribute('aria-invalid', 'true');
  const label = labelOf(p.id, p.label, p.optional);
  if (p.bare) label.className = 'sr-only';
  const parts: Node[] = [label];
  if (p.hint) parts.push(el('p', { class: HINT, text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(p.bare
    ? el('span', { class: 'relative inline-flex max-w-full self-start' }, [node, icon('chevron-down', { size: 16, class: 'pointer-events-none absolute top-1/2 right-1.5 -translate-y-1/2 text-mint' })])
    : node);
  if (p.error) parts.push(el('p', { class: FIELD_ERROR, text: p.error, attrs: { id: `${p.id}-error` } }));
  return el('div', { class: FIELD_WRAP }, parts);
}
