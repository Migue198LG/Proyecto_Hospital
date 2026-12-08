// Owner: front teams (reception, cashier and administration). Changes through a reviewed PR.
// Format checks shared by the registration forms; the server checks them again and has the last word.
const CURP = /^[A-Z]{4}\d{6}[HMX][A-Z]{5}[A-Z0-9]\d$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export const required = (value: string, text: string): string | undefined => (value.trim() ? undefined : text);
export const curpError = (value: string): string | undefined =>
  CURP.test(value.trim().toUpperCase()) ? undefined : 'Escriba una CURP de 18 caracteres con el formato oficial.';
export const optionalEmailError = (value: string): string | undefined =>
  !value.trim() || EMAIL.test(value.trim()) ? undefined : 'Escriba un correo válido o déjelo vacío.';
export const orNull = (value: string): string | null => value.trim() || null;

/** Text under a temporary password the server generated; the page shows it once and never stores it. */
export const ONCE_TEXT = 'Entréguela a la persona. Se muestra una sola vez y deberá cambiarla al entrar.';

// A telephone is optional; when written, 10 to 15 digits with spaces, dashes or a leading + (the column holds 20 characters) xd
export const optionalPhoneError = (value: string): string | undefined => {
  const v = value.trim();
  if (!v) return undefined;
  const digits = v.replace(/\D/g, '').length;
  return /^\+?[\d\s-]+$/.test(v) && digits >= 10 && digits <= 15 ? undefined : 'Escriba un teléfono de 10 dígitos (puede llevar lada) o déjelo vacío.';
};

/** Whole years from a YYYY-MM-DD birth date to `today` (also YYYY-MM-DD, the hospital's day). */
export function yearsOld(birth: string, today: string): number {
  const years = Number(today.slice(0, 4)) - Number(birth.slice(0, 4));
  return today.slice(5) < birth.slice(5) ? years - 1 : years;
}
