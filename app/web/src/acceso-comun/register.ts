// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// Patient self-registration (RN-54; D-60; D-61; D-63) on /api/auth/register.
import type { PatientGender } from '../../../shared/contract.js';
import { api, ApiClientError, isLost } from '../api.js';

export interface NewPatient {
  fullName: string;
  birthDate: string;
  curp: string;
  email: string;
  password: string;
  phone: string;
  gender: string;
  heightCm: number | null;
  weightKg: number | null;
  allergies: string[];
}

export type RegisterResult = { ok: true; healthSaved: boolean } | { ok: false; kind: 'clash' | 'minor' | 'data' | 'unknown' | 'other'; message: string };

const GENDERS: readonly string[] = ['female', 'male', 'other', 'undisclosed'];
const isGender = (g: string): g is PatientGender => GENDERS.includes(g);

/** «María López García»: the last two words are the surnames; with two words, the second is the paternal surname. */
export function splitName(full: string): { firstName: string; lastNamePaternal: string; lastNameMaternal: string | null } {
  const w = full.trim().split(/\s+/);
  if (w.length >= 3) return { firstName: w.slice(0, -2).join(' '), lastNamePaternal: w[w.length - 2] ?? '', lastNameMaternal: w[w.length - 1] ?? null };
  return { firstName: w[0] ?? '', lastNamePaternal: w[1] ?? '', lastNameMaternal: null };
}

function kindOf(error: unknown): 'clash' | 'minor' | 'data' | 'other' {
  if (!(error instanceof ApiClientError)) return 'other';
  switch (error.code) {
    // One generic answer for a CURP or e-mail already in use, so it never reveals which one exists (RNF-11).
    case 'REGISTRATION_NOT_AVAILABLE':
    case 'EMAIL_TAKEN':
    case 'CURP_TAKEN':
      return 'clash';
    case 'REGISTRATION_UNDER_18':
      return 'minor';
    case 'VALIDATION_ERROR':
      return 'data';
    default:
      return 'other';
  }
}

// The registration creates the account; height, weight and allergies are self-reported values (D-61) saved with a short session.
export async function register(p: NewPatient): Promise<RegisterResult> {
  try {
    await api.register({
      ...splitName(p.fullName), birthDate: p.birthDate, curp: p.curp.trim().toUpperCase(), email: p.email.trim(),
      password: p.password, confirmPassword: p.password, phone: p.phone.trim() || null, gender: isGender(p.gender) ? p.gender : null,
    });
  } catch (error) {
    if (!isLost(error)) return { ok: false, kind: kindOf(error), message: error instanceof Error ? error.message : 'No se pudo crear la cuenta.' };
    // D-145: the answer never arrived; signing in with the same data tells whether the account exists before another attempt xd
    const exists = await api.login({ access: p.email.trim(), password: p.password }).then(() => true, () => false);
    if (!exists) return { ok: false, kind: 'unknown', message: 'La respuesta del servidor no llegó y no se encontró la cuenta. Revise su conexión y envíe el formulario otra vez.' };
    await api.logout().catch(() => undefined);
  }
  if (p.heightCm === null && p.weightKg === null && !p.allergies.length) return { ok: true, healthSaved: true };
  try {
    await api.login({ access: p.email.trim(), password: p.password });
    if (p.heightCm !== null || p.weightKg !== null) await api.reportMeasurement({ heightCm: p.heightCm, weightKg: p.weightKg });
    for (const description of p.allergies) await api.addAllergy({ description });
    await api.logout();
    return { ok: true, healthSaved: true };
  } catch {
    await api.logout().catch(() => undefined);
    return { ok: true, healthSaved: false };
  }
}
