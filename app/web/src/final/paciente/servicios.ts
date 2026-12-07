// UI-P11 Servicios: every service bought for the patient and their minors, with place, technician, arrival and result.
// Services are paid when bought and are neither cancelable nor refundable (D-78; D-83); one service takes one hour.
import { cap, clock, longDate, mxn, parseDay, stamp } from './fechas';
import { NOW, type Purchase, type ServiceItem, labOf, peopleNow, personById, purchases, service } from './datos';
import { ICON, esc, renderHeader } from './portal';

renderHeader('servicios');
const main = document.querySelector<HTMLElement>('#contenido')!;
type Row = { key: string; p: Purchase; it: ServiceItem };
let rows: Row[] = [];
const f = { per: 'todas', est: 'todos', des: '', has: '' };
let sel = '';
let showResult = '';

const STATE: Record<ServiceItem['state'], [string, string]> = { por_realizar: ['Por realizar', ''], llegada: ['Llegada registrada', 'paid'], realizado: ['Realizado', 'done'], no_acudio: ['No acudió', 'bad'] };
const upcoming = (r: Row) => r.it.state === 'por_realizar' || r.it.state === 'llegada';
const when = (it: ServiceItem) => `${it.day === `${NOW.getFullYear()}-${String(NOW.getMonth() + 1).padStart(2, '0')}-${String(NOW.getDate()).padStart(2, '0')}` ? `Hoy, ${longDate(parseDay(it.day), true)}` : cap(longDate(parseDay(it.day), true))}, ${clock(it.start)} a ${clock(it.start + 60)}`;

function detail(r: Row): string {
  const per = personById(r.p.personId);
  const kid = per.kind !== 'self';
  const [st] = STATE[r.it.state];
  const tech = r.it.technician ?? (r.it.state === 'no_acudio' ? 'Sin técnico: no se registró la llegada' : 'Se asigna al registrar su llegada');
  const arrive = r.it.state === 'por_realizar'
    ? `Entre ${clock(r.it.start - 15)} y ${clock(r.it.start + 15)}, ${kid ? `con la identificación oficial de quien acompaña a ${per.first}` : 'con una identificación oficial'}`
    : r.it.state === 'no_acudio' ? `No se registró entre ${clock(r.it.start - 15)} y ${clock(r.it.start + 15)}` : 'Registrada';
  const det: [string, string][] = [
    ['Persona', kid ? `${per.name}, menor a su cargo` : per.name], ['Fecha y horario', when(r.it)], ['Lugar', labOf(r.it.svcId)], ['Técnico', tech], ['Realización', st], ['Llegada', arrive],
    ['Pago', `${mxn(service(r.it.svcId).price)} ${r.p.channel === 'caja' ? 'en caja' : 'en línea'}, el ${longDate(new Date(r.p.paidAt))}`],
    ['Resultado', r.it.result ? 'Listo para ver e imprimir' : r.it.state === 'no_acudio' ? 'No hay: el servicio no se realizó' : 'Se genera al realizarse el servicio'],
  ];
  const note = r.it.state === 'realizado' ? 'Su resultado está listo para ver e imprimir.' : r.it.state === 'no_acudio' ? 'El servicio no se realizó y el pago no se devuelve.' : r.it.state === 'llegada' ? 'Su técnico ya fue asignado. Al terminar la hora del servicio queda «Realizado» y aquí verá su resultado.' : `Si ${kid ? 'nadie registra la llegada' : 'no registra su llegada'} a tiempo, queda «No acudió» y no se devuelve el pago.`;
  return `<aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t" tabindex="-1">${esc(service(r.it.svcId).name)}</h2><span class="folio">Folio ${esc(r.p.folio)}</span></div>
    <dl>${det.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl>
    <p class="d-note">${esc(note)}</p>
    ${showResult === r.key && r.it.result ? `<section class="result" aria-labelledby="res-t"><h3 id="res-t" tabindex="-1">Resultado</h3><p>${esc(r.it.result)}</p><p class="d-note">Realizado por ${esc(r.it.technician ?? '')}. Folio ${esc(r.p.folio)}.</p></section>` : ''}
    <a class="btn quiet" href="servicios-comprobante.html?folio=${encodeURIComponent(r.p.folio)}">Ver comprobante de compra</a></aside>`;
}

function render(focusDoc = false): void {
  const people = peopleNow();
  const hasKids = people.some((p) => p.kind !== 'self');
  if (!rows.length) {
    main.innerHTML = `<div class="top"><div class="intro"><h1>Servicios</h1></div></div><div class="empty">${ICON.empty}<h3>Aún no tiene servicios</h3><p>Aquí verá sus servicios próximos y anteriores, con su lugar, su técnico y su resultado.</p><a class="btn primary" href="comprar-servicios.html">Comprar servicios</a></div>`;
    return;
  }
  const bad = !!(f.des && f.has && f.des > f.has);
  const vis = rows.filter((r) => (f.per === 'todas' || r.p.personId === f.per) && (f.est === 'todos' || STATE[r.it.state][0] === f.est) && (bad || ((!f.des || r.it.day >= f.des) && (!f.has || r.it.day <= f.has))));
  const k = (r: Row) => r.it.day + String(r.it.start).padStart(4, '0');
  const prox = vis.filter(upcoming).sort((a, b) => k(a).localeCompare(k(b)));
  const ant = vis.filter((r) => !upcoming(r)).sort((a, b) => k(b).localeCompare(k(a)));
  const chosen = vis.find((r) => r.key === sel) ?? prox[0] ?? ant[0];
  const opt = (v: string, l: string, cur: string) => `<option value="${esc(v)}"${v === cur ? ' selected' : ''}>${esc(l)}</option>`;
  const li = (r: Row) => {
    const per = personById(r.p.personId);
    const [st, cls] = STATE[r.it.state];
    const tech = r.it.technician ?? (r.it.state === 'no_acudio' ? 'Sin técnico: no se registró la llegada' : 'Técnico: se asigna al registrar su llegada');
    return `<li class="${r === chosen ? 'is-sel' : ''}"><span><span class="r-name">${esc(service(r.it.svcId).name)}</span><span class="r-meta">${esc(when(r.it))}</span><span class="r-meta">${esc(labOf(r.it.svcId))}</span><span class="r-meta">${esc(per.name)}${per.kind !== 'self' ? ', menor a su cargo' : ''}. Folio ${esc(r.p.folio)}</span></span>
      <span class="r-end"><span class="status sm ${cls}">${st}</span><span class="r-extra">${esc(tech)}</span><span class="r-acts"><button type="button" class="lnk" data-sel="${r.key}" aria-pressed="${r === chosen}">Ver detalle<span class="sr"> de ${esc(service(r.it.svcId).name)}</span></button>${r.it.result ? `<button type="button" class="lnk" data-res="${r.key}">Ver resultado<span class="sr"> de ${esc(service(r.it.svcId).name)}</span></button>` : ''}</span></span></li>`;
  };
  main.innerHTML = `<div class="top"><div class="intro"><h1>Servicios</h1><p>${cap(stamp(NOW.toISOString(), true))}</p></div><a class="btn primary top-buy" href="comprar-servicios.html">Comprar servicios</a></div>
  <div class="cols"><div class="form"><div class="list-wrap">
    <form class="filters" role="search" aria-label="Filtrar servicios">
      ${hasKids ? `<div class="field"><label for="f-per">Persona</label><select id="f-per">${opt('todas', 'Todas las personas', f.per)}${people.filter((p) => rows.some((r) => r.p.personId === p.id)).map((p) => opt(p.id, p.name, f.per)).join('')}</select></div>` : ''}
      <div class="field"><label for="f-est">Realización</label><select id="f-est">${opt('todos', 'Todas', f.est)}${Object.values(STATE).map(([s]) => opt(s, s, f.est)).join('')}</select></div>
      <div class="field"><label for="f-des">Desde</label><input id="f-des" type="date" value="${f.des}" aria-invalid="${bad}"></div>
      <div class="field"><label for="f-has">Hasta</label><input id="f-has" type="date" value="${f.has}" aria-invalid="${bad}"></div>
    </form>
    ${bad ? `<p class="field-err" id="f-rango-err">${ICON.fieldErr}La fecha «Desde» es posterior a la fecha «Hasta». Corrija una de las dos.</p>` : ''}
    <p class="count" role="status">${vis.length} de ${rows.length} servicios</p></div>
    ${vis.length ? '' : '<div class="empty"><h3>No hay servicios con estos filtros</h3><p>Cambie la persona, la realización o las fechas.</p><button type="button" class="btn quiet" data-limpiar>Quitar filtros</button></div>'}
    ${prox.length ? `<section class="sec" aria-labelledby="s-prox"><div class="sec-head"><h2 id="s-prox" class="plain">Próximos</h2></div><ul class="rows sel appts-list">${prox.map(li).join('')}</ul></section>` : ''}
    ${ant.length ? `<section class="sec" aria-labelledby="s-ant"><div class="sec-head"><h2 id="s-ant" class="plain">Anteriores</h2></div><ul class="rows sel appts-list">${ant.map(li).join('')}</ul></section>` : ''}
    <div class="note">${ICON.info}<p>Registre su llegada en recepción entre 15 minutos antes y 15 minutos después de la hora de cada servicio. Los servicios no se cancelan ni se reembolsan, como un medicamento.</p></div>
  </div>${chosen ? detail(chosen) : ''}</div>`;
  if (focusDoc) document.getElementById(showResult && chosen?.key === showResult ? 'res-t' : 'doc-t')?.focus();
}

main.addEventListener('change', (e) => {
  const t = e.target as HTMLInputElement;
  const key = ({ 'f-per': 'per', 'f-est': 'est', 'f-des': 'des', 'f-has': 'has' } as Record<string, keyof typeof f>)[t.id];
  if (!key) return;
  f[key] = t.value;
  render();
  document.getElementById(t.id)?.focus();
});
main.addEventListener('submit', (e) => e.preventDefault());
main.addEventListener('click', (e) => {
  const el = e.target as HTMLElement;
  const s = el.closest<HTMLElement>('[data-sel]');
  const r = el.closest<HTMLElement>('[data-res]');
  if (s) { sel = s.dataset.sel!; render(true); }
  else if (r) { sel = r.dataset.res!; showResult = sel; render(true); }
  else if (el.closest('[data-limpiar]')) { Object.assign(f, { per: 'todas', est: 'todos', des: '', has: '' }); render(); }
});

main.innerHTML = '<p class="wait" role="status">Cargando sus servicios…</p>';
purchases()
  .then((ps) => {
    const ids = peopleNow().map((p) => p.id);
    rows = ps.filter((p) => ids.includes(p.personId)).flatMap((p) => p.items.map((it, i) => ({ key: `${p.folio}-${i}`, p, it })));
    render();
  })
  .catch(() => {
    main.innerHTML = `<div class="alert" role="alert">${ICON.error}<div><p><b>No se pudieron cargar sus servicios.</b> Intente de nuevo en unos minutos.</p><a href="servicios.html">Intentar de nuevo</a></div></div>`;
  });
