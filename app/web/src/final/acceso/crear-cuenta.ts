// UI-C02 Crear cuenta de paciente (RN-54; D-60; D-61; D-63), with "Active su cuenta" for a former linked minor (D-68)
// and the CURP already registered by reception without an account (D-137).
import { $, show, fieldError, bindEye, busy } from '../ui';
import { register, findFormerMinor } from './mock';

const CURP = /^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/;
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

const form = $<HTMLFormElement>('#form');
const inp = (id: string) => $<HTMLInputElement>('#' + id);
const h1 = $('#h1');
let formerMinor = false; // the form was opened from "Active su cuenta"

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
  const r = await busy(e.currentTarget as HTMLButtonElement, 'Buscando…', () => findFormerMinor(c));
  if (r.ok) {
    formerMinor = true;
    // Name and date of birth come from the record and cannot be changed here.
    inp('nombre').value = r.name;
    inp('dia').value = String(r.day);
    $<HTMLSelectElement>('#mes').value = String(r.month);
    inp('anio').value = String(r.year);
    ['nombre', 'dia', 'anio'].forEach((id) => (inp(id).readOnly = true));
    $<HTMLSelectElement>('#mes').disabled = true;
    $('#fld-nombre').classList.add('ro');
    $('#fld-nac').classList.add('ro');
    inp('curp').value = c;
    inp('curp').readOnly = true;
    show($('#exp-help'), true);
    show($('#aviso-activar'), false);
    show($('#aviso-menor'), true);
    show($('#duplicado'), false);
    view('form');
    $('#lead').textContent = `${r.name.split(' ')[0]}, cree su propia cuenta.`;
    return;
  }
  const out = {
    no_encontrada: ['No encontramos un expediente con esa CURP.', '', 'Cree una cuenta nueva'],
    con_cuenta: ['Ya existe una cuenta de paciente ligada a esta CURP.', 'iniciar-sesion.html', 'Iniciar sesión'],
    menor_de_18: ['Todavía no puede crear su cuenta: podrá hacerlo al cumplir 18 años. Mientras tanto, su tutor administra su información.', '', ''],
    no_vinculado: ['Esta CURP no corresponde a un menor vinculado a un tutor.', '', 'Cree una cuenta nueva'],
  }[r.error];
  fieldError($('#fld-act'), out[0]);
  const link = $<HTMLAnchorElement>('#act-link');
  link.textContent = out[2];
  link.href = out[1] || '#';
  link.onclick = out[1] ? null : (ev) => { ev.preventDefault(); view('form'); };
  show($('#act-salida'), !!out[2]);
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

  const r = await busy($<HTMLButtonElement>('#crear'), 'Creando…', () => register(inp('curp').value.trim(), inp('correo').value.trim()));
  if (r.ok) {
    $('#listo-titulo').textContent = formerMinor ? 'Su cuenta quedó vinculada a su expediente; el acceso de su tutor terminó.' : 'Su cuenta está lista';
    $('#listo-texto').textContent = formerMinor ? 'Desde ahora usted administra sus citas y su información. Inicie sesión con su correo.' : 'Inicie sesión con su correo y su contraseña para agendar su primera consulta.';
    view('listo');
    return;
  }
  const dup = {
    curp_con_cuenta: ['curp', 'Ya existe una cuenta de paciente ligada a esta CURP.', 'Cada paciente tiene una sola cuenta. Inicie sesión con ella; si no recuerda su correo, acuda a recepción del hospital.', 'Ya existe una cuenta de paciente ligada a esta CURP.'],
    curp_recepcion: ['curp', 'Usted ya está registrado en el hospital.', 'Para activar su acceso al portal con ese mismo registro, acuda a recepción con una identificación oficial. No se creó una cuenta nueva.', 'Esta CURP ya está registrada en el hospital.'],
    curp_exmenor: ['curp', 'Ya tiene un expediente como menor vinculado a un tutor.', 'Si ya cumplió 18 años, cree su cuenta desde «Active su cuenta» para conservar su expediente.', 'Esta CURP pertenece a un expediente de menor vinculado.'],
    correo_registrado: ['correo', 'Ya existe una cuenta con este correo.', 'Inicie sesión con él o escriba otro correo.', 'Ya existe una cuenta con este correo.'],
    falla: ['', 'No se pudo crear la cuenta.', 'Intente de nuevo en unos minutos.', ''],
  }[r.error];
  if (dup[0]) fieldError($('#fld-' + dup[0]), dup[3]);
  $('#dup-titulo').textContent = dup[1];
  $('#dup-texto').textContent = dup[2];
  show($('#dup-login'), r.error === 'curp_con_cuenta' || r.error === 'correo_registrado');
  show($('#dup-activar'), r.error === 'curp_exmenor');
  show($('#duplicado'), true);
  $('#duplicado').focus();
});
