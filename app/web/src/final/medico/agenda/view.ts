// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// Draws Agenda from the loaded day lists and the selected tab (UI-D01; D-122; D-132). xd
import { el } from '../../../ui/dom.js';
import { COUNT } from '../../../ui/look-list.js';
import { appointments, appointmentsOn } from '../comun/citas.js';
import { addDays, keyInSentence, todayKey, weekStart } from '../comun/fechas.js';
import { pageTitle, readMore } from '../comun/piezas.js';
import { tabPanel, tabs } from '../comun/pestanas.js';
import { pendingWork, toClose } from '../comun/reglas.js';
import { closingNote, renderToday } from './components/appointments.js';
import { renderLegend } from './components/legend.js';
import { renderWeek } from './components/week.js';
import { state, TAB_LABELS, type AgendaTab } from './state.js';

const PANEL = 'agenda-panel';

/** The Monday and the Sunday of this week (offset 0) or of the next one (offset 7). xd */
function weekRange(offset: number): [string, string] {
  const monday = addDays(weekStart(todayKey()), offset);
  return [monday, addDays(monday, 6)];
}

// «lunes 2» when the week stays in one month, «lunes 30 de noviembre» in one year, else the full date (canvas «Semana del lunes 2 al domingo 8 de …»). xd
function weekStartText(from: string, to: string): string {
  const text = keyInSentence(from);
  if (from.slice(0, 7) === to.slice(0, 7)) return text.slice(0, text.indexOf(' de '));
  return from.slice(0, 4) === to.slice(0, 4) ? text.slice(0, text.lastIndexOf(' de ')) : text;
}

function weekPanel(offset: number): HTMLElement {
  const [from, to] = weekRange(offset);
  const pending = appointments().filter((a) => pendingWork(a) && a.localDate >= from && a.localDate <= to);
  return el('div', { class: 'flex flex-col gap-6' }, [
    el('h2', { class: 'text-xl font-semibold', text: `Semana del ${weekStartText(from, to)} al ${keyInSentence(to)}` }),
    el('p', { class: COUNT, text: 'Solo lo que falta por atender en cada día de la semana.' }),
    renderWeek(pending, from, offset > 0),
  ]);
}

function panel(): HTMLElement {
  if (state.tab === 'esta') return weekPanel(0);
  if (state.tab === 'siguiente') return weekPanel(7);
  const today = todayKey();
  const carried = appointments().filter(toClose);
  const todays = appointmentsOn(today).filter((a) => pendingWork(a) && !toClose(a));
  return renderToday({ toClose: carried, today: todays });
}

export function render(main: HTMLElement, onSelect: (tab: AgendaTab) => void): void {
  const carried = appointments().filter(toClose);
  main.replaceChildren(
    pageTitle('Agenda', 'Su trabajo pendiente. Su disponibilidad es su horario menos las citas agendadas.'),
    ...(carried.length > 0 ? [closingNote(carried)] : []),
    tabs({ label: 'Vista de la agenda', tabs: TAB_LABELS, current: state.tab, panelId: PANEL, onSelect }),
    tabPanel(PANEL, state.tab, [panel()]),
    renderLegend(),
    readMore(
      'El expediente se abre 24 horas antes de una cita pagada.',
      'Para no atender una cita, pida su cancelación en «Solicitudes de cancelación» antes de que empiece.',
      'agenda-ayuda-mas',
    ),
  );
}
