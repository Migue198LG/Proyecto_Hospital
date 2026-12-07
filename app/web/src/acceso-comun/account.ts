// Owner: team front-acceso (UI-C01, UI-C04). Other teams change this file only through a reviewed PR.
// Sign-in and the change of a password set by someone else (D-27; D-136; D-150), on /api/auth and /api/me.
import type { ErrorCode, Role } from '../../../shared/contract.js';
import { api, ApiClientError } from '../api.js';

/** Home page of each role once signed in. */
export const HOME: Record<Role, string> = {
  patient: '/final/paciente/inicio.html',
  doctor: '/final/medico/agenda.html',
  receptionist: '/recepcion-llegadas.html',
  cashier: '/caja-venta.html',
  administrator: '/admin-recepcionistas.html',
};

// The doctor portal (Isaac's) still reads this key to know the role; it holds no secret.
const PORTAL_ROLE: Record<Role, string> = { patient: 'paciente', doctor: 'medico', receptionist: 'recepcion', cashier: 'caja', administrator: 'administrador' };
const SESSION = 'portal.sesion';
const PENDING = 'acceso.temporal';

const codeOf = (error: unknown): ErrorCode => (error instanceof ApiClientError ? error.code : 'INTERNAL_ERROR');
const messageOf = (error: unknown): string => (error instanceof Error ? error.message : 'No se pudo completar la operación.');

// The patient portal reads the e-mail back from here, since the profile route does not return it.
function remember(role: Role, name: string, identifier: string | null, email: string | null = null): void {
  sessionStorage.setItem(SESSION, JSON.stringify({ role: PORTAL_ROLE[role], name, identifier, email }));
}

export type LoginResult =
  | { ok: true; role: Role }
  | { ok: false; kind: 'credentials' | 'inactive' | 'network' | 'locked' | 'forbidden' | 'temporary' | 'other'; message: string };

export async function login(access: string, password: string): Promise<LoginResult> {
  try {
    const s = await api.login({ access: access.trim(), password });
    remember(s.role, s.displayName, s.identifier, access.includes('@') ? access.trim().toLowerCase() : null);
    // D-150: a password set by someone else is changed before anything else; the session only allows that change.
    if (s.mustChangePassword) {
      sessionStorage.setItem(PENDING, JSON.stringify({ account: s.identifier ?? access.trim(), staff: s.role !== 'patient' }));
      return { ok: false, kind: 'temporary', message: '' };
    }
    return { ok: true, role: s.role };
  } catch (error) {
    const message = messageOf(error);
    switch (codeOf(error)) {
      case 'LOGIN_FAILED':
      case 'LOGIN_FORMAT_INVALID':
        return { ok: false, kind: 'credentials', message };
      case 'ACCOUNT_INACTIVE':
        return { ok: false, kind: 'inactive', message };
      case 'OUTSIDE_HOSPITAL_NETWORK':
        return { ok: false, kind: 'network', message };
      case 'RATE_LIMITED':
        return { ok: false, kind: 'locked', message };
      case 'FORBIDDEN_ROLE':
        return { ok: false, kind: 'forbidden', message };
      default:
        return { ok: false, kind: 'other', message };
    }
  }
}

export interface PendingChange {
  account: string;
  staff: boolean;
}

/** The account whose password must be changed, as the sign-in left it. */
export function pendingChange(): PendingChange | undefined {
  const raw = sessionStorage.getItem(PENDING);
  if (!raw) return undefined;
  const v: unknown = JSON.parse(raw);
  if (typeof v !== 'object' || v === null) return undefined;
  const account = Reflect.get(v, 'account');
  const staff = Reflect.get(v, 'staff');
  return typeof account === 'string' && typeof staff === 'boolean' ? { account, staff } : undefined;
}

export type ChangeResult = { ok: true; home: string } | { ok: false; kind: 'current' | 'session' | 'other'; message: string };

export async function changeTemporaryPassword(p: PendingChange, current: string, next: string): Promise<ChangeResult> {
  try {
    await api.changePassword(p.staff, { currentPassword: current, newPassword: next, confirmPassword: next });
    sessionStorage.removeItem(PENDING);
    // The change revokes the other sessions; this one stays, so the role's home opens directly.
    const s = await api.session();
    remember(s.role, s.displayName, s.identifier);
    return { ok: true, home: HOME[s.role] };
  } catch (error) {
    const code = codeOf(error);
    const kind = code === 'CURRENT_PASSWORD_WRONG' ? 'current' : code === 'SESSION_INVALID' ? 'session' : 'other';
    return { ok: false, kind, message: messageOf(error) };
  }
}

export async function signOut(): Promise<void> {
  sessionStorage.removeItem(SESSION);
  sessionStorage.removeItem(PENDING);
  await api.logout().catch(() => undefined);
}
