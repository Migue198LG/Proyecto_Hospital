// UI-D04 Recetas: only the prescriptions this doctor issued (D-142), newest first, searchable by patient or folio.
import { Day, esc, frame, hm } from './marco';
import { patient, prescriptions } from './mock';

if (frame('recetas')) {
  const main = document.querySelector<HTMLElement>('main')!;
  let q = '';
  const draw = () => {
    const list = prescriptions().filter((r) => !q || r.folio.toLowerCase().includes(q) || r.cita.toLowerCase().includes(q) || r.patientId === q || patient(r.patientId).name.toLowerCase().includes(q));
    main.innerHTML = `<div class="ptitle"><h1>Recetas</h1><p>Solo aparecen las recetas que usted emitió. El paciente la recibe impresa: no la ve en su portal.</p></div>
      <form class="filters" role="search" id="f"><div class="field"><label for="q">Buscar paciente, receta o cita</label><input id="q" value="${esc(q)}" autocomplete="off"></div>
        <button class="btn quiet" type="submit">Buscar</button>${q ? '<button class="btn quiet" type="button" data-limpiar>Quitar búsqueda</button>' : ''}</form>
      ${list.length ? `<div class="tbl-wrap"><table class="tbl"><caption class="sr">Recetas emitidas</caption>
        <thead><tr><th scope="col">Receta</th><th scope="col">Emitida</th><th scope="col">Paciente</th><th scope="col">Diagnóstico</th><th scope="col"><span class="sr">Acciones</span></th></tr></thead>
        <tbody>${list.map((r) => `<tr><td class="nw">${esc(r.folio)}<br><span class="soft">${esc(r.cita)}</span></td><td class="nw">${esc(Day(r.issuedAt, true))}<br>${esc(hm(r.issuedAt))}</td>
          <td>${esc(patient(r.patientId).name)}<br><span class="soft">Paciente ${esc(r.patientId)}</span></td><td>${esc(r.dx)}</td>
          <td class="nw"><a class="lnk" href="receta.html?folio=${r.folio}">Ver</a> · <a class="lnk" href="receta.html?folio=${r.folio}&imprimir=1">Imprimir</a></td></tr>`).join('')}</tbody></table></div>`
        : `<div class="empty"><h3>${q ? 'Ninguna receta coincide' : 'Aún no ha emitido recetas'}</h3><p>${q ? 'Revise lo que escribió.' : 'Se emiten al cerrar una consulta.'}</p></div>`}`;
  };
  main.addEventListener('submit', (e) => { e.preventDefault(); q = main.querySelector<HTMLInputElement>('#q')!.value.trim().toLowerCase(); draw(); main.querySelector<HTMLInputElement>('#q')!.focus(); });
  main.addEventListener('click', (e) => { if ((e.target as HTMLElement).closest('[data-limpiar]')) { q = ''; draw(); } });
  draw();
}
