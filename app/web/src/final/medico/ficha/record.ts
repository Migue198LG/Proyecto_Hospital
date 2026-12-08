// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// The record sections shared by «Consulta» and «Expediente»: health, previous consultations and service results, or why they are closed. xd
import type { DoctorPatientFile } from '../../../../../shared/contract.js';
import { note } from '../comun/piezas.js';
import { healthSection } from './health.js';
import { previousConsultations, serviceResults } from './history.js';

/** `file` is null when the server did not open the record (outside the window of UI-D03); the page then says why, with no clinical data. xd */
export function recordSections(file: DoctorPatientFile | null): HTMLElement[] {
  if (!file) return [note(['El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.'], 'warn')];
  return [healthSection(file), previousConsultations(file), serviceResults(file)];
}
