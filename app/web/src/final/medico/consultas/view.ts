// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// Draws Consultas: «Por cerrar», tabs Hoy / Anteriores, the filters and the list of the selected tab. xd
import { failView } from '../comun/fallo.js';
import { el } from '../../../ui/dom.js';
import { appointments, appointmentsOn, type Appt } from '../comun/citas.js';
import { stateKey } from '../comun/estado.js';
import { addDays, dayRange, todayKey } from '../comun/fechas.js';
import { alertBox, note, pageTitle } from '../comun/piezas.js';
import { tabPanel, tabs } from '../comun/pestanas.js';
import { pastListed, toClose } from '../comun/reglas.js';
import { PAST_DAYS } from '../comun/constantes.js';
import { renderFilters, windowHelp } from './components/filters.js';
import { renderList } from './components/list.js';
import { hasFilters, sinceActive, state, STATE_OPTIONS, TAB_LABELS, type ConsultasTab, type Filters } from './state.js';

const PANEL = 'consultas-panel';

export interface Actions {
  onSelect: (tab: ConsultasTab) => void;
  onApply: (filters: Filters) => void;
  onClear: () => void;
  onStart: (appt: Appt, button: HTMLButtonElement) => void;
  onRetryPast: () => void;
}

function matches(a: Appt, f: Filters): boolean {
  const text = f.text === '' || a.folio.toLowerCase().includes(f.text) || a.patient.toLowerCase().includes(f.text);
  const since = sinceActive();
  return text && (f.state === '' || stateKey(a) === f.state) && (since === '' || a.localDate >= since);
}

function dayList(actions: Actions): HTMLElement {
  const ready = state.past === 'ready' || state.tab === 'hoy';
  if (state.tab === 'anteriores' && state.past === 'failed') return failView(state.pastError, actions.onRetryPast);
  if (!ready) return el('p', { class: 'py-3 text-ink-soft', text: 'Cargando…' });
  const today = state.tab === 'hoy';
  const keys = today ? [todayKey()] : dayRange(todayKey(), -PAST_DAYS);
  const appts = keys.flatMap((k) => appointmentsOn(k)).filter((a) => !toClose(a) && matches(a, state.filters) && (today || pastListed(a)));
  if (!today) appts.sort((a, b) => b.start.localeCompare(a.start));
  const filtered = hasFilters() ? ' con esos filtros' : '';
  return renderList({
    appts, withDate: !today, highlight: state.highlight, onStart: actions.onStart,
    emptyText: today ? `Sin consultas hoy${filtered}.` : `Sin consultas anteriores${filtered}.`,
  });
}

function panel(actions: Actions): HTMLElement {
  const today = todayKey();
  const oldest = dayRange(today, -PAST_DAYS)[PAST_DAYS - 1];
  const children: Node[] = [renderFilters({
    filters: state.filters, states: STATE_OPTIONS[state.tab], range: [oldest, addDays(today, -1)], showSince: state.tab === 'anteriores', canClear: hasFilters(),
    onApply: actions.onApply, onClear: actions.onClear,
  })];
  if (state.tab === 'anteriores') children.push(el('p', { class: 'mb-2 text-sm text-ink-soft', text: windowHelp(PAST_DAYS, oldest) }));
  if (state.startError) children.push(alertBox(state.startError));
  children.push(dayList(actions));
  return tabPanel(PANEL, state.tab, children);
}

function toCloseSection(rows: Appt[]): HTMLElement[] {
  if (rows.length === 0) return [];
  const list = renderList({ appts: rows, withDate: true, highlight: state.highlight, emptyText: '', onStart: () => undefined });
  return [el('section', { attrs: { 'aria-labelledby': 'h-por-cerrar' } }, [
    el('h2', { class: 'text-lg font-semibold', text: 'Por cerrar', attrs: { id: 'h-por-cerrar' } }),
    note(['Estas consultas siguen en curso después de sus 2 horas. Ciérrelas o declárelas incompletas dentro de las 24 horas desde su inicio.'], 'warn'),
    list,
  ])];
}

export function render(main: HTMLElement, actions: Actions): void {
  main.replaceChildren(
    pageTitle('Consultas', 'Inicie la consulta cuando recepción registre la llegada del paciente.'),
    ...(state.notice ? [note([state.notice])] : []),
    ...toCloseSection(appointments().filter(toClose)),
    tabs({ label: 'Consultas por periodo', tabs: TAB_LABELS, current: state.tab, panelId: PANEL, onSelect: actions.onSelect }),
    panel(actions),
  );
}
