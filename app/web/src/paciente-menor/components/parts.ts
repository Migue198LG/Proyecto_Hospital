// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Small piece shared by the components of «Información del menor»: the underlined text button. xd
import { el } from '../../ui/dom.js';
import { icon, type IconName } from '../../ui/icon.js';
import { LINK_ACTION } from '../../ui/look-form.js';

/** A secondary action drawn as underlined text; the id lets the focus come back to it after a redraw, and `iconName` adds a 16 px icon before the text. xd */
export function textButton(text: string, id: string, onClick: () => void, attrs: Record<string, string> = {}, iconName?: IconName): HTMLButtonElement {
  const look = iconName ? `${LINK_ACTION} gap-1.5 disabled:cursor-progress disabled:text-ink-soft` : `${LINK_ACTION} disabled:cursor-progress disabled:text-ink-soft`;
  const node = el('button', { class: look, attrs: { type: 'button', id, ...attrs } }, iconName ? [icon(iconName, { size: 16 }), text] : [text]);
  node.addEventListener('click', onClick);
  return node;
}
