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
// The patient it was booked for is kept too, so Comprobante never shows it to another session xd
export function saveLastBooking(booking: BookAppointmentResponse, patientId: number): void {
  try {
    sessionStorage.setItem(BOOKING_KEY, JSON.stringify({ booking, patientId }));
  } catch {
    // storage unavailable: Comprobante will show its empty state xd
  }
}

export function getLastBooking(): { booking: BookAppointmentResponse; patientId: number } | undefined {
  try {
    const raw = sessionStorage.getItem(BOOKING_KEY);
    return raw ? (JSON.parse(raw) as { booking: BookAppointmentResponse; patientId: number }) : undefined;
  } catch {
    return undefined;
  }
}

// Forgets the patient chosen and the last booking: called on sign-out and when the session is gone, so a shared computer shows nothing of the previous person xd
export function clearPatientState(): void {
  try {
    localStorage.removeItem(PATIENT_KEY);
    sessionStorage.removeItem(BOOKING_KEY);
  } catch {
    // storage unavailable: nothing was kept xd
  }
}
