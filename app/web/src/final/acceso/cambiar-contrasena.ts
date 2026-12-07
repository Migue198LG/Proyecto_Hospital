// Change of a temporary password (D-136; D-149): the only thing an account with a temporary password may do.
import { $, show, fieldError, bindEye, busy } from '../ui';
import { changeTemporaryPassword } from './mock';

const params = new URLSearchParams(location.search);
const account = sessionStorage.getItem('acceso.temporal') ?? (params.get('cuenta') === 'paciente' ? 'lucia.hernandez@correo.com' : 'DOC-CAR-00031');
$('#cuenta').textContent = account;

const nueva = $<HTMLInputElement>('#nueva');
const nueva2 = $<HTMLInputElement>('#nueva2');
const alertBox = $('#alerta');
bindEye($<HTMLButtonElement>('#ojo'), [nueva, nueva2]);
[nueva, nueva2].forEach((i) => i.addEventListener('input', () => {
  fieldError($('#fld-nueva'), '');
  fieldError($('#fld-nueva2'), '');
}));

// Signing out discards the pending change; the temporary password keeps working.
$('#salir').addEventListener('click', () => sessionStorage.removeItem('acceso.temporal'));

$<HTMLFormElement>('#form').addEventListener('submit', async (e) => {
  e.preventDefault();
  show(alertBox, false);
  if (!nueva.value) {
    fieldError($('#fld-nueva'), 'Escriba una contraseña nueva.');
    return nueva.focus();
  }
  if (nueva.value !== nueva2.value) {
    fieldError($('#fld-nueva2'), 'Las contraseñas no coinciden. Escríbala igual en los dos campos.');
    return nueva2.focus();
  }
  const r = await busy($<HTMLButtonElement>('#guardar'), 'Guardando…', () => changeTemporaryPassword(nueva.value));
  if (r.ok) {
    show($('#paso-form'), false);
    show($('#paso-listo'), true);
    $('#h-cambio').textContent = 'Contraseña cambiada';
    $('#h-cambio').focus();
    return;
  }
  if (r.error === 'igual_temporal') {
    fieldError($('#fld-nueva'), 'La contraseña nueva no puede ser igual a la temporal. Escriba otra.');
    return nueva.focus();
  }
  $('#alerta-texto').textContent = 'No se pudo guardar la contraseña. Intente de nuevo en unos minutos; la temporal sigue sirviendo mientras tanto.';
  show(alertBox, true);
});
