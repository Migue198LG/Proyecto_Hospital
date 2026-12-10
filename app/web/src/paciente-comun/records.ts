// Owner: team front-paciente (UI-P01–UI-P16). Other teams change this file only through a reviewed PR.
// Appointments and incomplete-consultation cases of every person the account sees, read through api.ts.
import type { FreeBenefitItem, PatientAppointment, RefundItem, SessionPatient } from '../../../shared/contract.js';
import { api } from '../api.js';

// Appointment statuses, as in dbo.estado_cita (D-86; D-81).
export const STATUS: Record<number, string> = {
  1: 'Agendada pendiente de pago', 2: 'Pagada pendiente por atender', 3: 'Cancelada por falta de pago', 4: 'Cancelada por el paciente',
  5: 'Cancelada por el doctor', 6: 'Atendida', 7: 'No acudió', 8: 'Atención incompleta',
};

export interface Appointment extends PatientAppointment {
  person: SessionPatient;
  statusNo: number;
  /** The case or No-show this free follow-up or replacement comes from (D-80), when it is one. */
  freeOrigin: FreeBenefitItem | undefined;
}

const statusNumber = (text: string): number => Number(Object.entries(STATUS).find(([, t]) => t === text)?.[0] ?? 0);
export const byStart = (a: { startAt: string }, b: { startAt: string }): number => a.startAt.localeCompare(b.startAt);

async function personAppointments(person: SessionPatient, withRefunds = true, strict = false): Promise<{ list: Appointment[]; benefits: FreeBenefitItem[]; refunds: RefundItem[] }> {
  const id = person.patientId;
  // The portal shows no prescriptions (D-142): the patient receives the printed prescription when the consultation closes.
  const [appts, benefits, refunds] = await Promise.all([
    api.patientAppointments(id),
    strict ? api.patientFreeBenefits(id) : api.patientFreeBenefits(id).catch((): FreeBenefitItem[] => []),
    withRefunds ? api.patientRefunds(id).catch((): RefundItem[] => []) : Promise.resolve([]),
  ]);
  const origin = new Map(benefits.filter((b) => b.freeFolio).map((b) => [b.freeFolio ?? '', b]));
  const list = appts.map((a): Appointment => ({
    ...a, person, statusNo: statusNumber(a.status), freeOrigin: origin.get(a.folio),
  }));
  return { list, benefits, refunds };
}

export interface Records {
  appointments: Appointment[];
  /** Incomplete-consultation cases (D-57; D-79; D-80), with the person they belong to. */
  cases: { item: FreeBenefitItem; person: SessionPatient }[];
  /** Free replacements of a consultation No-show, open 48 hours from start + 15 minutes (D-80; D-102). */
  replacements: FreeBenefitItem[];
  refunds: RefundItem[];
}

/** A free appointment that can still be booked: no choice made and its 48 hours not over. */
export const bookable = (b: FreeBenefitItem): boolean => b.state === 'available' && Date.parse(b.deadline) > Date.now();

/** Everything about appointments for the given people, newest first. With `strict`, a failed read of the cases fails the whole load instead of looking like «no cases». xd */
export async function loadRecords(people: SessionPatient[], strict = false): Promise<Records> {
  const all = await Promise.all(people.map((p) => personAppointments(p, true, strict)));
  const appointments = all.flatMap((x) => x.list).sort((a, b) => byStart(b, a));
  const cases = all.flatMap((x, i) => x.benefits.filter((b) => b.reason === 'incomplete_consultation').map((item) => ({ item, person: people[i] ?? people[0] })))
    .filter((c): c is Records['cases'][number] => c.person !== undefined);
  const replacements = all.flatMap((x) => x.benefits.filter((b) => b.reason === 'no_show'));
  const refunds = all.flatMap((x) => x.refunds).sort((a, b) => b.requestedAt.localeCompare(a.requestedAt));
  return { appointments, cases, replacements, refunds };
}

/** One appointment by folio, searched among the people of the account (without their refunds, which are slow to read). */
export async function findAppointment(people: SessionPatient[], folio: string): Promise<Appointment | undefined> {
  const all = await Promise.all(people.map((p) => personAppointments(p, false)));
  return all.flatMap((x) => x.list).find((a) => a.folio === folio);
}

export const firstName = (p: SessionPatient): string => p.name.split(' ')[0] ?? p.name;
