// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// Reads for «Agendar consulta»: specialties and doctors per person (D-69) and each doctor's free starts per day (D-132).
import type { SessionPatient } from '../../../shared/contract.js';
import { api } from '../api.js';
import { addDays, weekday } from '../ui/days.js';
import { hospitalMinutes } from '../ui/format.js';
import { lastDay, slotKey, state, today, type SpecialtyOption } from './state.js';

const DAY_NUMBER: Record<string, number> = { Domingo: 0, Lunes: 1, Martes: 2, 'Miércoles': 3, Jueves: 4, Viernes: 5, 'Sábado': 6 };
export const workDays = (days: string[]): number[] => days.map((d) => DAY_NUMBER[d] ?? -1).filter((n) => n >= 0);

// An adult does not see Pediatría; a minor sees Pediatría and the doctors of other specialties who also see minors (D-69).
export async function loadCatalog(person: SessionPatient): Promise<SpecialtyOption[]> {
  const list = await api.specialties();
  const withDoctors = await Promise.all(list.map(async (s) => ({ ...s, doctors: await api.doctors(s.id, person.isMinor ? person.patientId : undefined).catch(() => []) })));
  const isPed = (s: SpecialtyOption): boolean => s.name === 'Pediatría';
  const shown = withDoctors.filter((s) => (person.isMinor ? isPed(s) || s.doctors.length > 0 : !isPed(s)));
  return shown.sort((a, b) => Number(isPed(b)) - Number(isPed(a)));
}

/** Why a day has no free start, or '' when it may have some. */
export function closedReason(doctorDays: number[], day: string): string {
  if (day < addDays(today, 2)) return 'faltan menos de 48 horas';
  if (day > lastDay) return 'más de 3 meses de anticipación';
  if (doctorDays.length && !doctorDays.includes(weekday(day))) return 'el médico no atiende ese día';
  return '';
}

const inFlight = new Set<string>();

/** Reads the free starts of the days that may have some; `done` runs once they arrive. */
export function readSlots(doctorId: number, doctorDays: number[], days: string[], done: () => void): void {
  const wanted = days.filter((d) => state.slots[slotKey(doctorId, d)] === undefined && !inFlight.has(slotKey(doctorId, d)) && !closedReason(doctorDays, d));
  if (!wanted.length) return;
  for (const d of wanted) inFlight.add(slotKey(doctorId, d));
  void Promise.all(wanted.map((d) => api.doctorSlots(doctorId, d)
    .then((list) => { state.slots[slotKey(doctorId, d)] = list.map((s) => hospitalMinutes(s.startAt)); })
    .catch(() => { state.slots[slotKey(doctorId, d)] = []; })
    .finally(() => inFlight.delete(slotKey(doctorId, d)))))
    .then(done);
}

/** The first day with a free start, searched a week at a time over the 3 months. */
export async function findNext(doctorId: number, doctorDays: number[]): Promise<string | null> {
  for (let from = addDays(today, 2); from <= lastDay; from = addDays(from, 7)) {
    const week = Array.from({ length: 7 }, (_, i) => addDays(from, i)).filter((d) => d <= lastDay && !closedReason(doctorDays, d));
    const lists = await Promise.all(week.map((d) => api.doctorSlots(doctorId, d).then((l) => ({ d, l })).catch(() => ({ d, l: [] }))));
    for (const { d, l } of lists) state.slots[slotKey(doctorId, d)] = l.map((s) => hospitalMinutes(s.startAt));
    const found = lists.find((x) => x.l.length > 0);
    if (found) return found.d;
  }
  return null;
}
