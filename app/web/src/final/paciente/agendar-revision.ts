// UI-P03 Revisión: what happens after confirming (payment, arrival, cancellation, no date changes) and the confirmation itself.
// The server checks the slot again: if it was taken, or the patient already has an unpaid appointment with that doctor, nothing is created.
import { cap, clock, longDate, mxn, parseDay } from './fechas';
import { book, caseById, doctor, personById, specialty } from './datos';
import { DRAFT, type Draft, ICON, esc, param, renderHeader, steps } from './portal';
import { refundPolicy } from './textos';

renderHeader('agendar');
const main = document.querySelector<HTMLElement>('#contenido')!;
let d: Draft | null = null;
try { d = JSON.parse(sessionStorage.getItem(DRAFT) ?? 'null'); } catch { /* none */ }
if (!d || d.start < 0) location.replace(`agendar.html${param('caso') ? `?caso=${encodeURIComponent(param('caso'))}` : ''}`);

const back = `agendar.html${d?.caseId ? `?caso=${encodeURIComponent(d.caseId)}` : ''}`;
type Outcome = '' | 'ocupado' | 'rechazada' | 'traslape' | 'falla';
let outcome: Outcome = '';
let sending = false;

function render(): void {
  if (!d) return;
  const seg = !!d.caseId;
  const p = personById(d.personId);
  const esp = specialty(d.espId);
  const doc = doctor(d.docId);
  const kid = p.kind !== 'self';
  const hasKids = !!document.querySelector('.nav a[href="menores.html"]');
  const step1 = hasKids ? 'Persona, médico y horario' : 'Médico y horario';
  const dayCap = cap(longDate(parseDay(d.day)));
  const total = seg ? 'Sin costo' : mxn(esp.price);
  const hour = `${clock(d.start)} a ${clock(d.start + 120)}`;
  const win = `de ${clock(d.start - 15)} a ${clock(d.start + 15)}`;
  const more = (label: string, body: string, close = 'Leer menos') => `<details class="more"><summary><span class="m-open">${label}</span><span class="m-close">${close}</span></summary><div>${body}</div></details>`;

  const facts = seg
    ? `<li><b>Pago</b><div><p>Sin costo: es la cita de seguimiento del caso ${esc(d.caseId)}. No hay línea de captura ni plazo de pago.</p></div></li>
       <li><b>Llegada</b><div><p>${esc(dayCap)}, ${esc(win)}, en recepción, con una identificación oficial. Después, la cita se marca como «No acudió» y ya no hay otra cita sin costo.</p></div></li>
       <li><b>Si cancela</b><div><p>Puede cancelarla en línea antes de su inicio, pero no hay reembolso (no pagó nada en esta cita) y pierde la cita sin costo.</p></div></li>
       <li><b>Cambio de fecha</b><div><p>Las citas no se cambian de fecha.</p></div></li>`
    : `<li><b>Pago</b><div><p>Tendrá 8 horas para pagar en línea.</p>${more('Leer más', '<p>Al confirmar recibirá una línea de captura. Si no paga a tiempo, la cita se cancela.</p>')}</div></li>
       <li><b>Llegada</b><div><p>${esc(dayCap)}, ${esc(win)}, en recepción.</p>${more('Leer más', `<p>Registre su llegada en ese horario y presente una identificación oficial. ${kid ? 'Como la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.' : 'Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.'} Después de las ${clock(d.start + 15)} la cita se marca como «No acudió» y no hay reembolso.</p>`)}</div></li>
       <li><b>Si cancela</b><div><p>Le devolvemos según la anticipación con que cancele.</p>${more('Ver política de cancelación', `<p>Puede cancelar en línea antes de la consulta. De la consulta se le devuelve:</p>${refundPolicy(d, esp.price)}`, 'Ocultar política de cancelación')}</div></li>
       <li><b>Cambio de fecha</b><div><p>Las citas no se cambian de fecha.</p>${more('Leer más', '<p>Si necesita otra fecha, cancele esta cita y agende una nueva.</p>')}</div></li>`;

  const alerts: Record<Exclude<Outcome, ''>, string> = {
    ocupado: `<b>Ese horario ya no está disponible.</b> Otra persona agendó el ${esc(longDate(parseDay(d.day)))} de ${esc(hour)} mientras usted revisaba. No se creó ninguna cita ni se generó un pago. Elija otro horario.`,
    rechazada: `<b>No se pudo agendar esta cita.</b> ${kid ? `${esc(p.first)} ya tiene` : 'Usted ya tiene'} una cita pendiente de pago con ${esc(doc.name)}, y solo puede tener una cita pendiente con cada médico. No se creó ninguna cita. Puede cancelar la otra en «Citas» o elegir otro médico.<br><a href="citas.html">Ver mis citas</a><a href="${back}">Elegir otro médico</a>`,
    traslape: `<b>No se pudo agendar esta cita.</b> ${kid ? `${esc(p.first)} ya tiene` : 'Usted ya tiene'} otra cita que se cruza con ese horario. No se creó ninguna cita. Elija otro horario.`,
    falla: '<b>No se pudo confirmar la cita.</b> Revise su conexión e intente de nuevo. Si el problema sigue, revise en «Citas» si la cita se creó antes de volver a confirmar.',
  };
  const primary = outcome === 'ocupado' || outcome === 'traslape'
    ? `<a class="btn primary" href="${back}" data-otro>Elegir otro horario</a>`
    : outcome === 'rechazada'
      ? '<a class="btn primary" href="citas.html">Ver mis citas</a>'
      : `<button type="button" class="btn primary" data-confirmar${sending ? ' aria-disabled="true"' : ''}>${sending ? 'Confirmando…' : seg ? 'Confirmar cita de seguimiento' : 'Confirmar cita'}</button>`;

  main.innerHTML = `${steps('Pasos para agendar', [{ name: step1, href: back }, { name: 'Revisión' }], 1)}
  <div class="cols review"><div class="form">
    <div class="top"><div class="intro"><h1>Revisión</h1><p>Revise los datos de su consulta y confirme la cita.</p></div></div>
    <section class="sec" aria-labelledby="s1-t"><div class="sec-head"><h2 id="s1-t"><span class="sec-n"><span class="sr">Sección </span>1</span><span>Antes de confirmar</span></h2></div><ul class="facts">${facts}</ul></section>
    <p class="pre">${seg ? 'Al confirmar se crea su cita de seguimiento sin costo, ligada a su cita original y al caso.' : 'Al confirmar se crea la cita y su línea de captura. Todavía no se cobra nada.'}</p>
    <div role="alert" class="alert-slot">${outcome ? `<div class="alert" tabindex="-1" id="aviso">${ICON.error}<p>${alerts[outcome]}</p></div>` : ''}</div>
    <div class="actions"><div class="mtotal"><span>Consulta</span><b>${total}</b></div>
      <a class="btn quiet prev" href="${back}">Anterior<span class="prev-long">: ${step1.toLowerCase()}</span></a>${primary}</div>
  </div>
  <aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Su cita</h2><span>Folio: se asigna al confirmar</span></div>
    <dl><div><dt>Paciente</dt><dd>${esc(p.name)}</dd></div><div><dt>Especialidad</dt><dd>${esc(esp.name)}</dd></div><div><dt>Médico</dt><dd>${esc(doc.name)}</dd></div>
    <div><dt>Fecha</dt><dd>${esc(dayCap)} de ${d.day.slice(0, 4)}</dd></div><div><dt>Horario</dt><dd>${esc(hour)}${outcome === 'ocupado' ? ' (ya no disponible)' : ''}</dd></div><div><dt>Consultorio</dt><dd>${esc(doc.office)}</dd></div></dl>
    <div class="sum"><span>Consulta</span><b>${total}</b></div>
    <p class="pay-line">${seg ? 'Sin costo: no hay línea de captura ni plazo de pago.' : 'Tendrá 8 horas para pagarla.'}</p>
  </aside></div>`;
}

main.addEventListener('click', async (e) => {
  const el = e.target as HTMLElement;
  if (el.closest('[data-otro]') && d) {
    // The taken hour is dropped so «Agendar consulta» asks for another one.
    sessionStorage.setItem(DRAFT, JSON.stringify({ ...d, start: -1 }));
    return;
  }
  if (!el.closest('[data-confirmar]') || sending || !d) return;
  if (d.caseId && caseById(d.caseId)?.choice) { outcome = 'falla'; render(); return; }
  sending = true;
  render();
  try {
    const r = await book(d);
    sending = false;
    if (r.ok) {
      sessionStorage.removeItem(DRAFT);
      location.href = `agendar-comprobante.html?folio=${encodeURIComponent(r.folio)}&nueva=1`;
      return;
    }
    outcome = r.error === 'horario_ocupado' ? 'ocupado' : r.error === 'pendiente_mismo_medico' ? 'rechazada' : r.error === 'traslape' ? 'traslape' : 'falla';
  } catch {
    sending = false;
    outcome = 'falla';
  }
  render();
  document.getElementById('aviso')?.focus();
});

render();
