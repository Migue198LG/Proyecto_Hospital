// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The medication lines of the prescription: name and indication; buying them is optional for the patient (D-26; D-56). xd
import { el } from '../../../../ui/dom.js';
import type { Draft } from '../draft.js';
import { lineList } from './line-list.js';

export function medicationLines(draft: Draft, onEdit: () => void): HTMLElement {
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'h-med' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Medicamentos', attrs: { id: 'h-med' } }),
    el('p', { class: 'text-ink-soft', text: 'Comprarlos en la caja del hospital es opcional para el paciente.' }),
    lineList(draft, { key: 'medications', nameLabel: 'Medicamento', detailLabel: 'Indicación', addText: 'Agregar medicamento', nameMax: 200, detailMax: 300, onEdit }),
  ]);
}
