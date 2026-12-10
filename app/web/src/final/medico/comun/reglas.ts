// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// What the doctor may open for an appointment, read from the server's states; the server still decides every action. xd
import type { Appt } from './citas.js';
import { WINDOW_HOURS } from './constantes.js';
import { isPast, plusHours } from './fechas.js';

/** Appointment status codes of the database that the doctor's pages branch on. xd */
export const STATUS_PENDING_PAYMENT = 1;
export const STATUS_PAID = 2;

/** Deadline (ISO) of the 24-hour clinical window of a started consultation (D-57). xd */
export const deadline = (a: Appt): string => plusHours(a.start, WINDOW_HOURS);

/**
 * Work still to do: unpaid (the server gives it 'not_applicable', since there is no consultation to start yet) or paid and not closed yet;
 * attended, canceled, no-show and incomplete appointments are not pending. xd
 */
export const pendingWork = (a: Appt): boolean =>
  a.status === STATUS_PENDING_PAYMENT || (a.status === STATUS_PAID && (a.state === 'not_started' || started(a)));

/** In progress after its two hours: «Por cerrar» (the server computes it). xd */
export const toClose = (a: Appt): boolean => a.state === 'to_close';

/** Started and not closed: in progress, to close, or past its window until the server marks it incomplete. xd */
export const started = (a: Appt): boolean => a.state === 'in_progress' || a.state === 'to_close' || a.state === 'window_expired';

/** D-24: the record is open from 24 hours before a paid appointment until its consultation closes. xd */
export function recordOpen(a: Appt): boolean {
  if (a.state === 'in_progress' || a.state === 'to_close') return true;
  if (a.status !== STATUS_PAID || a.state !== 'not_started') return false;
  return isPast(plusHours(a.start, -WINDOW_HOURS));
}

/** The consultation page opens once reception registered the arrival, or once it was started. xd */
export const consultationOpen = (a: Appt): boolean => a.status === STATUS_PAID && (a.arrivedAt !== null || started(a));

/** A paid appointment not started and still ahead may get a cancellation request (D-122). xd */
export const cancellable = (a: Appt): boolean => a.status === STATUS_PAID && a.state === 'not_started' && !isPast(a.start);

/** Doctor pages live at /final/medico/<page>.html. xd */
export const doctorPage = (page: string): string => `/final/medico/${page}.html`;

/** Link to a page of one appointment; the day lets the page find it with one call (findAppointment). xd */
export const apptHref = (page: string, a: Appt): string =>
  `${doctorPage(page)}?cita=${encodeURIComponent(a.folio)}&dia=${encodeURIComponent(a.localDate)}`;

/** Link to one prescription (the route takes the prescription or the appointment folio). xd */
export const prescriptionHref = (folio: string): string => `${doctorPage('receta')}?folio=${encodeURIComponent(folio)}`;

/** A query parameter of the current address, or ''. xd */
export const param = (name: string): string => new URLSearchParams(location.search).get(name) ?? '';

/** Past appointments Consultas lists under «Anteriores»: canceled by the doctor, attended, no-show and incomplete (statuses 5 to 8). xd */
export const pastListed = (a: Appt): boolean => a.status >= 5 && a.status <= 8;

/** Consultas can highlight this appointment: it is today's or still «Por cerrar» (Consultas lists no future day). xd */
export const listedToday = (a: Appt, today: string): boolean => toClose(a) || a.localDate === today;

/** The next consultation of today (D-122): arrival registered, not started, not over yet. xd */
export const nextToStart = (today: Appt[]): Appt | undefined =>
  today.find((a) => a.arrivedAt !== null && a.state === 'not_started' && !isPast(a.end));
