// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// One measurement (height or weight): current value, who reported it, the form to report a new one and the previous values. xd
import type { HealthMeasurement } from '../../../../shared/contract.js';
import { button, field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { history, state, valueOf, type Measure } from '../state.js';
import { EXAMPLE, FORM_LABEL, LABEL, showMeasure, sourceText } from '../texts.js';
import { textButton } from './parts.js';

export interface MeasureActions {
  onEdit: (k: Measure) => void;
  onDraft: (value: string) => void;
  onSave: (k: Measure) => void;
  onCancel: () => void;
  onToggle: (k: Measure) => void;
}

function form(k: Measure, a: MeasureActions): HTMLElement | undefined {
  const e = state.editing;
  if (!e || e.kind !== k) return undefined;
  const save = button(state.busy ? 'Guardando…' : 'Guardar', () => a.onSave(k));
  save.id = `save-${k}`;
  save.disabled = state.busy;
  const cancel = button('Cancelar', a.onCancel, false);
  cancel.disabled = state.busy;
  const input = field({ id: `edit-${k}`, label: FORM_LABEL[k], value: e.draft, error: e.error, placeholder: EXAMPLE[k], inputmode: 'decimal', onInput: a.onDraft });
  return el('div', { class: 'flex flex-wrap items-end gap-3 py-2' }, [el('div', { class: 'min-w-48 flex-1' }, [input]), save, cancel]);
}

function previousList(k: Measure, previous: HealthMeasurement[]): HTMLElement {
  const rows = previous.map((m) => el('li', { class: 'border-b border-line-soft py-2' }, [
    el('span', { class: 'font-medium', text: showMeasure(k, valueOf(m, k) ?? 0) }),
    el('span', { class: 'block text-sm text-ink-soft', text: sourceText(m.reportedBy, m.recordedAt) }),
  ]));
  return el('ul', { attrs: { 'aria-label': `Valores anteriores de ${LABEL[k].toLowerCase()}` } },
    rows.length ? rows : [el('li', { class: 'py-2 text-ink-soft', text: 'Sin valores anteriores.' })]);
}

export function measure(k: Measure, canEdit: boolean, a: MeasureActions): HTMLElement {
  const { current, previous } = history(k);
  const now = current ? valueOf(current, k) : null;
  const open = state.open[k];
  const actions: Node[] = [];
  if (canEdit && state.editing?.kind !== k) {
    actions.push(textButton('Editar', `open-${k}`, () => a.onEdit(k), { 'aria-label': `Editar ${LABEL[k].toLowerCase()}` }));
  }
  actions.push(textButton(open ? 'Ocultar anteriores' : 'Ver anteriores', `toggle-${k}`, () => a.onToggle(k),
    { 'aria-expanded': String(open), 'aria-label': `${open ? 'Ocultar' : 'Ver'} valores anteriores de ${LABEL[k].toLowerCase()}` }));
  const parts: Node[] = [
    el('div', { class: 'flex flex-wrap items-center justify-between gap-x-4 border-b border-line-soft py-1' }, [
      el('div', {}, [
        el('p', { class: 'font-medium', text: `${LABEL[k]}: ${current && now !== null ? showMeasure(k, now) : 'Sin registrar'}` }),
        el('p', { class: 'text-sm text-ink-soft', text: current ? sourceText(current.reportedBy, current.recordedAt) : 'Todavía no hay un valor registrado.' }),
      ]),
      el('div', { class: 'flex flex-wrap gap-x-4' }, actions),
    ]),
  ];
  const f = form(k, a);
  if (f) parts.push(f);
  if (open) parts.push(previousList(k, previous));
  return el('div', {}, parts);
}
