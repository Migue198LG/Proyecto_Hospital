// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// The «Hoy» list of Agenda (today's work, next consultation marked) and the «Por cerrar» note shown above the tabs. xd
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import { emptyLine } from '../../../../ui/list-row.js';
import { LINK_ROW } from '../../../../ui/look-form.js';
import { COUNT, ROWS } from '../../../../ui/look-list.js';
import type { Appt } from '../../comun/citas.js';
import { apptRow } from '../../comun/filas.js';
import { dateInSentence, keyDateInSentence, todayKey } from '../../comun/fechas.js';
import { link, note } from '../../comun/piezas.js';
import { apptHref, deadline, doctorPage, listedToday, nextToStart } from '../../comun/reglas.js';

// «Ir a consultas» only where Consultas lists (and highlights) the appointment: today's and «Por cerrar» rows. xd
export const goTo = (a: Appt): string => (listedToday(a, todayKey()) ? apptHref('consultas', a) : '');

// «… vence el martes 8 de diciembre de 2026, 9:00 a. m.»: the real deadline of the soonest «Por cerrar» (24 hours from its start). xd
export function closingNote(toClose: Appt[]): HTMLElement {
  const soonest = toClose.map(deadline).sort()[0];
  const lead = toClose.length === 1 ? 'Tiene una consulta por cerrar. Vence el' : 'Tiene consultas por cerrar. La más próxima vence el';
  const box = note([`${lead} ${dateInSentence(soonest)}, ${formatTime(soonest)}; después, el sistema la deja incompleta.`], 'warn');
  return el('div', { class: 'flex flex-col gap-2 *:my-0' }, [box, link('Ir a consultas', doctorPage('consultas'), LINK_ROW)]);
}

// «Hoy no tiene citas pendientes.» plus the canvas explanation and its link to Consultas. xd
function empty(): HTMLElement {
  const box = emptyLine('Hoy no tiene citas pendientes.', 'calendar');
  box.append(el('p', { class: 'text-base text-ink-soft' }, ['Las consultas atendidas ya no aparecen en la agenda. Búsquelas en ', link('Consultas', doctorPage('consultas')), '.']));
  return box;
}

export interface TodayProps {
  toClose: Appt[];
  today: Appt[];
}

/** Hoy: pending consultations of today, «Por cerrar» ones first. xd */
export function renderToday(p: TodayProps): HTMLElement {
  const next = nextToStart(p.today);
  const rows = [...p.toClose.map((a) => apptRow(a, { goTo: goTo(a) })), ...p.today.map((a) => apptRow(a, { next: a === next, nextLabel: 'Siguiente: lista para iniciar', goTo: goTo(a) }))];
  const count = p.today.length + p.toClose.length;
  const help = `${count} ${count === 1 ? 'consulta pendiente' : 'consultas pendientes'}. Cada consulta dura 2 horas.`;
  return el('div', { class: 'flex flex-col gap-6' }, [
    el('h2', { class: 'text-xl font-semibold', text: `Hoy, ${keyDateInSentence(todayKey())}` }),
    el('p', { class: COUNT, text: `Solo lo pendiente: primero las consultas por cerrar y luego las de hoy, en orden de hora. La siguiente consulta lista para iniciar va en azul; iníciela desde Consultas. ${help}` }),
    rows.length > 0 ? el('ul', { class: ROWS }, rows) : empty(),
  ]);
}
