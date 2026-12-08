// Owner: team front-medico (UI-D01). Other teams change this file only through a reviewed PR. xd
// Draws Agenda from the loaded day lists and the selected tab (UI-D01; D-122; D-132). xd
import { el } from '../../../ui/dom.js';
import { appointments, appointmentsOn } from '../comun/citas.js';
import { addDays, keyInSentence, todayKey, weekStart } from '../comun/fechas.js';
import { pageTitle, readMore } from '../comun/piezas.js';
import { tabPanel, tabs } from '../comun/pestanas.js';
import { pendingWork, toClose } from '../comun/reglas.js';
import { renderToday, renderWeek } from './components/appointments.js';
import { renderLegend } from './components/legend.js';
import { state, TAB_LABELS, type AgendaTab } from './state.js';

const PANEL = 'agenda-panel';

/** The Monday and the Sunday of this week (offset 0) or of the next one (offset 7). xd */
function weekRange(offset: number): [string, string] {
  const monday = addDays(weekStart(todayKey()), offset);
  return [monday, addDays(monday, 6)];
}

function weekPanel(offset: number): HTMLElement {
  const [from, to] = weekRange(offset);
  const pending = appointments().filter((a) => pendingWork(a) && a.localDate >= from && a.localDate <= to);
  return el('div', {}, [
    el('p', { class: 'text-ink-soft', text: `Del ${keyInSentence(from)} al ${keyInSentence(to)}.` }),
    renderWeek(pending, offset > 0),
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
  main.replaceChildren(
    pageTitle('Agenda', 'Su trabajo pendiente. Su disponibilidad es su horario menos las citas agendadas.'),
    tabs({ label: 'Vista de la agenda', tabs: TAB_LABELS, current: state.tab, panelId: PANEL, onSelect }),
    tabPanel(PANEL, state.tab, [panel()]),
    renderLegend(),
    el('div', { class: 'mt-8 text-sm' }, [readMore(
      'El expediente se abre 24 horas antes de una cita pagada.',
      'Para no atender una cita, pida su cancelación en «Solicitudes de cancelación» antes de que empiece.',
      'agenda-ayuda-mas',
    )]),
  );
}
