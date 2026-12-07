// UI-D02 Consultas: «Por cerrar», today's patients (start a consultation after the check-in, D-55/D-128), and earlier consultations.
import { busy } from '../ui';
import { alertBox, apptRow, esc, frame, note, sameDay } from './marco';
import { appointments, nowDate, patient, startConsultation, toClose } from './mock';

if (frame('consultas')) {
  const main = document.querySelector<HTMLElement>('main')!;
  let q = '';
  const draw = (msg = '') => {
    const now = nowDate();
    const all = appointments();
    const match = (folio: string, pid: string) => !q || folio.toLowerCase().includes(q) || pid === q || patient(pid).name.toLowerCase().includes(q);
    const pc = all.filter(toClose);
    const today = all.filter((a) => sameDay(a.start, now) && !pc.includes(a) && match(a.folio, a.patientId)).sort((a, b) => a.start.localeCompare(b.start));
    const before = all.filter((a) => new Date(a.start) < now && !sameDay(a.start, now) && !pc.includes(a) && [5, 6, 7, 8].includes(a.status) && match(a.folio, a.patientId))
      .sort((a, b) => b.start.localeCompare(a.start));
    const startBtn = (folio: string) => `<button type="button" class="btn primary sm" data-iniciar="${folio}">Iniciar consulta</button>`;
    const rowWithStart = (a: (typeof all)[number]) => {
      const html = apptRow(a);
      return a.status === 2 && a.checkIn && !a.consult
        ? html.replace(`<a class="lnk" href="consulta.html?cita=${a.folio}">Ir a la consulta</a>`, '').replace('<div class="e">', `<div class="e">${startBtn(a.folio)}`) : html;
    };
    main.innerHTML = `<div class="ptitle"><h1>Consultas</h1><p>Inicie la consulta cuando recepción registre la llegada del paciente.</p></div>
      ${msg}
      ${pc.length ? `<section class="sec" aria-labelledby="h-pc"><h2 id="h-pc">Por cerrar</h2>
        ${note('Estas consultas siguen en curso después de sus 2 horas. Ciérrelas o declárelas incompletas dentro de las 24 horas desde su inicio.', 'warn')}
        <ul class="rows">${pc.map((a) => apptRow(a)).join('')}</ul></section>` : ''}
      <form class="filters noprint" role="search" id="f">
        <div class="field"><label for="q">Buscar paciente o folio</label><input id="q" value="${esc(q)}" autocomplete="off"></div>
        <button class="btn quiet" type="submit">Buscar</button>${q ? '<button class="btn quiet" type="button" data-limpiar>Quitar búsqueda</button>' : ''}
      </form>
      <section class="sec" aria-labelledby="h-hoy"><h2 id="h-hoy">Hoy</h2>
        <ul class="rows">${today.map(rowWithStart).join('') || '<li><span class="soft">Sin consultas hoy' + (q ? ' con esa búsqueda' : '') + '.</span></li>'}</ul></section>
      <section class="sec" aria-labelledby="h-ant"><h2 id="h-ant">Anteriores</h2>
        <ul class="rows">${before.map((a) => apptRow(a, { date: true })).join('') || '<li><span class="soft">Sin consultas anteriores' + (q ? ' con esa búsqueda' : '') + '.</span></li>'}</ul></section>`;
  };
  main.addEventListener('submit', (e) => {
    e.preventDefault();
    q = main.querySelector<HTMLInputElement>('#q')!.value.trim().toLowerCase();
    draw();
    main.querySelector<HTMLInputElement>('#q')!.focus();
  });
  main.addEventListener('click', async (e) => {
    const t = e.target as HTMLElement;
    if (t.closest('[data-limpiar]')) { q = ''; draw(); return main.querySelector<HTMLInputElement>('#q')!.focus(); }
    const b = t.closest<HTMLButtonElement>('[data-iniciar]');
    if (!b) return;
    const folio = b.dataset.iniciar!;
    const r = await busy(b, 'Iniciando…', () => startConsultation(folio));
    if (r.ok) location.href = `consulta.html?cita=${folio}`;
    else { draw(alertBox('No se pudo iniciar la consulta: la cita ya no está pagada con llegada registrada. Actualice la página.')); main.querySelector<HTMLElement>('.alert')?.focus(); }
  });
  draw();
}
