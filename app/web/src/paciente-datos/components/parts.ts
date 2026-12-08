// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Small pieces of «Mis datos»: a text-style button, a label and value row, a section, a notice and the source of a value. xd
import type { HealthReporter } from '../../../../shared/contract.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { el } from '../../ui/dom.js';
import { formatDate } from '../../ui/format.js';
import { state, type Notice, type WriteKey } from '../state.js';

export interface LinkOptions {
  /** Accessible name; it starts with the visible text. xd */
  label?: string;
  /** Stable id, so the focus can come back to this button after a redraw. xd */
  id?: string;
  expanded?: boolean;
}

export function link(text: string, onClick: () => void, o: LinkOptions = {}): HTMLButtonElement {
  const node = el('button', { class: 'min-h-11 font-medium text-mint underline underline-offset-4', text, attrs: { type: 'button' } });
  if (o.label) node.setAttribute('aria-label', o.label);
  if (o.id) node.id = o.id;
  if (o.expanded !== undefined) node.setAttribute('aria-expanded', String(o.expanded));
  node.addEventListener('click', onClick);
  return node;
}

// While a write runs every submit is disabled, and the one that started it reads «Guardando…». xd
export function submit(text: string, key: WriteKey): HTMLButtonElement {
  const node = el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60', text: state.busy === key ? 'Guardando…' : text, attrs: { type: 'submit' } });
  node.disabled = state.busy !== undefined;
  return node;
}

export function row(label: string, content: Node[]): HTMLElement {
  return el('div', { class: 'flex flex-col gap-1 border-b border-line-soft py-3' }, [
    el('dt', { class: 'text-ink-soft', text: label }),
    el('dd', { class: 'flex flex-wrap items-center gap-x-4 gap-y-1' }, content),
  ]);
}

export function section(id: string, title: string, parts: Node[]): HTMLElement {
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': id } }, [el('h2', { class: 'text-xl font-semibold', text: title, attrs: { id } }), ...parts]);
}

// The frame's live region already announces the result, so the notice itself is not a live region. xd
export function notice(n: Notice | undefined, id: string): Node[] {
  if (!n) return [];
  return [el('p', { class: n.ok ? 'rounded-md bg-mint-bg px-4 py-3' : 'rounded-md border border-error px-4 py-3 text-error', text: n.text, attrs: { id, tabindex: '-1' } })];
}

const WHO: Record<HealthReporter, string> = {
  patient: 'Reportado por el paciente',
  guardian: 'Reportado por su tutor',
  doctor: 'Registrado por el médico en consulta',
};

export const sourceText = (by: HealthReporter, at: string): string => `${WHO[by]} el ${lowerFirst(formatDate(at))}`;
