// Owner: team front-recepcion (UI-R04). Other teams change this file only through a reviewed PR.
// The doctor's blocks in force and the ones already scheduled to start later.
import type { ScheduleBlockItem } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate, formatTime } from '../../ui/format.js';
import { emptyLine } from '../../ui/list-row.js';
import { ROW_TH, T_MAIN, T_SUB, TABLE_PLAIN, TABLE_SCROLL, TD, TH, TR } from '../../ui/look-table.js';

const SHIFT = { morning: 'Matutino', afternoon: 'Vespertino' };

// '14:00' (hospital wall time) -> '2:00 p. m.'; the hospital zone is UTC-6 all year, as in formatDay. xd
const clock = (hhmm: string): string => formatTime(`2026-01-01T${hhmm.slice(0, 5)}:00-06:00`);

function validity(b: ScheduleBlockItem): string {
  const from = `desde ${formatBirthDate(b.validFrom)}`;
  return b.validTo ? `${from} hasta ${formatBirthDate(b.validTo)}` : from;
}

export function currentBlocks(blocks: ScheduleBlockItem[]): HTMLElement {
  if (!blocks.length) return emptyLine('Este médico aún no tiene horario.');
  const head = el('tr', {}, ['Día', 'Turno', 'Consultorio'].map((h) => el('th', { class: TH, text: h, attrs: { scope: 'col' } })));
  const rows = blocks.map((b) => el('tr', { class: TR }, [
    el('th', { class: ROW_TH, attrs: { scope: 'row' } }, [el('span', { class: T_MAIN, text: b.weekdayName }), el('span', { class: T_SUB, text: `${b.isFuture ? 'Programado' : 'Vigente'} ${validity(b)}` })]),
    el('td', { class: TD }, [el('span', { class: T_MAIN, text: SHIFT[b.shift] }), el('span', { class: T_SUB, text: `${clock(b.startTime)} a ${clock(b.endTime)}` })]),
    el('td', { class: TD, text: b.roomCode }),
  ]));
  const table = el('table', { class: TABLE_PLAIN }, [el('thead', {}, [head]), el('tbody', {}, rows)]);
  return el('div', { class: `${TABLE_SCROLL} max-w-205`, attrs: { role: 'region', tabindex: '0', 'aria-labelledby': 'horario-actual' } }, [table]);
}
