// Owner: team front-caja (UI-K03). Other teams change this file only through a reviewed PR.
// Prescription verification before a sale with a fraction IV medicine; an antibiotic adds only its register entry (D-49; D-119 point 3).
import { checkbox, field, radios } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { HINT } from '../../ui/look-form.js';
import { SECTION, SECTION_HELP } from '../../ui/look-list.js';
import { hasAntibiotic, needsPrescription, state, type Source } from '../state.js';

// Section title of 22 px; becomes SECTION_TITLE from ui/ when it exists xd
const SECTION_TITLE = 'text-2xl font-semibold';

export function verificationSection(onChange: () => void): HTMLElement | undefined {
  if (!needsPrescription()) return undefined;
  const e = state.errors;
  const sources: [Source, string][] = [['hospital', 'Receta del hospital'], ['external', 'Receta externa']];
  const parts: HTMLElement[] = [
    el('h2', { class: SECTION_TITLE, text: '4. Verificación de la receta' }),
    el('p', { class: SECTION_HELP, text: 'La venta incluye un medicamento que requiere receta. Verificación simulada en la versión académica.' }),
    radios<Source>({ name: 'source', legend: 'Origen de la receta', options: sources, selected: state.source, error: e.source,
      onSelect: (v) => { state.source = v; if (v === 'hospital' && !state.folio) state.folio = state.lookup?.folio ?? ''; onChange(); } }),
  ];
  if (state.source === 'hospital') {
    parts.push(
      el('p', { class: `${HINT} max-w-[70ch]`, text: 'La venta queda a nombre del paciente de la receta; si es menor, a nombre del menor.' }),
      el('div', { class: 'w-56' }, [field({ id: 'folio', label: 'Folio de la receta', value: state.folio, error: e.folio, onInput: (v) => { state.folio = v; } })]),
    );
  }
  parts.push(checkbox({ id: 'confirmed', label: 'Verifiqué la receta', checked: state.confirmed, error: e.confirmed, onChange: (v) => { state.confirmed = v; } }));
  if (hasAntibiotic()) {
    parts.push(checkbox({ id: 'antibiotic', label: 'Anoté la venta del antibiótico en el registro', checked: state.antibioticRecorded, error: e.antibiotic, onChange: (v) => { state.antibioticRecorded = v; } }));
  }
  return el('section', { class: SECTION }, parts);
}
