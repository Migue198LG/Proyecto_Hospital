// Change of a password set by someone else (D-136; D-149; D-150): the only thing such an account may do, on the real API.
import { $, show, fieldError, bindEye, busy } from '../ui';
import { changeTemporaryPassword, pendingChange, signOut } from './servidor';

const pending = pendingChange();
if (!pending) location.replace('iniciar-sesion.html');
$('#cuenta').textContent = pending?.account ?? '';

const actual = $<HTMLInputElement>('#actual');
const nueva = $<HTMLInputElement>('#nueva');
const nueva2 = $<HTMLInputElement>('#nueva2');
const alertBox = $('#alerta');
bindEye($<HTMLButtonElement>('#ojo'), [nueva, nueva2]);
[actual, nueva, nueva2].forEach((i) => i.addEventListener('input', () => {
  fieldError($('#fld-actual'), '');
  fieldError($('#fld-nueva'), '');
  fieldError($('#fld-nueva2'), '');
}));

// Signing out discards the pending change; the temporary password keeps working.
$('#salir').addEventListener('click', (e) => {
  e.preventDefault();
  void signOut().then(() => location.assign('iniciar-sesion.html'));
});

$<HTMLFormElement>('#form').addEventListener('submit', async (e) => {
  e.preventDefault();
  show(alertBox, false);
  if (!actual.value) {
    fieldError($('#fld-actual'), 'Escriba la contraseña temporal.');
    return actual.focus();
  }
  if (nueva.value.length < 8) {
    fieldError($('#fld-nueva'), nueva.value ? 'La contraseña nueva debe tener al menos 8 caracteres.' : 'Escriba una contraseña nueva.');
    return nueva.focus();
  }
  if (nueva.value !== nueva2.value) {
    fieldError($('#fld-nueva2'), 'Las contraseñas no coinciden. Escríbala igual en los dos campos.');
    return nueva2.focus();
  }
  const r = await busy($<HTMLButtonElement>('#guardar'), 'Guardando…', () => changeTemporaryPassword(actual.value, nueva.value));
  if (r.ok) {
    show($('#paso-form'), false);
    show($('#paso-listo'), true);
    $<HTMLAnchorElement>('#paso-listo a').href = r.home;
    $('#h-cambio').textContent = 'Contraseña cambiada';
    $('#h-cambio').focus();
    return;
  }
  if (r.error === 'actual_incorrecta') {
    fieldError($('#fld-actual'), 'La contraseña temporal no es correcta.');
    return actual.focus();
  }
  if (r.error === 'igual_temporal') {
    fieldError($('#fld-nueva'), 'La contraseña nueva no puede ser igual a la temporal. Escriba otra.');
    return nueva.focus();
  }
  if (r.error === 'sin_sesion') {
    location.assign('iniciar-sesion.html');
    return;
  }
  $('#alerta-texto').textContent = r.message ?? 'No se pudo guardar la contraseña. Intente de nuevo en unos minutos; la temporal sigue sirviendo mientras tanto.';
  show(alertBox, true);
});
