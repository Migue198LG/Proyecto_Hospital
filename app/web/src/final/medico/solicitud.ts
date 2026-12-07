// UI-D06 Solicitud de cancelación: write the reason and send it, or see how reception decided (D-122).
import { busy } from '../ui';
import { alertBox, block, Day, esc, frame, hm, note, param, status } from './marco';
import { appointment, nowDate, patient, requestCancellation } from './mock';

if (frame('solicitudes')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const folio = param('cita');
  const draw = (msg = '') => {
    const a = appointment(folio);
    const crumb = `<p class="crumb"><a href="solicitudes.html">Solicitudes de cancelación</a> / ${esc(folio)}</p>`;
    if (!a) { main.innerHTML = `${crumb}<div class="empty"><h3>No se encontró la cita</h3></div>`; return; }
    const head = `${crumb}<div class="ptitle"><h1>Cancelación de la cita ${esc(a.folio)}</h1>
      <p>${esc(patient(a.patientId).name)} · ${esc(Day(a.start, true))}, ${esc(block(a.start))}</p></div>${msg}`;
    const r = a.request;
    if (r) {
      main.innerHTML = `${head}<dl class="pbox">
        <div><dt>Enviada</dt><dd>${esc(Day(r.sentAt))}, ${esc(hm(r.sentAt))}</dd></div>
        <div><dt>Estado</dt><dd>${r.decision === 'pendiente' ? status('Pendiente de recepción', 'warn') : r.decision === 'aprobada' ? status('Aprobada', 'done') : status('Rechazada', 'bad')}</dd></div>
        <div style="grid-column:1/-1"><dt>Motivo</dt><dd>${esc(r.reason)}</dd></div>
        ${r.decidedAt ? `<div><dt>Decidió</dt><dd>${esc(r.by ?? '')}, ${esc(Day(r.decidedAt))} ${esc(hm(r.decidedAt))}</dd></div>` : ''}
        ${r.rejectReason ? `<div style="grid-column:1/-1"><dt>Motivo del rechazo</dt><dd>${esc(r.rejectReason)}</dd></div>` : ''}</dl>
        ${r.decision === 'pendiente' ? note('Recepción decide antes del inicio de la cita. Si no decide a tiempo, la cita sigue en pie y usted la atiende.') : r.decision === 'rechazada' ? note('La cita sigue en pie.', 'warn') : ''}`;
      return;
    }
    if (a.status !== 2 || a.consult || nowDate() >= new Date(a.start)) {
      main.innerHTML = `${head}${note('Ya no se puede pedir la cancelación: la cita empezó o ya no está pagada pendiente por atender.', 'warn')}`;
      return;
    }
    main.innerHTML = `${head}<form id="f" class="form" novalidate style="display:flex;flex-direction:column;gap:16px;max-width:640px">
      <div class="field" id="fld-m"><label for="m">Motivo (obligatorio)</label><p class="hint">Recepción lo lee para decidir. No se puede retirar después de enviarla.</p>
        <textarea id="m" maxlength="400"></textarea><p class="err" id="me"></p></div>
      <div class="acts"><button class="btn primary" type="submit" id="go">Enviar solicitud</button><a class="btn quiet" href="solicitudes.html">Cancelar</a></div></form>`;
  };
  main.addEventListener('submit', async (e) => {
    e.preventDefault();
    const m = main.querySelector<HTMLTextAreaElement>('#m')!;
    if (!m.value.trim()) { main.querySelector('#fld-m')!.classList.add('bad'); main.querySelector('#me')!.textContent = 'Escriba el motivo.'; return m.focus(); }
    const r = await busy(main.querySelector<HTMLButtonElement>('#go')!, 'Enviando…', () => requestCancellation(folio, m.value));
    if (r.ok) draw(note('Solicitud enviada a recepción.'));
    else draw(alertBox(r.error === 'ya_enviada' ? 'Esta cita ya tiene una solicitud.' : r.error === 'ya_empezo' ? 'La cita ya empezó: no se puede pedir su cancelación.' : 'Escriba el motivo.'));
    main.querySelector<HTMLElement>('h1')?.setAttribute('tabindex', '-1');
    main.querySelector<HTMLElement>('h1')?.focus();
  });
  draw();
}
