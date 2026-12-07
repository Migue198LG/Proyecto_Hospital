// UI-D07 Bitácora de citas (D-114): every status change of a patient's appointments with the rubric columns. The diagnosis shows
// only for this doctor's attended appointments; other doctors' rows show «—» (D-142).
import { busy, mxn } from '../ui';
import { esc, frame, short, status } from './marco';
import { findPatient, patientLog, STATUS, type Patient } from './mock';

if (frame('bitacora')) {
  const main = document.querySelector<HTMLElement>('main')!;
  let found: Patient | null = null, searched = '';
  const draw = () => {
    const rows = found ? patientLog(found.id) : [];
    main.innerHTML = `<div class="ptitle"><h1>Bitácora de citas</h1><p>Cada cambio de estado de las citas de un paciente que ha atendido. El diagnóstico solo aparece en sus propias consultas atendidas.</p></div>
      <form class="filters" role="search" id="f"><div class="field"><label for="q">Identificador o nombre del paciente</label><input id="q" value="${esc(searched)}" autocomplete="off"><p class="err" id="qe"></p></div>
        <button class="btn primary sm" type="submit" id="go">Buscar</button></form>
      ${!searched ? '<div class="empty"><h3>Busque un paciente</h3><p>Por ejemplo, el paciente 1203.</p></div>'
        : !found ? `<div class="empty"><h3>No se encontró el paciente</h3><p>Solo aparecen pacientes que han tenido cita con usted. Revise «${esc(searched)}».</p></div>`
        : `<h2 style="margin:0;font-size:var(--fs-3)">${esc(found.name)} · paciente ${esc(found.id)} · ${rows.length} movimientos</h2>
        <div class="tbl-wrap"><table class="tbl"><caption class="sr">Bitácora de citas de ${esc(found.name)}</caption>
        <thead><tr><th scope="col">Bitácora</th><th scope="col">Fecha del movimiento</th><th scope="col">Folio de cita</th><th scope="col">Fecha de la cita</th><th scope="col">Estatus</th>
          <th scope="col">Médico</th><th scope="col">Especialidad</th><th scope="col" class="num">Costo</th><th scope="col">Paciente</th><th scope="col">Diagnóstico</th></tr></thead>
        <tbody>${rows.map((l) => `<tr><td class="nw">${esc(l.id)}</td><td class="nw">${esc(short(l.at))}</td><td class="nw">${esc(l.folio)}</td>
          <td class="nw">${esc(short(l.start))}</td><td>${status(STATUS[l.status])}</td><td>${esc(l.doctor)}</td><td>${esc(l.specialty)}</td>
          <td class="num">${l.price ? mxn(l.price) : 'Sin costo'}</td><td>${esc(found!.name)}</td><td>${l.dx ? esc(l.dx) : '—'}</td></tr>`).join('')}</tbody></table></div>`}`;
  };
  main.addEventListener('submit', async (e) => {
    e.preventDefault();
    const q = main.querySelector<HTMLInputElement>('#q')!;
    if (!q.value.trim()) { main.querySelector('#qe')!.textContent = 'Escriba el identificador o el nombre.'; return q.focus(); }
    found = await busy(main.querySelector<HTMLButtonElement>('#go')!, 'Buscando…', () => findPatient(q.value));
    searched = q.value.trim();
    draw();
    main.querySelector<HTMLInputElement>('#q')!.focus();
  });
  draw();
}
