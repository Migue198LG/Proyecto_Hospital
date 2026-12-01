// Owner: team front-paciente (UI-P01). xd
// Page state of Inicio: demo patients, the chosen one and the server status line. xd
import type { DemoPatient } from '../../../shared/contract.js';
import { getDemoPatientId } from '../shared/session.js';

export interface HomeState {
  patientsStatus: 'loading' | 'ready' | 'failed';
  patients: DemoPatient[];
  patientsError: string;
  selectedId: number | undefined;
  health: string;
}

export const state: HomeState = {
  patientsStatus: 'loading',
  patients: [],
  patientsError: '',
  selectedId: getDemoPatientId(),
  health: 'Comprobando conexión...',
};

// Whole years between a birth date ('YYYY-MM-DD') and today xd
export function ageOf(birthDate: string, now: Date = new Date()): number {
  const [year, month, day] = birthDate.split('-').map(Number);
  const hadBirthday = now.getMonth() + 1 > month || (now.getMonth() + 1 === month && now.getDate() >= day);
  return now.getFullYear() - year - (hadBirthday ? 0 : 1);
}
