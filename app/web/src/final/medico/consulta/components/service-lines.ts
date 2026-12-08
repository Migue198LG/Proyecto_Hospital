// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The services the doctor indicates: plain text lines of the prescription, never an order (D-77). xd
import { el } from '../../../../ui/dom.js';
import type { Draft } from '../draft.js';
import { lineList } from './line-list.js';

export function serviceLines(draft: Draft, onEdit: () => void): HTMLElement {
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'h-svc' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Servicios indicados', attrs: { id: 'h-svc' } }),
    el('p', { class: 'text-ink-soft', text: 'Se escriben en la receta; el paciente los agenda aparte si quiere.' }),
    lineList(draft, { key: 'services', nameLabel: 'Servicio', detailLabel: 'Indicación', addText: 'Agregar servicio', nameMax: 200, detailMax: 300, onEdit }),
  ]);
}
