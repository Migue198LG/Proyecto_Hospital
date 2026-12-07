// UI-C01 Iniciar sesión: one field for the patient's e-mail or a staff identifier (D-27), recognized by its format.
import { $, show, fieldError, bindEye, bindCaps, busy } from '../ui';
import { login } from './mock';

const form = $<HTMLFormElement>('#form');
const user = $<HTMLInputElement>('#usuario');
const pass = $<HTMLInputElement>('#clave');
const submit = $<HTMLButtonElement>('#entrar');
const alertBox = $('#alerta');
const alertText = $('#alerta-texto');
const netLink = $('#alerta-red');
const done = $('#entro');

const STAFF_START = /^(doc|adm|rec|caj)(-|$)/i;
const STAFF_ID = /^(DOC-[A-Z]{3}-\d{5}|ADM-\d{5}|REC-\d{5}|CAJ-\d{5})$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

const isStaff = (v: string) => STAFF_START.test(v) && !v.includes('@');

// As the user types, the field switches between e-mail and staff identifier.
function syncMode(): void {
  const staff = isStaff(user.value.trim());
  $('#usuario-label').textContent = staff ? 'Identificador institucional' : 'Correo electrónico';
  user.placeholder = staff ? 'DOC-CAR-00001' : 'nombre@correo.com';
  user.classList.toggle('upper', staff);
  user.inputMode = staff ? 'text' : 'email';
  user.autocapitalize = staff ? 'characters' : 'off';
  $('#usuario-ctl').classList.toggle('has-tag', staff);
  show($('#ico-correo'), !staff);
  show($('#ico-personal'), staff);
  show($('#tag-personal'), staff);
  $('#modo').textContent = staff ? 'Acceso de personal. Escriba su identificador institucional.' : '';
}

function showAlert(text: string, network = false): void {
  alertText.textContent = text;
  show(netLink, network);
  show(alertBox, true);
}

user.addEventListener('input', () => {
  syncMode();
  fieldError($('#fld-usuario'), '');
});
pass.addEventListener('input', () => fieldError($('#fld-clave'), ''));
bindEye($<HTMLButtonElement>('#ojo'), [pass]);
bindCaps(pass, $('#caps'));

form.addEventListener('submit', async (e) => {
  e.preventDefault();
  show(alertBox, false);
  show(done, false);
  const v = user.value.trim();
  const staff = isStaff(v);
  const formatOk = staff ? STAFF_ID.test(v.toUpperCase()) : EMAIL.test(v);
  fieldError(
    $('#fld-usuario'),
    formatOk ? '' : staff ? 'El identificador no tiene un formato válido. Escríbalo como en el ejemplo, con guiones.' : 'Escriba un correo completo, por ejemplo nombre@correo.com.',
  );
  fieldError($('#fld-clave'), pass.value ? '' : 'Escriba su contraseña.');
  if (!formatOk) return user.focus();
  if (!pass.value) return pass.focus();

  const r = await busy(submit, 'Entrando…', () => login(v, pass.value));
  if (r.ok) {
    sessionStorage.setItem('portal.sesion', JSON.stringify({ role: r.role, name: r.name }));
    const home: Record<string, string> = { paciente: 'paciente/inicio.html', medico: 'medico/agenda.html' };
    if (home[r.role]) {
      location.href = home[r.role];
      return;
    }
    // The staff portals are built role by role; their sign-in will open the role's home when each is ready.
    $('#entro-texto').textContent = `Entró como ${r.name}. Su inicio se abre aquí cuando el portal de su rol esté listo.`;
    show(done, true);
    return;
  }
  switch (r.error) {
    case 'credenciales':
      pass.value = '';
      return showAlert(staff ? 'El identificador o la contraseña no son correctos. Revíselos e intente de nuevo.' : 'El correo o la contraseña no son correctos. Revíselos e intente de nuevo.');
    case 'desactivada':
      return showAlert(staff ? 'Esta cuenta está desactivada y no puede entrar. Para reactivarla, acuda al hospital.' : 'Su cuenta está desactivada. Para reactivarla, acuda a recepción del hospital.');
    case 'rol_no_autorizado':
      return showAlert('Su cuenta no tiene permiso para entrar al sistema. Si cree que es un error, consulte con la administración del hospital.');
    case 'fuera_de_red':
      return showAlert('Disponible solo desde la red del hospital.', true);
    case 'bloqueada':
      return showAlert('Hubo demasiados intentos fallidos con este dato. Por seguridad, espere 15 minutos e intente de nuevo.');
    case 'temporal':
      // D-136 and D-149: with a temporary password the account can only change it.
      location.href = `cambiar-contrasena.html?cuenta=${staff ? 'personal' : 'paciente'}`;
      return;
    default:
      return showAlert('No se pudo iniciar sesión. Intente de nuevo en unos minutos.');
  }
});

syncMode();
