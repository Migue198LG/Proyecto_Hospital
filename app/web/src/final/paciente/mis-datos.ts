// UI-P02 Mis datos: personal data (phone and gender editable), e-mail and password (D-64), and reported health data (D-61; D-66).
// What the doctor recorded in consultation is shown apart and cannot be changed here. Prescriptions are printed at closure (D-142).
import { longDate, parseDay } from './fechas';
import { type Allergy, type Measure, ageOf, addAllergy, changeEmail, changePassword, health, me, saveContact, saveMeasure, withdrawAllergy } from './datos';
import { ICON, esc, focusLater, renderHeader } from './portal';

renderHeader('datos');
const main = document.querySelector<HTMLElement>('#contenido')!;

const EDIT = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20h4L19 9l-4-4L4 16v4z"/><path d="m14 6 4 4"/></svg>';
const PAC = '<span class="src"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="8" r="3.5"/><path d="M5 20c1-3.6 3.8-5.5 7-5.5s6 1.9 7 5.5"/></svg>Reportado por el paciente</span>';
const MED = '<span class="src clin"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="5" y="3.5" width="14" height="17" rx="2"/><path d="M9 9h6M9 13h6M9 17h3"/></svg>Registrado por el médico</span>';
const short = (iso: string) => new Date(iso).toLocaleDateString('es-MX', { day: '2-digit', month: '2-digit', year: 'numeric' });
const srcText = (m: { src: string; at: string; ctx: string }) => `${m.src === 'pac' ? 'Reportado por el paciente' : 'Registrado por el médico en consulta'} · ${short(m.at)} · ${m.ctx}`;

type Kind = 'height' | 'weight';
const st = {
  data: null as null | { name: string; birth: string; curp: string; email: string; phone: string; gender: string; age: number },
  h: null as null | { height: Measure[]; weight: Measure[]; allergies: Allergy[]; conditions: { name: string; at: string; ctx: string }[] },
  telEdit: false, genEdit: false, telErr: '', perMsg: '',
  edit: null as null | { k: Kind; draft: string; err: string }, open: { height: false, weight: false },
  aleOpen: false, aleDraft: '', aleErr: '', msg: '',
  dlg: null as null | string, mot: '', motErr: '',
  mMsg: '', mBad: '', cMsg: '', cBad: '',
};

function measureRow(k: Kind): string {
  const hist = st.h![k];
  const cur = hist[0];
  const fmt = (m: Measure) => (k === 'height' ? `${m.value} cm` : `${m.value.toFixed(1)} kg`);
  const label = k === 'height' ? 'Estatura' : 'Peso';
  const ed = st.edit?.k === k ? st.edit : null;
  const open = st.open[k];
  const prev = hist.slice(1).map((m) => `<li><span>${fmt(m)}</span><span class="pv-src">${esc(srcText(m))}</span></li>`).join('') || '<li><span>Sin valores anteriores</span></li>';
  return `<div class="hrow">
    <span><span class="r-name">${label}: ${cur ? fmt(cur) : 'Sin registrar'}</span><span class="r-meta">${cur ? esc(srcText(cur)) : 'Todavía no hay un valor registrado.'}</span></span>
    <span class="acts">${cur ? (cur.src === 'pac' ? PAC : MED) : ''}<button type="button" class="lnk" data-act="edit-m" data-k="${k}" aria-label="Editar ${label.toLowerCase()}">${EDIT}&nbsp;Editar</button><button type="button" class="lnk" data-act="toggle" data-k="${k}" aria-expanded="${open}">${open ? 'Ocultar anteriores' : 'Ver anteriores'}</button></span>
    ${ed ? `<div class="full"><div class="inl"><label for="in-${k}">${k === 'height' ? 'Estatura en centímetros' : 'Peso en kilogramos'}</label><input id="in-${k}" type="text" inputmode="decimal" autocomplete="off" placeholder="${k === 'height' ? '163' : '64.5'}" value="${esc(ed.draft)}" aria-invalid="${!!ed.err}" aria-describedby="err-${k}"><button type="button" class="btn primary" data-act="save-m" data-k="${k}">Guardar</button><button type="button" class="lnk" data-act="cancel-m">Cancelar</button></div><p class="inl-err" id="err-${k}">${esc(ed.err)}</p></div>` : ''}
    ${open ? `<ul class="prev full" aria-label="Valores anteriores de ${label.toLowerCase()}">${prev}</ul>` : ''}
  </div>`;
}

function render(): void {
  const d = st.data!;
  const h = st.h!;
  const dlgA = h.allergies.find((a) => a.id === st.dlg);
  main.innerHTML = `<div class="cols"><div class="form">
    <div class="top"><div class="intro"><h1>Mis datos</h1><p>Sus datos personales y los datos de salud que usted reporta. Lo que registra su médico en consulta se muestra aparte y no se puede cambiar aquí.</p></div></div>

    <section class="sec" aria-labelledby="per-t"><div class="sec-head"><h2 id="per-t" class="plain">Datos personales</h2></div>
      <dl class="paygrid">
        <div><dt>Nombre</dt><dd>${esc(d.name)}</dd></div>
        <div><dt>Fecha de nacimiento</dt><dd>${esc(longDate(parseDay(d.birth), true).replace(/^\S+ /, ''))} (${d.age} años)</dd></div>
        <div><dt>CURP</dt><dd><span class="num">${esc(d.curp)}</span></dd></div>
        <div><dt>Teléfono</dt>${st.telEdit
          ? `<dd class="editing"><div class="inl"><label class="sr" for="in-tel">Teléfono</label><input id="in-tel" type="tel" inputmode="tel" autocomplete="tel" value="${esc(d.phone)}" aria-invalid="${!!st.telErr}" aria-describedby="tel-err"><button type="button" class="btn primary" data-act="save-tel">Guardar</button><button type="button" class="lnk" data-act="cancel-tel">Cancelar</button></div><p class="inl-err" id="tel-err">${esc(st.telErr)}</p></dd>`
          : `<dd>${esc(d.phone || 'Sin teléfono registrado')}<button type="button" class="lnk ed" data-act="edit-tel" aria-label="Editar teléfono">${EDIT}&nbsp;Editar</button></dd>`}</div>
        <div><dt>Género</dt>${st.genEdit
          ? `<dd class="editing"><div class="inl"><label class="sr" for="in-gen">Género</label><select id="in-gen">${['Femenino', 'Masculino', 'Otro', 'Prefiero no decir'].map((g) => `<option${g === d.gender ? ' selected' : ''}>${g}</option>`).join('')}</select><button type="button" class="btn primary" data-act="save-gen">Guardar</button><button type="button" class="lnk" data-act="cancel-gen">Cancelar</button></div></dd>`
          : `<dd>${esc(d.gender)}<button type="button" class="lnk ed" data-act="edit-gen" aria-label="Editar género">${EDIT}&nbsp;Editar</button></dd>`}</div>
      </dl>
      <p role="status" class="sub">${esc(st.perMsg)}</p>
      <p class="sub">Su nombre, fecha de nacimiento y CURP no se pueden cambiar aquí. Si necesita corregirlos, acuda a recepción del hospital.</p>
    </section>

    <section class="sec" aria-labelledby="acc-t"><div class="sec-head"><h2 id="acc-t" class="plain">Correo y contraseña</h2></div>
      <p class="sub">Su correo es su usuario para iniciar sesión. Para cambiar cualquiera de los dos se pide su contraseña actual.</p>
      <div class="acct">
        <form class="acct-box" id="f-mail" novalidate aria-labelledby="mail-t"><h3 id="mail-t">Cambiar correo</h3>
          <p class="cur">Correo actual: <b>${esc(d.email)}</b></p>
          <div class="field"><label for="m-new">Correo nuevo</label><input id="m-new" type="email" inputmode="email" autocomplete="email" placeholder="nombre@correo.com" class="${st.mBad === 'new' ? 'bad' : ''}" aria-invalid="${st.mBad === 'new'}"></div>
          <div class="field"><label for="m-pw">Contraseña actual</label><input id="m-pw" type="password" autocomplete="current-password" class="${st.mBad === 'pw' ? 'bad' : ''}" aria-invalid="${st.mBad === 'pw'}"></div>
          <div role="status">${st.mMsg ? `<p class="acct-msg ${st.mBad ? 'bad' : 'ok'}">${esc(st.mMsg)}</p>` : ''}</div>
          <div><button type="submit" class="btn primary">Guardar correo</button></div>
        </form>
        <form class="acct-box" id="f-pw" novalidate aria-labelledby="pw-t"><h3 id="pw-t">Cambiar contraseña</h3>
          <p class="cur">Use una contraseña que no use en otros sitios. Debe tener al menos 8 caracteres.</p>
          <div class="field"><label for="c-pw">Contraseña actual</label><input id="c-pw" type="password" autocomplete="current-password" class="${st.cBad === 'pw' ? 'bad' : ''}" aria-invalid="${st.cBad === 'pw'}"></div>
          <div class="field"><label for="c-new">Nueva contraseña</label><input id="c-new" type="password" autocomplete="new-password" class="${st.cBad === 'new' ? 'bad' : ''}" aria-invalid="${st.cBad === 'new'}"></div>
          <div class="field"><label for="c-rep">Confirmar nueva contraseña</label><input id="c-rep" type="password" autocomplete="new-password" class="${st.cBad === 'rep' ? 'bad' : ''}" aria-invalid="${st.cBad === 'rep'}"></div>
          <div role="status">${st.cMsg ? `<p class="acct-msg ${st.cBad ? 'bad' : 'ok'}">${esc(st.cMsg)}</p>` : ''}</div>
          <div><button type="submit" class="btn primary">Guardar contraseña</button></div>
        </form>
      </div>
    </section>

    <section class="sec" aria-labelledby="rep-t"><div class="sec-head"><h2 id="rep-t" class="plain">Datos de salud</h2></div>
      <p class="sub">Cada dato indica quién lo registró y cuándo. Lo que usted reporte no cambia lo que registró su médico, y los valores anteriores se conservan.</p>
      <div role="status">${st.msg ? `<div class="note">${ICON.ok}<div><p><b>Datos guardados.</b> ${esc(st.msg)}</p></div></div>` : ''}</div>
      ${measureRow('height')}${measureRow('weight')}
      <h3 class="hsub" id="ale-t">Alergias</h3>
      ${h.allergies.length ? `<ul class="rows" aria-labelledby="ale-t">${h.allergies.map((a) => `<li><span><span class="r-name">${esc(a.name)}</span><span class="r-meta">${esc(srcText(a))}</span></span><span class="r-end">${a.src === 'pac' ? PAC + `<button type="button" class="lnk" data-act="remove" data-id="${a.id}" aria-label="Eliminar la alergia ${esc(a.name)}">Eliminar</button>` : MED}</span></li>`).join('')}</ul>` : '<p class="body">No tiene alergias registradas.</p>'}
      ${st.aleOpen
        ? `<div class="add-row"><div class="inl"><label for="in-ale">Alergia</label><input id="in-ale" type="text" autocomplete="off" placeholder="Por ejemplo: ibuprofeno" value="${esc(st.aleDraft)}" aria-describedby="err-ale"><button type="button" class="btn primary" data-act="save-ale">Guardar</button><button type="button" class="lnk" data-act="close-ale">Cancelar</button></div><p class="inl-err" id="err-ale">${esc(st.aleErr)}</p></div>`
        : '<div class="add-row"><button type="button" class="lnk" data-act="open-ale"><span aria-hidden="true">+&nbsp;</span>Agregar alergia</button></div>'}
      <h3 class="hsub" id="pad-t">Padecimientos</h3>
      <p class="sub">Los registra su médico durante la consulta; usted los puede consultar aquí, pero no cambiarlos.</p>
      ${h.conditions.length ? `<ul class="rows" aria-labelledby="pad-t">${h.conditions.map((c) => `<li><span><span class="r-name">${esc(c.name)}</span><span class="r-meta">Registrado por el médico en consulta · ${short(c.at)} · ${esc(c.ctx)}</span></span><span class="r-end">${MED}</span></li>`).join('')}</ul>` : '<p class="body">No tiene padecimientos registrados.</p>'}
      <p class="body">Sus recetas se le entregan impresas al terminar cada consulta. Sus citas y sus comprobantes los encuentra en <a href="citas.html">Citas</a>.</p>
    </section>

    ${dlgA ? `<div class="scrim"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t"><h2 id="dlg-t" tabindex="-1">¿Eliminar la alergia «${esc(dlgA.name)}»?</h2>
      <p>Dejará de aparecer entre sus alergias. No se borra: queda en su historial con el motivo que escriba.</p>
      <div class="field${st.motErr ? ' bad' : ''}"><label for="dlg-mot">Motivo (obligatorio)</label><textarea id="dlg-mot" placeholder="Por ejemplo: ya no la tengo" aria-invalid="${!!st.motErr}" aria-describedby="dlg-err">${esc(st.mot)}</textarea><p class="err" id="dlg-err">${st.motErr ? ICON.fieldErr + esc(st.motErr) : ''}</p></div>
      <div class="dlg-acts"><button type="button" class="btn primary" data-act="confirm-remove">Eliminar</button><button type="button" class="btn quiet" data-act="cancel-remove">Cancelar</button></div></div></div>` : ''}
  </div></div>`;
}

const val = (id: string) => (document.getElementById(id) as HTMLInputElement | null)?.value ?? '';
const num = (v: string) => /^\d+(\.\d+)?$/.test(v.trim()) && parseFloat(v) > 0;

main.addEventListener('input', (e) => {
  const t = e.target as HTMLInputElement;
  if (t.id === 'in-ale') st.aleDraft = t.value;
  if (t.id === 'dlg-mot') st.mot = t.value;
  if (st.edit && t.id === `in-${st.edit.k}`) st.edit.draft = t.value;
});

main.addEventListener('click', async (e) => {
  const b = (e.target as HTMLElement).closest<HTMLElement>('[data-act]');
  if (!b) return;
  const k = b.dataset.k as Kind;
  const d = st.data!;
  switch (b.dataset.act) {
    case 'edit-tel': st.telEdit = true; st.perMsg = ''; render(); return focusLater('#in-tel');
    case 'cancel-tel': st.telEdit = false; st.telErr = ''; break;
    case 'save-tel': {
      const v = val('in-tel').trim();
      if (!/^[0-9 +()-]{8,20}$/.test(v) || v.replace(/\D/g, '').length < 10) { st.telErr = 'Escriba un teléfono de 10 dígitos, por ejemplo 55 1234 5678.'; render(); return focusLater('#in-tel'); }
      await saveContact(v, d.gender); d.phone = v; st.telEdit = false; st.telErr = ''; st.perMsg = 'Teléfono guardado.'; break;
    }
    case 'edit-gen': st.genEdit = true; st.perMsg = ''; render(); return focusLater('#in-gen');
    case 'cancel-gen': st.genEdit = false; break;
    case 'save-gen': { const g = val('in-gen'); await saveContact(d.phone, g); d.gender = g; st.genEdit = false; st.perMsg = 'Género guardado.'; break; }
    case 'edit-m': { const cur = st.h![k][0]; st.edit = { k, draft: cur ? String(cur.value) : '', err: '' }; st.msg = ''; render(); return focusLater(`#in-${k}`); }
    case 'cancel-m': st.edit = null; break;
    case 'toggle': st.open[k] = !st.open[k]; break;
    case 'save-m': {
      const ed = st.edit!;
      if (!num(ed.draft)) { ed.err = `Escriba ${k === 'height' ? 'la estatura en centímetros' : 'el peso en kilogramos'}, con números y mayor que cero. Por ejemplo: ${k === 'height' ? '163' : '64.5'}.`; render(); return focusLater(`#in-${k}`); }
      const v = parseFloat(ed.draft);
      await saveMeasure(k, v);
      st.h = await health();
      st.edit = null;
      st.msg = `${k === 'height' ? 'Su estatura reportada' : 'Su peso reportado'} ahora es ${k === 'height' ? v + ' cm' : v.toFixed(1) + ' kg'}.`;
      break;
    }
    case 'open-ale': st.aleOpen = true; st.aleDraft = ''; st.aleErr = ''; st.msg = ''; render(); return focusLater('#in-ale');
    case 'close-ale': st.aleOpen = false; break;
    case 'save-ale': {
      const v = st.aleDraft.trim();
      if (!v) { st.aleErr = 'Escriba el nombre de la alergia.'; render(); return focusLater('#in-ale'); }
      await addAllergy(v); st.h = await health(); st.aleOpen = false; st.msg = `Alergia agregada: ${v}.`; break;
    }
    case 'remove': st.dlg = b.dataset.id!; st.mot = ''; st.motErr = ''; st.msg = ''; render(); return focusLater('#dlg-t');
    case 'cancel-remove': st.dlg = null; break;
    case 'confirm-remove': {
      if (!st.mot.trim()) { st.motErr = 'Escriba el motivo para eliminarla.'; render(); return focusLater('#dlg-mot'); }
      const a = st.h!.allergies.find((x) => x.id === st.dlg);
      await withdrawAllergy(st.dlg!, st.mot.trim()); st.h = await health(); st.dlg = null;
      st.msg = `Se eliminó la alergia ${a?.name ?? ''}; queda en su historial.`; break;
    }
    default: return;
  }
  render();
});

main.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && st.dlg) { st.dlg = null; render(); }
});

main.addEventListener('submit', async (e) => {
  e.preventDefault();
  const f = e.target as HTMLFormElement;
  if (f.id === 'f-mail') {
    const nuevo = val('m-new').trim().toLowerCase();
    const pw = val('m-pw');
    const set = (msg: string, bad: string) => { st.mMsg = msg; st.mBad = bad; render(); if (bad) focusLater(bad === 'new' ? '#m-new' : '#m-pw'); };
    if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(nuevo)) return set('Escriba un correo completo, por ejemplo nombre@correo.com.', 'new');
    if (!pw) return set('Escriba su contraseña actual.', 'pw');
    const r = await changeEmail(nuevo, pw);
    if (!r.ok) return set(r.error === 'clave' ? 'La contraseña actual no es correcta.' : 'Ya existe una cuenta con este correo. Escriba otro.', r.error === 'clave' ? 'pw' : 'new');
    st.data!.email = nuevo;
    return set(`Listo. Desde ahora inicie sesión con ${nuevo}.`, '');
  }
  if (f.id === 'f-pw') {
    const cur = val('c-pw'), nueva = val('c-new'), rep = val('c-rep');
    const set = (msg: string, bad: string) => { st.cMsg = msg; st.cBad = bad; render(); if (bad) focusLater(`#c-${bad === 'pw' ? 'pw' : bad}`); };
    if (!cur) return set('Escriba su contraseña actual.', 'pw');
    if (nueva.length < 8) return set('La nueva contraseña debe tener al menos 8 caracteres.', 'new');
    if (nueva !== rep) return set('Las contraseñas nuevas no coinciden. Escríbala igual en los dos campos.', 'rep');
    const r = await changePassword(cur, nueva);
    if (!r.ok) return set('La contraseña actual no es correcta.', 'pw');
    return set('Listo. Su contraseña cambió.', '');
  }
});

main.innerHTML = '<p class="loading" role="status">Cargando sus datos…</p>';
Promise.all([me(), health()]).then(([m, h]) => {
  st.data = { name: m.person.name, birth: m.person.birth, curp: m.person.curp, email: m.email, phone: m.phone, gender: m.gender, age: ageOf(m.person) };
  st.h = h;
  render();
});
