// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Height and weight: the current value with its source, the edit in place and the earlier values (D-61; D-66). xd
import type { HealthMeasurement } from '../../../../shared/contract.js';
import { field } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { EARLIER_ROW, INLINE_FORM } from '../../paciente-comun/look-servicios.js';
import { ROW, ROW_END, ROW_NAME } from '../../ui/look-list.js';
import { state, type Kind } from '../state.js';
import { link, sourceText, submit } from './parts.js';

export interface MeasureActions {
  onEdit: (kind: Kind) => void;
  onCancel: () => void;
  onInput: (value: string) => void;
  onSave: () => void;
  onToggle: (kind: Kind) => void;
}

// min and max are the range the server accepts (20 to 260 cm, 0.5 to 500 kg). xd
const TEXT: Record<Kind, { label: string; input: string; example: string; unit: string; min: number; max: number }> = {
  height: { label: 'Estatura', input: 'Estatura en centímetros', example: '163', unit: 'cm', min: 20, max: 260 },
  weight: { label: 'Peso', input: 'Peso en kilogramos', example: '64.5', unit: 'kg', min: 0.5, max: 500 },
};

export const valueOf = (m: HealthMeasurement, kind: Kind): number | null => (kind === 'height' ? m.heightCm : m.weightKg);
export const inRange = (v: number, kind: Kind): boolean => v >= TEXT[kind].min && v <= TEXT[kind].max;

// Height keeps one decimal and weight two; a whole weight reads 64.0 kg. xd
export function show(v: number, kind: Kind): string {
  const text = kind === 'weight' && Number.isInteger(v * 10) ? v.toFixed(1) : String(v);
  return `${text} ${TEXT[kind].unit}`;
}

export function invalidMessage(kind: Kind): string {
  const t = TEXT[kind];
  return `Escriba ${kind === 'height' ? 'la estatura en centímetros' : 'el peso en kilogramos'}, con números, entre ${t.min} y ${t.max}. Por ejemplo: ${t.example}.`;
}

function editor(kind: Kind, a: MeasureActions): HTMLElement {
  const m = state.health.measure;
  const form = el('form', { class: `col-span-full ${INLINE_FORM}`, attrs: { novalidate: '' } }, [
    el('div', { class: 'min-w-55 flex-1' }, [field({ id: `measure-${kind}`, label: TEXT[kind].input, value: m?.draft ?? '', inputmode: 'decimal', placeholder: TEXT[kind].example, error: m?.error || undefined, onInput: a.onInput })]),
    submit('Guardar', 'measure'), link('Cancelar', a.onCancel),
  ]);
  form.addEventListener('submit', (e) => { e.preventDefault(); a.onSave(); });
  return form;
}

export function measureRow(kind: Kind, a: MeasureActions): HTMLElement {
  const list = (state.profile?.measurements ?? []).filter((m) => valueOf(m, kind) !== null);
  const [current, ...earlier] = list;
  const value = current ? valueOf(current, kind) : null;
  const open = state.health.open[kind];
  const label = TEXT[kind].label.toLowerCase();
  const parts: Node[] = [
    el('span', { class: 'min-w-0' }, [
      el('span', { class: ROW_NAME, text: `${TEXT[kind].label}: ${value === null ? 'Sin registrar' : show(value, kind)}` }),
      el('span', { class: 'block text-sm text-ink-soft', text: current ? sourceText(current.reportedBy, current.recordedAt) : 'Todavía no hay un valor registrado.' }),
    ]),
    el('div', { class: ROW_END }, [
      link('Editar', () => a.onEdit(kind), { label: `Editar ${label}`, id: `edit-${kind}`, icon: 'edit' }),
      link(open ? 'Ocultar anteriores' : 'Ver anteriores', () => a.onToggle(kind), { label: `${open ? 'Ocultar' : 'Ver'} anteriores de ${label}`, id: `toggle-${kind}`, expanded: open }),
    ]),
  ];
  if (state.health.measure?.kind === kind) parts.push(editor(kind, a));
  if (open) {
    parts.push(el('ul', { class: 'col-span-full mt-1 flex flex-col', attrs: { 'aria-label': `Valores anteriores de ${label}` } }, earlier.length
      ? earlier.map((m) => el('li', { class: EARLIER_ROW, text: `${show(valueOf(m, kind) ?? 0, kind)}. ${sourceText(m.reportedBy, m.recordedAt)}.` }))
      : [el('li', { class: `${EARLIER_ROW} text-ink-soft`, text: 'Sin valores anteriores' })]));
  }
  return el('div', { class: ROW }, parts);
}
