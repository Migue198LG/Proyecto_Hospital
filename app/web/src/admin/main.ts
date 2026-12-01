// Owner: team admin-caja (UI-A08). Other teams change this file only through a reviewed PR. xd
// Entry point: builds the page frame, loads the review and wires the retry. xd
import '../style.css';
import { api, ApiClientError } from '../api.js';
import { el } from '../ui/dom.js';
import { renderHeader } from '../ui/layout.js';
import { errorCode } from './errors.js';
import { setFailed, setLoading, setReady, state } from './state.js';
import { render } from './view.js';

const root = document.querySelector<HTMLElement>('#app');
if (!root) throw new Error('admin.html has no #app element');

const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
const main = el('main', { class: 'mx-auto max-w-6xl px-4 py-8' });
renderHeader(root);
root.append(live, main);

function announce(): void {
  live.textContent = state.status === 'ready' ? 'Revisión cargada.' : 'No se pudo cargar la revisión.';
}

function load(): void {
  setLoading();
  render(main, load);
  api
    .adminReview()
    .then(setReady)
    .catch((error: unknown) => {
      setFailed(errorCode(error), error instanceof ApiClientError ? error.message : 'Ocurrió un error inesperado.');
    })
    .finally(() => {
      announce();
      render(main, load);
    });
}

load();
