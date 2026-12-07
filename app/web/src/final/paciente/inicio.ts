// UI-P01 Inicio del paciente: next appointment, pending payments, paid appointments, incomplete-consultation cases and minors.
// The home never shows an in-hospital payment order (D-56).
import { stamp } from './fechas';
import { type Appointment, type Case, NOW, appointments, cases, doctor, peopleNow, personById, SELF_ID } from './datos';
import { ICON, esc, renderHeader } from './portal';
import { arrival, docName, espName, payAction, when } from './textos';

renderHeader('inicio');
const main = document.querySelector<HTMLElement>('#contenido')!;

const href = (a: Appointment) => `citas.html?folio=${a.folio}`;
const byStart = (x: Appointment, y: Appointment) => (x.day + String(x.start).padStart(4, '0')).localeCompare(y.day + String(y.start).padStart(4, '0'));

function apptItem(a: Appointment, kid: boolean): string {
  const due = a.status === 1;
  const act = due ? payAction(a) : `Registre ${kid ? 'la' : 'su'} llegada entre ${arrival(a)}`;
  return `<li><a class="appt" href="${href(a)}"><span>${kid ? `<span class="kid">${esc(personById(a.personId).name)}</span>` : ''}<span class="esp">${esc(espName(a))}${a.free ? '<span class="tag-free">Seguimiento · Sin costo</span>' : ''}</span><span class="meta">${esc(docName(a))} · ${esc(when(a))}</span><span class="act">${due ? ICON.clock : ICON.pin}<span>${esc(act)}</span></span></span><span class="go">Ver detalle <span aria-hidden="true">›</span></span></a></li>`;
}

function box(kind: 'due' | 'paid', list: Appointment[], kid: boolean, level: 'h2' | 'h3'): string {
  const id = `${kind}-${kid ? 'k' : 'p'}`;
  const title = kind === 'due' ? 'Pendientes de pago' : 'Pagadas, por atender';
  const empty = kid ? `Sus menores no tienen citas ${kind === 'due' ? 'pendientes de pago' : 'pagadas por atender'}.` : `No tiene citas ${kind === 'due' ? 'pendientes de pago' : 'pagadas por atender'}.`;
  const shown = kind === 'paid' ? list.slice(0, 3) : list;
  return `<section class="box ${kind}" aria-labelledby="${id}">
    <${level} class="box-h" id="${id}">${kind === 'due' ? ICON.clock : ICON.paid}<span>${title}</span><span class="cnt" aria-label="${list.length} citas">${list.length}</span></${level}>
    ${list.length ? `<ul class="appts">${shown.map((a) => apptItem(a, kid)).join('')}</ul>` : `<p class="box-empty">${empty}</p>`}
    ${list.length > shown.length ? `<div class="box-foot"><a class="lnk" href="citas.html">Ver todas (${list.length}) en Citas</a></div>` : ''}
  </section>`;
}

function hero(a: Appointment | undefined, kid: boolean): string {
  const eyebrow = kid ? 'Próxima cita de sus menores' : 'Su próxima cita';
  const tag = kid ? 'h3' : 'h1';
  if (!a) {
    return `<section class="hero"><p class="eyebrow">${eyebrow}</p><${tag} class="${kid ? 'hero-t' : ''}">${kid ? 'Sus menores no tienen citas próximas' : 'No tiene citas próximas'}</${tag}>
      ${kid ? '' : '<p class="small">Cuando agende una consulta, aquí verá la más cercana, si falta pagarla y cuándo registrar su llegada.</p>'}
      <div class="hero-actions"><a class="btn primary" href="agendar.html">Agendar consulta</a><a class="link48" href="comprar-servicios.html">Comprar un servicio</a></div></section>`;
  }
  const p = personById(a.personId);
  const title = `${kid ? esc(p.first) + ' · ' : ''}${esc(espName(a))}${a.free ? ' (seguimiento sin costo)' : ''}, ${esc(when(a))}`;
  const dueLine = a.status === 1 ? `<p class="due-line">${ICON.clock}<span>Pendiente de pago: ${esc(payAction(a).replace(/^P/, 'p'))}. Si no paga a tiempo, la cita se cancela.</span></p>` : '';
  const small = kid
    ? `Registre la llegada en recepción entre ${esc(arrival(a))}. Recepción verifica con una identificación oficial la identidad del tutor que acompaña a ${esc(p.first)}. Un menor siempre acude con su tutor.`
    : `Registre su llegada en recepción entre ${esc(arrival(a))} con una identificación oficial (INE, pasaporte u otra). Después de esa hora la cita queda como «No acudió» y no hay reembolso.`;
  return `<section class="hero"><p class="eyebrow">${eyebrow}</p><${tag} class="${kid ? 'hero-t' : ''}">${title}</${tag}>
    <p class="who-doc">Con ${esc(docName(a))} · Consultorio ${esc(doctor(a.docId).office)}</p>${dueLine}<p class="small">${small}</p>
    <div class="hero-actions"><a class="lnk" href="${href(a)}">Ver detalle de la cita</a></div></section>`;
}

function caseNotice(list: { c: Case; a: Appointment }[], kid: string): string {
  if (!list.length) return '';
  const n = list.length;
  const head = `${kid ? esc(kid) + ' tiene' : 'Tiene'} <b>${n} ${n === 1 ? 'caso' : 'casos'} de consulta incompleta</b> que ${n === 1 ? 'espera' : 'esperan'} su elección (seguimiento o reembolso).`;
  const items = list.map(({ c, a }) => {
    const open = new Date(c.deadline) > NOW;
    const plazo = open ? `Tiene hasta el ${stamp(c.deadline)} para reagendarla sin costo.` : 'Solo puede pedir reembolso: pasaron las 48 horas para reagendarla sin costo.';
    return `<li><span><b>${esc(espName(a))} con ${esc(docName(a))}</b><span>${esc(when(a, true))} · Caso ${c.id}</span><span class="case-plazo">${esc(plazo)}</span></span><a class="lnk" href="consulta-incompleta.html?caso=${c.id}">Ver detalle<span class="sr"> del caso ${c.id}</span></a></li>`;
  }).join('');
  return `<div class="cases"><details class="case"><summary><p>${ICON.warn}<span>${head}</span></p><span class="case-more"><span class="m-open">Ver más</span><span class="m-close">Ver menos</span></span></summary><ul class="case-list">${items}</ul></details></div>`;
}

async function load(): Promise<void> {
  const [all, cs] = await Promise.all([appointments(), cases()]);
  const people = peopleNow();
  const self = all.filter((a) => a.personId === SELF_ID);
  const kidsIds = people.filter((p) => p.kind === 'minor').map((p) => p.id);
  const kids = all.filter((a) => kidsIds.includes(a.personId));
  const due = (l: Appointment[]) => l.filter((a) => a.status === 1).sort(byStart);
  const paid = (l: Appointment[]) => l.filter((a) => a.status === 2).sort(byStart);
  const nextOf = (l: Appointment[]) => [...due(l), ...paid(l)].sort(byStart)[0];
  const openCases = (ids: string[]) => cs.filter((c) => !c.choice).map((c) => ({ c, a: all.find((a) => a.folio === c.folio)! })).filter(({ a }) => ids.includes(a.personId));

  let html = `<div class="home">${hero(nextOf(self), false)}<div class="boxes">${box('due', due(self), false, 'h2')}${box('paid', paid(self), false, 'h2')}</div>${caseNotice(openCases([SELF_ID]), '')}`;

  const minors = people.filter((p) => p.kind !== 'self');
  if (minors.length) {
    const adult = minors.find((p) => p.kind === 'adult18');
    html += `<section class="kids" aria-labelledby="men-t"><div class="kid-list"><h2 id="men-t" class="kids-h">Sus menores</h2>
      <ul class="rows">${minors.map((m) => `<li><span class="r-name">${esc(m.name)}</span><span class="r-end">${m.kind === 'adult18' ? '<span class="status sm warn">Ya cumplió 18 años</span>' : ''}<a class="lnk" href="menor.html?id=${m.id}" aria-label="Ver información de ${esc(m.name)}">Ver información</a></span></li>`).join('')}</ul>
      ${adult ? `<div class="note">${ICON.info}<div><p><b>${esc(adult.first)} ya cumplió 18 años: debe crear su propia cuenta.</b></p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>${esc(adult.first)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso como tutora termina. Mientras tanto usted ya no puede agendar por ${adult.gender === 'Femenino' ? 'ella' : 'él'}.</p></div></details></div></div>` : ''}
      </div>${hero(nextOf(kids), true)}<div class="boxes">${box('due', due(kids), true, 'h3')}${box('paid', paid(kids), true, 'h3')}</div>
      ${kidsIds.map((id) => caseNotice(openCases([id]), personById(id).first)).join('')}</section>`;
  }
  main.innerHTML = html + '</div>';
}

main.innerHTML = '<p class="loading" role="status">Cargando su inicio…</p>';
load().catch(() => {
  main.innerHTML = `<div class="alert">${ICON.error}<p><b>No se pudo cargar su inicio.</b> Revise su conexión e intente de nuevo. <a href="inicio.html">Reintentar</a></p></div>`;
});
