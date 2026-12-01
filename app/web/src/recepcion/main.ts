// Owner: team front-staff (Recepción). Other teams change this file only through a reviewed PR. xd
// Entry: reception follow-up with real data plus a labelled provisional section. xd
import '../style.css';
import { api } from '../api.js';
import { el } from '../ui/dom.js';
import { renderPage } from '../ui/layout.js';
import { createProvisional } from './components/provisional.js';
import { toViewError } from './errors.js';
import { setFailed, setLoading, setReady } from './state.js';
import { render } from './view.js';

const main = renderPage('Seguimiento de recepción', 'Citas que requieren atención de recepción. Solo desde la red del hospital.');
const live = el('p', { class: 'sr-only', attrs: { 'aria-live': 'polite' } });
const result = el('div');
main.append(live, result, createProvisional());

async function load(): Promise<void> {
  setLoading();
  render(result, live, () => void load());
  try {
    setReady(await api.receptionFollowUp());
  } catch (error) {
    setFailed(toViewError(error));
  }
  render(result, live, () => void load());
}

void load();
