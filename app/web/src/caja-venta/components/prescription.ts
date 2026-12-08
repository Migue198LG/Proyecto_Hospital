// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Optional lookup of an issued hospital prescription: only its folio and medication names, never clinical content (RN-31).
import { field, message } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { state } from '../state.js';

export function prescriptionLookup(onLookup: () => void): HTMLElement {
  const form = el('form', { class: 'flex flex-wrap items-end gap-3', attrs: { novalidate: '' } }, [
    el('div', { class: 'w-56' }, [field({ id: 'rx', label: 'Folio de la receta del hospital', value: state.lookupFolio, onInput: (v) => { state.lookupFolio = v; } })]),
    el('button', { class: 'min-h-11 rounded-md border border-line px-4 py-2 font-medium', text: 'Consultar receta', attrs: { type: 'submit' } }),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); onLookup(); });
  const parts: HTMLElement[] = [form];
  if (state.lookupStatus === 'loading') parts.push(message('loading', 'Consultando…'));
  if (state.lookupStatus === 'failed') parts.push(message('error', state.lookupError));
  if (state.lookupStatus === 'ready' && state.lookup) {
    parts.push(el('div', {}, [
      el('p', { class: 'font-medium', text: `Medicamentos de la receta ${state.lookup.folio}` }),
      state.lookup.medications.length
        ? el('ul', { class: 'list-disc pl-6' }, state.lookup.medications.map((m) => el('li', { text: m.name })))
        : message('empty', 'La receta no indica medicamentos.'),
      el('p', { class: 'text-sm text-ink-soft', text: 'Comprarlos es opcional; agréguelos abajo si la persona los quiere.' }),
    ]));
  }
  return el('div', { class: 'flex flex-col gap-2' }, parts);
}
