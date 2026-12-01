// Owner: team admin-caja (UI-K03). Other teams change this file only through a reviewed PR. xd
// Entry point: builds the page frame and draws the provisional sale screen. xd
import '../style.css';
import { el } from '../ui/dom.js';
import { renderHeader } from '../ui/layout.js';
import { render } from './view.js';

const root = document.querySelector<HTMLElement>('#app');
if (!root) throw new Error('caja.html has no #app element');

const main = el('main', { class: 'mx-auto max-w-6xl px-4 py-8' });
renderHeader(root);
root.append(main);
render(main);
