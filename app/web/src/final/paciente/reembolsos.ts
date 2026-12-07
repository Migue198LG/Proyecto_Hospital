// UI-P08 Seguimiento de reembolsos: every refund of the patient and their minors, by origin, with three steps
// (right to a refund, in process, done). Refunds are processed online, never at the cash desk (D-04; simulated, D-38).
import { cap, clock, longDate, mxn, parseDay, stamp } from './fechas';
import { NOW, type Refund, appointmentNow, doctor, peopleNow, personById, refundDone, refunds, specialty } from './datos';
import { ICON, esc, param, renderHeader } from './portal';

renderHeader('citas');
const main = document.querySelector<HTMLElement>('#contenido')!;
let list: Refund[] = [];
let org = 'todos';
let view: 'lista' | 'detalle' = param('id') ? 'detalle' : 'lista';
let sel = param('id');

const ORIGIN: Record<Refund['origin'], string> = { usted: 'Cancelación de consulta', medico: 'Cancelación del médico', incompleta: 'Reembolso de consulta incompleta' };
/** Ends a sentence with a period unless it already ends with one («a. m.»). */
const dot = (t: string) => (t.endsWith('.') ? t : `${t}.`);
const at = (iso: string) => { const d = new Date(iso); return `${longDate(d)}, ${clock(d.getHours() * 60 + d.getMinutes())}`; };

function head(r: Refund): { title: string; meta: string; tag: string; st: string; cls: string } {
  const a = appointmentNow(r.folio)!;
  const p = personById(a.personId);
  const of = p.kind !== 'self' ? ` de ${p.first}` : '';
  const doc = doctor(a.docId).name;
  const title = r.origin === 'incompleta' ? `Caso ${r.caseId}, cita ${a.folio}${of}` : `Cita ${a.folio}${of}, cancelada por ${r.origin === 'usted' ? 'usted' : 'el médico'}`;
  const meta = `${specialty(a.espId).name} con ${doc.startsWith('Dra.') ? 'la' : 'el'} ${doc}, ${longDate(parseDay(a.day), true)}, ${clock(a.start)}`;
  const ok = refundDone(r);
  return { title, meta, tag: r.origin === 'incompleta' ? 'De consulta incompleta' : '', st: ok ? 'Reembolso realizado' : 'En proceso', cls: ok ? 'done' : '' };
}

function detail(r: Refund): string {
  const a = appointmentNow(r.folio)!;
  const h = head(r);
  const ok = refundDone(r);
  const data: [string, string][] = r.origin === 'incompleta'
    ? [['Pago verificado de la consulta', mxn(a.price)], ['Solicitado', cap(stamp(r.requestedAt, true))], ['Reembolso que le corresponde', `${mxn(r.amount)} (100%), sin importar la anticipación`]]
    : [['Pagado', `${mxn(a.price)}, en línea${a.paidAt ? `, el ${longDate(new Date(a.paidAt))}` : ''}`],
      ['Cancelada', `${cap(stamp(r.requestedAt, true))}${r.origin === 'medico' ? ', por el médico, con aprobación de recepción' : r.pct === 100 ? ', con 48 horas o más de anticipación' : ', de 24 a menos de 48 horas antes'}`],
      ['Reembolso que le corresponde', `${mxn(r.amount)} (${r.pct}%)${r.origin === 'medico' ? ', sin importar la anticipación' : ''}`]];
  const step1 = r.origin === 'incompleta'
    ? `Usted eligió «Solicitar reembolso» el ${at(r.requestedAt)}. Le corresponde el 100% del pago de la consulta: ${mxn(r.amount)}. El caso quedó cerrado.`
    : r.origin === 'medico'
      ? `Recepción aprobó la cancelación de ${doctor(a.docId).name} el ${at(r.requestedAt)}. Cuando el médico cancela, le corresponde el 100%: ${mxn(r.amount)}.`
      : dot(`${r.pct}% de lo pagado, ${mxn(r.amount)}. ${cap(at(r.requestedAt))}`);
  const steps: [string, string, string, string][] = [
    ['Derecho a reembolso', step1, 'Hecho', 'done'],
    ['En proceso', ok ? 'Procesado en línea.' : dot(`El reembolso se está procesando en línea desde las ${clock(new Date(r.requestedAt).getHours() * 60 + new Date(r.requestedAt).getMinutes())}`), ok ? 'Hecho' : 'En curso', ok ? 'done' : ''],
    ['Reembolso realizado', ok ? dot(`Se reembolsaron ${mxn(r.amount)} el ${at(r.doneAt!)}`) : 'Aquí verá la fecha y el monto cuando se confirme.', ok ? 'Hecho' : 'Pendiente', ok ? 'done' : 'off'],
  ];
  return `${list.length > 1 ? '<button type="button" class="lnk" data-lista>Volver a sus reembolsos</button>' : ''}
    <section class="sec" aria-labelledby="s-lista"><div class="sec-head"><h2 id="s-lista" class="plain" tabindex="-1">${ORIGIN[r.origin]}</h2></div>
      <ul class="rows"><li><span><span class="r-name">${esc(h.title)}</span><span class="r-meta">${esc(h.meta)}</span></span><span class="r-end">${h.tag ? `<span class="r-tag">${h.tag}</span>` : ''}<span class="status sm ${h.cls}">${h.st}</span></span></li></ul>
      <dl class="paygrid">${data.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl></section>
    <section class="sec" aria-labelledby="s-pasos"><div class="sec-head"><h2 id="s-pasos" class="plain">Seguimiento</h2></div>
      <ol class="track">${steps.map(([n, t, st, cls], i) => `<li><span class="t-n" aria-hidden="true">${i + 1}</span><span><span class="t-name">${n}</span><span class="t-txt">${esc(t)}</span></span><span class="status sm ${cls}">${st}</span></li>`).join('')}</ol></section>
    <div class="actions">${r.caseId ? `<a class="btn quiet" href="consulta-incompleta.html?caso=${r.caseId}">Ver caso ${r.caseId}</a>` : ''}<a class="link48" href="citas.html?folio=${r.folio}">Ir a Citas</a></div>`;
}

function render(focus = false): void {
  const shown = list.filter((r) => org === 'todos' || r.origin === org);
  const chosen = list.find((r) => r.id === sel) ?? list[0];
  let body = '';
  if (!list.length) {
    body = `<div class="empty">${ICON.empty}<h3>No tiene reembolsos</h3><p>Aquí verá los reembolsos de las citas que usted cancele con anticipación, de las que cancele el médico y de las consultas incompletas en que pida reembolso.</p><a class="link48" href="citas.html">Ver mis citas</a></div>`;
  } else if (view === 'lista') {
    const opt = (v: string, l: string) => `<option value="${v}"${v === org ? ' selected' : ''}>${l}</option>`;
    body = `<section class="sec" aria-labelledby="s-mis"><div class="sec-head"><h2 id="s-mis" class="plain">Sus reembolsos</h2></div>
      <form class="filters" role="search" aria-label="Filtrar reembolsos"><div class="field"><label for="f-org">Origen</label><select id="f-org">${opt('todos', 'Todos')}${opt('usted', 'Cancelada por usted')}${opt('medico', 'Cancelada por el médico')}${opt('incompleta', 'Consulta incompleta')}</select></div></form>
      <p class="count" role="status">${shown.length} de ${list.length} ${list.length === 1 ? 'reembolso' : 'reembolsos'}</p>
      ${shown.length ? '' : '<p class="help">No hay reembolsos con este origen.</p>'}
      <ul class="rows sel">${shown.map((r) => { const h = head(r); return `<li><span><span class="r-name">${esc(h.title)}</span><span class="r-meta">${esc(h.meta)}</span></span><span class="r-end">${h.tag ? `<span class="r-tag">${h.tag}</span>` : ''}<span class="status sm ${h.cls}">${h.st}</span><button type="button" class="lnk" data-ver="${r.id}">Ver detalle<span class="sr"> de ${esc(h.title)}</span></button></span></li>`; }).join('')}</ul></section>`;
  } else if (chosen) {
    body = detail(chosen);
  }
  main.innerHTML = `<a class="back" href="citas.html">Volver a Citas</a><div class="rf"><div class="top"><div class="intro"><h1>Seguimiento de reembolsos</h1><p>${cap(stamp(NOW.toISOString(), true))}</p></div></div>
    <div class="note">${ICON.info}<p>Reembolso de demostración académica: no se realiza ningún movimiento real.</p></div>${body}
    <p class="help">Los reembolsos se procesan en línea. No tiene que ir a caja.</p></div>`;
  if (focus) document.getElementById('s-lista')?.focus();
}

main.addEventListener('change', (e) => { const t = e.target as HTMLSelectElement; if (t.id === 'f-org') { org = t.value; render(); document.getElementById('f-org')?.focus(); } });
main.addEventListener('submit', (e) => e.preventDefault());
main.addEventListener('click', (e) => {
  const el = e.target as HTMLElement;
  const v = el.closest<HTMLElement>('[data-ver]');
  if (v) { sel = v.dataset.ver!; view = 'detalle'; render(true); window.scrollTo(0, 0); }
  else if (el.closest('[data-lista]')) { view = 'lista'; render(); }
});

main.innerHTML = '<p class="wait" role="status">Cargando sus reembolsos…</p>';
refunds()
  .then((r) => {
    const ids = peopleNow().map((p) => p.id);
    list = r.filter((x) => { const a = appointmentNow(x.folio); return a && ids.includes(a.personId); });
    if (sel && !list.some((x) => x.id === sel)) { sel = ''; view = 'lista'; }
    render(view === 'detalle');
    // A refund requested in this session is shown done a few seconds later; refresh while one is in process.
    const pending = () => list.filter((x) => !x.doneAt).length;
    let before = pending();
    if (before) { const t = setInterval(() => { list.forEach(refundDone); if (pending() !== before) { before = pending(); render(); } if (!before) clearInterval(t); }, 4000); }
  })
  .catch(() => {
    main.innerHTML = `<div class="alert" role="alert">${ICON.error}<div><p><b>No se pudo cargar el seguimiento de sus reembolsos.</b> Intente de nuevo en unos minutos.</p><a href="reembolsos.html">Intentar de nuevo</a></div></div>`;
  });
