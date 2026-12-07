// UI-P06 Cancelar cita: online, before the start (D-36): 100% from 48 hours before, 50% from 24 hours, nothing under 24 hours;
// an unpaid appointment has nothing to refund and a free follow-up is lost without refund (D-80). Services are not cancelable (D-78).
import { cap, clock, longDate, mxn, parseDay, stamp } from './fechas';
import { NOW, STATUS, appointmentNow, cancelAppointment, doctor, hoursBefore, personById, refundPct, specialty, startOf } from './datos';
import { ICON, esc, param, renderHeader } from './portal';

renderHeader('citas');
const main = document.querySelector<HTMLElement>('#contenido')!;
const folio = param('folio');
let done: { pct: number; amount: number; refundId?: string } | null = null;
let failed = '';
let sending = false;

function render(): void {
  const a = appointmentNow(folio);
  if (!a) {
    main.innerHTML = `<a class="back" href="citas.html">Volver a Citas</a><div class="alert" role="alert">${ICON.error}<p><b>No encontramos esa cita.</b> Revise sus citas en «Citas».</p></div>`;
    return;
  }
  const p = personById(a.personId);
  const kid = p.kind !== 'self';
  const doc = doctor(a.docId);
  const started = hoursBefore(a) <= 0;
  const cancelable = (a.status === 1 || a.status === 2) && !started;
  const paid = a.status === 2 && !a.free;
  const pct = refundPct(a);
  const band = paid ? (pct === 100 ? 0 : pct === 50 ? 1 : 2) : -1;
  const s = startOf(a);
  const t48 = new Date(s.getTime() - 48 * 3_600_000), t24 = new Date(s.getTime() - 24 * 3_600_000);
  const at = (d: Date) => `${longDate(d)}, ${clock(d.getHours() * 60 + d.getMinutes())}`;
  const bands: [string, string, string][] = [
    ['48 horas o más antes del inicio', `Hasta el ${at(t48)}`, '100%'],
    ['De 24 a menos de 48 horas antes', `Del ${at(t48)}, al ${at(t24)}`, '50%'],
    ['Menos de 24 horas antes', `Después del ${at(t24)}`, '0%'],
  ];
  const nowTxt = cap(stamp(NOW.toISOString(), true));
  const data: [string, string][] = [
    ['Folio', a.folio], ['Paciente', kid ? `${p.name}, menor a su cargo` : p.name],
    ['Consulta', `${specialty(a.espId).name} con ${doc.name.startsWith('Dra.') ? 'la' : 'el'} ${doc.name}`],
    ['Fecha y horario', `${cap(longDate(parseDay(a.day), true))}, ${clock(a.start)} a ${clock(a.start + 120)}`],
    ['Estado', done ? STATUS[4] : STATUS[a.status]],
    a.free ? ['Importe', 'Sin costo'] : ['Pagado', a.paidAt ? `${mxn(a.price)}, en línea, el ${longDate(new Date(a.paidAt))}` : 'Sin pago todavía'],
  ];
  const title = done ? 'Cita cancelada' : started && (a.status === 1 || a.status === 2) ? 'Esta cita ya no se puede cancelar' : !cancelable ? 'Esta cita no se puede cancelar' : a.free ? 'Cancelación de una cita sin costo' : '¿Cancelar esta cita?';

  let html = `<a class="back" href="citas.html?folio=${esc(a.folio)}">Volver a Citas</a><div class="cx"><div class="top"><div class="intro"><h1>${title}</h1><p>${esc(nowTxt)}</p></div></div>`;
  if (done) {
    const r = done.pct > 0 ? `Reembolso de ${mxn(done.amount)} (${done.pct}%): se procesa en línea.` : a.free ? 'Sin reembolso: perdió la cita sin costo.' : a.paidAt ? 'Sin reembolso (0%).' : 'Sin pago, no hay reembolso.';
    html += `<div class="done-box"><span class="status sm bad">${STATUS[4]}</span><p role="status" id="done-msg" tabindex="-1">La cita ${esc(a.folio)} quedó «${STATUS[4]}». ${esc(r)}</p>
      <div class="done-acts">${done.refundId ? `<a class="btn primary" href="reembolsos.html?id=${done.refundId}">Ver seguimiento del reembolso</a><a class="link48" href="citas.html">Ir a Citas</a>` : '<a class="btn primary" href="citas.html">Ir a Citas</a>'}</div></div>`;
  }
  if (!done && started && (a.status === 1 || a.status === 2)) html += `<div class="alert" role="alert">${ICON.error}<p><b>No se puede cancelar: la cita empezó a las ${clock(a.start)}.</b> Desde la hora de inicio ya no se puede cancelar en línea. No se cambió nada.</p></div>`;
  if (!done && !cancelable && !started) html += `<div class="alert" role="alert">${ICON.error}<p><b>Esta cita ya está en estado «${esc(STATUS[a.status])}».</b> Solo se cancelan las citas pendientes de pago o pagadas que aún no empiezan.</p></div>`;
  if (failed) html += `<div class="alert" role="alert" id="aviso" tabindex="-1">${ICON.error}<p>${failed}</p></div>`;
  if (a.free && !done) html += `<div class="note">${ICON.info}<p>Es una cita de seguimiento sin costo, ligada a la cita original ${esc(a.free.originFolio)}${a.free.caseId ? ` y al caso ${esc(a.free.caseId)}` : ''}. Si la cancela, no hay reembolso (no pagó nada en esta cita) y pierde la cita sin costo.</p></div>`;
  html += `<section class="sec" aria-labelledby="s-cita"><div class="sec-head"><h2 id="s-cita" class="plain">La cita</h2></div><dl class="paygrid">${data.map(([k, v]) => `<div><dt>${esc(k)}</dt><dd>${esc(v)}</dd></div>`).join('')}</dl></section>`;

  if (!done && cancelable && !a.free) {
    const label = paid ? 'Reembolso estimado' : 'Reembolso';
    const amount = paid ? `${mxn((a.price * pct) / 100)} (${pct}%)` : 'No aplica';
    const h = Math.floor(hoursBefore(a));
    const text = !paid ? 'La cita aún no está pagada: al cancelarla no hay pago que reembolsar. Si la paga y la cancela después, se aplican estos plazos.'
      : pct === 100 ? 'Faltan más de 48 horas para el inicio.' : pct === 50 ? `Faltan ${h} horas para el inicio: de 24 a menos de 48 horas antes corresponde la mitad.` : `Faltan ${h} horas para el inicio: con menos de 24 horas no hay reembolso.`;
    html += `<section class="sec" aria-labelledby="s-reem"><div class="sec-head"><h2 id="s-reem" class="plain">Reembolso</h2></div>
      <p class="est"><span>${label}</span><b>${amount}</b></p><p class="body">${esc(text)}</p>
      <ul class="bands" aria-label="Plazos de reembolso de consultas">${bands.map(([n, w, pc], i) => `<li class="${i === band ? 'is-now' : ''}"><span><span class="b-name">${n}</span><span class="b-when">${esc(w)}</span>${i === band ? `<span class="b-now">Su caso: ${esc(nowTxt.charAt(0).toLowerCase() + nowTxt.slice(1))}</span>` : ''}</span><span class="b-pct">${pc}</span></li>`).join('')}</ul></section>`;
  }
  if (!done && cancelable) {
    const c2 = a.free ? 'No hay reembolso: esta cita no tenía costo, y pierde la cita sin costo. No tiene que ir a caja.'
      : band === 0 || band === 1 ? 'El reembolso se procesa en línea y lo sigue en «Seguimiento de reembolsos». No tiene que ir a caja.'
        : band === 2 ? 'No hay reembolso (0%). No tiene que ir a caja.' : 'No hay reembolso: la cita no está pagada. No tiene que ir a caja.';
    html += `<section class="sec" aria-labelledby="s-al"><div class="sec-head"><h2 id="s-al" class="plain">Al cancelar</h2></div>
      <ul class="conseq"><li>La cita queda «Cancelada por el paciente» y su horario se libera.</li><li>${c2}</li><li>La cancelación no se deshace. Si quiere otra fecha, agende una cita nueva aparte.</li></ul></section>
      <div class="actions"><button type="button" class="btn primary" data-cancelar${sending ? ' aria-disabled="true"' : ''}>${sending ? 'Cancelando…' : 'Cancelar la cita'}</button><a class="btn quiet" href="citas.html?folio=${esc(a.folio)}">Volver sin cancelar</a></div>`;
  } else if (!done) {
    html += '<div class="actions"><a class="btn quiet" href="citas.html">Volver a Citas</a></div>';
  }
  main.innerHTML = html + '</div>';
}

main.addEventListener('click', async (e) => {
  if (!(e.target as HTMLElement).closest('[data-cancelar]') || sending) return;
  sending = true;
  failed = '';
  render();
  try {
    const r = await cancelAppointment(folio);
    sending = false;
    if (r.ok) done = { pct: r.refund?.pct ?? 0, amount: r.refund?.amount ?? 0, refundId: r.refund?.id };
    else failed = r.error === 'ya_empezo' ? '<b>No se puede cancelar: la cita ya empezó.</b> No se cambió nada.' : '<b>Esta cita ya no se puede cancelar.</b> Su estado cambió; revísela en «Citas».';
  } catch {
    sending = false;
    failed = '<b>No se pudo cancelar la cita.</b> Revise su conexión. Antes de intentar de nuevo, revise en «Citas» si la cita ya quedó cancelada.';
  }
  render();
  document.getElementById(done ? 'done-msg' : 'aviso')?.focus();
});

render();
