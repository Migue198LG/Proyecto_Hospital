// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// The record sections shared by «Consulta» and «Expediente»: health, previous consultations and service results, or why they are closed. xd
import type { DoctorPatientFile } from '../../../../../shared/contract.js';
import { alertBox, note } from '../comun/piezas.js';
import { healthSection } from './health.js';
import { previousConsultations, serviceResults } from './history.js';

export interface RecordInput {
  folio: string;
  /** Null when the server did not open the record (outside the window of UI-D03). xd */
  file: DoctorPatientFile | null;
  /** The Spanish message of a failed read other than «not open»; empty when there was none (rule 13). xd */
  problem: string;
}

export function recordSections(r: RecordInput): HTMLElement[] {
  if (r.problem) return [alertBox(r.problem)];
  if (!r.file) return [note(['El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.'], 'warn')];
  return [healthSection(r.file), previousConsultations(r.file, r.folio), serviceResults(r.file, r.folio)];
}

/** The sentence of the allergies the record already holds, for the allergy lines of a consultation; empty when the record could not be read. xd */
export function recordedAllergies(file: DoctorPatientFile | null): string {
  if (!file) return '';
  const list = file.health.filter((f) => f.kind === 'allergy' && f.active).map((f) => f.description);
  if (list.length) return ` Ya registradas: ${list.join(', ')}.`;
  // «Unknown» means nobody has asked yet, which is not the same as the patient saying there are none. xd
  return file.header.allergyState === 'unknown' ? ' Alergias sin registrar.' : file.header.allergyState === 'none_known' ? ' Sin alergias conocidas.' : ' Sin alergias registradas.';
}
