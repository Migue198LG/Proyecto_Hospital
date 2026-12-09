// Owner: team ui. Other teams change this file only through a reviewed PR.
// D-145: the notice shown when a write got no answer, so its result is unknown and the page reloads before any retry. xd
import { notice } from './notice.js';

export const UNKNOWN_TITLE = 'No se sabe si se guardó.';

/** Alert with the unknown result; `detail` says what the page already reloaded or what to check before sending again. */
export function unknownResult(detail: string): HTMLElement {
  return notice('warn', [`La respuesta del servidor no llegó. ${detail}`], {
    title: UNKNOWN_TITLE, class: 'my-3', attrs: { role: 'alert', tabindex: '-1', 'data-unknown': '' },
  });
}
