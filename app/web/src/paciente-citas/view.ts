// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Draws «Citas»: filters, upcoming and past appointments of the account and its minors, and the detail of the chosen one.
import type { SessionPatient } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, hospitalDay } from '../ui/format.js';
import { byStart, STATUS, type Appointment } from '../paciente-comun/records.js';
import { detail } from './components/detail.js';
import { filters } from './components/filters.js';
import { row, type RowActions } from './components/row.js';
import { rangeWrong, state, upcoming, type Filters } from './state.js';

export interface ViewActions extends RowActions {
  onFilter: (key: keyof Filters, value: string) => void;
  onClear: () => void;
  onRetry: () => void;
  onPdf: (a: Appointment) => void;
}

const LINK = 'font-medium text-mint underline underline-offset-4';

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
  return el('section', { class: 'flex flex-col gap-1' }, [
    el('h2', { class: 'text-xl font-semibold', text: title }),
    el('ul', { class: 'flex flex-col' }, list.map((x) => row(x, x === chosen, a))),
  ]);
}

export function render(main: HTMLElement, self: SessionPatient, people: SessionPatient[], a: ViewActions): void {
  const head = heading('Citas', formatDate(new Date().toISOString()), 'portal');
  if (state.status === 'loading') return main.replaceChildren(head, message('loading', 'Cargando sus citas…'));
  if (state.status === 'failed') {
    return main.replaceChildren(head, message('error', `No se pudo cargar su historial de citas. Sus citas no cambiaron. ${state.error}`), button('Intentar de nuevo', a.onRetry));
  }
  const all = state.records.appointments;
  if (!all.length) {
    return main.replaceChildren(head, el('div', { class: 'flex flex-col gap-3' }, [
      el('h2', { class: 'text-xl font-semibold', text: 'Aún no tiene citas' }),
      el('p', { text: 'Aquí verá sus citas próximas y anteriores, con su comprobante y sus cancelaciones.' }),
      el('a', { class: 'inline-flex min-h-11 items-center self-start rounded-md bg-mint px-4 py-2 font-medium text-white', text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
    ]));
  }
  const vis = visible();
  const next = vis.filter(upcoming).sort(byStart);
  const past = vis.filter((x) => !upcoming(x)).sort((x, y) => byStart(y, x));
  const chosen = vis.find((x) => x.folio === state.selected) ?? next[0] ?? past[0];
  const list: Node[] = [filters(people.filter((p) => all.some((x) => x.person === p)), a.onFilter), el('p', { class: 'text-sm text-ink-soft', text: `${vis.length} de ${all.length} citas` })];
  if (!vis.length) {
    list.push(el('div', { class: 'flex flex-col gap-2' }, [
      el('h2', { class: 'text-lg font-semibold', text: 'No hay citas con estos filtros' }),
      el('p', { text: 'Cambie la persona, el estado o las fechas.' }),
      button('Quitar filtros', a.onClear, false),
    ]));
  }
  if (next.length) list.push(group('Próximas', next, chosen, a));
  if (past.length) list.push(group('Anteriores', past, chosen, a));
  list.push(
    el('p', { class: 'rounded-md bg-mint-bg px-4 py-3 text-sm', text: 'Las citas no cambian de fecha: cancelar y agendar otra cita son pasos separados. Puede cancelar en línea antes de que empiece la cita; el reembolso se procesa en línea, sin ir a caja.' }),
    el('div', { class: 'flex flex-wrap gap-x-6 gap-y-2' }, [
      el('a', { class: LINK, text: 'Seguimiento de reembolsos', attrs: { href: '/final/paciente/reembolsos.html' } }),
      el('a', { class: LINK, text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
    ]),
  );
  const columns: Node[] = [el('div', { class: 'flex min-w-0 flex-col gap-4' }, list)];
  if (chosen) columns.push(detail(chosen, self, a.onPdf));
  main.replaceChildren(head, el('div', { class: 'grid items-start gap-6 lg:grid-cols-[minmax(0,1fr)_22rem]' }, columns));
}
