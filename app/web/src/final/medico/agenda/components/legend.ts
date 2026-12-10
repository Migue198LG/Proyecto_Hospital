// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// Legend of the states an agenda row can show, in the canvas groups, drawn with the rows' status chips and what each asks of the doctor. xd
import { el } from '../../../../ui/dom.js';
import { SECTION, SECTION_TITLE, statusChip } from '../../../../ui/look-list.js';
import { NEXT_TAG } from '../../comun/filas.js';
import { STATE_INFO, type StateKey, type StatusText } from '../../comun/estado.js';

type Entry = StatusText & { meaning: string };

const of = (key: StateKey): Entry => STATE_INFO[key];
// The canvas «Siguiente» entry: the tag of Hoy and the week, not a state of STATE_INFO. xd
const NEXT: Entry = { text: 'Siguiente', tone: 'normal', meaning: 'La próxima consulta lista para iniciar. En Consultas aparece marcada igual.' };

const GROUPS: [string, Entry[]][] = [
  ['Llegada', [of('paid'), of('arrived'), NEXT]],
  ['Cita', [of('pending_payment')]],
  ['Consulta (estado de la consulta, no de la cita)', [of('in_progress'), of('to_close'), of('expired')]],
];

const group = ([title, entries]: [string, Entry[]]): HTMLElement =>
  el('div', { class: 'flex flex-col gap-2.5' }, [
    el('h3', { class: 'text-lg font-semibold', text: title }),
    el('dl', { class: 'grid gap-2.5' }, entries.map((info) =>
      el('div', { class: 'flex flex-wrap items-center gap-x-3.5 gap-y-1.5' }, [
        el('dt', {}, [info === NEXT ? el('span', { class: NEXT_TAG, text: info.text }) : statusChip(info.text, info.tone)]),
        el('dd', { class: 'text-base text-ink-soft', text: info.meaning }),
      ]))),
  ]);

export function renderLegend(): HTMLElement {
  return el('section', { class: SECTION, attrs: { 'aria-labelledby': 'agenda-leyenda' } }, [
    el('h2', { class: SECTION_TITLE, text: 'Qué significa cada estado', attrs: { id: 'agenda-leyenda' } }),
    ...GROUPS.map(group),
    el('p', { class: 'text-base text-ink-soft', text: 'Las consultas atendidas, las que quedaron incompletas y las de «No acudió» ya no salen en la agenda; están en Consultas.' }),
  ]);
}
