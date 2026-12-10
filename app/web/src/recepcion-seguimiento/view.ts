// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// Draws «Consultas en curso»: consultations reception may declare incomplete, and appointments to follow up.
import type { ReceptionFollowUpItem, ReceptionInProgressItem } from '../../../shared/contract.js';
import { doneMessage } from '../recepcion-comun/done.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { formatDate, formatTime } from '../ui/format.js';
import { emptyLine, linkButton, listRow } from '../ui/list-row.js';
import { COUNT, ROWS, SECTION, SECTION_HELP, SECTION_TITLE, statusChip } from '../ui/look-list.js';
import { unknownResult } from '../ui/unknown.js';
import { state } from './state.js';

export interface ViewActions {
  onDeclare: (item: ReceptionInProgressItem) => void;
  onRetry: () => void;
}

function progressRow(x: ReceptionInProgressItem, a: ViewActions): HTMLElement {
  const lines = [`Cita ${x.folio}: ${x.doctor}${x.room ? `, ${x.room}` : ''}`, `Inició ${formatTime(x.startedAt)}; el plazo vence el ${formatDate(x.windowEndsAt).toLowerCase()}, ${formatTime(x.windowEndsAt)}`];
  const end: Node[] = [statusChip('Consulta en curso', 'normal')];
  if (x.canDeclare) {
    const declare = linkButton('Declarar consulta incompleta', () => a.onDeclare(x));
    // The dialog gives the focus back by this id, and the name says whose consultation it is xd
    declare.id = `declare-${x.folio}`;
    declare.setAttribute('aria-label', `Declarar consulta incompleta: ${x.patient}, cita ${x.folio}`);
    end.push(declare);
  }
  return listRow(x.patient, lines, end);
}

function followRow(x: ReceptionFollowUpItem): HTMLElement {
  return listRow(x.patient, [`Cita ${x.folio}: ${x.doctor}${x.room ? `, ${x.room}` : ''}`, `${formatTime(x.startAt)}; hace ${x.minutesElapsed} minutos`], [statusChip(x.kind, 'warn')]);
}

function section(title: string, help: string, rows: HTMLElement[], unit: [string, string], empty: string): HTMLElement {
  const list = rows.length
    ? [el('p', { class: COUNT, text: `${rows.length} ${rows.length === 1 ? unit[0] : unit[1]}` }), el('ul', { class: ROWS }, rows)]
    : [emptyLine(empty, 'calendar')];
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: title }), el('p', { class: SECTION_HELP, text: help }), ...list]);
}

function content(a: ViewActions): HTMLElement[] {
  if (state.status === 'loading') return [message('loading', 'Cargando…')];
  if (state.status === 'failed') return [message('error', state.error), button('Reintentar', a.onRetry)];
  return [
    section('Consultas que se pueden declarar incompletas', 'Solo cuando el médico no puede hacerlo. Si nadie la declara, el sistema la marca incompleta al vencer el plazo.',
      state.inProgress.map((x) => progressRow(x, a)), ['consulta', 'consultas'], 'No hay consultas en curso.'),
    section('Citas por dar seguimiento', 'Citas de hoy que requieren atención de recepción.', state.followUp.map(followRow), ['cita', 'citas'], 'No hay citas por dar seguimiento.'),
  ];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const parts: HTMLElement[] = [heading('Consultas en curso', 'Recepción no ve el contenido de la consulta ni de la receta.', 'staff')];
  if (state.unknown && state.status !== 'loading') parts.push(unknownResult(state.status === 'failed' ? 'Cuando la lista cargue, revise si la consulta sigue en curso antes de intentarlo otra vez.' : 'Las listas ya se recargaron: revise si la consulta sigue en curso antes de intentarlo otra vez.'));
  if (state.failure) parts.push(message('error', state.failure));
  if (state.done) parts.push(doneMessage(state.done));
  main.replaceChildren(...parts, ...content(a));
}
