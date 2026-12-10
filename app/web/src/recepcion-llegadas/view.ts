// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// Draws «Llegadas de hoy» from the state; main.ts calls it again after every change.
import { doneMessage } from '../recepcion-comun/done.js';
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
import { emptyLine } from '../ui/list-row.js';
import { COUNT, ROWS, SECTION, SECTION_HELP, SECTION_TITLE } from '../ui/look-list.js';
import { unknownResult } from '../ui/unknown.js';
import { renderCheckInForm } from './components/checkin-form.js';
import { moveForm, type MoveActions } from './components/move-form.js';
import { consultationRow, serviceRow } from './components/rows.js';
import { state } from './state.js';

export interface ViewActions extends MoveActions {
  onMove: (requestId: number) => void;
  onOpen: (kind: 'consultation' | 'service', id: number) => void;
  onChange: () => void;
  onSubmit: () => void;
  onCancel: () => void;
  onRetry: () => void;
}

function formFor(kind: 'consultation' | 'service', id: number, who: string, guardianName: string | null, a: ViewActions): HTMLElement | undefined {
  const f = state.form;
  if (!f || f.kind !== kind || f.id !== id) return undefined;
  return renderCheckInForm({ form: f, who, guardianName, onChange: a.onChange, onSubmit: a.onSubmit, onCancel: a.onCancel });
}

function section(title: string, help: string, rows: HTMLElement[], unit: [string, string], emptyText: string): HTMLElement {
  const list = rows.length
    ? [el('p', { class: COUNT, text: `${rows.length} ${rows.length === 1 ? unit[0] : unit[1]}` }), el('ul', { class: ROWS }, rows)]
    : [emptyLine(emptyText, 'calendar')];
  return el('section', { class: SECTION }, [el('h2', { class: SECTION_TITLE, text: title }), el('p', { class: SECTION_HELP, text: help }), ...list]);
}

function content(a: ViewActions): HTMLElement[] {
  if (state.status === 'loading') return [message('loading', 'Cargando las llegadas de hoy…')];
  if (state.status === 'failed') return [message('error', state.loadError), button('Reintentar', a.onRetry)];
  const consults = state.arrivals.map((x) => consultationRow(x, () => a.onOpen('consultation', x.appointmentId),
    formFor('consultation', x.appointmentId, x.patient, x.isMinor ? x.guardianName : null, a)));
  const services = state.services.map((s) => serviceRow(s, () => a.onOpen('service', s.requestId), () => a.onMove(s.requestId),
    state.move?.requestId === s.requestId ? moveForm(state.move, a) : formFor('service', s.requestId, s.customer, null, a)));
  return [
    section('Consultas', 'La llegada se registra desde 15 minutos antes hasta 15 minutos después del inicio, con una identificación oficial.', consults, ['consulta', 'consultas'], 'No hay consultas hoy.'),
    section('Servicios', 'Al registrar la llegada se asigna un técnico del laboratorio. Un servicio se paga en caja antes de realizarse.', services, ['servicio', 'servicios'], 'No hay servicios hoy.'),
  ];
}

// The result of the last action stays even when the lists could not be read again xd
function result(): HTMLElement[] {
  const checked = state.status === 'failed' ? 'Cuando las listas carguen,' : 'Las listas ya se recargaron:';
  const out: HTMLElement[] = [];
  if (state.unknown && state.status !== 'loading') out.push(unknownResult(`${checked} revise si el cambio quedó registrado antes de intentarlo otra vez.`));
  if (state.failure) out.push(message('error', state.failure));
  if (state.done) out.push(doneMessage(state.done));
  return out;
}

export function render(main: HTMLElement, a: ViewActions): void {
  main.replaceChildren(heading('Llegadas de hoy', 'Recepción no cobra ni ve contenido clínico.', 'staff'), ...result(), ...content(a));
}
