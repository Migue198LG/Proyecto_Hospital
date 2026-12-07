// Access screens on the real API: same result shapes the screens used with the simulated data, now from /api/auth and /api/me.
import type { PatientGender, Role } from '../../../../shared/contract.js';
import { api, ApiClientError } from '../../api.js';

export type PortalRole = 'paciente' | 'medico' | 'recepcion' | 'caja' | 'administrador';

const ROLE: Record<Role, PortalRole> = {
  patient: 'paciente', doctor: 'medico', receptionist: 'recepcion', cashier: 'caja', administrator: 'administrador',
};

/** Home page of each role once signed in. */
export const HOME: Record<PortalRole, string> = {
  paciente: '/final/paciente/inicio.html',
  medico: '/final/medico/agenda.html',
  recepcion: '/recepcion-llegadas.html',
  caja: '/caja-venta.html',
  administrador: '/admin-recepcionistas.html',
};

const SESSION = 'portal.sesion';
const PENDING = 'acceso.temporal';

const code = (e: unknown): string => (e instanceof ApiClientError ? e.code : 'INTERNAL_ERROR');

export type LoginResult =
  | { ok: true; role: PortalRole; name: string }
  | { ok: false; error: 'credenciales' | 'desactivada' | 'rol_no_autorizado' | 'fuera_de_red' | 'bloqueada' | 'temporal' | 'falla'; message?: string };

export async function login(value: string, password: string): Promise<LoginResult> {
  try {
    const s = await api.login({ access: value.trim(), password });
    const role = ROLE[s.role];
    sessionStorage.setItem(SESSION, JSON.stringify({ role, name: s.displayName, identifier: s.identifier, email: value.includes('@') ? value.trim().toLowerCase() : null }));
    // D-150: a password set by someone else is changed before anything else; the session only allows that change.
    if (s.mustChangePassword) {
      sessionStorage.setItem(PENDING, JSON.stringify({ account: s.identifier ?? value.trim(), staff: role !== 'paciente' }));
      return { ok: false, error: 'temporal' };
    }
    return { ok: true, role, name: s.displayName };
  } catch (e) {
    switch (code(e)) {
      case 'LOGIN_FAILED':
      case 'LOGIN_FORMAT_INVALID':
        return { ok: false, error: 'credenciales' };
      case 'ACCOUNT_INACTIVE':
        return { ok: false, error: 'desactivada' };
      case 'OUTSIDE_HOSPITAL_NETWORK':
        return { ok: false, error: 'fuera_de_red' };
      case 'RATE_LIMITED':
        return { ok: false, error: 'bloqueada' };
      case 'FORBIDDEN':
        return { ok: false, error: 'rol_no_autorizado' };
      default:
        return { ok: false, error: 'falla', message: e instanceof Error ? e.message : undefined };
    }
  }
}

/** Account whose password must be changed, as left by the sign-in. */
export function pendingChange(): { account: string; staff: boolean } | null {
  const raw = sessionStorage.getItem(PENDING);
  if (!raw) return null;
  const v: unknown = JSON.parse(raw);
  if (typeof v !== 'object' || v === null) return null;
  const account = Reflect.get(v, 'account');
  const staff = Reflect.get(v, 'staff');
  return typeof account === 'string' && typeof staff === 'boolean' ? { account, staff } : null;
}

export type ChangeResult = { ok: true; home: string } | { ok: false; error: 'actual_incorrecta' | 'igual_temporal' | 'sin_sesion' | 'falla'; message?: string };

export async function changeTemporaryPassword(current: string, next: string): Promise<ChangeResult> {
  const p = pendingChange();
  if (!p) return { ok: false, error: 'sin_sesion' };
  if (next === current) return { ok: false, error: 'igual_temporal' };
  try {
    await api.changePassword(p.staff, { currentPassword: current, newPassword: next, confirmPassword: next });
    sessionStorage.removeItem(PENDING);
    // The change revokes the other sessions; this one stays, so the role's home opens directly.
    const s = await api.session();
    const role = ROLE[s.role];
    sessionStorage.setItem(SESSION, JSON.stringify({ role, name: s.displayName, identifier: s.identifier }));
    return { ok: true, home: HOME[role] };
  } catch (e) {
    const c = code(e);
    if (c === 'CURRENT_PASSWORD_WRONG') return { ok: false, error: 'actual_incorrecta' };
    if (c === 'SESSION_INVALID') return { ok: false, error: 'sin_sesion' };
    return { ok: false, error: 'falla', message: e instanceof Error ? e.message : undefined };
  }
}

export async function signOut(): Promise<void> {
  sessionStorage.removeItem(SESSION);
  sessionStorage.removeItem(PENDING);
  await api.logout().catch(() => undefined);
}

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

export type RegisterResult = { ok: true; healthSaved: boolean } | { ok: false; error: 'no_disponible' | 'menor' | 'datos' | 'falla'; message: string };

const GENDERS: readonly string[] = ['female', 'male', 'other', 'undisclosed'];
const isGender = (g: string): g is PatientGender => GENDERS.includes(g);

/** «María López García»: the last two words are the surnames; with two words, the second is the paternal surname. */
export function splitName(full: string): { firstName: string; lastNamePaternal: string; lastNameMaternal: string | null } {
  const w = full.trim().split(/\s+/);
  if (w.length >= 3) return { firstName: w.slice(0, -2).join(' '), lastNamePaternal: w[w.length - 2] ?? '', lastNameMaternal: w[w.length - 1] ?? null };
  return { firstName: w[0] ?? '', lastNamePaternal: w[1] ?? '', lastNameMaternal: null };
}

// The registration creates the account; height, weight and allergies are self-reported values (D-61) saved with the new session.
export async function register(p: NewPatient): Promise<RegisterResult> {
  try {
    await api.register({
      ...splitName(p.fullName), birthDate: p.birthDate, curp: p.curp.toUpperCase(), email: p.email.trim(),
      password: p.password, confirmPassword: p.password, phone: p.phone.trim() || null, gender: isGender(p.gender) ? p.gender : null,
    });
  } catch (e) {
    const message = e instanceof Error ? e.message : 'No se pudo crear la cuenta.';
    const c = code(e);
    if (c === 'REGISTRATION_NOT_AVAILABLE') return { ok: false, error: 'no_disponible', message };
    if (c === 'REGISTRATION_UNDER_18') return { ok: false, error: 'menor', message };
    if (c === 'VALIDATION_ERROR') return { ok: false, error: 'datos', message };
    return { ok: false, error: 'falla', message };
  }
  const wantsHealth = p.heightCm !== null || p.weightKg !== null || p.allergies.length > 0;
  if (!wantsHealth) return { ok: true, healthSaved: true };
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
