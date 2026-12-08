// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Small form and message pieces shared by the staff pages: buttons, labeled fields, radio groups and state messages.
import { ApiClientError } from '../api.js';
import { el } from './dom.js';

const BTN = 'min-h-11 rounded-md px-4 py-2 font-medium disabled:opacity-60';

export function button(text: string, onClick: () => void, primary = true): HTMLButtonElement {
  const cls = primary ? `${BTN} bg-mint text-white` : `${BTN} border border-line text-ink`;
  const node = el('button', { class: cls, text, attrs: { type: 'button' } });
  node.addEventListener('click', onClick);
  return node;
}

export function heading(title: string, intro: string): HTMLElement {
  return el('div', { class: 'mb-6' }, [
    el('h1', { class: 'text-2xl font-semibold', text: title }),
    el('p', { class: 'mt-1 text-ink-soft', text: intro }),
  ]);
}

export function message(kind: 'loading' | 'empty' | 'error' | 'ok', text: string): HTMLElement {
  const cls = { loading: 'text-ink-soft', empty: 'text-ink-soft', error: 'text-error', ok: 'text-mint' }[kind];
  return el('p', { class: `py-3 ${cls}`, text, attrs: kind === 'error' ? { role: 'alert', tabindex: '-1' } : {} });
}

// The Spanish message the API sent; network failures already come as INTERNAL_ERROR with their own message.
export function errorText(error: unknown): string {
  return error instanceof ApiClientError ? error.message : 'Ocurrió un error inesperado.';
}

export interface FieldProps {
  id: string;
  label: string;
  value: string;
  error?: string;
  type?: string;
  hint?: string;
  autocomplete?: string;
  inputmode?: string;
  placeholder?: string;
  attrs?: Record<string, string>;
  onInput: (value: string) => void;
}

export function field(p: FieldProps): HTMLElement {
  const attrs: Record<string, string> = { id: p.id, type: p.type ?? 'text', autocomplete: p.autocomplete ?? 'off' };
  if (p.inputmode) attrs.inputmode = p.inputmode;
  if (p.placeholder) attrs.placeholder = p.placeholder;
  Object.assign(attrs, p.attrs);
  const input = el('input', { class: 'min-h-11 w-full rounded-md border border-line px-3 py-2', attrs });
  input.value = p.value;
  input.addEventListener('input', () => p.onInput(input.value));
  const parts: Node[] = [el('label', { class: 'font-medium', text: p.label, attrs: { for: p.id } })];
  if (p.hint) parts.push(el('p', { class: 'text-sm text-ink-soft', text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(input);
  const described = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (described) input.setAttribute('aria-describedby', described);
  if (p.error) {
    input.setAttribute('aria-invalid', 'true');
    parts.push(el('p', { class: 'text-sm text-error', text: p.error, attrs: { id: `${p.id}-error` } }));
  }
  return el('div', { class: 'flex flex-col gap-1' }, parts);
}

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
    const input = el('input', { class: 'size-5 accent-mint', attrs: { type: 'radio', name: p.name, value } });
    input.checked = value === p.selected;
    if (p.error) {
      input.setAttribute('aria-describedby', `${p.name}-error`);
      input.setAttribute('aria-invalid', 'true');
    }
    input.addEventListener('change', () => p.onSelect(value));
    return el('label', { class: 'flex min-h-11 cursor-pointer items-center gap-3 border-b border-line-soft px-2 has-checked:bg-mint-bg' }, [input, el('span', { text: label })]);
  });
  const parts: Node[] = [el('legend', { class: 'mb-1 font-medium', text: p.legend })];
  if (p.error) parts.push(el('p', { class: 'text-sm text-error', text: p.error, attrs: { id: `${p.name}-error` } }));
  return el('fieldset', { class: 'flex flex-col' }, [...parts, ...rows]);
}

// Focus the first input that carries an error, after a render.
export function focusFirstError(root: HTMLElement): void {
  // A field with an error first; otherwise the alert that explains what failed xd
  (root.querySelector<HTMLElement>('[aria-invalid="true"]:not(:disabled)') ?? root.querySelector<HTMLElement>('[role="alert"]'))?.focus();
}

// Input types that support a selection range (e-mail and number do not).
const TYPED = new Set(['text', 'password', 'search', 'tel', 'url']);

// Redraws and puts the focus back on the same control (by id, or by radio name and value), so arrow keys keep working.
export function keepFocus(root: HTMLElement, draw: () => void): void {
  const active = document.activeElement;
  const input = active instanceof HTMLInputElement ? active : undefined;
  const id = active instanceof HTMLElement && root.contains(active) ? active.id : '';
  const caret = input && TYPED.has(input.type) ? [input.selectionStart, input.selectionEnd] : undefined;
  draw();
  if (input?.type === 'radio' && input.name) {
    root.querySelector<HTMLElement>(`input[name="${CSS.escape(input.name)}"][value="${CSS.escape(input.value)}"]`)?.focus();
  } else if (id) {
    const next = document.getElementById(id);
    next?.focus();
    // A redraw while typing keeps the caret where it was.
    if (caret && next instanceof HTMLInputElement && TYPED.has(next.type)) next.setSelectionRange(caret[0], caret[1]);
  }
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
  const input = el('input', { class: 'size-5 shrink-0 accent-mint', attrs: { type: 'checkbox', id: p.id } });
  input.checked = p.checked;
  input.disabled = p.disabled ?? false;
  input.addEventListener('change', () => p.onChange(input.checked));
  const ids = [p.hint ? `${p.id}-hint` : '', p.error ? `${p.id}-error` : ''].filter(Boolean).join(' ');
  if (ids) input.setAttribute('aria-describedby', ids);
  if (p.error) input.setAttribute('aria-invalid', 'true');
  const text: Node[] = [el('span', { text: p.label })];
  if (p.hint) text.push(el('span', { class: 'block text-sm text-ink-soft', text: p.hint, attrs: { id: `${p.id}-hint` } }));
  const row = el('label', { class: 'flex min-h-11 cursor-pointer items-center gap-3 border-b border-line-soft px-2 has-checked:bg-mint-bg', attrs: { for: p.id } }, [input, el('span', {}, text)]);
  return p.error ? el('div', {}, [row, el('p', { class: 'text-sm text-error', text: p.error, attrs: { id: `${p.id}-error` } })]) : row;
}
