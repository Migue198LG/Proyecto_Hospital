// UI-P10 Comprar servicios, step 1: person and services by area (D-83). Services are bought apart from consultations and are
// never linked to a prescription (D-77); the purchase is paid online at the end and nothing is created until it is paid (D-138).
import { mxn } from './fechas';
import { SERVICES, SERVICE_AREAS, ageOf, peopleNow, service, SELF_ID } from './datos';
import { ICON, SVC_DRAFT, type SvcDraft, esc, fieldErr, readSvcDraft, renderHeader, steps } from './portal';

renderHeader('servicios');
const main = document.querySelector<HTMLElement>('#contenido')!;
const people = peopleNow();
const hasKids = people.some((p) => p.kind !== 'self');
const prev = readSvcDraft();
const st = { persona: prev?.personId ?? SELF_ID, area: 'todas', picked: prev?.svcIds ?? ([] as string[]), tried: false };

function render(): void {
  const persona = people.find((p) => p.id === st.persona) ?? people[0];
  const chosen = st.picked.map(service);
  const total = chosen.reduce((t, s) => t + s.price, 0);
  const totalTxt = chosen.length ? mxn(total) : 'Por calcular';
  const n = hasKids ? 1 : 0;
  const step1 = hasKids ? 'Persona y servicios' : 'Servicios';
  let html = steps('Pasos para comprar servicios', [{ name: step1 }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 0);
  html += `<div class="cols"><div class="form"><div class="top"><div class="intro"><h1>Comprar servicios</h1><p>Los servicios se compran aparte de las consultas. <a href="servicios.html">Ver mis servicios</a></p></div></div>`;
  if (hasKids) {
    const adult = people.find((p) => p.kind === 'adult18');
    html += `<section class="sec" aria-labelledby="s1-t"><div class="sec-head"><h2 id="s1-t"><span class="sec-n"><span class="sr">Pregunta </span>1</span><span>¿Para quién son los servicios?</span></h2></div>
      <fieldset aria-labelledby="s1-t"><div class="opts">${people.map((p) => {
        const off = p.kind === 'adult18';
        const on = !off && p.id === st.persona;
        const meta = p.kind === 'self' ? `Usted, ${ageOf(p)} años` : p.kind === 'minor' ? `Menor vinculado a su cuenta, ${ageOf(p)} años` : `Ya cumplió 18 años: usted ya no puede comprar servicios por ${p.gender === 'Femenino' ? 'ella' : 'él'}`;
        return `<label class="opt ${off ? 'is-off' : on ? 'is-on' : ''}" for="per-${p.id}"><input type="radio" name="persona" id="per-${p.id}" value="${p.id}"${on ? ' checked' : ''}${off ? ' disabled' : ''}><span><span class="opt-name">${esc(p.name)}</span><span class="opt-meta">${esc(meta)}</span></span><span></span></label>`;
      }).join('')}</div></fieldset>
      ${adult ? `<div class="note">${ICON.info}<div><p><b>${esc(adult.first)} ya cumplió 18 años: debe crear su propia cuenta.</b></p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>${esc(adult.first)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente. Usted ya no puede reservar por ${adult.gender === 'Femenino' ? 'ella' : 'él'}.</p></div></details></div></div>` : ''}</section>`;
  }
  const groups = SERVICE_AREAS.filter((a) => st.area === 'todas' || a.id === st.area).map((a) => {
    const items = SERVICES.filter((s) => s.area === a.id).map((s) => {
      const on = st.picked.includes(s.id);
      return `<label class="opt ${on ? 'is-on' : ''}" for="sv-${s.id}"><input type="checkbox" name="servicio" id="sv-${s.id}" value="${s.id}"${on ? ' checked' : ''}><span><span class="opt-name">${esc(s.name)}</span><span class="opt-meta">${esc(s.desc)}</span></span><span class="opt-end">${mxn(s.price)}</span></label>`;
    }).join('');
    return `<fieldset class="grp" aria-labelledby="g-${a.id}" aria-describedby="svc-help"><h3 class="grp-t" id="g-${a.id}">${esc(a.name)}</h3><div class="opts two">${items}</div></fieldset>`;
  }).join('');
  html += `<section class="sec" aria-labelledby="s2-t"><div class="sec-head"><h2 id="s2-t"><span class="sec-n"><span class="sr">Pregunta </span>${1 + n}</span><span>¿Qué servicios necesita?</span></h2></div>
    <p class="help" id="svc-help">Puede elegir varios. Precio por servicio de 1 hora.</p>
    <details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>Aquí aparecen solo los servicios que se pueden comprar en línea. El precio queda fijo al pagar.</p><p>Cada servicio se realiza en el hospital, el día y la hora que elija en el siguiente paso.</p></div></details>
    <div role="alert">${st.tried && !chosen.length ? fieldErr('Elija al menos un servicio para continuar.') : ''}</div>
    <div class="area-row"><div class="month"><label for="area">Área</label><select id="area"><option value="todas">Todas las áreas</option>${SERVICE_AREAS.map((a) => `<option value="${a.id}"${a.id === st.area ? ' selected' : ''}>${esc(a.name)}</option>`).join('')}</select></div></div>
    ${groups}</section>
    <div class="actions"><div class="mtotal"><span>Total</span><b>${totalTxt}</b></div><a class="btn quiet prev" href="servicios.html">Volver<span class="prev-long">&nbsp;a mis servicios</span></a><button type="button" class="btn primary" data-go>Continuar a fecha y horario</button></div></div>
    <aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Su compra</h2><span>Folio: se asigna al pagar</span></div>
      <dl><div><dt>Paciente</dt><dd>${esc(persona.name)}</dd></div><div><dt>Fecha y horario</dt><dd class="todo">Pendiente (paso 2)</dd></div></dl>
      <dl class="lines" aria-label="Servicios elegidos">${chosen.length ? chosen.map((s) => `<div><dt>${esc(s.name)}</dt><dd>${mxn(s.price)}</dd></div>`).join('') : '<div><dt>Servicios</dt><dd class="todo">Sin elegir</dd></div>'}</dl>
      <div class="sum"><span>Total</span><b>${totalTxt}</b></div><p class="pay-line">Se paga al final, en la revisión, en línea.</p>
      <details class="pay"><summary><span class="m-open">Leer más sobre el pago</span><span class="m-close">Leer menos</span></summary><ul><li>En la revisión paga en línea el total; con eso la compra queda hecha.</li><li>No hay referencia ni plazo de pago: si el pago no se completa, no se compra nada.</li><li>Los servicios no se cancelan ni se reembolsan, como un medicamento.</li><li>Los servicios pagados en línea no se cobran en caja.</li></ul></details>
    </aside></div>`;
  main.innerHTML = html;
}

main.addEventListener('change', (e) => {
  const t = e.target as HTMLInputElement;
  if (t.name === 'persona') st.persona = t.value;
  else if (t.name === 'servicio') { st.picked = t.checked ? [...st.picked, t.value] : st.picked.filter((x) => x !== t.value); st.tried = false; }
  else if (t.id === 'area') st.area = t.value;
  else return;
  render();
  document.getElementById(t.id)?.focus();
});
main.addEventListener('click', (e) => {
  if (!(e.target as HTMLElement).closest('[data-go]')) return;
  if (!st.picked.length) { st.tried = true; render(); document.querySelector<HTMLElement>('input[name="servicio"]')?.focus(); return; }
  // Choices kept for the same person survive going back; hours are asked again for new services only.
  const slots = prev && prev.personId === st.persona ? Object.fromEntries(Object.entries(prev.slots).filter(([k]) => st.picked.includes(k))) : {};
  const draft: SvcDraft = { personId: st.persona, svcIds: st.picked, slots };
  sessionStorage.setItem(SVC_DRAFT, JSON.stringify(draft));
  location.href = 'servicios-horario.html';
});

render();
