// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// Texts of «Información del menor»: genders, who reported a value, measurements and the tone of each status. xd
import type { HealthReporter, PatientGender } from '../../../shared/contract.js';
import { STATUS } from '../paciente-comun/records.js';
import { formatDate } from '../ui/format.js';
import type { Measure } from './state.js';

// Labels as in acceso-registro/components/personal.ts. xd
export const GENDER: Record<PatientGender, string> = { female: 'Femenino', male: 'Masculino', other: 'Otro', undisclosed: 'Prefiero no decir' };

const REPORTER: Record<HealthReporter, string> = {
  patient: 'Reportado por el paciente', guardian: 'Reportado por el tutor', doctor: 'Registrado por el médico en consulta',
};

/** «Reportado por el tutor. Sábado 7 de noviembre de 2026.» as one line of small text. xd */
export const sourceText = (by: HealthReporter, at: string): string => `${REPORTER[by]}. ${formatDate(at)}.`;

export const LABEL: Record<Measure, string> = { height: 'Estatura', weight: 'Peso' };
export const FORM_LABEL: Record<Measure, string> = { height: 'Estatura en centímetros', weight: 'Peso en kilogramos' };
export const EXAMPLE: Record<Measure, string> = { height: '128', weight: '26.5' };

// The ranges the server accepts (routes/healthProfile.ts): height 20 to 260 cm, weight 0.5 to 500 kg. xd
const RANGE: Record<Measure, [number, number]> = { height: [20, 260], weight: [0.5, 500] };
export const MEASURE_HELP: Record<Measure, string> = {
  height: 'Escriba la estatura en centímetros, con números entre 20 y 260. Por ejemplo: 128.',
  weight: 'Escriba el peso en kilogramos, con números entre 0.5 y 500. Por ejemplo: 26.5.',
};

/** The typed value as a number inside the accepted range, or undefined; a decimal comma is read as a point. xd */
export function parseMeasure(k: Measure, draft: string): number | undefined {
  const text = draft.trim().replace(',', '.');
  if (!/^\d+(\.\d+)?$/.test(text)) return undefined;
  const value = Number(text);
  const [low, high] = RANGE[k];
  return value >= low && value <= high ? value : undefined;
}

/** 128 -> «128 cm»; 26 -> «26.0 kg»; 26.25 -> «26.25 kg» (the server keeps two decimals of weight). xd */
export function showMeasure(k: Measure, value: number): string {
  if (k === 'height') return `${value} cm`;
  const two = value.toFixed(2);
  return `${two.endsWith('0') ? value.toFixed(1) : two} kg`;
}

/** Text color of an appointment status; the text itself is always visible. xd */
export function statusTone(text: string): string {
  const no = Number(Object.entries(STATUS).find(([, t]) => t === text)?.[0] ?? 0);
  if (no === 2 || no === 6) return 'text-mint';
  if (no === 1 || no === 8) return 'text-amber';
  return no >= 3 && no <= 5 ? 'text-error' : 'text-ink-soft';
}
