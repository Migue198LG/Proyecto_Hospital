// Owner: team front-acceso (UI-C01–UI-C04). Other teams change this file only through a reviewed PR.
// Password field with a show/hide button and a Caps Lock warning.
import { el } from '../ui/dom.js';
import { CAPS, FIELD_ERROR, FIELD_WRAP, HINT, INPUT, INPUT_LG, LABEL } from '../ui/look-form.js';

// Show/hide inside the control, at its right edge; the focus ring is drawn in ink. xd
const TOGGLE =
  'absolute top-1/2 right-1 inline-flex min-h-12 -translate-y-1/2 cursor-pointer items-center rounded-md px-3 text-base font-medium ' +
  'text-ink-soft hover:bg-hover hover:text-mint focus-visible:outline-3 focus-visible:outline-offset-0 focus-visible:outline-ink aria-pressed:text-mint';

export interface PasswordProps {
  id: string;
  label: string;
  value: string;
  shown: boolean;
  caps: boolean;
  autocomplete: 'current-password' | 'new-password';
  error?: string;
  hint?: string;
  /** 56 px, as the sign-in and password pages draw their fields. xd */
  large?: boolean;
  onInput: (value: string) => void;
  onToggle: () => void;
  onCaps: (on: boolean) => void;
}

export function passwordField(p: PasswordProps): HTMLElement {
  const notes: [string, string | undefined][] = [[`${p.id}-hint`, p.hint], [`${p.id}-caps`, p.caps ? 'Bloq Mayús está activado.' : undefined], [`${p.id}-error`, p.error]];
  const described = notes.filter(([, text]) => text).map(([id]) => id).join(' ');
  const input = el('input', {
    class: `${p.large ? INPUT_LG : INPUT} pr-26`,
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
    class: TOGGLE,
    text: p.shown ? 'Ocultar' : 'Mostrar',
    attrs: { type: 'button', 'aria-controls': p.id, 'aria-pressed': String(p.shown), 'aria-label': p.shown ? 'Ocultar contraseña' : 'Mostrar contraseña' },
  });
  toggle.addEventListener('click', p.onToggle);
  const parts: Node[] = [el('label', { class: LABEL, text: p.label, attrs: { for: p.id } })];
  if (p.hint) parts.push(el('p', { class: HINT, text: p.hint, attrs: { id: `${p.id}-hint` } }));
  parts.push(el('div', { class: 'relative flex' }, [input, toggle]));
  if (p.caps) parts.push(el('p', { class: CAPS, text: 'Bloq Mayús está activado.', attrs: { id: `${p.id}-caps` } }));
  if (p.error) parts.push(el('p', { class: FIELD_ERROR, text: p.error, attrs: { id: `${p.id}-error` } }));
  return el('div', { class: FIELD_WRAP }, parts);
}
