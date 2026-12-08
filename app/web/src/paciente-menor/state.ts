// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// State of «Información del menor»: the linked person, health, appointments, services and the open forms. xd
import type { HealthMeasurement, HealthProfile, MinorItem, PatientAppointment, PatientServiceItem, PatientServiceResult } from '../../../shared/contract.js';

export type Measure = 'height' | 'weight';

/** A service result read on demand: while it is read, once it arrived, or the API message when it failed. xd */
export type ResultView = { kind: 'loading' } | { kind: 'ready'; result: PatientServiceResult } | { kind: 'failed'; text: string };

export interface MinorState {
  /** 'ended' when the person is not linked any more or never was (D-133): nothing of the record is shown. xd */
  status: 'loading' | 'ready' | 'failed' | 'ended';
  error: string;
  minor: MinorItem | undefined;
  health: HealthProfile | undefined;
  appointments: PatientAppointment[];
  services: PatientServiceItem[];
  results: Record<number, ResultView>;
  showing: number | undefined;
  open: Record<Measure, boolean>;
  editing: { kind: Measure; draft: string; error: string } | undefined;
  adding: { draft: string; error: string } | undefined;
  removing: { allergyId: number; reason: string; error: string } | undefined;
  /** Visible result of the last write that is not tied to one field: what was saved, or why nothing changed. xd */
  notice: { kind: 'ok' | 'error'; text: string } | undefined;
  busy: boolean;
}

// The person comes as ?id=<patientId>; anything that is not a positive whole number shows the ended state without asking the API. xd
const rawId = new URLSearchParams(location.search).get('id') ?? '';
export const minorId: number | undefined = /^[1-9]\d{0,9}$/.test(rawId) ? Number(rawId) : undefined;

export const state: MinorState = {
  status: 'loading', error: '', minor: undefined, health: undefined, appointments: [], services: [], results: {}, showing: undefined,
  open: { height: false, weight: false }, editing: undefined, adding: undefined, removing: undefined, notice: undefined, busy: false,
};

export const firstName = (m: MinorItem): string => m.names.split(' ')[0] ?? m.names;
export const fullName = (m: MinorItem): string => [m.names, m.lastName1, m.lastName2].filter(Boolean).join(' ');

export const valueOf = (m: HealthMeasurement, k: Measure): number | null => (k === 'height' ? m.heightCm : m.weightKg);

/** The current value as the server derives it (latest by date), then the earlier ones, newest first. xd */
export function history(k: Measure): { current: HealthMeasurement | null; previous: HealthMeasurement[] } {
  const h = state.health;
  const current = (k === 'height' ? h?.currentHeight : h?.currentWeight) ?? null;
  const isCurrent = (m: HealthMeasurement): boolean => current !== null && m.recordedAt === current.recordedAt && valueOf(m, k) === valueOf(current, k);
  const previous = (h?.measurements ?? [])
    .filter((m) => valueOf(m, k) !== null && !isCurrent(m))
    .sort((a, b) => b.recordedAt.localeCompare(a.recordedAt));
  return { current, previous };
}
