// Owner: team front-recepcion (UI-R01). Other teams change this file only through a reviewed PR.
// Draws «Llegadas de hoy» from the state; main.ts calls it again after every change.
import { button, heading, message } from '../ui/controls.js';
import { el } from '../ui/dom.js';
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

function section(title: string, help: string, rows: HTMLElement[], emptyText: string): HTMLElement {
  return el('section', { class: 'mb-8' }, [
    el('h2', { class: 'text-xl font-semibold', text: title }),
    el('p', { class: 'mb-2 text-sm text-ink-soft', text: help }),
    rows.length ? el('ul', {}, rows) : message('empty', emptyText),
  ]);
}

function content(a: ViewActions): HTMLElement[] {
  if (state.status === 'loading') return [message('loading', 'Cargando las llegadas de hoy…')];
  if (state.status === 'failed') return [message('error', state.loadError), button('Reintentar', a.onRetry)];
  const consults = state.arrivals.map((x) => consultationRow(x, () => a.onOpen('consultation', x.appointmentId),
    formFor('consultation', x.appointmentId, x.patient, x.isMinor ? x.guardianName : null, a)));
  const services = state.services.map((s) => serviceRow(s, () => a.onOpen('service', s.requestId), () => a.onMove(s.requestId),
    state.move?.requestId === s.requestId ? moveForm(state.move, a) : formFor('service', s.requestId, s.customer, s.isMinor ? s.guardianName : null, a)));
  const out: HTMLElement[] = [];
  if (state.unknown) out.push(unknownResult('Las listas ya se recargaron: revise si la llegada quedó registrada antes de intentarlo otra vez.'));
  if (state.done) out.push(message('ok', state.done));
  out.push(
    section('Consultas', 'La llegada se registra desde 15 minutos antes hasta 15 minutos después del inicio, con una identificación oficial.', consults, 'No hay consultas hoy.'),
    section('Servicios', 'Al registrar la llegada se asigna un técnico del laboratorio. Un servicio se paga en caja antes de realizarse.', services, 'No hay servicios hoy.'),
  );
  return out;
}

export function render(main: HTMLElement, a: ViewActions): void {
  main.replaceChildren(heading('Llegadas de hoy', 'Recepción no cobra ni ve contenido clínico.', 'staff'), ...content(a));
}
