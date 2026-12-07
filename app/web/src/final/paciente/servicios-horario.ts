// UI-P10 Fecha y horario: a day, shift and hour for each service, from the next 30-minute slot today up to 3 months (D-83).
// Each service lasts one hour in the laboratory of its specialty; the night shift runs from 9:00 p.m. to 7:00 a.m.
import { MON, cap, clock, dayKey, longDate, mxn, parseDay } from './fechas';
import { NOW, firstServiceSlot, labOf, personById, service } from './datos';
import { SVC_DRAFT, fieldErr, esc, readSvcDraft, renderHeader, steps } from './portal';

renderHeader('servicios');
const main = document.querySelector<HTMLElement>('#contenido')!;
const draft = readSvcDraft();
if (!draft || !draft.svcIds.length) location.replace('comprar-servicios.html');

type Shift = 'mat' | 'ves' | 'noc';
const SH: Record<Shift, { name: string; lower: string; meta: string; from: number; to: number }> = {
  mat: { name: 'Turno matutino', lower: 'turno matutino', meta: '7:00 a. m. a 2:00 p. m.', from: 420, to: 810 },
  ves: { name: 'Turno vespertino', lower: 'turno vespertino', meta: '2:00 p. m. a 9:00 p. m.', from: 840, to: 1230 },
  noc: { name: 'Turno nocturno', lower: 'turno nocturno', meta: '9:00 p. m. de este día a 7:00 a. m. del día siguiente.', from: 1260, to: 1800 },
};
const ORDER: Shift[] = ['mat', 'ves', 'noc'];
const first = firstServiceSlot();
const minDay = parseDay(dayKey(NOW));
const maxDay = (() => { const d = new Date(minDay); d.setMonth(d.getMonth() + 3); return d; })();
const months = [0, 1, 2, 3].map((i) => new Date(NOW.getFullYear(), NOW.getMonth() + i, 1));
const shiftOf = (t: number): Shift => (t >= 1260 || t < 420 ? 'noc' : t >= 840 ? 'ves' : 'mat');

type Sel = { month: number; day: string | null; shift: Shift | null; hour: number | null };
const sel: Record<string, Sel> = {};
for (const id of draft?.svcIds ?? []) {
  const s = draft!.slots[id];
  if (s) { const dt = parseDay(s.day); sel[id] = { month: (dt.getFullYear() - NOW.getFullYear()) * 12 + dt.getMonth() - NOW.getMonth(), day: s.day, shift: shiftOf(s.start), hour: s.start }; }
  else sel[id] = { month: 0, day: null, shift: null, hour: null };
}
let cur = draft?.svcIds.find((id) => !draft.slots[id]) ?? draft?.svcIds[0] ?? '';
let tried = false;

function startsOf(key: string, sh: Shift): number[] {
  const dt = parseDay(key);
  if (dt < minDay || dt > maxDay) return [];
  const out: number[] = [];
  for (let t = SH[sh].from; t <= SH[sh].to; t += 30) {
    const at = new Date(dt); at.setMinutes(t);
    if (at < first) continue;
    out.push(t);
  }
  return out;
}
function label(key: string, t: number): { label: string; sub: string } {
  const next = parseDay(key); next.setDate(next.getDate() + 1);
  const sub = t >= 1440 ? `Del ${longDate(next)}` : t + 60 > 1440 ? `Termina el ${longDate(next)}` : '';
  return { label: `${clock(t)} a ${clock(t + 60)}`, sub };
}
function whenOf(s: Sel): string {
  if (!s.day || s.hour === null) return '';
  const l = label(s.day, s.hour);
  return `${cap(longDate(parseDay(s.day)))}, ${l.label}${l.sub ? ` (${l.sub.charAt(0).toLowerCase()}${l.sub.slice(1)})` : ''}`;
}

function render(): void {
  if (!draft) return;
  const hasKids = !!document.querySelector('.nav a[href="menores.html"]');
  const step1 = hasKids ? 'Persona y servicios' : 'Servicios';
  const s = sel[cur];
  const svc = service(cur);
  const total = draft.svcIds.reduce((t, id) => t + service(id).price, 0);
  const missing = draft.svcIds.find((id) => !sel[id].day || sel[id].hour === null);
  const m0 = months[s.month];
  const lead = (m0.getDay() + 6) % 7;
  const nDays = new Date(m0.getFullYear(), m0.getMonth() + 1, 0).getDate();
  let cells = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'].map((d) => `<span class="dow" aria-hidden="true">${d}</span>`).join('') + '<span class="day blank" aria-hidden="true"></span>'.repeat(lead);
  for (let d = 1; d <= nDays; d++) {
    const dt = new Date(m0.getFullYear(), m0.getMonth(), d);
    const k = dayKey(dt);
    const n = ORDER.reduce((a, sh) => a + startsOf(k, sh).length, 0);
    const hoy = k === dayKey(NOW);
    const on = k === s.day;
    const cls = (on ? ' is-on' : n === 0 ? ' is-off' : '') + (hoy ? ' is-today' : '');
    cells += `<label class="day${cls}" for="d-${k}"><input type="radio" name="dia" id="d-${k}" value="${k}"${on ? ' checked' : ''}${n ? '' : ' disabled'} aria-label="${esc(longDate(dt))}${hoy ? ', hoy' : ''}${n ? '' : `: sin horarios, ${dt < minDay ? 'ya pasó' : 'más de 3 meses después'}`}"><span class="d-n" aria-hidden="true">${d}</span><span class="d-s" aria-hidden="true">${hoy ? 'Hoy' : ''}</span></label>`;
  }
  const starts = s.day && s.shift ? startsOf(s.day, s.shift) : [];
  const monthOpts = months.map((m, i) => `<option value="${i}"${i === s.month ? ' selected' : ''}>${cap(MON[m.getMonth()])} de ${m.getFullYear()}${i === 0 ? ` (desde hoy, día ${NOW.getDate()})` : i === 3 ? ` (hasta el día ${maxDay.getDate()})` : ''}</option>`).join('');

  main.innerHTML = `${steps('Pasos para comprar servicios', [{ name: step1, href: 'comprar-servicios.html' }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 1)}
  <div class="cols"><div class="form">
    <div class="top"><div class="intro"><h1>Elija fecha y horario</h1><p>Cada servicio dura 1 hora y se hace en el laboratorio de su especialidad. <a href="comprar-servicios.html">Cambiar servicios</a></p></div></div>
    <section class="sec" aria-labelledby="s1-t"><div class="sec-head"><h2 id="s1-t"><span class="sec-n"><span class="sr">Pregunta </span>1</span><span>¿De qué servicio elige el horario?</span></h2></div>
      <div role="alert">${tried && missing ? fieldErr(`Falta elegir la fecha y el horario de ${service(missing).name}.`) : ''}</div>
      <fieldset aria-labelledby="s1-t"><div class="opts">${draft.svcIds.map((id) => `<label class="opt ${id === cur ? 'is-on' : ''}" for="sv-${id}"><input type="radio" name="servicio" id="sv-${id}" value="${id}"${id === cur ? ' checked' : ''}><span><span class="opt-name">${esc(service(id).name)}</span><span class="opt-meta">${esc(whenOf(sel[id]) || 'Sin fecha ni horario todavía')}</span></span><span class="opt-end">${mxn(service(id).price)}</span></label>`).join('')}</div></fieldset></section>
    <section class="sec" aria-labelledby="s2-t"><div class="sec-head"><h2 id="s2-t"><span class="sec-n"><span class="sr">Pregunta </span>2</span><span>¿Qué día? (${esc(svc.name)})</span></h2></div>
      <p class="help">Puede comprarlo para hoy, desde el siguiente horario, y hasta 3 meses después. Todos los horarios están disponibles.</p>
      <div class="month-row"><div class="month"><label for="mes">Mes</label><select id="mes">${monthOpts}</select></div><p class="picked" aria-live="polite">${s.day ? `Día elegido: ${esc(cap(longDate(parseDay(s.day))))}` : 'Elija un día en el calendario.'}</p></div>
      <fieldset class="cal-set"><legend class="sr">Días de ${cap(MON[m0.getMonth()])} de ${m0.getFullYear()}</legend><div class="cal">${cells}</div></fieldset></section>
    <section class="sec" aria-labelledby="s3-t"><div class="sec-head"><h2 id="s3-t"><span class="sec-n"><span class="sr">Pregunta </span>3</span><span>¿En qué turno?</span></h2></div>
      ${s.day ? `<fieldset aria-labelledby="s3-t"><div class="opts">${ORDER.map((id) => `<label class="opt ${s.shift === id ? 'is-on' : ''}" for="tu-${id}"><input type="radio" name="turno" id="tu-${id}" value="${id}"${s.shift === id ? ' checked' : ''}><span><span class="opt-name">${SH[id].name}</span><span class="opt-meta">${SH[id].meta}</span></span><span class="opt-end"></span></label>`).join('')}</div></fieldset>` : '<p class="wait">Elija primero un día en la pregunta 2. Aquí aparecerán los turnos.</p>'}</section>
    <section class="sec" aria-labelledby="s4-t"><div class="sec-head"><h2 id="s4-t"><span class="sec-n"><span class="sr">Pregunta </span>4</span><span>¿A qué hora?</span></h2></div>
      ${!s.day || !s.shift ? '<p class="wait">Elija primero un día y un turno. Aquí aparecerán los horarios.</p>'
        : !starts.length ? `<p class="wait">Ya no quedan horarios libres en el ${SH[s.shift].lower} de este día. Elija otro turno u otro día.</p>`
          : `<p class="avail">Horarios disponibles, ${SH[s.shift].lower}:</p><div role="alert">${tried && missing === cur ? fieldErr('Elija un horario para continuar.') : ''}</div>
            <fieldset aria-labelledby="s4-t"><div class="grid">${starts.map((t) => { const l = label(s.day!, t); const on = s.hour === t; return `<label class="tile ${on ? 'is-on' : ''}" for="h-${t}"><input type="radio" name="hora" id="h-${t}" value="${t}"${on ? ' checked' : ''}><span class="tile-body"><span class="hour-name">${l.label}</span>${l.sub ? `<span class="hour-sub">${esc(l.sub)}</span>` : ''}${on ? '<span class="tile-sel" aria-hidden="true">Su elección</span>' : ''}</span></label>`; }).join('')}</div></fieldset>`}</section>
    <div class="actions"><div class="mtotal"><span>Total</span><b>${mxn(total)}</b></div><a class="btn quiet prev" href="comprar-servicios.html">Anterior<span class="prev-long">: ${step1.toLowerCase()}</span></a><button type="button" class="btn primary" data-go>Continuar a revisión</button></div>
  </div>
  <aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Su compra</h2><span>Folio: se asigna al pagar</span></div>
    <dl class="when"><div><dt>Paciente</dt><dd>${esc(personById(draft.personId).name)}</dd></div>${draft.svcIds.map((id) => { const w = whenOf(sel[id]); return `<div><dt>${esc(service(id).name)}</dt><dd${w ? '' : ' class="todo"'}>${esc(w || 'Sin fecha ni horario todavía')}</dd></div>`; }).join('')}
    <div><dt>Lugar</dt><dd>${esc(draft.svcIds.map((id) => `${service(id).name}: ${labOf(id)}.`).join(' '))}</dd></div></dl>
    <dl class="lines" aria-label="Precios">${draft.svcIds.map((id) => `<div><dt>${esc(service(id).name)}</dt><dd>${mxn(service(id).price)}</dd></div>`).join('')}</dl>
    <div class="sum"><span>Total</span><b>${mxn(total)}</b></div><p class="pay-line">Se paga en el siguiente paso, en línea.</p></aside></div>`;
}

function save(): void {
  if (!draft) return;
  draft.slots = Object.fromEntries(draft.svcIds.filter((id) => sel[id].day && sel[id].hour !== null).map((id) => [id, { day: sel[id].day!, start: sel[id].hour! }]));
  sessionStorage.setItem(SVC_DRAFT, JSON.stringify(draft));
}

main.addEventListener('change', (e) => {
  const t = e.target as HTMLInputElement;
  const s = sel[cur];
  if (t.name === 'servicio') { cur = t.value; tried = false; }
  else if (t.id === 'mes') s.month = Number(t.value);
  else if (t.name === 'dia') Object.assign(s, { day: t.value, shift: null, hour: null });
  else if (t.name === 'turno') Object.assign(s, { shift: t.value as Shift, hour: null });
  else if (t.name === 'hora') s.hour = Number(t.value);
  else return;
  save();
  render();
  document.getElementById(t.id)?.focus();
});
main.addEventListener('click', (e) => {
  if (!(e.target as HTMLElement).closest('[data-go]') || !draft) return;
  const missing = draft.svcIds.find((id) => !sel[id].day || sel[id].hour === null);
  if (missing) {
    tried = true; cur = missing; render();
    const x = sel[missing];
    document.querySelector<HTMLElement>(!x.day ? 'input[name="dia"]:not([disabled])' : !x.shift ? 'input[name="turno"]' : 'input[name="hora"]')?.focus();
    return;
  }
  save();
  location.href = 'servicios-revision.html';
});

render();
