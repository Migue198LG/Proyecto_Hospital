// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Draws «Citas»: filters, upcoming and past appointments of the account and its minors, and the detail of the chosen one.
import type { SessionPatient } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { icon } from '../ui/icon.js';
import { formatDate, hospitalDay } from '../ui/format.js';
import { ACTION_PRIMARY, ACTION_QUIET, LINK_ACTION } from '../ui/look-form.js';
import { EMPTY, EMPTY_LINE, EMPTY_TITLE, ROWS, SECTION, SECTION_TITLE } from '../ui/look-list.js';
import { notice } from '../ui/notice.js';
import { COLS, FORM, MORE_ACTIONS, TOP } from '../paciente-comun/look.js';
import { byStart, STATUS, type Appointment } from '../paciente-comun/records.js';
import { detail } from './components/detail.js';
import { filters } from './components/filters.js';
import { row, type RowActions } from './components/row.js';
import { rangeWrong, state, upcoming, type Filters } from './state.js';

// The receipt column, wider than DOC_WRAP so «Comprobante de cita» and its folio fit in one row, once the list still fits beside it. xd
const DOC_WIDE =
  'min-w-0 max-w-full flex-[1_1_300px] min-[1120px]:basis-100 min-[1000px]:sticky min-[1000px]:top-[max(24px,calc(50vh_-_220px))] ' +
  'min-[1000px]:max-h-[calc(100vh_-_48px)] min-[1000px]:max-w-100 min-[1000px]:overflow-auto';

export interface ViewActions extends RowActions {
  onFilter: (key: keyof Filters, value: string) => void;
  onClear: () => void;
  onRetry: () => void;
  onPdf: (a: Appointment) => void;
}

function visible(): Appointment[] {
  const f = state.filters;
  const wrong = rangeWrong();
  return state.records.appointments.filter((a) => {
    const day = hospitalDay(a.startAt);
    return (f.person === 'todas' || String(a.person.patientId) === f.person)
      && (f.status === 'todos' || STATUS[a.statusNo] === f.status)
      && (wrong || ((!f.from || day >= f.from) && (!f.to || day <= f.to)));
  });
}

function group(title: string, list: Appointment[], chosen: Appointment | undefined, a: ViewActions): HTMLElement {
  return el('section', { class: SECTION }, [
    el('h2', { class: SECTION_TITLE, text: title }),
    el('ul', { class: ROWS }, list.map((x) => row(x, x === chosen, a))),
  ]);
}

export function render(main: HTMLElement, self: SessionPatient, people: SessionPatient[], a: ViewActions): void {
  const head = el('div', { class: TOP }, [heading('Citas', formatDate(new Date().toISOString()), 'portal')]);
  if (state.status === 'loading') return main.replaceChildren(head, message('loading', 'Cargando sus citas…'));
  if (state.status === 'failed') {
    return main.replaceChildren(head, message('error', `No se pudo cargar su historial de citas. Sus citas no cambiaron. ${state.error}`), button('Intentar de nuevo', a.onRetry));
  }
  const all = state.records.appointments;
  if (!all.length) {
    return main.replaceChildren(head, el('div', { class: EMPTY }, [
      icon('calendar', { size: 28, class: 'text-ink-soft' }),
      el('h2', { class: EMPTY_TITLE, text: 'Aún no tiene citas' }),
      el('p', { class: EMPTY_LINE, text: 'Aquí verá sus citas próximas y anteriores, con su comprobante y sus cancelaciones.' }),
      el('a', { class: ACTION_PRIMARY, text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
    ]));
  }
  const vis = visible();
  const next = vis.filter(upcoming).sort(byStart);
  const past = vis.filter((x) => !upcoming(x)).sort((x, y) => byStart(y, x));
  const chosen = vis.find((x) => x.folio === state.selected) ?? next[0] ?? past[0];
  const list: Node[] = [el('div', { class: 'flex flex-col gap-3.5 pb-7' }, [
    filters(people.filter((p) => all.some((x) => x.person === p)), a.onFilter), el('p', { class: 'text-base text-ink-soft', text: `${vis.length} de ${all.length} citas` }),
  ])];
  if (!vis.length) {
    list.push(el('div', { class: EMPTY }, [
      icon('search', { size: 28, class: 'text-ink-soft' }),
      el('h2', { class: EMPTY_TITLE, text: 'No hay citas con estos filtros' }),
      el('p', { class: EMPTY_LINE, text: 'Cambie la persona, el estado o las fechas.' }),
      button('Quitar filtros', a.onClear, false),
    ]));
  }
  if (next.length) list.push(group('Próximas', next, chosen, a));
  if (past.length) list.push(group('Anteriores', past, chosen, a));
  list.push(
    notice('info', ['Las citas no cambian de fecha: cancelar y agendar otra cita son pasos separados. Puede cancelar en línea antes de que empiece la cita; el reembolso se procesa en línea, sin ir a caja.'], { class: 'mb-6' }),
    el('div', { class: MORE_ACTIONS }, [
      el('a', { class: ACTION_QUIET, text: 'Seguimiento de reembolsos', attrs: { href: '/final/paciente/reembolsos.html' } }),
      el('a', { class: LINK_ACTION, text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
    ]),
  );
  const columns: Node[] = [el('div', { class: FORM }, list)];
  if (chosen) columns.push(el('div', { class: DOC_WIDE }, [detail(chosen, self, a.onPdf)]));
  main.replaceChildren(head, el('div', { class: COLS }, columns));
}
