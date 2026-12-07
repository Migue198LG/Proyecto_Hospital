// UI-P12 Mis menores: minors linked to the account (D-34), the 18-year notice, unlinking by the guardian only (D-133)
// and «Agregar o vincular menor» by CURP (D-67): a minor already guarded once by this account is relinked with the record;
// an adult or a minor linked to another guardian is rejected.
import { longDate, parseDay } from './fechas';
import { type Appointment, NOW, ageOf, appointments, linkMinor, peopleNow, unlinkMinor } from './datos';
import { ICON, esc, renderHeader } from './portal';
import { espName, when } from './textos';

renderHeader('menores');
const main = document.querySelector<HTMLElement>('#contenido')!;
let all: Appointment[] = [];
let dlg = '';
let doneName = '';
let addOpen = false;
let addOk = '';
let sending = false;
const f = { curp: '', names: '', last1: '', last2: '', birth: '', gender: '', relation: '' };
const err: Record<string, string> = {};
const CURP = /^[A-Z]{4}\d{6}[HM][A-Z]{5}[A-Z0-9]\d$/;

function field(id: keyof typeof f, label: string, input: string, wide = false, hint = ''): string {
  const e = err[id] ?? '';
  return `<div class="field${wide ? ' wide' : ''}${e ? ' bad' : ''}"><label for="a-${id}">${label}</label>${hint ? `<p class="hint" id="a-${id}-h">${hint}</p>` : ''}${input.replace('/>', ` aria-invalid="${!!e}" aria-describedby="${hint ? `a-${id}-h ` : ''}a-${id}-e"/>`).replace('<select ', `<select aria-invalid="${!!e}" aria-describedby="a-${id}-e" `)}<p class="err" id="a-${id}-e">${e ? ICON.fieldErr + esc(e) : ''}</p></div>`;
}

function render(): void {
  const kids = peopleNow().filter((p) => p.kind !== 'self');
  const next = (id: string) => all.filter((a) => a.personId === id && (a.status === 1 || a.status === 2)).sort((x, y) => (x.day + x.start).localeCompare(y.day + y.start))[0];
  const opt = (v: string, cur: string) => `<option${v === cur ? ' selected' : ''}>${v}</option>`;
  const d = kids.find((k) => k.id === dlg);
  main.innerHTML = `<div class="cols"><div class="form">
    <div class="top"><div class="intro"><h1>Mis menores</h1><p>Personas de las que usted es tutora. Puede ver toda su información hasta que creen su propia cuenta y agendar por quienes aún son menores de edad.</p></div></div>
    <div role="status" id="est-msg" tabindex="-1">${doneName ? `<div class="note">${ICON.ok}<div><p><b>Se desvinculó a ${esc(doneName)} de su cuenta.</b> Su expediente y su historial médico se conservan.</p></div></div>` : ''}</div>
    <section class="sec" aria-labelledby="lis-t"><div class="sec-head"><h2 id="lis-t" class="plain" tabindex="-1">Menores vinculados</h2></div>
    ${kids.length ? `<ul class="rows kids-rows" aria-labelledby="lis-t">${kids.map((k) => {
      const adult = k.kind === 'adult18';
      const n = next(k.id);
      const pron = k.gender === 'Femenino' ? 'ella' : 'él';
      return `<li><span><span class="r-name">${esc(k.name)}</span><span class="r-meta">Nació el ${esc(longDate(parseDay(k.birth), true).replace(/^\S+ /, ''))} (${ageOf(k)} años). Usted es su tutora (${esc(k.relation ?? 'Madre')}).</span><span class="r-meta">${n ? `Próxima cita: ${esc(espName(n))}, ${esc(when(n, true).replace(/\.$/, ''))}.` : 'Sin citas próximas.'}</span></span>
        <span class="r-end"><span class="status sm ${adult ? 'warn' : ''}">${adult ? 'Ya cumplió 18 años' : 'Vínculo activo'}</span></span>
        ${adult ? `<div class="note r-full">${ICON.info}<div><p><b>Ya cumplió 18 años: debe crear su propia cuenta.</b></p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>${esc(k.first)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso como tutora termina. Este aviso se queda aquí hasta entonces.</p></div></details></div></div>` : ''}
        <div class="r-acts r-full"><a class="lnk" href="menor.html?id=${k.id}" aria-label="Ver información de ${esc(k.name)}">Ver información</a>
          ${adult ? `<span class="prop">Ya no puede agendar por ${pron}.</span>` : '<a class="lnk" href="agendar.html">Agendar consulta</a><a class="lnk" href="comprar-servicios.html">Agendar servicio</a>'}
          <button type="button" class="lnk" id="unl-${k.id}" data-unlink="${k.id}" aria-label="Desvincular a ${esc(k.name)}">Desvincular</button></div></li>`;
    }).join('')}</ul>` : `<div class="empty">${ICON.empty}<h3>No tiene menores vinculados</h3><p>Aquí aparecen las personas menores de edad vinculadas a su cuenta, para ver su información y agendar por ellas. Agregue uno con «Agregar o vincular menor».</p></div>`}</section>
    <section class="sec" aria-labelledby="add-t"><div class="sec-head"><h2 id="add-t" class="plain">Agregar o vincular menor</h2></div>
      <div role="status">${addOk ? `<div class="note">${ICON.ok}<div><p>${esc(addOk)}</p></div></div>` : ''}</div>
      ${!addOpen ? '<div><button type="button" class="lnk" data-open><span aria-hidden="true">+&#160;</span>Agregar o vincular menor</button></div>' : `
      <p class="sub">Su menor queda vinculado solo a usted. Podrá agendar por él, ver su información y reportar sus datos de salud hasta que cumpla 18 años.</p>
      ${err.form ? `<div class="alert" role="alert" id="add-err" tabindex="-1">${ICON.error}<p>${esc(err.form)}</p></div>` : ''}
      <form class="agrid" id="f-add" novalidate>
        ${field('curp', 'CURP del menor', `<input id="a-curp" type="text" class="upper" maxlength="18" autocomplete="off" placeholder="HEOM180622HDFRRT06" value="${esc(f.curp)}"/>`, true, 'Si desvinculó a un menor por error, escriba aquí su CURP para volver a vincularlo.')}
        ${field('names', 'Nombre(s)', `<input id="a-names" type="text" autocomplete="off" value="${esc(f.names)}"/>`, true)}
        ${field('last1', 'Primer apellido', `<input id="a-last1" type="text" autocomplete="off" value="${esc(f.last1)}"/>`)}
        ${field('last2', 'Segundo apellido (si tiene)', `<input id="a-last2" type="text" autocomplete="off" value="${esc(f.last2)}"/>`)}
        ${field('birth', 'Fecha de nacimiento', `<input id="a-birth" type="date" max="${NOW.toISOString().slice(0, 10)}" value="${esc(f.birth)}"/>`)}
        ${field('gender', 'Género', `<select id="a-gender"><option value="">Elija una opción</option>${['Femenino', 'Masculino', 'Otro', 'Prefiero no decir'].map((v) => opt(v, f.gender)).join('')}</select>`)}
        ${field('relation', 'Parentesco', `<select id="a-relation"><option value="">Elija una opción</option>${['Madre', 'Padre', 'Tutor legal', 'Otro familiar'].map((v) => opt(v, f.relation)).join('')}</select>`)}
        <p class="sub wide">Sus datos de salud los puede agregar después, en su información.</p>
        <div class="add-acts wide"><button type="submit" class="btn primary"${sending ? ' aria-disabled="true"' : ''}>${sending ? 'Agregando…' : 'Agregar menor'}</button><button type="button" class="lnk" data-close>Cancelar</button></div>
      </form>`}</section>
  </div></div>
  ${d ? `<div class="scrim"><section class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t" aria-describedby="dlg-d"><h2 id="dlg-t" tabindex="-1">¿Desvincular a ${esc(d.name)} de su cuenta?</h2>
    <p id="dlg-d">${esc(d.name)} dejará de aparecer en Mis menores y usted ya no podrá ver su información ni agendar por ${d.gender === 'Femenino' ? 'ella' : 'él'}. Su expediente y su historial médico se conservan: no se borra nada.</p>
    <p>Si lo desvincula por error, puede volver a vincularlo escribiendo su CURP en «Agregar o vincular menor».</p>
    <div class="dlg-acts"><button type="button" class="btn primary" data-confirm${sending ? ' aria-disabled="true"' : ''}>Desvincular</button><button type="button" class="btn quiet" data-cancel>Cancelar</button></div></section></div>` : ''}`;
}

function rerenderKeepingNav(): void {
  // The «Mis menores» link in the header disappears when the last minor is unlinked.
  document.querySelector('header.bar')!.innerHTML = '';
  document.querySelector('footer.demo-foot')?.remove();
  renderHeader('menores');
  render();
}

main.addEventListener('input', (e) => {
  const t = e.target as HTMLInputElement;
  const k = t.id.replace('a-', '') as keyof typeof f;
  if (k in f) { f[k] = k === 'curp' ? t.value.toUpperCase() : t.value; delete err[k]; }
});
main.addEventListener('change', (e) => {
  const t = e.target as HTMLSelectElement;
  const k = t.id.replace('a-', '') as keyof typeof f;
  if (k in f) f[k] = t.value;
});
main.addEventListener('submit', async (e) => {
  e.preventDefault();
  if (sending) return;
  for (const k of Object.keys(err)) delete err[k];
  if (!CURP.test(f.curp.trim())) err.curp = 'Escriba la CURP completa de 18 caracteres, por ejemplo HEOM180622HDFRRT06.';
  if (!f.names.trim()) err.names = 'Escriba el nombre o los nombres del menor.';
  if (!f.last1.trim()) err.last1 = 'Escriba el primer apellido del menor.';
  if (!f.birth) err.birth = 'Escriba la fecha de nacimiento.';
  else if (f.birth > NOW.toISOString().slice(0, 10)) err.birth = 'La fecha de nacimiento no puede ser posterior a hoy.';
  if (!f.gender) err.gender = 'Elija el género.';
  if (!f.relation) err.relation = 'Elija el parentesco.';
  const first = ['curp', 'names', 'last1', 'birth', 'gender', 'relation'].find((k) => err[k]);
  if (first) { render(); document.getElementById(`a-${first}`)?.focus(); return; }
  sending = true; render();
  const r = await linkMinor(f).catch(() => null);
  sending = false;
  if (!r) err.form = 'No se pudo agregar al menor. Revise su conexión e intente de nuevo.';
  else if (!r.ok) {
    if (r.error === 'mayor_de_edad') err.curp = 'Esta persona es mayor de edad. Solo puede vincular a menores de 18 años.';
    else if (r.error === 'otro_tutor') err.curp = 'Este menor ya está vinculado a otro tutor. Para cambiarlo, el tutor actual debe desvincularlo primero.';
    else if (r.error === 'ya_vinculado') err.curp = 'Este menor ya está vinculado a su cuenta.';
    else err.birth = 'La fecha de nacimiento no coincide con la registrada para esta CURP. Revísela.';
  } else {
    addOpen = false; doneName = '';
    addOk = r.created ? `Se vinculó a ${r.person.name} a su cuenta.` : `${r.person.name} volvió a quedar vinculado a su cuenta, con su expediente e historial.`;
    Object.assign(f, { curp: '', names: '', last1: '', last2: '', birth: '', gender: '', relation: '' });
    rerenderKeepingNav();
    document.getElementById('lis-t')?.focus();
    return;
  }
  render();
  document.getElementById(err.form ? 'add-err' : err.curp ? 'a-curp' : 'a-birth')?.focus();
});
main.addEventListener('keydown', (e) => {
  // Tab stays inside the open dialog.
  if (dlg && e.key === 'Tab') {
    const f = [...main.querySelectorAll<HTMLElement>('.dlg button')];
    const i = f.indexOf(document.activeElement as HTMLElement);
    if (e.shiftKey && i <= 0) { e.preventDefault(); f[f.length - 1].focus(); } else if (!e.shiftKey && i === f.length - 1) { e.preventDefault(); f[0].focus(); }
  }
});
main.addEventListener('keydown', (e) => { if (dlg && e.key === 'Escape') { const id = dlg; dlg = ''; render(); document.getElementById(`unl-${id}`)?.focus(); } });
main.addEventListener('click', async (e) => {
  const el = e.target as HTMLElement;
  const u = el.closest<HTMLElement>('[data-unlink]');
  if (u) { dlg = u.dataset.unlink!; doneName = ''; render(); document.getElementById('dlg-t')?.focus(); }
  else if (el.closest('[data-cancel]')) { const id = dlg; dlg = ''; render(); document.getElementById(`unl-${id}`)?.focus(); }
  else if (el.closest('[data-confirm]') && !sending) {
    sending = true; render();
    const name = peopleNow().find((p) => p.id === dlg)?.name ?? '';
    const r = await unlinkMinor(dlg).catch(() => ({ ok: false }));
    sending = false; dlg = '';
    doneName = r.ok ? name : '';
    rerenderKeepingNav();
    document.getElementById(r.ok ? 'est-msg' : 'lis-t')?.focus();
  } else if (el.closest('[data-open]')) { addOpen = true; addOk = ''; render(); document.getElementById('a-curp')?.focus(); }
  else if (el.closest('[data-close]')) { addOpen = false; for (const k of Object.keys(err)) delete err[k]; render(); }
});

main.innerHTML = '<p class="wait" role="status">Cargando sus menores…</p>';
appointments().then((a) => { all = a; render(); }).catch(() => {
  main.innerHTML = `<div class="alert" role="alert">${ICON.error}<div><p><b>No se pudo cargar la lista de sus menores.</b> Intente de nuevo en unos minutos.</p><a href="menores.html">Intentar de nuevo</a></div></div>`;
});
