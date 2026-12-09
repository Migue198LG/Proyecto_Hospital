// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// A failed page load: the hospital-network block of D-122/D-134 for OUTSIDE_HOSPITAL_NETWORK, otherwise the server's message; both retry. xd
import type { ErrorCode } from '../../../../../shared/contract.js';
import { ApiClientError } from '../../../api.js';
import { button, errorText, message } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { icon } from '../../../ui/icon.js';
import { TITLE_STAFF } from '../../../ui/look-frame.js';
import { ACTS } from '../../../ui/look-list.js';

export { errorText };

/** The server's error code; network failures and anything unexpected count as INTERNAL_ERROR (as api.ts sends them). xd */
export const errorCode = (error: unknown): ErrorCode => (error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR');

export const isOffNetwork = (error: unknown): boolean => errorCode(error) === 'OUTSIDE_HOSPITAL_NETWORK';

function networkBlock(onRetry: () => void): HTMLElement {
  return el('div', { class: 'mx-auto flex max-w-140 flex-col gap-4 py-6' }, [
    icon('lock', { size: 40, class: 'text-ink-soft' }),
    el('h1', { class: TITLE_STAFF, text: 'Disponible solo desde la red del hospital', attrs: { tabindex: '-1' } }),
    el('p', { class: 'text-lg', text: 'Su sesión se abrió en el hospital, pero el equipo ya no está conectado a su red. Por eso se bloqueó esta función.' }),
    el('p', { class: 'text-md text-ink-soft', text: 'Vuelva a conectarse a la red del hospital e intente de nuevo. No se perdió lo que ya estaba guardado.' }),
    el('div', { class: ACTS }, [button('Intentar de nuevo', onRetry)]),
  ]);
}

// Not centered: failView is also drawn inside the «Anteriores» tab. xd
function errorBlock(text: string, onRetry: () => void): HTMLElement {
  return el('div', { class: 'flex max-w-155 flex-col gap-3' }, [message('error', text), el('div', { class: ACTS }, [button('Intentar de nuevo', onRetry)])]);
}

/** The view of a failed load, ready to put in <main>. xd */
export function failView(error: unknown, onRetry: () => void): HTMLElement {
  return isOffNetwork(error) ? networkBlock(onRetry) : errorBlock(errorText(error), onRetry);
}

/** Replaces the page content with failView, announces it in the live region and moves the focus to its heading or alert. xd */
export function showFailure(main: HTMLElement, live: HTMLElement, error: unknown, onRetry: () => void): void {
  const view = failView(error, onRetry);
  main.replaceChildren(view);
  live.textContent = isOffNetwork(error) ? 'Disponible solo desde la red del hospital.' : errorText(error);
  view.querySelector<HTMLElement>('[tabindex="-1"]')?.focus();
}
