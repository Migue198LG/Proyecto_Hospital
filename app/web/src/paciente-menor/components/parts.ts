// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Small pieces shared by the components of «Información del menor»: the link style and the underlined text button. xd
import { el } from '../../ui/dom.js';

export const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

const TEXT_BTN = 'min-h-11 font-medium text-mint underline underline-offset-4 disabled:opacity-60';

/** A secondary action drawn as underlined text; the id lets the focus come back to it after a redraw. xd */
export function textButton(text: string, id: string, onClick: () => void, attrs: Record<string, string> = {}): HTMLButtonElement {
  const node = el('button', { class: TEXT_BTN, text, attrs: { type: 'button', id, ...attrs } });
  node.addEventListener('click', onClick);
  return node;
}
