// UI-P05 Citas: the patient's and their minors' appointments with filters, and the detail of the chosen one.
// The portal shows no prescription content (D-142): an attended appointment shows only the folio of the printed prescription.
import { cap, clock, groups, longDate, mxn, parseDay, stamp } from './fechas';
import { type Appointment, type Case, NOW, STATUS, ageOf, appointments, cases, doctor, hoursBefore, payBy, peopleNow, personById, refundDone, refundOf, specialty, SELF_ID } from './datos';
import { ICON, esc, param, renderHeader } from './portal';
import { payAction, statusTag } from './textos';

renderHeader('citas');
const main = document.querySelector<HTMLElement>('#contenido')!;

let all: Appointment[] = [];
let cs: Case[] = [];
const f = { per: 'todas', est: 'todos', des: '', has: '' };
let sel = param('folio');

const withDoc = (a: Appointment) => { const n = doctor(a.docId).name; return `${specialty(a.espId).name} con ${n.startsWith('Dra.') ? 'la' : 'el'} ${n}`; };
const whenFull = (a: Appointment) => `${cap(longDate(parseDay(a.day), true))}, ${clock(a.start)} a ${clock(a.start + 120)}`;
const upcoming = (a: Appointment) => a.status === 1 || a.status === 2;
const kidOf = (a: Appointment) => personById(a.personId).kind !== 'self';

function caseLine(c: Case): string {
  if (c.choice === 'seguimiento') return `Caso ${c.id}: agendó su cita de seguimiento sin costo${c.followFolio ? ` (${c.followFolio})` : ''}.`;
  if (c.choice === 'reembolso') { const r = refundOf(c.folio); return `Caso ${c.id}: solicitó reembolso; ${r && refundDone(r) ? 'ya se realizó' : 'está en proceso'}.`; }
  return new Date(c.deadline) > NOW
    ? `Caso ${c.id}: puede reagendarla sin costo hasta el ${stamp(c.deadline)}, o pedir reembolso.`
    : `Caso ${c.id}: pasaron las 48 horas para reagendarla sin costo; solo puede pedir reembolso.`;
}

function extra(a: Appointment): { text: string; late?: boolean } | null {
  if (a.status === 1) return { text: `${payAction(a)}; si no, la cita se cancela.`, late: true };
  if (a.status === 3) return { text: 'Sin pago, sin reembolso' };
  if (a.status === 7) return { text: 'Sin reembolso' };
  if (a.status === 4 || a.status === 5) { const r = refundOf(a.folio); return { text: r ? `Reembolso del ${r.pct}%` : 'Sin reembolso' }; }
  return null;
}

function row(a: Appointment, isSel: boolean): string {
  const p = personById(a.personId);
  const tag = statusTag(a);
  const kid = kidOf(a);
  const c = a.caseId ? cs.find((x) => x.id === a.caseId) : null;
  const who = `${p.name}${kid ? ', menor a su cargo' : ''}${a.free ? ', cita de seguimiento sin costo' : ''}. Folio ${a.folio}`;
  const ex = extra(a);
  const r = refundOf(a.folio);
  const acts = [
    `<button type="button" class="lnk" data-sel="${a.folio}" aria-pressed="${isSel}">Ver detalle<span class="sr"> de la cita ${a.folio}</span></button>`,
    a.free ? `<button type="button" class="lnk" data-orig="${a.free.originFolio}">Ver cita original<span class="sr"> ${a.free.originFolio}</span></button>` : '',
    a.status === 1 ? `<a class="lnk" href="agendar-comprobante.html?folio=${a.folio}">Pagar en línea<span class="sr"> la cita ${a.folio}</span></a>` : '',
    upcoming(a) && hoursBefore(a) > 0 ? `<a class="lnk" href="cancelar.html?folio=${a.folio}">Cancelar cita<span class="sr"> ${a.folio}</span></a>` : '',
    c ? `<a class="lnk" href="consulta-incompleta.html?caso=${c.id}">Ver caso<span class="sr"> de la cita ${a.folio}</span></a>` : '',
    r ? `<a class="lnk" href="reembolsos.html?id=${r.id}">Seguimiento del reembolso<span class="sr"> de la cita ${a.folio}</span></a>` : '',
  ].join('');
  return `<li class="${isSel ? 'is-sel' : ''}"><span>
      <span class="r-name">${esc(withDoc(a))}</span><span class="r-meta">${esc(whenFull(a))}</span><span class="r-meta">${esc(who)}</span>
      ${a.free ? `<span class="r-meta">Ligada a la cita original ${esc(a.free.originFolio)}${a.free.caseId ? ` y al caso ${esc(a.free.caseId)}` : ''}.</span>` : ''}
      ${kid && upcoming(a) ? '<span class="r-meta">Puede cancelar las citas de su menor con las mismas reglas que las suyas.</span>' : ''}
      ${a.prescription ? `<span class="r-meta">Receta ${esc(a.prescription)}.</span>` : ''}
      ${c ? `<span class="r-meta">${esc(caseLine(c))}</span>` : ''}
    </span><span class="r-end">
      <span class="status sm ${tag.cls}">${esc(tag.text)}</span>
      ${a.status === 8 ? '<span class="r-tag">Consulta incompleta</span>' : a.free ? '<span class="r-tag">Seguimiento de consulta incompleta</span>' : ''}
      ${ex ? `<span class="r-extra${ex.late ? ' late' : ''}">${esc(ex.text)}</span>` : ''}
      <span class="r-acts">${acts}</span></span></li>`;
}

function detail(a: Appointment): string {
  const p = personById(a.personId);
  const kid = kidOf(a);
  const doc = doctor(a.docId);
  const c = a.caseId ? cs.find((x) => x.id === a.caseId) : null;
  const r = refundOf(a.folio);
  const det: [string, string, string?][] = [['Estado', statusTag(a).text], ['Paciente', kid ? `${p.name}, ${ageOf(p)} años` : p.name]];
  if (kid) det.push([p.relation === 'Padre' ? 'Tutor' : 'Tutora', personById(SELF_ID).name]);
  det.push(['Especialidad', specialty(a.espId).name], ['Médico', doc.name], ['Fecha', cap(longDate(parseDay(a.day), true))], ['Horario', `${clock(a.start)} a ${clock(a.start + 120)}`]);
  if (upcoming(a) || a.status === 6) det.push(['Consultorio', doc.office]);
  if (a.free) det.push(['Importe', 'Sin costo'], ['Cita original', a.free.originFolio], ...(a.free.caseId ? [['Caso', a.free.caseId] as [string, string]] : []), ['Si la cancela', 'Sin reembolso; pierde la cita sin costo']);
  else if (a.status === 1) det.push(['Importe', mxn(a.price)], ['Línea de captura', groups(a.ref ?? ''), 'num'], ['Pagar antes de', cap(stamp(payBy(a)))]);
  else if (a.status === 3) det.push(['Importe', mxn(a.price)], ['Cancelada', `${cap(stamp(a.cancelledAt!, true))}, al vencer el plazo de pago`], ['Reembolso', 'No aplica: no hubo pago']);
  else if (a.paidAt) det.push(['Pagado', `${mxn(a.price)}, el ${longDate(new Date(a.paidAt))}`]);
  if ((a.status === 4 || a.status === 5) && a.cancelledAt) det.push(['Cancelada', cap(stamp(a.cancelledAt, true))]);
  if (a.status === 5 && a.reason) det.push(['Motivo del médico', a.reason]);
  if (a.status === 4 || a.status === 5) det.push(['Reembolso', r ? `${mxn(r.amount)} (${r.pct}%)` : 'Sin reembolso']);
  if (a.prescription) det.push(['Receta', a.prescription]);
  if (c) {
    det.push(['Caso', c.id], ['Su elección', c.choice === 'seguimiento' ? 'Continuar seguimiento' : c.choice === 'reembolso' ? 'Solicitar reembolso' : 'Pendiente']);
    if (c.followFolio) det.push(['Cita de seguimiento', c.followFolio]);
    if (c.choice === 'reembolso' && r) det.push(['Reembolso', `${refundDone(r) ? 'Realizado' : 'En proceso'}, 100%`]);
  }
  const win = `${clock(a.start - 15)} y ${clock(a.start + 15)}`;
  const note = a.status === 1 || a.status === 2
    ? kid ? `Registre la llegada en recepción entre ${win}, con la identificación oficial de quien acompaña a ${p.first}.` : `Registre su llegada en recepción entre ${win}, con una identificación oficial. Después de las ${clock(a.start + 15)} el sistema marca la cita como «No acudió» y no hay reembolso.`
    : a.status === 3 ? 'La cita no se pagó dentro del plazo de 8 horas y el sistema la canceló; el horario quedó libre. Puede agendar una consulta nueva cuando quiera.'
      : a.status === 4 ? `Canceló en línea antes del inicio de la cita.${r ? ' El reembolso se procesa en línea; siga el avance en «Seguimiento de reembolsos».' : ''}`
        : a.status === 5 ? 'Cuando el médico cancela, le corresponde el reembolso del 100%, que se procesa en línea. Siga el reembolso en «Seguimiento de reembolsos».'
          : a.status === 6 ? 'La receta se le entregó impresa al terminar la consulta. En caja se busca por su folio.'
            : a.status === 7 ? 'No hubo registro de llegada en los 15 minutos de tolerancia. Una cita con «No acudió» no tiene reembolso.'
              : c && !c.choice ? `La consulta${kid ? ` de ${p.first}` : ''} no se pudo completar. ${kid ? 'Como tutora, usted elige' : 'Elija'} seguimiento o reembolso en «Ver caso».`
                : 'La consulta no se pudo completar. La consulta original no se reanuda.';
  const receipt = upcoming(a) || a.status === 6;
  return `<aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t" tabindex="-1">${a.free ? 'Cita de seguimiento sin costo' : receipt ? 'Comprobante de cita' : 'Detalle de la cita'}</h2><span class="folio">Folio ${esc(a.folio)}</span></div>
    <dl>${det.map(([k, v, cls]) => `<div><dt>${esc(k)}</dt><dd${cls ? ` class="${cls}"` : ''}>${esc(v)}</dd></div>`).join('')}</dl>
    <p class="d-note">${esc(note)}</p>
    ${upcoming(a) && !a.free ? '<p class="d-note">Política de cancelación: puede cancelar en línea antes de la hora de inicio; reembolso del 100% con 48 horas o más de anticipación, del 50% de 24 a menos de 48 horas y del 0% con menos de 24 horas.</p>' : ''}
    ${receipt ? '<button type="button" class="btn quiet" data-pdf>Descargar comprobante (PDF)</button>' : ''}</aside>`;
}

function render(focusDoc = false): void {
  const people = peopleNow();
  const hasKids = people.some((p) => p.kind !== 'self');
  if (!all.length) {
    main.innerHTML = `<div class="top"><div class="intro"><h1>Citas</h1></div></div><div class="empty">${ICON.empty}<h3>Aún no tiene citas</h3><p>Aquí verá sus citas próximas y anteriores, con su comprobante y sus cancelaciones.</p><a class="btn primary" href="agendar.html">Agendar consulta</a></div>`;
    return;
  }
  const bad = !!(f.des && f.has && f.des > f.has);
  const vis = all.filter((a) => (f.per === 'todas' || a.personId === f.per) && (f.est === 'todos' || STATUS[a.status] === f.est) && (bad || ((!f.des || a.day >= f.des) && (!f.has || a.day <= f.has))));
  const key = (a: Appointment) => a.day + String(a.start).padStart(4, '0');
  const prox = vis.filter(upcoming).sort((x, y) => key(x).localeCompare(key(y)));
  const ant = vis.filter((a) => !upcoming(a)).sort((x, y) => key(y).localeCompare(key(x)));
  const chosen = vis.find((a) => a.folio === sel) ?? prox[0] ?? ant[0];
  const peopleOpts = people.filter((p) => all.some((a) => a.personId === p.id));
  const opt = (v: string, label: string, cur: string) => `<option value="${esc(v)}"${v === cur ? ' selected' : ''}>${esc(label)}</option>`;

  main.innerHTML = `<div class="top"><div class="intro"><h1>Citas</h1><p>${cap(stamp(NOW.toISOString(), true))}</p></div></div>
  <div class="cols"><div class="form"><div class="list-wrap">
    <form class="filters" role="search" aria-label="Filtrar mis citas">
      ${hasKids ? `<div class="field"><label for="f-per">Persona</label><select id="f-per">${opt('todas', 'Todas las personas', f.per)}${peopleOpts.map((p) => opt(p.id, p.name, f.per)).join('')}</select></div>` : ''}
      <div class="field"><label for="f-est">Estado</label><select id="f-est">${opt('todos', 'Todos los estados', f.est)}${Object.values(STATUS).map((s) => opt(s, s, f.est)).join('')}</select></div>
      <div class="field"><label for="f-des">Desde</label><input id="f-des" type="date" value="${f.des}" aria-invalid="${bad}"${bad ? ' aria-describedby="f-rango-err"' : ''}></div>
      <div class="field"><label for="f-has">Hasta</label><input id="f-has" type="date" value="${f.has}" aria-invalid="${bad}"${bad ? ' aria-describedby="f-rango-err"' : ''}></div>
    </form>
    ${bad ? `<p class="field-err" id="f-rango-err">${ICON.fieldErr}La fecha «Desde» es posterior a la fecha «Hasta». Corrija una de las dos.</p>` : ''}
    <p class="count" role="status">${vis.length} de ${all.length} citas</p></div>
    ${vis.length ? '' : `<div class="empty">${ICON.empty}<h3>No hay citas con estos filtros</h3><p>Cambie la persona, el estado o las fechas.</p><button type="button" class="btn quiet" data-limpiar>Quitar filtros</button></div>`}
    ${prox.length ? `<section class="sec" aria-labelledby="s-prox"><div class="sec-head"><h2 id="s-prox" class="plain">Próximas</h2></div><ul class="rows sel appts-list">${prox.map((a) => row(a, a === chosen)).join('')}</ul></section>` : ''}
    ${ant.length ? `<section class="sec" aria-labelledby="s-ant"><div class="sec-head"><h2 id="s-ant" class="plain">Anteriores</h2></div><ul class="rows sel appts-list">${ant.map((a) => row(a, a === chosen)).join('')}</ul></section>` : ''}
    <div class="note">${ICON.info}<p>Las citas no cambian de fecha: cancelar y agendar otra cita son pasos separados. Puede cancelar en línea antes de que empiece la cita; el reembolso se procesa en línea, sin ir a caja.</p></div>
    <div class="more-actions"><a class="btn quiet" href="reembolsos.html">Seguimiento de reembolsos</a><a class="link48" href="agendar.html">Agendar consulta</a></div>
  </div>${chosen ? detail(chosen) : ''}</div>`;
  if (focusDoc) document.getElementById('doc-t')?.focus();
}

main.addEventListener('change', (e) => {
  const t = e.target as HTMLInputElement;
  const k = ({ 'f-per': 'per', 'f-est': 'est', 'f-des': 'des', 'f-has': 'has' } as Record<string, keyof typeof f>)[t.id];
  if (!k) return;
  f[k] = t.value;
  render();
  document.getElementById(t.id)?.focus();
});
main.addEventListener('submit', (e) => e.preventDefault());
main.addEventListener('click', (e) => {
  const el = e.target as HTMLElement;
  const s = el.closest<HTMLElement>('[data-sel]');
  const o = el.closest<HTMLElement>('[data-orig]');
  if (s) { sel = s.dataset.sel!; render(true); }
  else if (o) { sel = o.dataset.orig!; Object.assign(f, { per: 'todas', est: 'todos', des: '', has: '' }); render(true); }
  else if (el.closest('[data-limpiar]')) { Object.assign(f, { per: 'todas', est: 'todos', des: '', has: '' }); render(); }
  else if (el.closest('[data-pdf]')) window.print();
});

main.innerHTML = '<p class="wait" role="status">Cargando sus citas…</p>';
Promise.all([appointments(), cases()])
  .then(([a, c]) => {
    const ids = peopleNow().map((p) => p.id);
    all = a.filter((x) => ids.includes(x.personId));
    cs = c;
    render(!!sel);
  })
  .catch(() => {
    main.innerHTML = `<div class="top"><div class="intro"><h1>Citas</h1></div></div><div class="alert" role="alert">${ICON.error}<div><p><b>No se pudo cargar su historial de citas.</b> Sus citas no cambiaron. Intente de nuevo en unos minutos.</p><a href="citas.html">Intentar de nuevo</a></div></div>`;
  });
