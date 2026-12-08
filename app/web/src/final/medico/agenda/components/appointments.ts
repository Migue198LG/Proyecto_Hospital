// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// The lists of Agenda: today's work («Por cerrar» first, next consultation marked) and the pending work of a calendar week by day. xd
import { el } from '../../../../ui/dom.js';
import type { Appt } from '../../comun/citas.js';
import { apptRow } from '../../comun/filas.js';
import { formatTime } from '../../../../ui/format.js';
import { dateInSentence, isPast, keyDate, todayKey } from '../../comun/fechas.js';
import { note } from '../../comun/piezas.js';
import { apptHref, deadline, listedToday } from '../../comun/reglas.js';

// «Ir a consultas» only where Consultas lists (and highlights) the appointment: today's and «Por cerrar» rows. xd
const goTo = (a: Appt): string => (listedToday(a, todayKey()) ? apptHref('consultas', a) : '');
const emptyText = (text: string): HTMLElement => el('p', { class: 'py-3 text-ink-soft', text });
const list = (rows: HTMLElement[]): HTMLElement => el('ul', {}, rows);

// The next consultation of today (D-122): arrival registered, not started, not over yet (instants compared as times, not strings). xd
function nextOne(today: Appt[]): Appt | undefined {
  return today.find((a) => a.arrivedAt !== null && a.state === 'not_started' && !isPast(a.end));
}

// «… vence el martes 8 de diciembre de 2026, 9:00 a. m.»: the real deadline of the soonest «Por cerrar» (24 hours from its start). xd
function closingNote(toClose: Appt[]): HTMLElement {
  const soonest = toClose.map(deadline).sort()[0];
  const lead = toClose.length === 1 ? 'Tiene una consulta por cerrar. Vence el' : 'Tiene consultas por cerrar. La más próxima vence el';
  return note([`${lead} ${dateInSentence(soonest)}, ${formatTime(soonest)}; después, el sistema la deja incompleta.`], 'warn');
}

export interface TodayProps {
  toClose: Appt[];
  today: Appt[];
}

/** Hoy: pending consultations of today, «Por cerrar» ones first. xd */
export function renderToday(p: TodayProps): HTMLElement {
  const next = nextOne(p.today);
  const rows = [...p.toClose.map((a) => apptRow(a, { goTo: goTo(a) })), ...p.today.map((a) => apptRow(a, { next: a === next, goTo: goTo(a) }))];
  const count = p.today.length + p.toClose.length;
  const help = `${count} ${count === 1 ? 'consulta pendiente' : 'consultas pendientes'}. Cada consulta dura 2 horas.`;
  return el('div', {}, [
    el('p', { class: 'text-ink-soft', text: help }),
    ...(p.toClose.length > 0 ? [closingNote(p.toClose)] : []),
    rows.length > 0 ? list(rows) : emptyText('Hoy no tiene citas pendientes.'),
  ]);
}

/** A calendar week: pending appointments grouped by day, with the full date as the heading of each day. xd */
export function renderWeek(appts: Appt[], next: boolean): HTMLElement {
  const days = [...new Set(appts.map((a) => a.localDate))].sort();
  const week = next ? 'la semana siguiente' : 'esta semana';
  if (days.length === 0) return emptyText(`No tiene citas pendientes en ${week}. Cuando un paciente agende con usted, la cita aparecerá aquí.`);
  return el('div', {}, days.flatMap((day) => [
    el('h2', { class: 'mt-6 text-lg font-semibold', text: keyDate(day) }),
    list(appts.filter((a) => a.localDate === day).map((a) => apptRow(a, { goTo: goTo(a) }))),
  ]));
}
