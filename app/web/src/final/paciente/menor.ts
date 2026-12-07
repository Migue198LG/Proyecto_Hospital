// UI-P12 Información del menor: data, health, appointments and services while the guardian's access lasts (D-34; D-67).
// The guardian reports health data with «Reportado por el tutor» only while the minor is under 18; after 18 it is read-only.
// No prescriptions in the portal (D-142). Once the link ended, nothing of the record is shown (D-133).
import { cap, clock, longDate, parseDay } from './fechas';
import { type Appointment, type Health, type Measure, type Purchase, ageOf, addAllergy, appointments, doctor, health, personById, purchases, saveMeasure, service, labOf, withdrawAllergy, SELF_ID } from './datos';
import { ICON, esc, focusLater, param, renderHeader } from './portal';
import { docName, espName, statusTag, whenRange } from './textos';

renderHeader('menores');
const main = document.querySelector<HTMLElement>('#contenido')!;
const id = param('id');

const EDIT = '<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M4 20h4L19 9l-4-4L4 16v4z"/><path d="m14 6 4 4"/></svg>';
const TUT = '<span class="src"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" aria-hidden="true"><circle cx="12" cy="8" r="3.5"/><path d="M5 20c1-3.6 3.8-5.5 7-5.5s6 1.9 7 5.5"/></svg>Reportado por el tutor</span>';
const MED = '<span class="src clin"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="5" y="3.5" width="14" height="17" rx="2"/><path d="M9 9h6M9 13h6M9 17h3"/></svg>Registrado por el médico</span>';
const LOCK = '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><rect x="5" y="10.5" width="14" height="10" rx="2"/><path d="M8.5 10.5V7.5a3.5 3.5 0 0 1 7 0v3"/></svg>';
const short = (iso: string) => new Date(iso).toLocaleDateString('es-MX', { day: '2-digit', month: '2-digit', year: 'numeric' });
const srcText = (m: { src: string; at: string; ctx: string }) => `${m.src === 'pac' ? 'Reportado por el tutor' : 'Registrado por el médico en consulta'} · ${short(m.at)} · ${m.ctx}`;
const SVC_STATE: Record<string, string> = { por_realizar: 'Por realizar', llegada: 'Llegada registrada', realizado: 'Realizado', no_acudio: 'No acudió' };
const SVC_CLS: Record<string, string> = { por_realizar: 'warn', llegada: 'paid', realizado: 'done', no_acudio: 'bad' };

type Kind = 'height' | 'weight';
const st = {
  h: null as Health | null, appts: [] as Appointment[], buys: [] as Purchase[],
  edit: null as null | { k: Kind; draft: string; err: string }, open: { height: false, weight: false },
  aleOpen: false, aleDraft: '', aleErr: '', msg: '', dlg: null as null | string, mot: '', motErr: '',
};

function ended(text: string): void {
  main.innerHTML = `<div class="cols"><div class="form"><a class="back" href="menores.html">Volver a Mis menores</a>
    <div class="top"><div class="intro"><h1>El acceso a este expediente terminó</h1><p>${esc(text)}</p></div></div>
    <div class="ended">${LOCK}<p>No se muestra su información: datos, citas, servicios ni resultados.</p><a class="link48" href="menores.html">Volver a Mis menores</a></div></div></div>`;
}

function measureRow(k: Kind, canEdit: boolean): string {
  const hist = st.h![k];
  const cur = hist[0];
  const fmt = (m: Measure) => (k === 'height' ? `${m.value} cm` : `${m.value.toFixed(1)} kg`);
  const label = k === 'height' ? 'Estatura' : 'Peso';
  const ed = st.edit?.k === k ? st.edit : null;
  const open = st.open[k];
  const prev = hist.slice(1).map((m) => `<li><span>${fmt(m)}</span><span class="pv-src">${esc(srcText(m))}</span></li>`).join('') || '<li><span>Sin valores anteriores</span></li>';
  return `<div class="hrow">
    <span><span class="r-name">${label}: ${cur ? fmt(cur) : 'Sin registrar'}</span><span class="r-meta">${cur ? esc(srcText(cur)) : 'Todavía no hay un valor registrado.'}</span></span>
    <span class="acts">${cur ? (cur.src === 'pac' ? TUT : MED) : ''}${canEdit ? `<button type="button" class="lnk" data-act="edit-m" data-k="${k}" aria-label="Editar ${label.toLowerCase()}">${EDIT}&nbsp;Editar</button>` : ''}<button type="button" class="lnk" data-act="toggle" data-k="${k}" aria-expanded="${open}">${open ? 'Ocultar anteriores' : 'Ver anteriores'}</button></span>
    ${ed ? `<div class="full"><div class="inl"><label for="in-${k}">${k === 'height' ? 'Estatura en centímetros' : 'Peso en kilogramos'}</label><input id="in-${k}" type="text" inputmode="decimal" autocomplete="off" placeholder="${k === 'height' ? '128' : '26.5'}" value="${esc(ed.draft)}" aria-invalid="${!!ed.err}" aria-describedby="err-${k}"><button type="button" class="btn primary" data-act="save-m" data-k="${k}">Guardar</button><button type="button" class="lnk" data-act="cancel-m">Cancelar</button></div><p class="inl-err" id="err-${k}">${esc(ed.err)}</p></div>` : ''}
    ${open ? `<ul class="prev full" aria-label="Valores anteriores de ${label.toLowerCase()}">${prev}</ul>` : ''}
  </div>`;
}

function render(): void {
  const m = personById(id);
  const adult = m.kind === 'adult18';
  const canEdit = !adult;
  const h = st.h!;
  const pron = m.gender === 'Femenino' ? 'ella' : 'él';
  const nac = `${longDate(parseDay(m.birth), true).replace(/^\S+ /, '')} (${ageOf(m)} años)`;
  const citas = st.appts.filter((a) => a.personId === id).sort((x, y) => (y.day + String(y.start).padStart(4, '0')).localeCompare(x.day + String(x.start).padStart(4, '0')));
  const srv = st.buys.filter((p) => p.personId === id).flatMap((p) => p.items.map((it) => ({ p, it }))).sort((x, y) => (y.it.day + y.it.start).localeCompare(x.it.day + x.it.start));
  const dlgA = h.allergies.find((a) => a.id === st.dlg);
  main.innerHTML = `<div class="cols"><div class="form"><a class="back" href="menores.html">Volver a Mis menores</a>
    <div class="top"><div class="intro"><h1>${esc(m.name)}</h1><p>Nació el ${esc(nac)}. Usted es su tutora (${esc(m.relation ?? 'Madre')}).</p></div><span class="status sm ${adult ? 'warn' : ''}">${adult ? 'Ya cumplió 18 años' : 'Vínculo activo'}</span></div>
    ${adult ? `<div class="note">${ICON.info}<div><p><b>Ya cumplió 18 años: debe crear su propia cuenta.</b></p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>${esc(m.first)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso como tutora termina. Mientras tanto puede ver su información, pero ya no puede agendar por ${pron}.</p></div></details></div></div>` : ''}

    <section class="sec" aria-labelledby="dat-t"><div class="sec-head"><h2 id="dat-t" class="plain">Datos</h2></div>
      <dl class="paygrid">
        <div><dt>Nombre</dt><dd>${esc(m.name)}</dd></div>
        <div><dt>Fecha de nacimiento</dt><dd>${esc(nac)}</dd></div>
        <div><dt>CURP</dt><dd><span class="num">${esc(m.curp)}</span></dd></div>
        <div><dt>Género</dt><dd>${esc(m.gender)}</dd></div>
        <div><dt>Tutora</dt><dd>${esc(personById(SELF_ID).name)} (${esc(m.relation ?? 'Madre')})</dd></div>
      </dl>
      <p class="sub">Usted ve de ${esc(m.first)} lo mismo que vería en su propio portal. Para corregir su nombre, fecha de nacimiento o CURP, acuda a recepción.</p>
    </section>

    <section class="sec" aria-labelledby="cli-t"><div class="sec-head"><h2 id="cli-t" class="plain">Datos de salud</h2></div>
      <p class="sub">${canEdit ? 'Cada dato indica quién lo registró y cuándo. Lo que usted reporte no cambia lo que registró su médico, y los valores anteriores se conservan.' : `${esc(m.first)} ya cumplió 18 años: usted puede consultar sus datos de salud, pero ya no reportarlos.`}</p>
      <div role="status">${st.msg ? `<div class="note">${ICON.ok}<div><p><b>Datos guardados.</b> ${esc(st.msg)}</p></div></div>` : ''}</div>
      ${measureRow('height', canEdit)}${measureRow('weight', canEdit)}
      <h3 class="hsub" id="ale-t">Alergias</h3>
      ${h.allergies.length ? `<ul class="rows" aria-labelledby="ale-t">${h.allergies.map((a) => `<li><span><span class="r-name">${esc(a.name)}</span><span class="r-meta">${esc(srcText(a))}</span></span><span class="r-end">${a.src === 'pac' ? TUT + (canEdit ? `<button type="button" class="lnk" data-act="remove" data-id="${a.id}" aria-label="Eliminar la alergia ${esc(a.name)}">Eliminar</button>` : '') : MED}</span></li>`).join('')}</ul>` : '<p class="body">No tiene alergias registradas.</p>'}
      ${!canEdit ? '' : st.aleOpen
        ? `<div class="add-row"><div class="inl"><label for="in-ale">Alergia</label><input id="in-ale" type="text" autocomplete="off" placeholder="Por ejemplo: ibuprofeno" value="${esc(st.aleDraft)}" aria-describedby="err-ale"><button type="button" class="btn primary" data-act="save-ale">Guardar</button><button type="button" class="lnk" data-act="close-ale">Cancelar</button></div><p class="inl-err" id="err-ale">${esc(st.aleErr)}</p></div>`
        : '<div class="add-row"><button type="button" class="lnk" data-act="open-ale"><span aria-hidden="true">+&nbsp;</span>Agregar alergia</button></div>'}
      <h3 class="hsub" id="pad-t">Padecimientos</h3>
      <p class="sub">Los registra su médico durante la consulta; aquí solo se consultan.</p>
      ${h.conditions.length ? `<ul class="rows" aria-labelledby="pad-t">${h.conditions.map((c) => `<li><span><span class="r-name">${esc(c.name)}</span><span class="r-meta">Registrado por el médico en consulta · ${short(c.at)} · ${esc(c.ctx)}</span></span><span class="r-end">${MED}</span></li>`).join('')}</ul>` : '<p class="body">No tiene padecimientos registrados.</p>'}
    </section>

    <section class="sec" aria-labelledby="cit-t"><div class="sec-head"><h2 id="cit-t" class="plain">Citas</h2></div>
      ${citas.length ? `<ul class="rows" aria-labelledby="cit-t">${citas.map((a) => { const t = statusTag(a); return `<li><span><span class="r-name">${esc(espName(a))}, ${esc(docName(a))}, ${esc(doctor(a.docId).office)}</span><span class="r-meta">${esc(cap(whenRange(a)))}</span><span class="r-meta"><a href="citas.html?folio=${encodeURIComponent(a.folio)}">Cita ${esc(a.folio)}</a></span></span><span class="r-end"><span class="status sm ${t.cls}">${esc(t.text)}</span></span></li>`; }).join('')}</ul>` : '<p class="body">No tiene citas registradas.</p>'}
    </section>

    <section class="sec" aria-labelledby="srv-t"><div class="sec-head"><h2 id="srv-t" class="plain">Servicios y resultados</h2></div>
      ${srv.length ? `<ul class="rows" aria-labelledby="srv-t">${srv.map(({ p, it }) => `<li><span><span class="r-name">${esc(service(it.svcId).name)}</span><span class="r-meta">${esc(cap(longDate(parseDay(it.day), true)))}, ${clock(it.start)} a ${clock(it.start + 60)}. ${esc(labOf(it.svcId))}. Folio ${esc(p.folio)}.</span>${it.result ? `<span class="r-meta">Resultado: ${esc(it.result)}</span>` : ''}</span><span class="r-end"><span class="status sm ${SVC_CLS[it.state]}">${SVC_STATE[it.state]}</span></span></li>`).join('')}</ul>` : '<p class="body">No tiene servicios agendados ni resultados.</p>'}
    </section>

    ${canEdit ? `<div class="r-acts"><a class="lnk" href="agendar.html">Agendar consulta para ${esc(m.first)}</a><a class="lnk" href="comprar-servicios.html">Agendar servicio para ${esc(m.first)}</a></div>` : ''}

    ${dlgA ? `<div class="scrim"><div class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t"><h2 id="dlg-t" tabindex="-1">¿Eliminar la alergia «${esc(dlgA.name)}»?</h2>
      <p>Dejará de aparecer entre las alergias de ${esc(m.first)}. No se borra: queda en su historial con el motivo que escriba.</p>
      <div class="field${st.motErr ? ' bad' : ''}"><label for="dlg-mot">Motivo (obligatorio)</label><textarea id="dlg-mot" placeholder="Por ejemplo: ya no la tiene" aria-invalid="${!!st.motErr}" aria-describedby="dlg-err">${esc(st.mot)}</textarea><p class="err" id="dlg-err">${st.motErr ? ICON.fieldErr + esc(st.motErr) : ''}</p></div>
      <div class="dlg-acts"><button type="button" class="btn primary" data-act="confirm-remove">Eliminar</button><button type="button" class="btn quiet" data-act="cancel-remove">Cancelar</button></div></div></div>` : ''}
  </div></div>`;
}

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
  // A guardian edits only while the minor is under 18 (D-67).
  if (personById(id).kind !== 'minor' && ['edit-m', 'save-m', 'open-ale', 'save-ale', 'remove', 'confirm-remove'].includes(b.dataset.act!)) return;
  const first = personById(id).first;
  switch (b.dataset.act) {
    case 'edit-m': { const cur = st.h![k][0]; st.edit = { k, draft: cur ? String(cur.value) : '', err: '' }; st.msg = ''; render(); return focusLater(`#in-${k}`); }
    case 'cancel-m': st.edit = null; break;
    case 'toggle': st.open[k] = !st.open[k]; break;
    case 'save-m': {
      const ed = st.edit!;
      if (!num(ed.draft)) { ed.err = `Escriba ${k === 'height' ? 'la estatura en centímetros' : 'el peso en kilogramos'}, con números y mayor que cero. Por ejemplo: ${k === 'height' ? '128' : '26.5'}.`; render(); return focusLater(`#in-${k}`); }
      const v = parseFloat(ed.draft);
      await saveMeasure(k, v, id);
      st.h = await health(id);
      st.edit = null;
      st.msg = `${k === 'height' ? 'La estatura reportada' : 'El peso reportado'} de ${first} ahora es ${k === 'height' ? v + ' cm' : v.toFixed(1) + ' kg'}.`;
      break;
    }
    case 'open-ale': st.aleOpen = true; st.aleDraft = ''; st.aleErr = ''; st.msg = ''; render(); return focusLater('#in-ale');
    case 'close-ale': st.aleOpen = false; break;
    case 'save-ale': {
      const v = st.aleDraft.trim();
      if (!v) { st.aleErr = 'Escriba el nombre de la alergia.'; render(); return focusLater('#in-ale'); }
      await addAllergy(v, id); st.h = await health(id); st.aleOpen = false; st.msg = `Alergia agregada: ${v}.`; break;
    }
    case 'remove': st.dlg = b.dataset.id!; st.mot = ''; st.motErr = ''; st.msg = ''; render(); return focusLater('#dlg-t');
    case 'cancel-remove': st.dlg = null; break;
    case 'confirm-remove': {
      if (!st.mot.trim()) { st.motErr = 'Escriba el motivo para eliminarla.'; render(); return focusLater('#dlg-mot'); }
      const a = st.h!.allergies.find((x) => x.id === st.dlg);
      await withdrawAllergy(st.dlg!, st.mot.trim(), id); st.h = await health(id); st.dlg = null;
      st.msg = `Se eliminó la alergia ${a?.name ?? ''}; queda en su historial.`; break;
    }
    default: return;
  }
  render();
});

main.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && st.dlg) { const d = st.dlg; st.dlg = null; render(); focusLater(`[data-id="${d}"]`); }
});

const who = personById(id);
if (!who || who.kind === 'self') ended('Esta persona no está vinculada a su cuenta.');
else if (who.endedAt) ended(`${who.name} ya no está vinculado a su cuenta. Su expediente y su historial médico se conservan.`);
else {
  main.innerHTML = '<p class="loading" role="status">Cargando su información…</p>';
  Promise.all([health(id), appointments(), purchases()]).then(([h, a, p]) => { st.h = h; st.appts = a; st.buys = p; render(); }).catch(() => {
    main.innerHTML = `<div class="alert" role="alert">${ICON.error}<div><p><b>No se pudo cargar su información.</b> Intente de nuevo en unos minutos.</p><a href="menor.html?id=${encodeURIComponent(id)}">Intentar de nuevo</a></div></div>`;
  });
}
