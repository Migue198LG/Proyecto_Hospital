// Owner: team front-acceso (UI-C00). Other teams change this file only through a reviewed PR.
// The earliest free consultation starts of a specialty (/api/doctors, /api/doctors/:id/slots). Consultations last two hours (D-32).
import { api } from '../api.js';
import { hospitalDay } from '../ui/format.js';
import type { FreeSlot } from './state.js';

const SEARCH_DAYS = 14;
const WANTED = 3;
const DAY_MS = 86_400_000;

// Searched day by day over every doctor; consecutive starts of one doctor are skipped so the slots shown do not overlap.
export async function nextSlots(specialtyId: number): Promise<FreeSlot[]> {
  const doctors = await api.doctors(specialtyId);
  const found: FreeSlot[] = [];
  const now = Date.now();
  for (let day = 0; day < SEARCH_DAYS && found.length < WANTED && doctors.length > 0; day += 1) {
    const date = hospitalDay(new Date(now + day * DAY_MS).toISOString());
    const lists = await Promise.all(doctors.map((doc) => api.doctorSlots(doc.id, date).then((list) => ({ doc, list })).catch(() => ({ doc, list: [] }))));
    for (const { doc, list } of lists) {
      let lastEnd = '';
      for (const slot of list) {
        if (slot.startAt < lastEnd || Date.parse(slot.startAt) <= now) continue;
        lastEnd = slot.endAt;
        found.push({ startAt: slot.startAt, doctor: doc.name });
      }
    }
  }
  return found.sort((a, b) => a.startAt.localeCompare(b.startAt)).slice(0, WANTED);
}
