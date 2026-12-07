// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// The doctor's blocks in force and the ones already scheduled to start later.
import type { ScheduleBlockItem } from '../../../../shared/contract.js';
import { message } from '../../recepcion-comun/controls.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate } from '../../ui/format.js';

const SHIFT = { morning: 'Matutino', afternoon: 'Vespertino' };

function validity(b: ScheduleBlockItem): string {
  const from = `desde ${formatBirthDate(b.validFrom)}`;
  return b.validTo ? `${from} hasta ${formatBirthDate(b.validTo)}` : from;
}

export function currentBlocks(blocks: ScheduleBlockItem[]): HTMLElement {
  if (!blocks.length) return message('empty', 'Este médico aún no tiene horario.');
  return el('ul', { class: 'max-w-3xl' }, blocks.map((b) => el('li', { class: 'flex flex-wrap justify-between gap-2 border-b border-line-soft py-2' }, [
    el('span', { class: 'font-medium', text: `${b.weekdayName}, ${b.startTime} a ${b.endTime} · ${SHIFT[b.shift]} · Consultorio ${b.roomCode}` }),
    el('span', { class: 'text-sm text-ink-soft', text: `${b.isFuture ? 'Programado' : 'Vigente'} ${validity(b)}` }),
  ])));
}
