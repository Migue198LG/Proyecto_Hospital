// Owner: team front-recepcion (UI-R01, UI-R08). Other teams change this file only through a reviewed PR.
// The done message of a page whose lists are read again after an action: it takes the focus, because the row that had it may be gone. xd
import { message } from '../ui/controls.js';

export function doneMessage(text: string): HTMLElement {
  const node = message('ok', text);
  node.tabIndex = -1;
  node.dataset.done = '';
  return node;
}
