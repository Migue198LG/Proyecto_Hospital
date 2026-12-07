// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// A labeled text input with an optional hint and its error linked by aria-describedby (the shared field() has no autocomplete or maxlength). xd
import { el } from '../../../../ui/dom.js';

export interface TextFieldProps {
  id: string;
  label: string;
  type: 'email' | 'tel' | 'password';
  autocomplete: string;
  value: string;
  error: string;
  hint?: string;
  maxLength?: number;
  onInput: (value: string) => void;
}

export function textField(p: TextFieldProps): HTMLElement {
  const attrs: Record<string, string> = { id: p.id, type: p.type, autocomplete: p.autocomplete, 'aria-required': 'true' };
  if (p.maxLength) attrs.maxlength = String(p.maxLength);
  const describedBy = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (describedBy) attrs['aria-describedby'] = describedBy;
  if (p.error) attrs['aria-invalid'] = 'true';
  const input = el('input', { class: 'min-h-11 w-full rounded-md border border-line px-3 py-2', attrs });
  input.value = p.value;
  input.addEventListener('input', () => p.onInput(input.value));
  const parts: Node[] = [el('label', { class: 'font-medium', text: p.label, attrs: { for: p.id } })];
  if (p.hint) parts.push(el('p', { class: 'text-sm text-ink-soft', text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(input);
  if (p.error) parts.push(el('p', { class: 'text-sm text-error', text: p.error, attrs: { id: `${p.id}-error` } }));
  return el('div', { class: 'flex flex-col gap-1' }, parts);
}
