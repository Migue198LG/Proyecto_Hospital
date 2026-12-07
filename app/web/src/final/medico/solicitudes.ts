// UI-D06 Solicitudes de cancelación (D-122; D-132): the doctor asks reception to cancel an appointment before its start, with a mandatory reason.
import { block, Day, esc, frame, note, status } from './marco';
import { appointments, nowDate, patient } from './mock';

if (frame('solicitudes')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const now = nowDate();
  const all = appointments();
  const sent = all.filter((a) => a.request).sort((a, b) => b.request!.sentAt.localeCompare(a.request!.sentAt));
  const can = all.filter((a) => a.status === 2 && !a.consult && !a.request && new Date(a.start) > now).sort((a, b) => a.start.localeCompare(b.start));
  const dec = (d: string) => (d === 'pendiente' ? status('Pendiente de recepción', 'warn') : d === 'aprobada' ? status('Aprobada', 'done') : status('Rechazada', 'bad'));
  main.innerHTML = `<div class="ptitle"><h1>Solicitudes de cancelación</h1><p>Recepción aprueba o rechaza cada solicitud antes del inicio de la cita. Una solicitud enviada no se retira.</p></div>
    ${note('Si no podrá atender, pida la cancelación de cada cita. Al aprobarse, la cita queda «Cancelada por el doctor» y el paciente recibe su reembolso o reagenda sin costo.')}
    <section class="sec" aria-labelledby="h-env"><h2 id="h-env">Enviadas</h2>
      <ul class="rows">${sent.map((a) => `<li><span><span class="r-name">${esc(patient(a.patientId).name)} · ${esc(Day(a.start))}, ${esc(block(a.start))}</span>
        <span class="r-meta">${esc(a.folio)} · motivo: ${esc(a.request!.reason)}</span></span>
        <span class="r-end">${dec(a.request!.decision)}<a class="lnk" href="solicitud.html?cita=${a.folio}">Ver</a></span></li>`).join('') || '<li><span class="soft">No ha enviado solicitudes.</span></li>'}</ul></section>
    <section class="sec" aria-labelledby="h-new"><h2 id="h-new">Pedir la cancelación de una cita</h2>
      <ul class="rows">${can.map((a) => `<li><span><span class="r-name">${esc(Day(a.start))}, ${esc(block(a.start))}</span>
        <span class="r-meta">${esc(patient(a.patientId).name)} · ${esc(a.folio)}</span></span>
        <span class="r-end"><a class="lnk" href="solicitud.html?cita=${a.folio}">Pedir cancelación</a></span></li>`).join('') || '<li><span class="soft">No tiene citas pagadas por venir sin solicitud.</span></li>'}</ul></section>`;
}
