// UI-P04 Comprobante de cita: pending payment with its línea de captura and the simulated online payment (D-38), paid,
// expired (D-24) and the free follow-up (D-80). A rejected payment records nothing and the appointment stays pending (D-138);
// when the payment gets no answer, the page reads the appointment again instead of charging twice (D-145).
import { cap, clock, groups, longDate, mxn, parseDay, stamp } from './fechas';
import { type Appointment, appointmentNow, doctor, payAppointment, payBy, personById, specialty } from './datos';
import { ICON, esc, param, renderHeader, steps } from './portal';
import { atTime, payAction, refundPolicy, statusTag } from './textos';

renderHeader('agendar');
const main = document.querySelector<HTMLElement>('#contenido')!;
const folio = param('folio');
type Phase = 'pending' | 'verifying' | 'failed' | 'noanswer' | 'paid' | 'expired' | 'seg' | 'other';
let phase: Phase = 'pending';
let copied: '' | 'ok' | 'no' = '';
let justPaid = false;

function phaseOf(a: Appointment): Phase {
  if (a.free && a.status === 2) return 'seg';
  if (a.status === 1) return 'pending';
  if (a.status === 2) return 'paid';
  if (a.status === 3) return 'expired';
  return 'other';
}

function render(): void {
  const a = appointmentNow(folio);
  if (!a) {
    main.innerHTML = `<div class="flow"><div class="alert">${ICON.error}<p><b>No encontramos esa cita.</b> Revise sus citas en «Citas».</p></div><a class="btn primary" href="citas.html">Ir a mis citas</a></div>`;
    return;
  }
  if (phase === 'other') { location.replace(`citas.html?folio=${encodeURIComponent(folio)}`); return; }
  const p = personById(a.personId);
  const esp = specialty(a.espId);
  const doc = doctor(a.docId);
  const kid = p.kind !== 'self';
  const hasKids = !!document.querySelector('.nav a[href="menores.html"]');
  const step1 = hasKids ? 'Persona, médico y horario' : 'Médico y horario';
  const pend = phase === 'pending' || phase === 'verifying' || phase === 'failed' || phase === 'noanswer';
  const due = new Date(payBy(a));
  const dueClock = clock(due.getHours() * 60 + due.getMinutes());
  const dueTxt = stamp(payBy(a));
  const dayCap = cap(longDate(parseDay(a.day)));
  const win = `de ${clock(a.start - 15)} a ${clock(a.start + 15)}`;
  const ref = a.ref ? groups(a.ref) : '';
  const tag = statusTag(a);
  const title = phase === 'seg' ? 'Su cita de seguimiento está agendada' : phase === 'paid' ? (justPaid ? 'Pago verificado: su cita está pagada' : 'Su cita está pagada') : phase === 'expired' ? 'Su cita se canceló por falta de pago' : 'Su cita está agendada: falta pagarla';

  let body = '';
  if (pend) {
    const failed = phase === 'failed'
      ? `<div class="alert" role="alert">${ICON.error}<p><b>No se pudo completar el pago.</b> No se realizó ningún cargo y su cita sigue agendada pendiente de pago. Vuelva a pulsar «Pagar en línea» antes de las ${esc(dueClock)}; después de esa hora la cita se cancela por falta de pago.</p></div>`
      : phase === 'noanswer'
        ? `<div class="alert" role="alert">${ICON.error}<p><b>No recibimos respuesta del pago.</b> Revisamos su cita: sigue agendada pendiente de pago y no se registró ningún cargo. Puede volver a pulsar «Pagar en línea».</p></div>`
        : '';
    body = `<section class="sec due" aria-labelledby="due-t">
      <h2 id="due-t" class="due-t" tabindex="-1">${ICON.warn}<span>Pago pendiente: ${esc(payAction(a).replace(/^P/, 'p'))}</span></h2>
      <p class="due-note">Tiene 8 horas desde que agendó. Si no paga a tiempo, la cita se cancela por falta de pago y el horario queda libre.</p>
      ${failed}
      <dl class="paygrid"><div><dt>Consulta</dt><dd>${mxn(a.price)}</dd></div>
        <div><dt>Línea de captura</dt><dd><span class="num">${ref}</span><button type="button" class="copy" data-copiar>${copied === 'ok' ? 'Copiada' : 'Copiar'}<span class="sr"> línea de captura</span></button></dd></div></dl>
      <details class="ficha"><summary><span class="m-open">Ver ficha de pago</span><span class="m-close">Ocultar ficha de pago</span></summary>
        <dl class="ficha-dl"><div><dt>Beneficiario</dt><dd>Hospital Callejas</dd></div><div><dt>Línea de captura</dt><dd class="num">${ref}</dd></div>
        <div><dt>Concepto</dt><dd>Consulta de ${esc(esp.name)}, folio ${esc(a.folio)}</dd></div><div><dt>Importe</dt><dd>${mxn(a.price)}</dd></div><div><dt>Vigencia</dt><dd>Hasta el ${esc(dueTxt)}</dd></div></dl></details>
      <p role="status" class="copy-st">${copied === 'ok' ? 'Línea de captura copiada.' : copied === 'no' ? 'No se pudo copiar. Anote los 20 números de arriba.' : ''}</p>
      <div class="paybox"><h3 class="howto-t">Cómo pagar</h3>
        <ol class="howto"><li>Revise que el importe y la cita sean correctos.</li><li>Pulse «Pagar en línea».</li><li>Espere el aviso «Pago verificado» sin cerrar esta página.</li></ol>
        <div class="note">${ICON.info}<p>Pago de demostración académica: no se realiza ningún cargo real.</p></div>
        ${phase === 'verifying' ? `<div class="verif" aria-hidden="true"><svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" aria-hidden="true"><path d="M21 12a9 9 0 1 1-9-9"/></svg>No cierre esta página.</div>` : ''}
        <div class="pay-acts"><button type="button" class="btn primary" data-pagar aria-disabled="${phase === 'verifying'}">${phase === 'verifying' ? 'Verificando su pago…' : 'Pagar en línea'}</button><button type="button" class="btn quiet" data-rechazo aria-disabled="${phase === 'verifying'}">Simular pago rechazado</button></div>
      </div></section>`;
  } else if (phase === 'paid') {
    body = `<div class="flow ok"><ul class="ok-list"><li><b>Pagado</b><p>${mxn(a.price)} el ${esc(atTime(new Date(a.paidAt!)))}</p></li>
      <li><b>Llegada</b><div><p>${esc(dayCap)}, ${esc(win)}, en recepción. Después, la cita se marca «No acudió», sin reembolso.</p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>Registre ${kid ? 'la' : 'su'} llegada entre 15 minutos antes y 15 minutos después de la hora de la consulta y presente una identificación oficial. ${kid ? `Como la cita es de ${esc(p.first)}, presente la identificación oficial de quien lo acompaña como tutor.` : 'Si la cita es de un menor, presente la identificación oficial de quien lo acompaña como tutor.'}</p></div></details></div></li></ul></div>`;
  } else if (phase === 'seg') {
    const c = a.free!;
    body = `<div class="flow ok"><ul class="ok-list">
      <li><b>Costo</b><p>Sin costo: es la cita de seguimiento del caso ${esc(c.caseId ?? '')}, ligada a la cita ${esc(c.originFolio)}. No hay línea de captura ni pago.</p></li>
      <li><b>Llegada</b><div><p>${esc(dayCap)}, ${esc(win)}, en recepción, con una identificación oficial. Después, la cita se marca «No acudió» y ya no hay otra cita sin costo.</p></div></li>
      <li><b>Si cancela</b><p>Puede cancelarla en «Citas» antes de su inicio, sin reembolso, y pierde la cita sin costo.</p></li></ul></div>`;
  } else {
    body = `<div class="flow"><div class="alert" id="aviso" tabindex="-1">${ICON.error}<p><b>Su cita se canceló porque no se pagó a tiempo.</b> El plazo terminó el ${esc(dueTxt)}. No se le cobró nada. Si aún necesita la consulta, agende una nueva cita.</p></div><a class="btn primary" href="agendar.html">Agendar una nueva cita</a></div>`;
  }

  const notes = phase !== 'expired' && phase !== 'seg'
    ? `<section class="notes" aria-label="Información adicional">
        ${pend ? `<p><b>Recuerde:</b> registre ${kid ? 'la' : 'su'} llegada en recepción con una identificación oficial${kid ? ' (la de quien acompaña al menor como tutor)' : ''}. Tiene 15 minutos de tolerancia, ${esc(win)}. Después, la cita se marca «No acudió» y no hay reembolso.</p>` : ''}
        <details class="more"><summary><span class="m-open">Ver política de cancelación</span><span class="m-close">Ocultar política de cancelación</span></summary><div><p>Puede cancelar en línea, en «Citas», antes de la consulta. De la consulta se le devuelve:</p>${refundPolicy(a, 0)}<p>Las citas no se cambian de fecha. Si necesita otra fecha, cancele esta cita y agende una nueva.</p></div></details>
      </section>`
    : '';

  main.innerHTML = `${steps('Pasos para agendar', [{ name: step1 }, { name: 'Revisión' }], 2, true)}
  <div class="cols"><div class="form">
    <div class="top done"><div class="intro"><h1 id="h1" tabindex="-1">${title}</h1><p>Folio ${esc(a.folio)}.</p></div><span class="status ${tag.cls}">${esc(tag.text)}</span></div>
    ${body}${notes}
    <div class="more-actions">${phase !== 'expired' ? '<button type="button" class="btn quiet" data-pdf>Descargar comprobante (PDF)</button>' : ''}<a class="link48" href="citas.html?folio=${encodeURIComponent(a.folio)}">Ir a mis citas</a></div>
    <p class="sr" role="status">${phase === 'verifying' ? 'Verificando su pago.' : justPaid && phase === 'paid' ? 'Pago verificado. Su cita está en estado Pagada pendiente por atender.' : ''}</p>
  </div>
  <aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Comprobante de cita</h2><span class="folio">Folio ${esc(a.folio)}</span></div>
    <dl><div><dt>Estado</dt><dd>${esc(tag.text)}</dd></div><div><dt>Paciente</dt><dd>${esc(p.name)}</dd></div><div><dt>Especialidad</dt><dd>${esc(esp.name)}</dd></div>
    <div><dt>Médico</dt><dd>${esc(doc.name)}</dd></div><div><dt>Fecha</dt><dd>${esc(dayCap)} de ${a.day.slice(0, 4)}</dd></div><div><dt>Horario</dt><dd>${clock(a.start)} a ${clock(a.start + 120)}</dd></div>
    <div><dt>Consultorio</dt><dd>${esc(doc.office)}</dd></div>
    ${a.ref ? `<div><dt>Línea de captura</dt><dd>${ref}</dd></div>` : ''}
    ${pend ? `<div><dt>Pagar antes de</dt><dd>${esc(cap(dueTxt))} (8 horas desde que agendó)</dd></div>` : ''}
    ${phase === 'paid' ? `<div><dt>Pagada</dt><dd>${esc(cap(stamp(a.paidAt!)))}</dd></div>` : ''}
    <div><dt>Llegada</dt><dd>${cap(esc(win))}, en recepción, con identificación oficial</dd></div>
    <div><dt>Si cancela</dt><dd>${a.free ? 'Sin reembolso; pierde la cita sin costo' : '100% hasta 48 horas antes; 50% hasta 24 horas antes; después, sin reembolso'}</dd></div></dl>
    <div class="sum"><span>${a.free ? 'Cita de seguimiento' : phase === 'paid' ? 'Consulta pagada' : 'Consulta'}</span><b>${a.free ? 'Sin costo' : mxn(a.price)}</b></div>
    <p class="pay-line">${a.free ? 'Cita de seguimiento sin costo: no tiene línea de captura.' : 'El precio quedó fijo al generarse su línea de captura.'}</p>
  </aside></div>`;
}

async function pay(outcome: 'aprobado' | 'rechazado'): Promise<void> {
  if (phase === 'verifying') return;
  phase = 'verifying';
  render();
  try {
    const r = await payAppointment(folio, outcome);
    if (r.ok) { phase = 'paid'; justPaid = true; }
    else phase = r.error === 'vencida' ? 'expired' : r.error === 'rechazado' ? 'failed' : 'noanswer';
  } catch {
    // No answer: read the appointment again; only its stored status says whether it was paid (D-145).
    const a = appointmentNow(folio);
    phase = a && a.status === 2 ? 'paid' : a && a.status === 3 ? 'expired' : 'noanswer';
  }
  render();
  document.getElementById(phase === 'paid' ? 'h1' : 'due-t')?.focus();
}

main.addEventListener('click', (e) => {
  const el = e.target as HTMLElement;
  if (el.closest('[data-pagar]')) void pay('aprobado');
  else if (el.closest('[data-rechazo]')) void pay('rechazado');
  else if (el.closest('[data-pdf]')) window.print();
  else if (el.closest('[data-copiar]')) {
    const a = appointmentNow(folio);
    navigator.clipboard.writeText(a?.ref ?? '').then(() => { copied = 'ok'; render(); }, () => { copied = 'no'; render(); });
  }
});

const first = appointmentNow(folio);
if (first) phase = phaseOf(first);
render();
