// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// An editable list of two-part lines (name and indication) with «Agregar» and «Quitar»; medications and services use it. xd
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import type { Draft, Line, LineKey } from '../draft.js';

const MAX_LINES = 30;
const BOX = 'min-h-11 w-full rounded-md border border-line px-3 py-2';

export interface LineListProps {
  key: LineKey;
  /** Label of the first box, for example «Medicamento»; the row number is added. xd */
  nameLabel: string;
  detailLabel: string;
  addText: string;
  nameMax: number;
  detailMax: number;
  onEdit: () => void;
}

function box(id: string, label: string, value: string, max: number, onInput: (v: string) => void): HTMLElement {
  const input = el('input', { class: BOX, attrs: { id, type: 'text', maxlength: String(max), autocomplete: 'off' } });
  input.value = value;
  input.addEventListener('input', () => onInput(input.value));
  return el('div', { class: 'flex flex-col gap-1' }, [el('label', { class: 'font-medium', text: label, attrs: { for: id } }), input]);
}

/** The list redraws only itself when a line is added or removed, so the rest of the form keeps its focus and scroll. xd */
export function lineList(draft: Draft, p: LineListProps): HTMLElement {
  const lines: Line[] = draft[p.key];
  const addId = `${p.key}-add`;
  const root = el('div', { class: 'flex flex-col gap-4', attrs: { tabindex: '-1' } });

  const row = (line: Line, i: number): HTMLElement => {
    const remove = button(`Quitar ${p.nameLabel.toLowerCase()} ${i + 1}`, () => {
      lines.splice(i, 1);
      p.onEdit();
      draw();
      (document.getElementById(addId) ?? root).focus();
    }, false);
    return el('div', { class: 'flex flex-col gap-3 border-b border-line-soft pb-4 sm:flex-row sm:items-end' }, [
      el('div', { class: 'flex-1' }, [box(`${p.key}-${i}-name`, `${p.nameLabel} ${i + 1}`, line.name, p.nameMax, (v) => { line.name = v; p.onEdit(); })]),
      el('div', { class: 'flex-1' }, [box(`${p.key}-${i}-detail`, p.detailLabel, line.detail, p.detailMax, (v) => { line.detail = v; p.onEdit(); })]),
      remove,
    ]);
  };

  function draw(): void {
    const parts: Node[] = lines.map(row);
    if (lines.length < MAX_LINES) {
      // An empty line is not sent, so adding one needs no save; the boxes appear and the first one takes the focus. xd
      const add = button(p.addText, () => {
        lines.push({ name: '', detail: '' });
        draw();
        document.getElementById(`${p.key}-${lines.length - 1}-name`)?.focus();
      }, false);
      add.id = addId;
      parts.push(el('div', {}, [add]));
    }
    root.replaceChildren(...parts);
  }
  draw();
  return root;
}
