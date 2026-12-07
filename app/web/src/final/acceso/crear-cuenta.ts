// UI-C02 Crear cuenta de paciente (RN-54; D-60; D-61; D-63), with "Active su cuenta" for a former linked minor (D-68)
// and the CURP already registered by reception without an account (D-137).
import { $, show, fieldError, bindEye, busy } from '../ui';
import { register } from './servidor';

const CURP = /^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

const form = $<HTMLFormElement>('#form');
const inp = (id: string) => $<HTMLInputElement>('#' + id);
const h1 = $('#h1');
const formerMinor = false; // «Active su cuenta» (D-68) is not on the server yet

// ---------- Views ----------
function view(which: 'form' | 'activar' | 'listo'): void {
  show(form, which === 'form');
  show($('#paso-activar'), which === 'activar');
  show($('#paso-listo'), which === 'listo');
  if (which === 'activar') {
    h1.textContent = 'Active su cuenta';
    $('#lead').textContent = 'Si fue menor vinculado a un tutor y ya cumplió 18 años, escriba su CURP para crear su cuenta con su expediente.';
  } else if (which === 'listo') {
    h1.textContent = 'Cuenta creada';
    $('#lead').textContent = '';
  } else {
    h1.textContent = 'Crear cuenta de paciente';
    $('#lead').textContent = formerMinor ? 'Cree su propia cuenta.' : 'Para agendar consultas y ver sus resultados.';
  }
  h1.focus();
}

// ---------- Allergies (several entries) ----------
const list = $('#alergias');
const tpl = $<HTMLTemplateElement>('#tpl-alergia');
function renumber(): void {
  [...list.children].forEach((row, i) => {
    row.querySelector('input')!.setAttribute('aria-label', `Alergia ${i + 1}`);
    row.querySelector('button')!.setAttribute('aria-label', `Quitar alergia ${i + 1}`);
  });
  $('#agregar-texto').textContent = list.children.length ? 'Agregar otra alergia' : 'Agregar una alergia';
}
function addAllergy(focus = true): void {
  const row = tpl.content.firstElementChild!.cloneNode(true) as HTMLElement;
  row.querySelector('button')!.addEventListener('click', () => {
    const prev = row.previousElementSibling?.querySelector('input');
    row.remove();
    renumber();
    (prev ?? $('#agregar-alergia')).focus();
  });
  list.append(row);
  renumber();
  if (focus) row.querySelector('input')!.focus();
}
$('#agregar-alergia').addEventListener('click', () => addAllergy());
addAllergy(false);

bindEye($<HTMLButtonElement>('#ojo'), [inp('clave'), inp('clave2')]);
inp('curp').addEventListener('input', () => (inp('curp').value = inp('curp').value.toUpperCase()));

// ---------- Former linked minor: "Active su cuenta" (D-68) ----------
document.querySelectorAll<HTMLButtonElement>('[data-activar]').forEach((b) => b.addEventListener('click', () => {
  inp('act-curp').value = '';
  fieldError($('#fld-act'), '');
  show($('#act-salida'), false);
  view('activar');
}));
$('#act-volver').addEventListener('click', () => view('form'));
inp('act-curp').addEventListener('input', () => {
  inp('act-curp').value = inp('act-curp').value.toUpperCase();
  fieldError($('#fld-act'), '');
  show($('#act-salida'), false);
});

$<HTMLButtonElement>('#act-continuar').addEventListener('click', async (e) => {
  const c = inp('act-curp').value.trim();
  if (!CURP.test(c)) return fieldError($('#fld-act'), 'Escriba su CURP completa de 18 caracteres.');
  // D-68 has no server route yet: the activation of a former linked minor is done at reception for now.
  void e;
  fieldError($('#fld-act'), 'Por ahora la activación de un expediente de menor se hace en recepción del hospital, con una identificación oficial.');
  show($('#act-salida'), false);
});

// ---------- Validation ----------
type Err = { id: string; fld: string; label: string; msg: string };

function age(d: number, m: number, y: number): number {
  const now = new Date();
  let a = now.getFullYear() - y;
  if (now.getMonth() + 1 < m || (now.getMonth() + 1 === m && now.getDate() < d)) a -= 1;
  return a;
}

function validate(): Err[] {
  const errs: Err[] = [];
  const add = (id: string, fld: string, label: string, msg: string) => errs.push({ id, fld, label, msg });
  if (!inp('nombre').value.trim()) add('nombre', 'fld-nombre', 'Nombre completo', 'Escriba su nombre completo.');

  const d = Number(inp('dia').value), m = Number($<HTMLSelectElement>('#mes').value), y = Number(inp('anio').value);
  const date = new Date(y, m - 1, d);
  const validDate = d > 0 && m > 0 && y > 1900 && date.getDate() === d && date.getMonth() === m - 1 && date <= new Date();
  if (!inp('dia').value || !m || !inp('anio').value) add('dia', 'fld-nac', 'Fecha de nacimiento', 'Escriba el día, el mes y el año de su nacimiento.');
  else if (!validDate) add('dia', 'fld-nac', 'Fecha de nacimiento', 'Esa fecha no existe. Revise el día, el mes y el año.');
  // RN-54: the website registers adults; a minor is registered by the guardian or by reception (D-67).
  else if (!formerMinor && age(d, m, y) < 18) add('dia', 'fld-nac', 'Fecha de nacimiento', 'Para crear una cuenta debe tener 18 años o más. Un menor se registra desde la cuenta de su tutor o en recepción.');

  if (!CURP.test(inp('curp').value.trim())) add('curp', 'fld-curp', 'CURP', 'La CURP debe tener 18 caracteres, por ejemplo LOGM850315MDFPRR09.');
  if (!EMAIL.test(inp('correo').value.trim())) add('correo', 'fld-correo', 'Correo electrónico', 'Escriba un correo completo, por ejemplo nombre@correo.com.');
  if (!inp('clave').value) add('clave', 'fld-clave', 'Contraseña', 'Escriba una contraseña.');
  else if (inp('clave').value !== inp('clave2').value) add('clave2', 'fld-clave2', 'Confirmar contraseña', 'Las contraseñas no coinciden. Escríbala igual en los dos campos.');

  const h = inp('estatura').value.trim(), p = inp('peso').value.trim();
  if (h && !/^\d{2,3}$/.test(h)) add('estatura', 'fld-estatura', 'Estatura', 'Escriba su estatura solo con números, por ejemplo 165.');
  if (p && !/^\d{1,3}([.,]\d)?$/.test(p)) add('peso', 'fld-peso', 'Peso', 'Escriba su peso solo con números, por ejemplo 72.');
  return errs;
}

const FIELDS = ['fld-nombre', 'fld-nac', 'fld-curp', 'fld-correo', 'fld-clave', 'fld-clave2', 'fld-estatura', 'fld-peso'];

function clearErrors(): void {
  FIELDS.forEach((f) => fieldError($('#' + f), ''));
  show($('#resumen'), false);
  show($('#duplicado'), false);
}

form.addEventListener('submit', async (e) => {
  e.preventDefault();
  clearErrors();
  const errs = validate();
  if (errs.length) {
    errs.forEach((x) => fieldError($('#' + x.fld), x.msg));
    $('#resumen-titulo').textContent = errs.length === 1 ? 'Revise 1 dato antes de continuar:' : `Revise ${errs.length} datos antes de continuar:`;
    $('#resumen-lista').replaceChildren(...errs.map((x) => {
      const li = document.createElement('li');
      const a = document.createElement('a');
      a.href = '#' + x.id;
      a.textContent = x.label;
      li.append(a);
      return li;
    }));
    show($('#resumen'), true);
    $('#resumen').focus();
    return;
  }

  const d = Number(inp('dia').value), m = Number($<HTMLSelectElement>('#mes').value), y = Number(inp('anio').value);
  const two = (n: number) => String(n).padStart(2, '0');
  const height = inp('estatura').value.trim(), weight = inp('peso').value.trim().replace(',', '.');
  const allergies = [...list.querySelectorAll('input')].map((i) => i.value.trim()).filter((v) => v.length > 0);
  const r = await busy($<HTMLButtonElement>('#crear'), 'Creando…', () => register({
    fullName: inp('nombre').value, birthDate: `${y}-${two(m)}-${two(d)}`, curp: inp('curp').value.trim(), email: inp('correo').value.trim(),
    password: inp('clave').value, phone: inp('tel').value, gender: $<HTMLSelectElement>('#genero').value,
    heightCm: height ? Number(height) : null, weightKg: weight ? Number(weight) : null, allergies,
  }));
  if (r.ok) {
    $('#listo-titulo').textContent = 'Su cuenta está lista';
    $('#listo-texto').textContent = r.healthSaved
      ? 'Inicie sesión con su correo y su contraseña para agendar su primera consulta.'
      : 'Inicie sesión con su correo y su contraseña. No se pudieron guardar su estatura, peso o alergias: agréguelos en «Mis datos».';
    view('listo');
    return;
  }
  // The server answers one message for a CURP or e-mail already in use, so it never reveals which one exists (RNF-11).
  if (r.error === 'menor') fieldError($('#fld-nac'), r.message);
  $('#dup-titulo').textContent = r.error === 'no_disponible' ? 'No pudimos crear la cuenta con estos datos.' : 'No se pudo crear la cuenta.';
  $('#dup-texto').textContent = r.message;
  show($('#dup-login'), r.error === 'no_disponible');
  show($('#dup-activar'), false);
  show($('#duplicado'), true);
  $('#duplicado').focus();
});
