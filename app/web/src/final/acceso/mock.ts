// Simulated access API for the static final front (3rd delivery). Each function has the shape the real
// Express API will answer with, so wiring the back end later only replaces this file.
// All data are fictional; the password is the public demonstration password of the academic version.

const DEMO_PASSWORD = 'demo-hospital-2026';
const TEMP_PASSWORD = 'Temporal-2026';
const MAX_FAILS = 5; // D-103: 5 failed attempts with the same value block it for 15 minutes

const delay = (ms = 450) => new Promise((r) => setTimeout(r, ms));

export type LoginResult =
  | { ok: true; role: Role; name: string }
  | { ok: false; error: 'credenciales' | 'desactivada' | 'rol_no_autorizado' | 'fuera_de_red' | 'bloqueada' | 'temporal' | 'falla' };

type Role = 'paciente' | 'medico' | 'recepcion' | 'caja' | 'administrador';
type Account = { pass: string; role: Role | 'sin_rol'; name: string; active: boolean; temp?: boolean; offNetwork?: boolean };

const accounts: Record<string, Account> = {
  'lucia.hernandez@correo.com': { pass: DEMO_PASSWORD, role: 'paciente', name: 'Lucía Hernández Ortega', active: true },
  'rodrigo.paredes@correo.com': { pass: DEMO_PASSWORD, role: 'paciente', name: 'Rodrigo Paredes Soto', active: false },
  'ADM-00001': { pass: DEMO_PASSWORD, role: 'administrador', name: 'Administración', active: true },
  'REC-00001': { pass: DEMO_PASSWORD, role: 'recepcion', name: 'Recepción', active: true },
  'CAJ-00001': { pass: DEMO_PASSWORD, role: 'caja', name: 'Caja', active: true },
  'DOC-CAR-00001': { pass: DEMO_PASSWORD, role: 'medico', name: 'Dra. Marisol Treviño Cárdenas', active: true },
  // Simulates a staff sign-in from outside the hospital network (D-41; D-134).
  'REC-00018': { pass: DEMO_PASSWORD, role: 'recepcion', name: 'Recepción', active: true, offNetwork: true },
  'CAJ-00007': { pass: DEMO_PASSWORD, role: 'caja', name: 'Caja', active: false },
  // Temporary password handed over in person (D-136; D-149).
  'DOC-CAR-00031': { pass: TEMP_PASSWORD, role: 'medico', name: 'Dr. Joaquín Ibarra Luna', active: true, temp: true },
};

const fails = new Map<string, { n: number; until: number }>();

export async function login(value: string, password: string): Promise<LoginResult> {
  await delay();
  const key = value.includes('@') ? value.trim().toLowerCase() : value.trim().toUpperCase();
  let f = fails.get(key);
  if (f && f.until > Date.now()) return { ok: false, error: 'bloqueada' };
  if (f && f.until !== 0) f = undefined; // the 15-minute block ended: count again from zero
  const acc = accounts[key];
  // An unknown value gets the same answer as a wrong password: the screen never reveals whether an account exists (RNF-11).
  if (!acc || acc.pass !== password) {
    const n = (f?.n ?? 0) + 1;
    fails.set(key, { n, until: n >= MAX_FAILS ? Date.now() + 15 * 60_000 : 0 });
    return { ok: false, error: n >= MAX_FAILS ? 'bloqueada' : 'credenciales' };
  }
  fails.delete(key);
  if (!acc.active) return { ok: false, error: 'desactivada' };
  if (acc.role === 'sin_rol') return { ok: false, error: 'rol_no_autorizado' };
  if (acc.offNetwork) return { ok: false, error: 'fuera_de_red' };
  if (acc.temp) {
    sessionStorage.setItem('acceso.temporal', key);
    return { ok: false, error: 'temporal' };
  }
  return { ok: true, role: acc.role, name: acc.name };
}

export type ChangeResult = { ok: true } | { ok: false; error: 'igual_temporal' | 'falla' };

export async function changeTemporaryPassword(newPassword: string): Promise<ChangeResult> {
  await delay();
  if (newPassword === TEMP_PASSWORD) return { ok: false, error: 'igual_temporal' };
  sessionStorage.removeItem('acceso.temporal');
  return { ok: true };
}

export type RegisterResult =
  | { ok: true }
  | { ok: false; error: 'curp_con_cuenta' | 'curp_recepcion' | 'curp_exmenor' | 'correo_registrado' | 'falla' };

// The CURP is checked first and the e-mail second (D-60); D-137 and D-68 cover the two other CURP cases.
export async function register(curp: string, email: string): Promise<RegisterResult> {
  await delay();
  const c = curp.toUpperCase();
  if (c === 'MORJ900412HDFRZV05') return { ok: false, error: 'curp_con_cuenta' };
  if (c === 'GAPL750203HDFRRS08') return { ok: false, error: 'curp_recepcion' };
  if (c === 'HEOV081009MDFRRL02') return { ok: false, error: 'curp_exmenor' };
  if (email.toLowerCase() in accounts || email.toLowerCase() === 'javier.morales@correo.com') return { ok: false, error: 'correo_registrado' };
  return { ok: true };
}

export type ActivationResult =
  | { ok: true; name: string; day: number; month: number; year: number }
  | { ok: false; error: 'no_encontrada' | 'con_cuenta' | 'menor_de_18' | 'no_vinculado' };

// D-68: a former linked minor who turned 18 activates an account with the CURP of their record.
export async function findFormerMinor(curp: string): Promise<ActivationResult> {
  await delay();
  const c = curp.toUpperCase();
  if (c === 'HEOV081009MDFRRL02') return { ok: true, name: 'Valeria Hernández Ortega', day: 9, month: 10, year: 2008 };
  if (c === 'HEOD120305HDFRRN04') return { ok: false, error: 'menor_de_18' };
  if (c === 'MORJ900412HDFRZV05') return { ok: false, error: 'con_cuenta' };
  if (c === 'GAPL750203HDFRRS08') return { ok: false, error: 'no_vinculado' };
  return { ok: false, error: 'no_encontrada' };
}

export type PaymentLookup =
  | { ok: true; status: 'pendiente' | 'pagada' | 'cancelada'; amount: number; deadline: string }
  | { ok: false; error: 'no_encontrada' };

const appointments: Record<string, { ref: string; status: 'pendiente' | 'pagada' | 'cancelada' }> = {
  'CIT-2026-004812': { ref: '04827716339022145081', status: 'pendiente' },
  'CIT-2026-004700': { ref: '04827716339022144700', status: 'pagada' },
  'CIT-2026-004650': { ref: '04827716339022144650', status: 'cancelada' },
};

// D-139: the public page shows only status, amount, and deadline; a wrong folio or reference gets one message.
export async function findPayment(folio: string, reference: string): Promise<PaymentLookup> {
  await delay();
  const a = appointments[folio.trim().toUpperCase()];
  if (!a || a.ref !== reference.replace(/\s+/g, '')) return { ok: false, error: 'no_encontrada' };
  return { ok: true, status: a.status, amount: 850, deadline: 'Hoy, 6:00 p. m.' };
}

// D-38 and D-138: the payment is simulated; a rejected payment records nothing.
export async function pay(folio: string, outcome: 'aprobado' | 'rechazado'): Promise<{ ok: boolean }> {
  await delay(700);
  const a = appointments[folio.trim().toUpperCase()];
  if (!a || outcome === 'rechazado') return { ok: false };
  a.status = 'pagada';
  return { ok: true };
}
