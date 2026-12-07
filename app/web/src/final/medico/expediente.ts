// UI-D03 Expediente: read-only record of a patient with a paid appointment, from 24 hours before it until its consultation closes (D-24; D-142).
import { esc, frame, note, param } from './marco';
import { previous, patientBox, serviceResults } from './ficha';
import { appointment, patient, recordOpen } from './mock';

if (frame('consultas')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const folio = param('cita');
  let allPrev = false, allRes = false;
  const draw = () => {
    const a = appointment(folio);
    const crumb = `<p class="crumb"><a href="agenda.html">Agenda</a> / ${esc(folio)}</p>`;
    if (!a) { main.innerHTML = `${crumb}<div class="empty"><h3>No se encontró la cita</h3><p>Vuelva a la <a href="agenda.html">Agenda</a>.</p></div>`; return; }
    if (!recordOpen(a)) {
      main.innerHTML = `${crumb}<div class="ptitle"><h1>Expediente</h1></div>${note('El expediente se abre 24 horas antes de una cita pagada y se cierra cuando termina la consulta.', 'warn')}`;
      return;
    }
    main.innerHTML = `${crumb}<div class="ptitle"><h1>Expediente de ${esc(patient(a.patientId).name)}</h1>
      <p>Solo lectura. Lo que registre en la consulta se agrega al cerrarla.</p></div>
      ${patientBox(a)}${a.checkIn || a.consult ? `<div class="acts"><a class="btn primary" href="consulta.html?cita=${a.folio}">Ir a la consulta</a></div>` : ''}
      ${previous(a.patientId, allPrev)}${serviceResults(a.patientId, allRes)}`;
  };
  main.addEventListener('click', (e) => {
    const t = e.target as HTMLElement;
    if (t.closest('[data-todas]')) { allPrev = true; draw(); }
    if (t.closest('[data-todos]')) { allRes = true; draw(); }
  });
  draw();
}
