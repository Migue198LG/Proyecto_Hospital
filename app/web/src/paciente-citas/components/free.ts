// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// Wording of a free appointment by its reason, shared by the row and the detail so they cannot differ. xd
import type { Appointment } from '../../paciente-comun/records.js';

const isReplacement = (a: Appointment): boolean => a.freeOrigin?.reason === 'no_show';

/** «reposición» for a No-show replacement, «seguimiento» for an incomplete-consultation follow-up. xd */
export const freeKind = (a: Appointment): string => (isReplacement(a) ? 'reposición' : 'seguimiento');
