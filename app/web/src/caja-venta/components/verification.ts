// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Prescription verification before a sale with a medicine of fractions I–IV; an antibiotic adds its simulated flags (D-49; P-08 open).
import { checkbox, field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { hasAntibiotic, needsPrescription, state, type DocumentAction, type Source } from '../state.js';

export function verificationSection(onChange: () => void): HTMLElement | undefined {
  if (!needsPrescription()) return undefined;
  const e = state.errors;
  const sources: [Source, string][] = [['hospital', 'Receta del hospital'], ['external', 'Receta externa']];
  const parts: HTMLElement[] = [
    el('h2', { class: 'text-xl font-semibold', text: '4. Verificación de la receta' }),
    el('p', { class: 'text-sm text-ink-soft', text: 'La venta incluye un medicamento que requiere receta. Verificación simulada en la versión académica.' }),
    radios<Source>({ name: 'source', legend: 'Origen de la receta', options: sources, selected: state.source, error: e.source,
      onSelect: (v) => { state.source = v; if (v === 'hospital' && !state.folio) state.folio = state.lookup?.folio ?? ''; onChange(); } }),
  ];
  if (state.source === 'hospital') {
    parts.push(el('div', { class: 'w-56' }, [field({ id: 'folio', label: 'Folio de la receta', value: state.folio, error: e.folio, onInput: (v) => { state.folio = v; } })]));
  }
  parts.push(checkbox({ id: 'confirmed', label: 'Verifiqué la receta', checked: state.confirmed, error: e.confirmed, onChange: (v) => { state.confirmed = v; } }));
  if (hasAntibiotic()) {
    const actions: [DocumentAction, string][] = [['stamped_returned', 'Se sella y se devuelve'], ['retained', 'Se retiene']];
    parts.push(
      checkbox({ id: 'antibiotic', label: 'Anoté la venta del antibiótico en el registro', checked: state.antibioticRecorded, error: e.antibiotic, onChange: (v) => { state.antibioticRecorded = v; } }),
      checkbox({ id: 'validity', label: 'Confirmé la vigencia y el saldo de la receta', checked: state.validity, error: e.validity, onChange: (v) => { state.validity = v; } }),
      radios<DocumentAction>({ name: 'document', legend: '¿Qué pasa con la receta?', options: actions, selected: state.documentAction, error: e.document,
        onSelect: (v) => { state.documentAction = v; onChange(); } }),
    );
  }
  return el('section', { class: 'flex max-w-xl flex-col gap-3' }, parts);
}
