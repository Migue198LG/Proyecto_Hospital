// UI-D04 Receta: one prescription this doctor issued (D-142). «Descargar PDF para imprimir» prints it from the browser here;
// the real PDF comes from the API (D-52). The patient receives it printed.
import { age, day, esc, frame, hm, param } from './marco';
import { appointment, doctor, nowDate, patient, prescription } from './mock';

if (frame('recetas')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const r = prescription(param('folio'));
  const crumb = `<p class="crumb"><a href="recetas.html">Recetas</a> / ${esc(param('folio'))}</p>`;
  if (!r) {
    main.innerHTML = `${crumb}<div class="empty"><h3>Receta no disponible</h3><p>Solo puede ver las recetas que usted emitió.</p></div>`;
  } else {
    const p = patient(r.patientId), d = doctor(), a = appointment(r.cita);
    const list = (x: string[], none: string) => (x.length ? `<ul>${x.map((i) => `<li>${esc(i)}</li>`).join('')}</ul>` : `<p class="soft">${none}</p>`);
    main.innerHTML = `${crumb}<div class="acts noprint"><button type="button" class="btn primary" id="pdf">Descargar PDF para imprimir</button>
        <a class="btn quiet" href="consultas.html">Volver a Consultas</a></div>
      <article class="rxdoc" aria-labelledby="rx-t">
        <div class="rxhead"><div><h2 id="rx-t">Hospital Callejas · Receta ${esc(r.folio)}</h2><p class="soft">Emitida el ${esc(day(r.issuedAt, true))}, ${esc(hm(r.issuedAt))} · cita ${esc(r.cita)}</p></div>
          <div><b>${esc(d.name)}</b><p class="soft">${esc(d.specialty)} · cédula ${esc(d.license)} · consultorio ${esc(d.room)}</p></div></div>
        <div class="kv"><div><span>Paciente</span><b>${esc(p.name)}</b></div><div><span>Identificador</span><b>${esc(p.id)}</b></div>
          <div><span>Edad</span><b>${age(p.birth, a ? new Date(a.start) : nowDate())} años</b></div><div><span>Peso y estatura</span><b>${esc(r.weight || '—')} kg · ${esc(r.height || '—')} m</b></div></div>
        <h3>Diagnóstico</h3><p>${esc(r.dx)}</p>
        <h3>Tratamiento</h3><p>${esc(r.tx)}</p>
        <h3>Medicamentos</h3>${list(r.meds, 'Sin medicamentos.')}
        <h3>Servicios indicados</h3>${list(r.svcs, 'Sin servicios.')}
        <h3>Observaciones</h3><p>${esc(r.obs || '—')}</p>
        <h3>Resultado de la consulta</h3><p>${esc(r.result)}</p>
        <p class="soft" style="font-size:var(--fs-7)">Receta final: no admite correcciones ni agregados.</p>
      </article>`;
    main.querySelector('#pdf')!.addEventListener('click', () => window.print());
    if (param('imprimir') === '1') setTimeout(() => window.print(), 300);
  }
}
