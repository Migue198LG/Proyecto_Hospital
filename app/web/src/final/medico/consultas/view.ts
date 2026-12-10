// Owner: team front-medico (UI-D02). Other teams change this file only through a reviewed PR. xd
// Draws Consultas: «Por cerrar», tabs Hoy / Anteriores, the filters and the list of the selected tab. xd
import { failView } from '../comun/fallo.js';
import { message } from '../../../ui/controls.js';
import { el } from '../../../ui/dom.js';
import { icon } from '../../../ui/icon.js';
import { COUNT, LOADING } from '../../../ui/look-list.js';
import { appointments, appointmentsOn, type Appt } from '../comun/citas.js';
import { stateKey } from '../comun/estado.js';
import { addDays, dayRange, keyDateInSentence, todayKey } from '../comun/fechas.js';
import { note, pageTitle } from '../comun/piezas.js';
import { tabPanel, tabs } from '../comun/pestanas.js';
import { nextToStart, pastListed, toClose } from '../comun/reglas.js';
import { PAST_DAYS } from '../comun/constantes.js';
import { renderFilters, windowHelp } from './components/filters.js';
import { renderList } from './components/list.js';
import { hasFilters, sinceActive, state, STATE_OPTIONS, TAB_LABELS, type ConsultasTab, type Filters } from './state.js';

const PANEL = 'consultas-panel';

// Help line of each tab, in the canvas words. xd
const TAB_HELP: Record<ConsultasTab, string> = {
  hoy: 'Todas las de hoy, también las atendidas.',
  anteriores: 'Sus consultas de días anteriores, de la más reciente a la más antigua.',
};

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

// Canvas count: «3 consultas hoy»; in «Anteriores», «6 consultas del jueves 29 de octubre al miércoles 4 de noviembre» (no year inside one year). xd
function countText(n: number, today: boolean, keys: string[], above: number): string {
  const head = n === 1 ? '1 consulta' : `${n} consultas`;
  if (today) return above > 0 ? `${head} hoy, además de ${above} por cerrar` : `${head} hoy`;
  const from = sinceActive() || keys[keys.length - 1];
  const sentence = (key: string): string => {
    const text = keyDateInSentence(key);
    return from.slice(0, 4) === keys[0].slice(0, 4) ? text.slice(0, text.lastIndexOf(' de ')) : text;
  };
  return `${head} del ${sentence(from)} al ${sentence(keys[0])}`;
}

// Today's appointments shown in «Por cerrar», above the tabs: the list leaves them out, so its help, count and empty text say so. xd
const closingToday = (): number => appointmentsOn(todayKey()).filter(toClose).length;

function dayList(actions: Actions): HTMLElement {
  const ready = state.past === 'ready' || state.tab === 'hoy';
  if (state.tab === 'anteriores' && state.past === 'failed') return failView(state.pastError, actions.onRetryPast);
  if (!ready) return el('p', { class: LOADING, text: 'Cargando…' });
  const today = state.tab === 'hoy';
  const keys = today ? [todayKey()] : dayRange(todayKey(), -PAST_DAYS);
  const appts = keys.flatMap((k) => appointmentsOn(k)).filter((a) => !toClose(a) && matches(a, state.filters) && (today || pastListed(a)));
  if (!today) appts.sort((a, b) => b.start.localeCompare(a.start));
  const above = closingToday();
  const filtered = hasFilters() ? ' con esos filtros' : '';
  const list = renderList({
    appts, withDate: !today, highlight: state.highlight, onStart: actions.onStart,
    next: today ? nextToStart(appointmentsOn(todayKey()).filter((a) => !toClose(a)))?.folio : undefined,
    emptyText: today ? `Sin ${above > 0 ? 'otras ' : ''}consultas hoy${filtered}.` : `Sin consultas anteriores${filtered}.`,
  });
  if (appts.length === 0) return list;
  return el('div', { class: 'flex flex-col gap-3.5' }, [el('p', { class: COUNT, text: countText(appts.length, today, keys, above) }), list]);
}

function panel(actions: Actions): HTMLElement {
  const today = todayKey();
  const oldest = dayRange(today, -PAST_DAYS)[PAST_DAYS - 1];
  const children: Node[] = [renderFilters({
    filters: state.filters, states: STATE_OPTIONS[state.tab], range: [oldest, addDays(today, -1)], showSince: state.tab === 'anteriores', canClear: hasFilters(),
    onApply: actions.onApply, onClear: actions.onClear,
  })];
  const closing = state.tab === 'hoy' && closingToday() > 0 ? ' Las que faltan por cerrar están arriba.' : '';
  children.push(el('p', { class: 'text-sm text-ink-soft', text: `${TAB_HELP[state.tab]}${closing}` }));
  if (state.tab === 'anteriores') children.push(el('p', { class: 'text-sm text-ink-soft', text: windowHelp(PAST_DAYS, oldest) }));
  if (state.startError) children.push(message('error', state.startError));
  children.push(dayList(actions));
  return tabPanel(PANEL, state.tab, children);
}

function toCloseSection(rows: Appt[]): HTMLElement[] {
  if (rows.length === 0) return [];
  const list = renderList({ appts: rows, withDate: true, highlight: state.highlight, emptyText: '', onStart: () => undefined });
  return [el('section', { class: 'flex flex-col rounded-lg border border-warn-rule bg-warn-bg', attrs: { 'aria-labelledby': 'h-por-cerrar' } }, [
    el('div', { class: 'grid grid-cols-[22px_minmax(0,1fr)] gap-x-3 px-4.5 py-3.5 text-amber' }, [
      icon('warning', { size: 22, class: 'mt-0.5' }),
      el('div', { class: 'flex min-w-0 flex-col gap-1' }, [
        el('h2', { class: 'text-xl font-semibold', text: 'Por cerrar', attrs: { id: 'h-por-cerrar' } }),
        el('p', { class: 'text-md', text: 'Estas consultas siguen en curso después de sus 2 horas. Ciérrelas o declárelas incompletas dentro de las 24 horas desde su inicio.' }),
      ]),
    ]),
    el('div', { class: 'mx-3 mb-3 rounded-md bg-paper px-4 pt-1 pb-2' }, [list]),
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
