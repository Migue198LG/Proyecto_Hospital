// Owner: team front-paciente (UI-P01–UI-P16). Other teams change this file only through a reviewed PR.
// A radio card: a native radio with a name, meta lines and an optional amount at the end, inside a <label>.
import { el } from '../ui/dom.js';
import { icon } from '../ui/icon.js';
import {
  FIELD_ERROR, HOUR_NAME, OPT_END, OPT_META, OPT_NAME, QUESTION, QUESTION_N, RADIO_ROW, RADIO_ROW_END, RADIO_TILE, ROW_INPUT,
  TILE_BODY, TILE_INPUT, TILE_META, TILE_NAME,
} from '../ui/look-form.js';

/** 'row' is an option row of a list, 'tile' a bordered choice in a grid, 'hour' a tile whose title is a time. xd */
export type CardVariant = 'tile' | 'row' | 'hour';

export interface CardProps {
  name: string;
  value: string;
  title: string;
  meta?: string[];
  end?: string;
  /** A tile's own row under a thin line: a grey label and its value (the next free date of a doctor). xd */
  line?: [string, string];
  /** Mark shown on the tile once it is chosen («Su elección»), with a check. xd */
  chosenMark?: string;
  checked: boolean;
  disabled?: boolean;
  invalid?: string;
  variant?: CardVariant;
  onSelect: (value: string) => void;
}

// A row keeps the end in its own column; a tile puts it under the title. xd
function rowBody(p: CardProps): Node[] {
  const parts: Node[] = [el('span', { class: 'min-w-0' }, [
    el('span', { class: OPT_NAME, text: p.title }),
    ...(p.meta ?? []).map((m) => el('span', { class: OPT_META, text: m })),
  ])];
  if (p.end) parts.push(el('span', { class: OPT_END, text: p.end }));
  return parts;
}

function tileBody(p: CardProps, hour: boolean): Node[] {
  const parts: Node[] = [
    el('span', { class: hour ? HOUR_NAME : TILE_NAME, text: p.title }),
    ...(p.meta ?? []).map((m) => el('span', { class: TILE_META, text: m })),
  ];
  if (p.line) {
    parts.push(el('span', { class: 'mt-2 flex flex-col border-t border-line-soft pt-2.5 text-base' }, [
      el('span', { class: 'text-ink-soft', text: p.line[0] }), el('span', { class: 'font-medium', text: p.line[1] }),
    ]));
  }
  if (p.chosenMark && p.checked) {
    parts.push(el('span', { class: 'mt-2 inline-flex items-center gap-1.5 text-base font-semibold text-mint', attrs: { 'aria-hidden': 'true' } }, [icon('check', { size: 16 }), p.chosenMark]));
  }
  if (p.end) parts.push(el('span', { class: 'text-md font-medium', text: p.end }));
  return [el('span', { class: TILE_BODY }, parts)];
}

export function radioCard(p: CardProps): HTMLElement {
  const id = `${p.name}-${p.value}`;
  const variant = p.variant ?? 'tile';
  const row = variant === 'row';
  const input = el('input', { class: row ? ROW_INPUT : TILE_INPUT, attrs: { type: 'radio', name: p.name, value: p.value, id } });
  input.checked = p.checked;
  input.disabled = p.disabled ?? false;
  if (p.invalid) {
    input.setAttribute('aria-invalid', 'true');
    input.setAttribute('aria-describedby', p.invalid);
  }
  input.addEventListener('change', () => p.onSelect(p.value));
  const cls = row ? (p.end ? RADIO_ROW_END : RADIO_ROW) : RADIO_TILE;
  return el('label', { class: cls, attrs: { for: id } }, [input, ...(row ? rowBody(p) : tileBody(p, variant === 'hour'))]);
}

/** How a group lays out its cards: one column of rows, two columns of rows, or a grid of two or three tiles. xd */
export type CardLayout = 'rows' | 'rows2' | 'tiles2' | 'tiles3';

// Columns follow the width of the group (container queries), not the window. xd
const LAYOUT: Record<CardLayout, string> = {
  rows: 'grid grid-cols-1',
  rows2: 'grid grid-cols-1 gap-x-8 @min-[561px]:grid-cols-2',
  tiles2: 'grid grid-cols-1 gap-3 @min-[441px]:grid-cols-2',
  tiles3: 'grid grid-cols-1 gap-3 @min-[441px]:grid-cols-2 @min-[721px]:grid-cols-3',
};

/** A group of cards with its legend and error. xd */
export function cardGroup(legend: string, cards: HTMLElement[], layout: CardLayout, error?: { id: string; text: string }): HTMLElement {
  const parts: Node[] = [el('legend', { class: 'sr-only', text: legend })];
  if (error) parts.push(el('p', { class: FIELD_ERROR, attrs: { id: error.id } }, [icon('alert', { size: 16 }), el('span', { text: error.text })]));
  parts.push(el('div', { class: LAYOUT[layout] }, cards));
  return el('fieldset', { class: '@container min-w-0' }, parts);
}

/** Numbered question heading of a flow: a plain number (hidden from screen readers, which hear «Pregunta n:»). xd */
export function question(n: number, title: string, id: string): HTMLElement {
  return el('h2', { class: QUESTION, attrs: { id } }, [
    el('span', { class: QUESTION_N, text: String(n), attrs: { 'aria-hidden': 'true' } }),
    el('span', { class: 'sr-only', text: `Pregunta ${n}: ` }),
    el('span', { text: title }),
  ]);
}
