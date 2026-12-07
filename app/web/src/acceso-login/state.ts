// Owner: team front-acceso (UI-C01). Other teams change this file only through a reviewed PR.
// State of «Iniciar sesión»: what was typed, the field errors and the answer of the server.
export interface LoginAlert {
  text: string;
  network: boolean;
}

export interface LoginState {
  access: string;
  password: string;
  shown: boolean;
  caps: boolean;
  busy: boolean;
  errors: { access?: string; password?: string };
  alert: LoginAlert | undefined;
}

export const state: LoginState = { access: '', password: '', shown: false, caps: false, busy: false, errors: {}, alert: undefined };

// D-27: staff sign in with their institutional identifier; everyone else with an e-mail.
const STAFF_START = /^(doc|adm|rec|caj)(-|$)/i;
const STAFF_ID = /^(DOC-[A-Z]{3}-\d{5}|ADM-\d{5}|REC-\d{5}|CAJ-\d{5})$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

export const isStaff = (value: string): boolean => STAFF_START.test(value.trim()) && !value.includes('@');

export function validate(): boolean {
  const v = state.access.trim();
  const staff = isStaff(v);
  const formatOk = staff ? STAFF_ID.test(v.toUpperCase()) : EMAIL.test(v);
  state.errors = {};
  if (!formatOk) {
    state.errors.access = staff
      ? 'El identificador no tiene un formato válido. Escríbalo como en el ejemplo, con guiones.'
      : 'Escriba un correo completo, por ejemplo nombre@correo.com.';
  }
  if (!state.password) state.errors.password = 'Escriba su contraseña.';
  return formatOk && Boolean(state.password);
}
