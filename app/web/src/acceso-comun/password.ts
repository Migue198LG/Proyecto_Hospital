// Owner: team front-acceso (UI-C01–UI-C04). Other teams change this file only through a reviewed PR.
// Password field with a show/hide button and a Caps Lock warning.
import { el } from '../ui/dom.js';

export interface PasswordProps {
  id: string;
  label: string;
  value: string;
  shown: boolean;
  caps: boolean;
  autocomplete: 'current-password' | 'new-password';
  error?: string;
  hint?: string;
  onInput: (value: string) => void;
  onToggle: () => void;
  onCaps: (on: boolean) => void;
}

export function passwordField(p: PasswordProps): HTMLElement {
  const notes: [string, string | undefined][] = [[`${p.id}-hint`, p.hint], [`${p.id}-caps`, p.caps ? 'Bloq Mayús está activado.' : undefined], [`${p.id}-error`, p.error]];
  const described = notes.filter(([, text]) => text).map(([id]) => id).join(' ');
  const input = el('input', {
    class: 'min-h-11 min-w-0 flex-1 rounded-md border border-line px-3 py-2',
    attrs: { id: p.id, type: p.shown ? 'text' : 'password', autocomplete: p.autocomplete, spellcheck: 'false' },
  });
  input.value = p.value;
  if (described) input.setAttribute('aria-describedby', described);
  if (p.error) input.setAttribute('aria-invalid', 'true');
  input.addEventListener('input', () => p.onInput(input.value));
  const caps = (e: KeyboardEvent): void => {
    const on = e.getModifierState('CapsLock');
    if (on !== p.caps) p.onCaps(on);
  };
  input.addEventListener('keyup', caps);
  input.addEventListener('keydown', caps);
  const toggle = el('button', {
    class: 'min-h-11 rounded-md border border-line px-3 text-sm',
    text: p.shown ? 'Ocultar' : 'Mostrar',
    attrs: { type: 'button', 'aria-controls': p.id, 'aria-pressed': String(p.shown), 'aria-label': p.shown ? 'Ocultar contraseña' : 'Mostrar contraseña' },
  });
  toggle.addEventListener('click', p.onToggle);
  const parts: Node[] = [el('label', { class: 'font-medium', text: p.label, attrs: { for: p.id } })];
  if (p.hint) parts.push(el('p', { class: 'text-sm text-ink-soft', text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(el('div', { class: 'flex gap-2' }, [input, toggle]));
  if (p.caps) parts.push(el('p', { class: 'text-sm text-amber', text: 'Bloq Mayús está activado.', attrs: { id: `${p.id}-caps` } }));
  if (p.error) parts.push(el('p', { class: 'text-sm text-error', text: p.error, attrs: { id: `${p.id}-error` } }));
  return el('div', { class: 'flex flex-col gap-1' }, parts);
}
