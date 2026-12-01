// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
// Wizard button; el() itself now comes from the shared ui/dom.ts. xd
import { el } from '../ui/dom.js';

export function button(text: string, onClick: () => void, className = ''): HTMLButtonElement {
  const node = el('button', {
    class: `rounded-md border border-line px-4 py-3 text-sm font-medium text-ink focus-visible:outline-3 focus-visible:outline-mint ${className}`,
    text,
    attrs: { type: 'button' },
  });
  node.addEventListener('click', onClick);
  return node;
}
