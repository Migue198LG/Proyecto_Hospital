// Role landing pages and the session of the current tab (SPEC-009, UI-C01/UI-C03). xd
import type { Role, SessionInfo } from '../../../shared/contract.js';
import { api } from '../api.js';
import { clearPatientState } from './session.js';

// Screen each role lands on after signing in (the screens that exist today) xd
const ROLE_HOME: Record<Role, string> = {
  patient: '/',
  doctor: '/medico.html',
  receptionist: '/recepcion.html',
  cashier: '/caja.html',
  administrator: '/admin.html',
};

export const ROLE_LABEL: Record<Role, string> = {
  patient: 'Paciente',
  doctor: 'Médico',
  receptionist: 'Recepción',
  cashier: 'Caja',
  administrator: 'Administración',
};

export function homeFor(role: Role): string {
  return ROLE_HOME[role];
}

let current: Promise<SessionInfo> | undefined;

// One session request per page load; a 401 sends the page to the sign-in screen (see api.ts); a person who must change the password goes to UI-C05 (D-150) xd
export function currentSession(): Promise<SessionInfo> {
  current ??= api.session().then((info) => {
    if (info.mustChangePassword && location.pathname !== '/login.html') location.assign('/login.html?cambiar=1');
    return info;
  });
  return current;
}

// Ends the session on the server and goes to the sign-in screen; a network failure keeps the person on the page xd
export async function signOut(): Promise<void> {
  await api.logout();
  clearPatientState();
  location.assign('/login.html');
}
