// Owner: team front-acceso (UI-C02). Other teams change this file only through a reviewed PR.
// State of «Crear cuenta de paciente»: the form, its errors, the step shown and the server's answer.
import { hospitalDay } from '../ui/format.js';
import { curpError } from '../ui/validate.js';

export type FieldId = 'name' | 'day' | 'curp' | 'email' | 'password' | 'password2' | 'height' | 'weight';

export interface RegisterForm {
  name: string;
  day: string;
  month: string;
  year: string;
  curp: string;
  gender: string;
  phone: string;
  email: string;
  password: string;
  password2: string;
  height: string;
  weight: string;
  allergies: string[];
}

export interface RegisterState {
  step: 'form' | 'activate' | 'done';
  form: RegisterForm;
  shown: boolean;
  caps: boolean;
  busy: boolean;
  errors: Partial<Record<FieldId, string>>;
  summary: boolean;
  server: { title: string; text: string; login: boolean } | undefined;
  healthSaved: boolean;
  activation: { curp: string; error: string };
}

export const state: RegisterState = {
  step: 'form',
  form: { name: '', day: '', month: '', year: '', curp: '', gender: '', phone: '', email: '', password: '', password2: '', height: '', weight: '', allergies: [''] },
  shown: false, caps: false, busy: false, errors: {}, summary: false, server: undefined, healthSaved: true,
  activation: { curp: '', error: '' },
};

/** Labels of the error summary, in the order of the form. */
export const LABELS: Record<FieldId, string> = {
  name: 'Nombre completo', day: 'Fecha de nacimiento', curp: 'CURP', email: 'Correo electrónico',
  password: 'Contraseña', password2: 'Confirmar contraseña', height: 'Estatura', weight: 'Peso',
};

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const pad = (n: number): string => String(n).padStart(2, '0');
const daysIn = (m: number, y: number): number => (m === 2 ? (y % 4 === 0 && (y % 100 !== 0 || y % 400 === 0) ? 29 : 28) : [4, 6, 9, 11].includes(m) ? 30 : 31);

/** The birth date as YYYY-MM-DD, or undefined when it does not exist or is in the future. */
export function birthDate(f: RegisterForm): string | undefined {
  const d = Number(f.day), m = Number(f.month), y = Number(f.year);
  if (!Number.isInteger(d) || !Number.isInteger(y) || m < 1 || m > 12 || y < 1900 || d < 1 || d > daysIn(m, y)) return undefined;
  const iso = `${y}-${pad(m)}-${pad(d)}`;
  return iso <= hospitalDay() ? iso : undefined;
}

// Whole years between the birth date and today in the hospital's time zone.
function age(iso: string): number {
  const today = hospitalDay();
  return Number(today.slice(0, 4)) - Number(iso.slice(0, 4)) - (today.slice(5) < iso.slice(5) ? 1 : 0);
}

export function validate(): boolean {
  const f = state.form;
  const e: Partial<Record<FieldId, string>> = {};
  if (!f.name.trim()) e.name = 'Escriba su nombre completo.';
  const birth = birthDate(f);
  if (!f.day || !f.month || !f.year) e.day = 'Escriba el día, el mes y el año de su nacimiento.';
  else if (!birth) e.day = 'Esa fecha no existe. Revise el día, el mes y el año.';
  // RN-54: the website registers adults; a minor is registered by the guardian or by reception (D-67).
  else if (age(birth) < 18) e.day = 'Para crear una cuenta debe tener 18 años o más. Un menor se registra desde la cuenta de su tutor o en recepción.';
  if (curpError(f.curp)) e.curp = 'La CURP debe tener 18 caracteres, por ejemplo LOGM850315MDFPRR09.';
  if (!EMAIL.test(f.email.trim())) e.email = 'Escriba un correo completo, por ejemplo nombre@correo.com.';
  if (!f.password) e.password = 'Escriba una contraseña.';
  else if (f.password.length < 8) e.password = 'La contraseña debe tener al menos 8 caracteres.';
  else if (f.password !== f.password2) e.password2 = 'Las contraseñas no coinciden. Escríbala igual en los dos campos.';
  if (f.height.trim() && !/^\d{2,3}$/.test(f.height.trim())) e.height = 'Escriba su estatura solo con números, por ejemplo 165.';
  if (f.weight.trim() && !/^\d{1,3}([.,]\d)?$/.test(f.weight.trim())) e.weight = 'Escriba su peso solo con números, por ejemplo 72.';
  state.errors = e;
  return Object.keys(e).length === 0;
}
