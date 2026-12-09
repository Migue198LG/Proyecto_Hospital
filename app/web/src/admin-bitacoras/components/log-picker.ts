// Owner: team front-admin (UI-A06). Other teams change this file only through a reviewed PR.
// The log selector drawn as the canvas segmented control (.seg-group); still native radios in a fieldset, since ui/choices.ts has no segmented layout xd
import { el } from '../../ui/dom.js';
import { LEGEND } from '../../ui/look-form.js';
import type { LogKind } from '../state.js';

// The canvas .seg-group look, missing in ui/ xd
const SEG_GROUP = 'flex flex-wrap gap-1.5';
// The canvas .seg look (mint marks the selection, the ring is drawn on the label), missing in ui/ xd
const SEG = 'inline-flex min-h-11 cursor-pointer items-center rounded-md border border-line bg-paper px-4.5 text-base font-medium text-ink ' +
  'hover:bg-hover has-checked:border-2 has-checked:border-mint has-checked:bg-mint-bg has-checked:px-4.25 has-checked:font-semibold ' +
  'has-focus-visible:outline-3 has-focus-visible:outline-offset-2 has-focus-visible:outline-ink';

// The name of each log, shared by its segment and the results title (view.ts) xd
export const LOG_NAMES: Record<LogKind, string> = {
  status: 'Estatus de citas', history: 'Historial de citas médico–paciente', catalog: 'Cambios del catálogo de servicios',
};

export function logPicker(selected: LogKind, onSelect: (k: LogKind) => void): HTMLElement {
  const kinds = Object.entries(LOG_NAMES) as [LogKind, string][];
  const labels = kinds.map(([value, label]) => {
    const input = el('input', { class: 'sr-only', attrs: { type: 'radio', name: 'kind', value } });
    input.checked = value === selected;
    input.addEventListener('change', () => onSelect(value));
    return el('label', { class: SEG }, [input, el('span', { text: label, attrs: { id: `bitacora-${value}` } })]);
  });
  return el('fieldset', { class: 'flex min-w-0 flex-col' }, [el('legend', { class: LEGEND, text: 'Bitácora' }), el('div', { class: SEG_GROUP }, labels)]);
}
