// Owner: team front-paciente (UI-P01, UI-P05). Other teams change this file only through a reviewed PR.
// Wording of a free appointment by its reason, shared by the patient pages so they cannot differ. xd
import type { FreeBenefitItem } from '../../../shared/contract.js';
import type { Appointment } from './records.js';

/** «reposición» for a No-show replacement, «seguimiento» for an incomplete-consultation follow-up. xd */
export const kindOf = (reason: FreeBenefitItem['reason'] | undefined): string => (reason === 'no_show' ? 'reposición' : 'seguimiento');
export const freeKind = (a: Appointment): string => kindOf(a.freeOrigin?.reason);

/** Why it costs nothing: a replacement comes from an appointment, a follow-up from a case. xd */
export const freeCost = (reason: FreeBenefitItem['reason'] | undefined, folio: string): string =>
  (reason === 'no_show' ? `Sin costo: es la reposición de la cita ${folio}` : `Sin costo: es la cita de seguimiento del caso ${folio}`);
