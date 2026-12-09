// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Draws «Consultas en curso»: consultations reception may declare incomplete, and appointments to follow up.
import type { ReceptionFollowUpItem, ReceptionInProgressItem } from '../../../shared/contract.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { declareForm, type DeclareActions } from './components/declare-form.js';
import { state } from './state.js';

export interface ViewActions extends DeclareActions {
  onStart: (folio: string) => void;
  onRetry: () => void;
}

function item(name: string, lines: string[], end: Node[], extra?: HTMLElement): HTMLElement {
  const top = el('div', { class: 'flex flex-wrap items-start justify-between gap-3' }, [
    el('div', { class: 'min-w-0' }, [el('p', { class: 'font-medium', text: name }), ...lines.map((t) => el('p', { class: 'text-sm text-ink-soft', text: t }))]),
    el('div', { class: 'flex flex-wrap items-center gap-3' }, end),
  ]);
  return el('li', { class: 'border-b border-line-soft py-3' }, extra ? [top, extra] : [top]);
}

function progressRow(x: ReceptionInProgressItem, a: ViewActions): HTMLElement {
  const d = state.declaration?.folio === x.folio ? state.declaration : undefined;
  const lines = [`Cita ${x.folio}: ${x.doctor}${x.room ? `, ${x.room}` : ''}`, `${x.startedAt ? `Inició ${formatTime(x.startedAt)}` : 'Sin iniciar'}; el plazo vence ${formatDate(x.windowEndsAt)}, ${formatTime(x.windowEndsAt)}`];
  const end = x.canDeclare && !d ? [button('Declarar incompleta', () => a.onStart(x.folio), false)] : [];
  return item(x.patient, lines, end, d ? declareForm(d, a, x.startedAt !== null) : undefined);
}

function followRow(x: ReceptionFollowUpItem): HTMLElement {
  return item(x.patient, [`${x.kind} ${x.folio}: ${x.doctor}${x.room ? `, ${x.room}` : ''}`, `${formatTime(x.startAt)}; hace ${x.minutesElapsed} minutos`], []);
}

function sections(a: ViewActions): HTMLElement[] {
  if (state.status === 'loading') return [message('loading', 'Cargando…')];
  if (state.status === 'failed') return [message('error', state.error), button('Reintentar', a.onRetry)];
  const sec = (title: string, help: string, rows: HTMLElement[], empty: string) => el('section', { class: 'mb-8' }, [
    el('h2', { class: 'text-xl font-semibold', text: title }), el('p', { class: 'mb-2 text-sm text-ink-soft', text: help }),
    rows.length ? el('ul', {}, rows) : message('empty', empty),
  ]);
  return [
    sec('Consultas que se pueden declarar incompletas', 'Solo cuando el médico no puede hacerlo. Si nadie la declara, el sistema la marca incompleta al vencer el plazo.',
      state.inProgress.map((x) => progressRow(x, a)), 'No hay consultas en curso.'),
    sec('Citas por dar seguimiento', 'Citas de hoy que requieren atención de recepción.', state.followUp.map(followRow), 'No hay citas por dar seguimiento.'),
  ];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const parts: HTMLElement[] = [heading('Consultas en curso', 'Recepción no ve el contenido de la consulta ni de la receta.', 'staff')];
  if (state.done) parts.push(message('ok', state.done));
  main.replaceChildren(...parts, ...sections(a));
}
