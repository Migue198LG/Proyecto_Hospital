// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// One labeled text box of the form (an input or a textarea) bound to a text of the draft. xd
import { el } from '../../../../ui/dom.js';
import type { Draft, TextKey } from '../draft.js';

export interface TextFieldProps {
  key: TextKey;
  label: string;
  hint?: string;
  multiline?: boolean;
  maxLength?: number;
  decimal?: boolean;
  onEdit: () => void;
}

const BOX = 'w-full rounded-md border border-line px-3 py-2';

/** Writes what the doctor types into the draft and tells the page (autosave) after each change. xd */
export function textField(draft: Draft, p: TextFieldProps): HTMLElement {
  const id = `d-${p.key}`;
  const attrs: Record<string, string> = { id, autocomplete: 'off' };
  if (p.maxLength) attrs.maxlength = String(p.maxLength);
  if (p.hint) attrs['aria-describedby'] = `${id}-hint`;
  const box = p.multiline
    ? el('textarea', { class: `${BOX} min-h-24`, attrs })
    : el('input', { class: `${BOX} min-h-11`, attrs: { ...attrs, type: 'text', ...(p.decimal ? { inputmode: 'decimal' } : {}) } });
  box.value = draft[p.key];
  box.addEventListener('input', () => {
    draft[p.key] = box.value;
    p.onEdit();
  });
  const parts: Node[] = [el('label', { class: 'font-medium', text: p.label, attrs: { for: id } })];
  if (p.hint) parts.push(el('p', { class: 'text-sm text-ink-soft', text: p.hint, attrs: { id: `${id}-hint` } }));
  parts.push(box);
  return el('div', { class: 'flex flex-col gap-1' }, parts);
}
