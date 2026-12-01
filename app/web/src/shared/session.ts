// Owner: team front-base. Other teams change this file only through a reviewed PR. xd
import type { BookAppointmentResponse } from '../../../shared/contract.js';

const PATIENT_KEY = 'demoPatientId';
const BOOKING_KEY = 'lastBooking';

// Demo patient chosen on Inicio (localStorage); there is no login yet xd
export function getDemoPatientId(): number | undefined {
  try {
    const n = Number(localStorage.getItem(PATIENT_KEY));
    return Number.isInteger(n) && n > 0 ? n : undefined;
  } catch {
    return undefined;
  }
}

export function setDemoPatientId(id: number): void {
  try {
    localStorage.setItem(PATIENT_KEY, String(id));
  } catch {
    // storage unavailable: the page just forgets the choice xd
  }
}

// Booking result handed from Agendar to Comprobante (sessionStorage) xd
export function saveLastBooking(booking: BookAppointmentResponse): void {
  try {
    sessionStorage.setItem(BOOKING_KEY, JSON.stringify(booking));
  } catch {
    // storage unavailable: Comprobante will show its empty state xd
  }
}

export function getLastBooking(): BookAppointmentResponse | undefined {
  try {
    const raw = sessionStorage.getItem(BOOKING_KEY);
    return raw ? (JSON.parse(raw) as BookAppointmentResponse) : undefined;
  } catch {
    return undefined;
  }
}
