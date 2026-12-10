// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// Small pieces of «Mis datos»: a text-style button, a label and value row, a section, a notice and the source of a value. xd
import type { HealthReporter } from '../../../../shared/contract.js';
import { DD_BIG } from '../../paciente-comun/look.js';
import { noticeOk } from '../../paciente-comun/look-servicios.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { el } from '../../ui/dom.js';
import { formatDate } from '../../ui/format.js';
import { icon, type IconName } from '../../ui/icon.js';
import { ACTION_PRIMARY, LINK_ACTION } from '../../ui/look-form.js';
import { DL_ROW, DT, SECTION, SECTION_TITLE } from '../../ui/look-list.js';
import { notice as box } from '../../ui/notice.js';
import { state, type Notice, type WriteKey } from '../state.js';

export interface LinkOptions {
  /** Accessible name; it starts with the visible text. xd */
  label?: string;
  /** Stable id, so the focus can come back to this button after a redraw. xd */
  id?: string;
  expanded?: boolean;
  /** Goes to the end of its row (the «Editar» of a data row). xd */
  end?: boolean;
  /** The 16 px icon before the text. xd */
  icon?: IconName;
}

export function link(text: string, onClick: () => void, o: LinkOptions = {}): HTMLButtonElement {
  const look = [LINK_ACTION, o.end ? 'ml-auto' : '', o.icon ? 'gap-1.5' : ''].filter(Boolean).join(' ');
  const node = el('button', { class: look, attrs: { type: 'button' } }, o.icon ? [icon(o.icon, { size: 16 }), text] : [text]);
  if (o.label) node.setAttribute('aria-label', o.label);
  if (o.id) node.id = o.id;
  if (o.expanded !== undefined) node.setAttribute('aria-expanded', String(o.expanded));
  node.addEventListener('click', onClick);
  return node;
}

// While a write runs every submit is disabled, and the one that started it reads «Guardando…». xd
export function submit(text: string, key: WriteKey): HTMLButtonElement {
  const node = el('button', { class: ACTION_PRIMARY, text: state.busy === key ? 'Guardando…' : text, attrs: { type: 'submit' } });
  node.disabled = state.busy !== undefined;
  return node;
}

export function row(label: string, content: Node[]): HTMLElement {
  return el('div', { class: DL_ROW }, [
    el('dt', { class: DT, text: label }),
    el('dd', { class: DD_BIG }, content),
  ]);
}

export function section(id: string, title: string, parts: Node[]): HTMLElement {
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': id } }, [el('h2', { class: SECTION_TITLE, text: title, attrs: { id } }), ...parts]);
}

// The frame's live region already announces the result, so the notice itself is not a live region. xd
export function notice(n: Notice | undefined, id: string): Node[] {
  if (!n) return [];
  const attrs = { id, tabindex: '-1' };
  return [n.ok ? noticeOk(n.text, attrs) : box('error', [n.text], { attrs })];
}

const WHO: Record<HealthReporter, string> = {
  patient: 'Reportado por el paciente',
  guardian: 'Reportado por su tutor',
  doctor: 'Registrado por el médico en consulta',
};

export const sourceText = (by: HealthReporter, at: string): string => `${WHO[by]} el ${lowerFirst(formatDate(at))}`;
