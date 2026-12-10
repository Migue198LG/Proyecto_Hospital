// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// The week of Agenda as the canvas draws it: five weekday columns and two narrower weekend ones, stacked under 901 px; an empty day says «Sin pendientes.». xd
import { el } from '../../../../ui/dom.js';
import { emptyLine } from '../../../../ui/list-row.js';
import type { Appt } from '../../comun/citas.js';
import { apptStatus } from '../../comun/estado.js';
import { apptTags, apptActions, closeBy, NEXT_BAND } from '../../comun/filas.js';
import { dayRange, keyDate, timeRange, todayKey } from '../../comun/fechas.js';
import { statusLabel } from '../../comun/piezas.js';
import { nextToStart, toClose } from '../../comun/reglas.js';
import { goTo } from './appointments.js';

// The weekend columns never get narrower than their longest word, so a status chip stays inside its column. xd
const GRID =
  'grid grid-cols-1 gap-5 @min-[901px]:grid-cols-[repeat(5,minmax(0,1fr))_repeat(2,minmax(min-content,0.6fr))] @min-[901px]:gap-x-3 @min-[901px]:gap-y-0';
const HEAD = 'border-b-2 border-ink py-2 text-base font-semibold';
const HEAD_TODAY = 'border-b-3 border-mint py-2 text-base font-semibold';
const HEAD_QUIET = 'border-b-2 border-line-soft py-2 text-base font-semibold text-ink-soft';
const BLOCK = 'flex flex-col gap-0.75 border-b border-line-soft py-2.5 text-base';
const SOFT = 'text-sm text-ink-soft';

// A long chip or link must wrap inside a narrow column instead of spilling into the next one. xd
function wrap(node: HTMLElement): HTMLElement {
  node.classList.replace('whitespace-nowrap', 'whitespace-normal');
  node.classList.add('max-w-full');
  return node;
}

function block(a: Appt, next: boolean): HTMLElement {
  const tags = apptTags(a, next);
  return el('li', { class: next ? `${BLOCK} ${NEXT_BAND}` : BLOCK }, [
    el('span', { class: SOFT, text: timeRange(a.start, a.end) }),
    el('span', { class: 'font-medium [overflow-wrap:anywhere]', text: a.patient }),
    el('span', { class: SOFT, text: `Folio ${a.folio}` }),
    ...(a.room ? [el('span', { class: SOFT, text: a.room })] : []),
    ...(tags ? [tags] : []),
    wrap(statusLabel(apptStatus(a))),
    ...(toClose(a) ? [el('span', { class: 'text-sm text-amber', text: closeBy(a) })] : []),
    ...apptActions(a, { goTo: goTo(a) }).map(wrap),
  ]);
}

function day(key: string, rows: Appt[], next: Appt | undefined, weekend: boolean): HTMLElement {
  const today = key === todayKey();
  const look = today ? HEAD_TODAY : weekend && rows.length === 0 ? HEAD_QUIET : HEAD;
  const head = el('h3', { class: look, text: keyDate(key) });
  if (today) head.setAttribute('aria-current', 'date');
  const body = rows.length > 0 ? el('ul', {}, rows.map((a) => block(a, a === next))) : el('p', { class: `py-2.5 ${SOFT}`, text: 'Sin pendientes.' });
  return el('div', { class: 'min-w-0' }, [head, body]);
}

/** A calendar week (Monday to Sunday): pending appointments under the full date of each day. xd */
export function renderWeek(appts: Appt[], monday: string, nextWeek: boolean): HTMLElement {
  if (appts.length === 0) {
    const week = nextWeek ? 'la semana siguiente' : 'esta semana';
    return emptyLine(`No tiene citas pendientes en ${week}. Cuando un paciente agende con usted, la cita aparecerá aquí.`, 'calendar');
  }
  const next = nextToStart(appts.filter((a) => a.localDate === todayKey()));
  const days = dayRange(monday, 7).map((key, i) => day(key, appts.filter((a) => a.localDate === key), next, i >= 5));
  return el('div', { class: '@container' }, [el('div', { class: GRID }, days)]);
}
