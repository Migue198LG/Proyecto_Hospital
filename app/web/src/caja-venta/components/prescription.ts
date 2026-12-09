// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Optional lookup of an issued hospital prescription: only its folio and medication names, never clinical content (RN-31).
import { field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { ACTION_QUIET, HINT } from '../../ui/look-form.js';
import { EMPTY, EMPTY_LINE, FILTER_FIELD, FILTERS } from '../../ui/look-list.js';
import { state } from '../state.js';

export function prescriptionLookup(onLookup: () => void): HTMLElement {
  const form = el('form', { class: FILTERS, attrs: { novalidate: '' } }, [
    el('div', { class: FILTER_FIELD }, [field({ id: 'rx', label: 'Folio de la receta del hospital', value: state.lookupFolio, onInput: (v) => { state.lookupFolio = v; } })]),
    el('button', { class: ACTION_QUIET, text: 'Consultar receta', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); onLookup(); });
  const parts: HTMLElement[] = [form];
  if (state.lookupStatus === 'loading') parts.push(message('loading', 'Consultando…'));
  if (state.lookupStatus === 'failed') parts.push(message('error', state.lookupError));
  if (state.lookupStatus === 'ready' && state.lookup) {
    parts.push(el('div', { class: 'flex flex-col gap-3.5' }, [
      el('p', { class: 'font-medium', text: `Medicamentos de la receta ${state.lookup.folio}` }),
      state.lookup.medications.length
        ? el('ul', { class: 'border-t border-line-soft' }, state.lookup.medications.map((m) => el('li', { class: 'border-b border-line-soft py-2.5 text-lg font-medium', text: m.name })))
        : el('div', { class: EMPTY }, [el('p', { class: EMPTY_LINE, text: 'La receta no indica medicamentos.' })]), // Empty line; becomes emptyLine() from ui/ when it exists xd
      el('p', { class: HINT, text: 'Comprarlos es opcional; agréguelos abajo si la persona los quiere.' }),
    ]));
  }
  return el('div', { class: 'flex flex-col gap-3.5' }, parts);
}
