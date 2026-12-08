// Owner: team front-paciente (UI-P01–UI-P16). Other teams change this file only through a reviewed PR.
// A radio card: a native radio with a name, meta lines and an optional amount at the end, inside a <label>.
import { el } from '../ui/dom.js';

export interface CardProps {
  name: string;
  value: string;
  title: string;
  meta?: string[];
  end?: string;
  checked: boolean;
  disabled?: boolean;
  invalid?: string;
  onSelect: (value: string) => void;
}

export function radioCard(p: CardProps): HTMLElement {
  const id = `${p.name}-${p.value}`;
  const input = el('input', { class: 'mt-1 size-5 shrink-0 accent-mint', attrs: { type: 'radio', name: p.name, value: p.value, id } });
  input.checked = p.checked;
  input.disabled = p.disabled ?? false;
  if (p.invalid) {
    input.setAttribute('aria-invalid', 'true');
    input.setAttribute('aria-describedby', p.invalid);
  }
  input.addEventListener('change', () => p.onSelect(p.value));
  const text = el('span', { class: 'min-w-0 flex-1' }, [
    el('span', { class: 'block font-medium', text: p.title }),
    ...(p.meta ?? []).map((m) => el('span', { class: 'block text-sm text-ink-soft', text: m })),
  ]);
  const parts: Node[] = [input, text];
  if (p.end) parts.push(el('span', { class: 'shrink-0 font-medium', text: p.end }));
  const cls = p.disabled ? 'cursor-not-allowed opacity-60' : 'cursor-pointer hover:bg-mint-bg';
  return el('label', { class: `flex min-h-11 items-start gap-3 rounded-md border px-3 py-2 ${p.checked ? 'border-mint bg-mint-bg' : 'border-line-soft'} ${cls}`, attrs: { for: id } }, parts);
}

/** A group of cards with its legend and error. */
export function cardGroup(legend: string, cards: HTMLElement[], error?: { id: string; text: string }, grid = false): HTMLElement {
  const parts: Node[] = [el('legend', { class: 'sr-only', text: legend })];
  if (error) parts.push(el('p', { class: 'text-sm text-error', text: error.text, attrs: { id: error.id } }));
  parts.push(el('div', { class: grid ? 'grid gap-2 sm:grid-cols-2' : 'flex flex-col gap-2' }, cards));
  return el('fieldset', { class: 'min-w-0' }, parts);
}

/** Numbered question heading of a flow. */
export function question(n: number, title: string, id: string): HTMLElement {
  return el('h2', { class: 'flex items-center gap-3 text-xl font-semibold', attrs: { id } }, [
    el('span', { class: 'flex size-8 shrink-0 items-center justify-center rounded-full bg-mint-bg text-mint', text: String(n), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: 'sr-only', text: `Pregunta ${n}: ` }),
    el('span', { text: title }),
  ]);
}
