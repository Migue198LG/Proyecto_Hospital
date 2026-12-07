// Owner: team front-recepcion (UI-R03, UI-R04). Other teams change this file only through a reviewed PR.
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
