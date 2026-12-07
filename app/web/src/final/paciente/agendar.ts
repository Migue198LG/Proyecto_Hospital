// UI-P03 Agendar consulta, step 1: person, specialty, doctor, day and hour in one page (D-74: 48 hours to 3 months ahead).
// A minor sees Pediatría and the doctors of other specialties who also see minors; an adult does not see Pediatría (D-69).
// With ?caso=ID it books the free follow-up of an incomplete consultation: person and specialty fixed (D-80).
import { MON, cap, clock, dayKey, longDate, mxn, parseDay } from './fechas';
import { NOW, SHIFT_TEXT, SPECIALTIES, type Specialty, ageOf, appointmentNow, caseById, doctor, freeStarts, nextFree, peopleNow, specialty, whenSlotsArrive, SELF_ID } from './datos';
import { DRAFT, type Draft, ICON, esc, fieldErr, param, renderHeader, steps } from './portal';
import { daysText } from './textos';

renderHeader('agendar');
const main = document.querySelector<HTMLElement>('#contenido')!;

type State = { persona: string; esp: string | null; doc: string | null; month: number; day: string | null; hour: number | null; tried: boolean };

const people = peopleNow();
const hasKids = people.some((p) => p.kind !== 'self');
const caseId = param('caso');
const kase = caseId ? caseById(caseId) : null;
const origin = kase ? appointmentNow(kase.folio) : null;
const segOpen = !!(kase && origin && !kase.choice && new Date(kase.deadline) > NOW);

const st: State = { persona: SELF_ID, esp: null, doc: null, month: 0, day: null, hour: null, tried: false };
if (segOpen) Object.assign(st, { persona: origin!.personId, esp: origin!.espId, doc: origin!.docId });
// Coming back from the review keeps the choices.
try {
  const d = JSON.parse(sessionStorage.getItem(DRAFT) ?? 'null') as Draft | null;
  if (d && (d.caseId ?? '') === (segOpen ? caseId : '')) {
    Object.assign(st, { persona: d.personId, esp: d.espId, doc: d.docId, day: d.day, hour: d.start >= 0 ? d.start : null });
    const dt = parseDay(d.day);
    st.month = (dt.getFullYear() - NOW.getFullYear()) * 12 + dt.getMonth() - NOW.getMonth();
  }
} catch { /* no draft */ }

const months = [0, 1, 2, 3].map((i) => new Date(NOW.getFullYear(), NOW.getMonth() + i, 1));
const lastDay = (() => { const d = new Date(NOW); d.setMonth(d.getMonth() + 3); return d; })();

function visibleSpecialties(isMinor: boolean): (Specialty & { ped?: boolean })[] {
  const list = SPECIALTIES.map((e) => {
    if (e.id === 'ped') return isMinor ? e : null;
    if (!isMinor) return e;
    const ds = e.doctors.filter((d) => d.minors);
    return ds.length ? { ...e, doctors: ds, ped: true } : null;
  }).filter((e): e is Specialty & { ped?: boolean } => !!e);
  const sorted = list.sort((a, b) => (a.id === 'ped' ? -1 : b.id === 'ped' ? 1 : 0));
  return segOpen ? sorted.filter((e) => e.id === origin!.espId) : sorted;
}

function render(): void {
  if (caseId && !segOpen) {
    main.innerHTML = `<div class="flow"><div class="alert">${ICON.error}<p><b>Esta cita de seguimiento ya no se puede agendar.</b> El caso ${esc(caseId)} ya tiene una elección o pasaron las 48 horas para reagendar sin costo.</p></div><a class="btn primary" href="consulta-incompleta.html?caso=${esc(caseId)}">Ver el caso</a></div>`;
    return;
  }
  const persona = people.find((p) => p.id === st.persona) ?? people[0];
  const isMinor = persona.kind === 'minor';
  const esps = visibleSpecialties(isMinor);
  const esp = esps.find((e) => e.id === st.esp) ?? null;
  const doc = esp?.doctors.find((d) => d.id === st.doc) ?? null;
  const n = hasKids ? 1 : 0;
  const step1 = hasKids ? 'Persona, médico y horario' : 'Médico y horario';
  const price = segOpen ? 0 : esp ? esp.price : null;
  const totalTxt = segOpen ? 'Sin costo' : price !== null ? mxn(price) : 'Por calcular';
  const num = (k: number) => `<span class="sec-n"><span class="sr">Pregunta </span>${k + n}</span>`;

  // Question 1: person (only with linked minors).
  let html = steps('Pasos para agendar', [{ name: step1 }, { name: 'Revisión' }], 0);
  html += `<div class="cols"><div class="form"><div class="top"><div class="intro"><h1>${segOpen ? 'Agendar cita de seguimiento' : 'Agendar consulta'}</h1></div></div>`;
  if (segOpen) {
    html += `<div class="note">${ICON.info}<p>Cita de seguimiento sin costo del caso ${esc(kase!.id)} (consulta incompleta de ${esc(specialty(origin!.espId).name)} del ${esc(longDate(parseDay(origin!.day)))}). La persona y la especialidad ya están fijas; ${doctor(origin!.docId).name.startsWith('Dra.') ? 'viene elegida la médica de la consulta original y puede cambiarla' : 'viene elegido el médico de la consulta original y puede cambiarlo'} por otro médico de la misma especialidad. Elija fecha y horario.</p></div>`;
  }
  if (hasKids) {
    const opts = people
      .filter((p) => !segOpen || p.id === st.persona)
      .map((p) => {
        const on = p.id === st.persona;
        const off = p.kind === 'adult18' || segOpen;
        const meta = p.kind === 'self' ? `Usted, ${ageOf(p)} años` : p.kind === 'minor' ? `Menor vinculado a su cuenta, ${ageOf(p)} años` : `Ya cumplió 18 años: usted ya no puede agendar por ${p.gender === 'Femenino' ? 'ella' : 'él'}`;
        return `<label class="opt${on ? ' is-on' : ''}" for="per-${p.id}"><input type="radio" name="persona" id="per-${p.id}" value="${p.id}"${on ? ' checked' : ''}${off && !on ? ' disabled' : ''}><span><span class="opt-name">${esc(p.name)}</span><span class="opt-meta">${esc(meta)}</span></span><span></span></label>`;
      }).join('');
    const adult = people.find((p) => p.kind === 'adult18');
    html += `<section class="sec" aria-labelledby="s1-t"><div class="sec-head"><h2 id="s1-t">${num(0)}<span>¿Para quién es la consulta?</span></h2></div>
      <fieldset aria-labelledby="s1-t"><div class="opts">${opts}</div></fieldset>
      ${adult && !segOpen ? `<div class="note">${ICON.info}<div><p><b>${esc(adult.first)} ya cumplió 18 años: debe crear su propia cuenta.</b></p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>${esc(adult.first)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente. Usted ya no puede agendar por ${adult.gender === 'Femenino' ? 'ella' : 'él'}.</p></div></details></div></div>` : ''}</section>`;
  }

  // Specialty.
  const espOpts = esps.map((e) => {
    const on = e.id === st.esp;
    const off = e.doctors.length === 0;
    const meta = off ? 'Sin médicos disponibles por ahora' : `${e.ped ? 'Pediatra especializado · ' : ''}${e.doctors.length === 1 ? '1 médico' : `${e.doctors.length} médicos`}`;
    return `<label class="opt${on ? ' is-on' : off ? ' is-off' : ''}" for="esp-${e.id}"><input type="radio" name="especialidad" id="esp-${e.id}" value="${e.id}"${on ? ' checked' : ''}${off ? ' disabled' : ''}><span><span class="opt-name">${esc(e.name)}</span><span class="opt-meta">${esc(meta)}</span></span><span class="opt-end">${segOpen ? 'Sin costo' : mxn(e.price)}</span></label>`;
  }).join('');
  html += `<section class="sec" aria-labelledby="s2-t"><div class="sec-head"><h2 id="s2-t">${num(1)}<span>¿Qué especialidad necesita?</span></h2></div>
    <p class="help" id="esp-help">Precio por consulta de 2 horas.</p>
    ${isMinor ? `<p class="help">Para ${esc(persona.first)} se muestra Pediatría y, si requiere un pediatra especializado, las especialidades con médicos que también atienden a menores.</p>` : ''}
    <details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>El precio ya no cambia cuando reciba su línea de captura (referencia de pago).</p></div></details>
    <div role="alert">${st.tried && !esp ? fieldErr('Elija una especialidad para continuar.') : ''}</div>
    <fieldset aria-labelledby="s2-t" aria-describedby="esp-help"><div class="opts two">${espOpts}</div></fieldset></section>`;

  // Doctor.
  html += `<section class="sec" aria-labelledby="s3-t"><div class="sec-head"><h2 id="s3-t">${num(2)}<span>¿Con qué médico?</span></h2></div>`;
  if (esp) {
    const tiles = esp.doctors.map((d) => {
      const on = d.id === st.doc;
      const next = nextFree(d.id);
      return `<label class="tile${on ? ' is-on' : ''}" for="doc-${d.id}"><input type="radio" name="medico" id="doc-${d.id}" value="${d.id}"${on ? ' checked' : ''}><span class="tile-body"><span class="tile-name">${esc(d.name)}</span><span class="tile-meta">${esc(SHIFT_TEXT[d.shift])}</span><span class="tile-meta">${esc(daysText(d.days))}</span><span class="tile-row"><span>Próxima fecha disponible</span><b>${next ? esc(cap(longDate(parseDay(next)))) : next === undefined ? 'Buscando…' : 'Sin fechas en 3 meses'}</b></span>${on ? `<span class="tile-sel" aria-hidden="true">${ICON.check}Su elección</span>` : ''}</span></label>`;
    }).join('');
    html += `<p class="help">Médicos de ${esc(esp.name)}.</p>
      <details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>Cada médico atiende en un turno y días fijos. Al elegirlo, abajo verá sus días y horarios libres.</p></div></details>
      <div role="alert">${st.tried && !doc ? fieldErr('Elija un médico para continuar.') : ''}</div>
      <fieldset aria-labelledby="s3-t"><div class="grid docs">${tiles}</div></fieldset>`;
  } else {
    html += `<p class="wait">Elija primero una especialidad en la pregunta ${1 + n}. Aquí aparecerán sus médicos.</p>`;
  }
  html += '</section>';

  // Day.
  const sel = doc && st.day ? { key: st.day, inf: freeStarts(doc.id, st.day) } : null;
  const dayCap = sel ? cap(longDate(parseDay(sel.key))) : '';
  html += `<section class="sec" aria-labelledby="s4-t"><div class="sec-head"><h2 id="s4-t">${num(3)}<span>¿Qué día?</span></h2></div>`;
  if (doc) {
    const m0 = months[st.month];
    const first = (m0.getDay() + 6) % 7;
    const nDays = new Date(m0.getFullYear(), m0.getMonth() + 1, 0).getDate();
    let cells = '<span class="dow" aria-hidden="true">Lun</span><span class="dow" aria-hidden="true">Mar</span><span class="dow" aria-hidden="true">Mié</span><span class="dow" aria-hidden="true">Jue</span><span class="dow" aria-hidden="true">Vie</span><span class="dow" aria-hidden="true">Sáb</span><span class="dow" aria-hidden="true">Dom</span>';
    cells += '<span class="day blank" aria-hidden="true"></span>'.repeat(first);
    for (let d = 1; d <= nDays; d++) {
      const dt = new Date(m0.getFullYear(), m0.getMonth(), d);
      const k = dayKey(dt);
      const inf = freeStarts(doc.id, k);
      const cnt = inf.starts.length;
      const on = k === st.day;
      const hoy = k === dayKey(NOW);
      const subN = hoy ? 'Hoy' : cnt ? String(cnt) : inf.reason === 'ya no hay lugar' ? 'Lleno' : '';
      const subW = hoy ? '' : cnt ? (cnt === 1 ? ' libre' : ' libres') : '';
      const txt = cnt ? (cnt === 1 ? '1 horario libre' : `${cnt} horarios libres`) : `sin horarios, ${inf.reason}`;
      const cls = (on ? ' is-on' : cnt === 0 ? ' is-off' : '') + (hoy ? ' is-today' : '');
      cells += `<label class="day${cls}" for="d-${k}"><input type="radio" name="dia" id="d-${k}" value="${k}"${on ? ' checked' : ''}${cnt === 0 ? ' disabled' : ''} aria-label="${esc(longDate(dt))}${hoy ? ', hoy' : ''}: ${esc(txt)}"><span class="d-n" aria-hidden="true">${d}</span><span class="d-s" aria-hidden="true">${subN}<span class="w">${subW}</span></span></label>`;
    }
    const monthOpts = months.map((m, i) => `<option value="${i}"${i === st.month ? ' selected' : ''}>${cap(MON[m.getMonth()])} de ${m.getFullYear()}${i === months.length - 1 ? ` (hasta el día ${lastDay.getDate()})` : ''}</option>`).join('');
    html += `<p class="help">Elija el día de su consulta.</p>
      <p class="help">Puede agendar con al menos 48 horas y hasta 3 meses de anticipación.</p>
      <p class="help">Debajo de cada día dice cuántos horarios quedan libres. Los días apagados no tienen horarios: faltan menos de 48 horas, el médico no atiende ese día o ya no hay lugar.</p>
      <div role="alert">${st.tried && !sel ? fieldErr('Elija un día para continuar.') : ''}</div>
      <div class="month-row"><div class="month"><label for="mes">Mes</label><select id="mes">${monthOpts}</select></div>
      <p class="picked" aria-live="polite">${sel ? `Día elegido: ${esc(dayCap)} de ${sel.key.slice(0, 4)}` : 'Elija un día en el calendario.'}</p></div>
      <fieldset class="cal-set"><legend class="sr">Días de ${cap(MON[m0.getMonth()])} de ${m0.getFullYear()}</legend><div class="cal">${cells}</div></fieldset>`;
  } else {
    html += `<p class="wait">Elija primero un médico en la pregunta ${2 + n}. Aquí aparecerán sus días con horarios libres.</p>`;
  }
  html += '</section>';

  // Hour.
  html += `<section class="sec" aria-labelledby="s5-t"><div class="sec-head"><h2 id="s5-t">${num(4)}<span>¿A qué hora?</span></h2></div>`;
  if (sel) {
    const tiles = sel.inf.starts.map((t) => {
      const on = t === st.hour;
      return `<label class="tile${on ? ' is-on' : ''}" for="h-${t}"><input type="radio" name="hora" id="h-${t}" value="${t}"${on ? ' checked' : ''}><span class="tile-body"><span class="hour-name">${clock(t)} a ${clock(t + 120)}</span>${on ? `<span class="tile-sel" aria-hidden="true">${ICON.check}Su elección</span>` : ''}</span></label>`;
    }).join('');
    html += `<p class="help">Cada consulta dura 2 horas.</p><p class="avail">Horarios disponibles:</p>
      <div role="alert">${st.tried && st.hour === null ? fieldErr('Elija un horario para continuar.', 'hora-err') : ''}</div>
      ${sel.inf.starts.length ? `<fieldset aria-labelledby="s5-t"><div class="grid hours">${tiles}</div></fieldset>` : '<p class="wait">Ese día ya no tiene horarios libres. Elija otro día.</p>'}`;
  } else {
    html += `<p class="wait">Elija primero un día en la pregunta ${3 + n}. Aquí aparecerán sus horarios libres.</p>`;
  }
  html += '</section>';

  html += `<div class="actions"><div class="mtotal"><span>Consulta</span><b>${totalTxt}</b></div>
    <a class="btn quiet prev" href="${segOpen ? `consulta-incompleta.html?caso=${esc(caseId)}` : 'inicio.html'}">Volver<span class="prev-long">&#160;${segOpen ? 'al caso' : 'al inicio'}</span></a>
    <button type="button" class="btn primary" data-go>Continuar a revisión</button></div></div>`;

  // Summary aside.
  const dd = (v: string | null, empty = 'Sin elegir') => (v ? `<dd>${esc(v)}</dd>` : `<dd class="todo">${empty}</dd>`);
  html += `<aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Su cita</h2><span>Folio: se asigna al confirmar</span></div>
    <dl><div><dt>Paciente</dt><dd>${esc(persona.name)}</dd></div><div><dt>Especialidad</dt>${dd(esp?.name ?? null)}</div><div><dt>Médico</dt>${dd(doc?.name ?? null)}</div>
    <div><dt>Fecha</dt>${dd(sel ? `${dayCap} de ${sel.key.slice(0, 4)}` : null)}</div><div><dt>Horario</dt>${dd(st.hour !== null ? `${clock(st.hour)} a ${clock(st.hour + 120)}` : null)}</div></dl>
    <div class="sum"><span>Consulta</span><b>${totalTxt}</b></div>
    <p class="pay-line">${segOpen ? 'Sin costo: no hay línea de captura ni plazo de pago.' : 'Tendrá 8 horas para pagarla.'}</p>
    ${segOpen ? '' : '<details class="pay"><summary><span class="m-open">Leer más sobre el pago</span><span class="m-close">Leer menos</span></summary><ul><li>Al confirmar recibirá una línea de captura (referencia de pago) para pagar en línea.</li><li>Las 8 horas cuentan desde que confirma la cita.</li><li>Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre para otra persona.</li><li>La consulta no se paga en caja.</li></ul></details>'}
    </aside></div>`;
  main.innerHTML = html;
}

main.addEventListener('change', (e) => {
  const t = e.target as HTMLInputElement | HTMLSelectElement;
  const keep = t.id;
  if (t.name === 'persona') Object.assign(st, { persona: t.value, esp: null, doc: null, month: 0, day: null, hour: null });
  else if (t.name === 'especialidad') Object.assign(st, { esp: t.value, doc: null, month: 0, day: null, hour: null });
  else if (t.name === 'medico') {
    // The calendar opens on the month of the doctor's next free date.
    const next = nextFree(t.value) ?? null;
    const m = next ? (parseDay(next).getFullYear() - NOW.getFullYear()) * 12 + parseDay(next).getMonth() - NOW.getMonth() : 0;
    Object.assign(st, { doc: t.value, month: Math.max(0, Math.min(3, m)), day: null, hour: null });
  } else if (t.name === 'dia') Object.assign(st, { day: t.value, hour: null });
  else if (t.name === 'hora') st.hour = Number(t.value);
  else if (t.id === 'mes') st.month = Number(t.value);
  render();
  document.getElementById(keep)?.focus();
});

main.addEventListener('click', (e) => {
  if (!(e.target as HTMLElement).closest('[data-go]')) return;
  const persona = people.find((p) => p.id === st.persona)!;
  const esp = visibleSpecialties(persona.kind === 'minor').find((x) => x.id === st.esp);
  const doc = esp?.doctors.find((d) => d.id === st.doc);
  if (!esp || !doc || !st.day || st.hour === null) {
    st.tried = true;
    render();
    const name = !esp ? 'especialidad' : !doc ? 'medico' : !st.day ? 'dia' : 'hora';
    (document.querySelector<HTMLElement>(`input[name="${name}"]:not([disabled])`) ?? document.getElementById('mes'))?.focus();
    return;
  }
  const draft: Draft = { personId: persona.id, espId: esp.id, docId: doctor(doc.id).id, day: st.day, start: st.hour, caseId: segOpen ? caseId : undefined };
  sessionStorage.setItem(DRAFT, JSON.stringify(draft));
  location.href = `agendar-revision.html${segOpen ? `?caso=${encodeURIComponent(caseId)}` : ''}`;
});

whenSlotsArrive(() => { const keep = document.activeElement?.id; render(); if (keep) document.getElementById(keep)?.focus(); });
render();
