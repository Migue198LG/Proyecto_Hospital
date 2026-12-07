// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// The two saves of Mi perfil: validate on the page, call the API, and turn each ErrorCode into a Spanish message (D-121; D-150). xd
import { doctorApi } from '../../../api-medico.js';
import { errorCode, errorText } from '../comun/fallo.js';
import { busy } from '../comun/piezas.js';
import { clearPasswordFields, CONTACT_FIELDS, MIN_PASSWORD, PASSWORD_FIELDS, setErrors, state, type FieldKey } from './state.js';
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/** Checks both contact values; true when there is no error. xd */
export function validateContact(): boolean {
  const email = state.values.email.trim();
  const phone = state.values.phone.trim();
  const phoneOk = /^[0-9 +-]+$/.test(phone) && phone.replace(/\D/g, '').length === 10;
  setErrors(CONTACT_FIELDS, {
    ...(EMAIL.test(email) ? {} : { email: 'Escriba un correo válido, como nombre@correo.com.' }),
    ...(phoneOk ? {} : { phone: 'Escriba un teléfono de 10 dígitos, solo con números, espacios o guiones.' }),
  });
  return !CONTACT_FIELDS.some((key) => state.errors[key]);
}

/** Checks the three password values; true when there is no error. xd */
export function validatePassword(): boolean {
  const { current, next, confirm } = state.values;
  const errors: Partial<Record<FieldKey, string>> = {};
  if (!current) errors.current = 'Escriba su contraseña actual.';
  if (next.length < MIN_PASSWORD) errors.next = `La contraseña nueva debe tener al menos ${MIN_PASSWORD} caracteres.`;
  else if (next === current) errors.next = 'La contraseña nueva debe ser distinta de la actual.';
  if (confirm !== next) errors.confirm = 'La confirmación no coincide con la contraseña nueva.';
  setErrors(PASSWORD_FIELDS, errors);
  return !PASSWORD_FIELDS.some((key) => state.errors[key]);
}

export async function saveContact(button: HTMLButtonElement): Promise<void> {
  try {
    await busy(button, 'Guardando…', () => doctorApi.updateContact({ contactEmail: state.values.email.trim(), phone: state.values.phone.trim() }));
    state.contact = { kind: 'ok', text: 'Se guardó su contacto.' };
  } catch (error) {
    state.contact = { kind: 'error', text: `No se guardó su contacto. ${errorText(error)}` };
  }
}

/** Sends the password change; the page redraws with the field errors or the outcome. xd */
export async function savePassword(button: HTMLButtonElement): Promise<void> {
  try {
    await busy(button, 'Cambiando…', () =>
      doctorApi.changePassword({ currentPassword: state.values.current, newPassword: state.values.next, confirmPassword: state.values.confirm }));
    clearPasswordFields();
    state.password = { kind: 'ok', text: 'Se cambió su contraseña.' };
  } catch (error) {
    const code = errorCode(error);
    switch (code) {
      case 'CURRENT_PASSWORD_WRONG':
        state.values.current = '';
        setErrors(PASSWORD_FIELDS, { current: 'La contraseña actual no es correcta.' });
        break;
      case 'VALIDATION_ERROR':
        setErrors(PASSWORD_FIELDS, { next: `Revise la contraseña nueva: al menos ${MIN_PASSWORD} caracteres y distinta de la actual.` });
        break;
      case 'RATE_LIMITED':
        state.password = { kind: 'error', text: 'Demasiados intentos. Espere unos minutos e intente de nuevo.' };
        break;
      default:
        state.password = { kind: 'error', text: `No se cambió su contraseña. ${errorText(error)}` };
    }
  }
}
