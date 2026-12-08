// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The consultation form as the doctor edits it (all text) and its conversion to what the server saves (D-30; RN-45). xd
import type { ConsultationDetail, SaveConsultationRequest } from '../../../../../shared/contract.js';

export interface Line {
  name: string;
  detail: string;
}

export interface Draft {
  weight: string;
  height: string;
  findings: string;
  diagnosis: string;
  treatment: string;
  duration: string;
  observations: string;
  outcome: string;
  medications: Line[];
  services: Line[];
}

export type TextKey = 'weight' | 'height' | 'findings' | 'diagnosis' | 'treatment' | 'duration' | 'observations' | 'outcome';
export type LineKey = 'medications' | 'services';

const text = (value: string | null): string => value ?? '';

export const draftOf = (c: ConsultationDetail): Draft => ({
  weight: c.weightKg === null ? '' : String(c.weightKg),
  height: c.heightM === null ? '' : String(c.heightM),
  findings: text(c.findings),
  diagnosis: text(c.diagnosis),
  treatment: text(c.treatment),
  duration: text(c.treatmentDuration),
  observations: text(c.observations),
  outcome: text(c.outcome),
  medications: c.medications.map((m) => ({ name: m.text, detail: m.instructions })),
  services: c.services.map((s) => ({ name: s.text, detail: s.indication })),
});

export const blank = (value: string): boolean => value.trim() === '';

/** A line is saved only when it has both parts: the server rejects a blank name or indication. xd */
export const complete = (line: Line): boolean => !blank(line.name) && !blank(line.detail);

const half = (line: Line): boolean => !complete(line) && !(blank(line.name) && blank(line.detail));

export const hasHalfLines = (draft: Draft): boolean => [...draft.medications, ...draft.services].some(half);

/** A positive number below `max`, or null when empty; undefined when it is not a valid number. xd */
function amount(value: string, max: number): number | null | undefined {
  if (blank(value)) return null;
  const n = Number(value.trim().replace(',', '.'));
  return Number.isFinite(n) && n > 0 && n < max ? n : undefined;
}

const orNull = (value: string): string | null => (blank(value) ? null : value);

/** The body of the autosave; undefined when the weight or the height is not a valid number. Only complete lines are sent. xd */
export function toSaveRequest(draft: Draft, revision: string): SaveConsultationRequest | undefined {
  const weightKg = amount(draft.weight, 1000);
  const heightM = amount(draft.height, 10);
  if (weightKg === undefined || heightM === undefined) return undefined;
  return {
    revision,
    weightKg,
    heightM,
    findings: orNull(draft.findings),
    diagnosis: orNull(draft.diagnosis),
    treatment: orNull(draft.treatment),
    treatmentDuration: orNull(draft.duration),
    observations: orNull(draft.observations),
    outcome: orNull(draft.outcome),
    medications: draft.medications.filter(complete).map((m) => ({ text: m.name.trim(), instructions: m.detail.trim() })),
    services: draft.services.filter(complete).map((s) => ({ text: s.name.trim(), indication: s.detail.trim() })),
  };
}

const REQUIRED: [TextKey, string][] = [
  ['diagnosis', 'el diagnóstico'],
  ['treatment', 'el tratamiento'],
  ['duration', 'la duración del tratamiento'],
  ['outcome', 'el resultado de la consulta'],
];

/** What the closure still needs, as phrases for «Para cerrar falta …». xd */
export const missingForClose = (draft: Draft): string[] => REQUIRED.filter(([key]) => blank(draft[key])).map(([, label]) => label);
