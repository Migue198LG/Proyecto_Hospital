// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// Status texts of the doctor's pages and their tone; mint is kept for actions, so no status uses it. xd
import type { DoctorCancellationRequestItem } from '../../../../../shared/contract.js';
import { formatTime } from '../../../ui/format.js';
import type { Appt } from './citas.js';
import { STATUS_PAID } from './reglas.js';

export type Tone = 'normal' | 'soft' | 'warn' | 'bad';

export interface StatusText {
  text: string;
  tone: Tone;
}

/** Tailwind classes of each tone (theme tokens of style.css). xd */
export const TONE_CLASS: Record<Tone, string> = {
  normal: 'text-ink',
  soft: 'text-ink-soft',
  warn: 'text-amber',
  bad: 'text-error',
};

// Tone of the database's appointment status codes: 3–5 canceled, 6 attended, 7 no-show, 8 incomplete care (D-81; D-131). xd
const STATUS_TONE: Record<number, Tone> = { 3: 'soft', 4: 'soft', 5: 'soft', 7: 'bad', 8: 'warn' };

/** Status as the doctor reads it: «Por cerrar», «En consulta» and «Llegó» refine status 2 (paid); otherwise the server's text. xd */
export function apptStatus(a: Appt): StatusText {
  if (a.status === STATUS_PAID) {
    if (a.state === 'to_close') return { text: 'Por cerrar', tone: 'warn' };
    if (a.state === 'window_expired') return { text: 'Venció la ventana de 24 horas', tone: 'bad' };
    if (a.state === 'in_progress') return { text: 'En consulta', tone: 'normal' };
    if (a.arrivedAt) return { text: `Llegó ${formatTime(a.arrivedAt)}`, tone: 'normal' };
  }
  return { text: a.statusText, tone: STATUS_TONE[a.status] ?? 'normal' };
}

/** State of a cancellation request; a pending one that no longer applies (the appointment changed) says so. xd */
export function requestStatus(r: DoctorCancellationRequestItem): StatusText {
  switch (r.state) {
    case 'approved':
      return { text: 'Aprobada', tone: 'normal' };
    case 'rejected':
      return { text: 'Rechazada', tone: 'bad' };
    case 'pending':
      return r.isOpen ? { text: 'Pendiente de recepción', tone: 'warn' } : { text: 'Pendiente, sin efecto', tone: 'soft' };
  }
}

export type StateKey =
  | 'pending_payment' | 'paid' | 'arrived' | 'in_progress' | 'to_close' | 'expired'
  | 'attended' | 'canceled' | 'no_show' | 'incomplete';

export interface StateInfo extends StatusText {
  meaning: string;
}

/** Every state of an appointment for the doctor, with its meaning (legend of Agenda, filter of Consultas). xd */
export const STATE_INFO: Record<StateKey, StateInfo> = {
  pending_payment: { text: 'Agendada pendiente de pago', tone: 'soft', meaning: 'El paciente agendó y todavía no paga; aún no puede atenderse.' },
  paid: { text: 'Pagada pendiente por atender', tone: 'normal', meaning: 'Pagada; falta que el paciente llegue al hospital.' },
  arrived: { text: 'Llegó', tone: 'normal', meaning: 'Recepción registró la llegada; ya puede iniciar la consulta.' },
  in_progress: { text: 'En consulta', tone: 'normal', meaning: 'La consulta está iniciada y se guarda mientras la escribe.' },
  to_close: { text: 'Por cerrar', tone: 'warn', meaning: 'Pasaron sus 2 horas y sigue abierta; ciérrela o declárela incompleta.' },
  expired: { text: 'Venció la ventana de 24 horas', tone: 'bad', meaning: 'No se cerró a tiempo; el sistema la deja como atención incompleta.' },
  attended: { text: 'Atendida', tone: 'normal', meaning: 'La consulta se cerró y la receta quedó emitida.' },
  canceled: { text: 'Cancelada', tone: 'soft', meaning: 'La cita se canceló por falta de pago, por el paciente o por el doctor.' },
  no_show: { text: 'No acudió', tone: 'bad', meaning: 'El paciente no llegó dentro de los 15 minutos siguientes al inicio.' },
  incomplete: { text: 'Atención incompleta', tone: 'warn', meaning: 'La consulta no se completó; el paciente decide su reembolso o su cita de seguimiento.' },
};

/** The states that are still pending work, in the order of an appointment's life. xd */
export const PENDING_STATES: StateKey[] = ['pending_payment', 'paid', 'arrived', 'in_progress', 'to_close', 'expired'];

const BY_STATUS: Record<number, StateKey> = { 1: 'pending_payment', 3: 'canceled', 4: 'canceled', 5: 'canceled', 6: 'attended', 7: 'no_show', 8: 'incomplete' };

/** The state of an appointment, refining status 2 (paid) with the consultation state and the arrival. xd */
export function stateKey(a: Appt): StateKey {
  if (a.status !== STATUS_PAID) return BY_STATUS[a.status] ?? 'paid';
  if (a.state === 'to_close') return 'to_close';
  if (a.state === 'window_expired') return 'expired';
  if (a.state === 'in_progress') return 'in_progress';
  if (a.state === 'closed') return 'attended';
  return a.arrivedAt ? 'arrived' : 'paid';
}

/** True when `value` is one of the state keys (the value of the state filter). xd */
export const isStateKey = (value: string): value is StateKey => value in STATE_INFO;
