// UI-P13 Consulta incompleta: administrative data of the case, never clinical content (D-57; D-81), and the choice
// between a free follow-up booked within 48 hours (D-80) and a 100% refund with no administrator validation (D-79).
import { cap, clock, longDate, mxn, parseDay, stamp } from './fechas';
import { NOW, appointmentNow, caseById, chooseRefund, doctor, personById, refundDone, refundOf, specialty } from './datos';
import { ICON, esc, fieldErr, param, renderHeader } from './portal';
import { atTime } from './textos';

renderHeader('citas');
const main = document.querySelector<HTMLElement>('#contenido')!;
const id = param('caso');
let pick: '' | 'seg' | 'reem' = '';
let tried = false;
let dlg = false;
let doneMsg = '';
let sending = false;


function render(): void {
  const c = caseById(id);
  const a = c ? appointmentNow(c.folio) : null;
  if (!c || !a) {
    main.innerHTML = `<a class="back" href="inicio.html">Volver al inicio</a><div class="alert" role="alert">${ICON.error}<p><b>No encontramos ese caso.</b> Revise sus citas en «Citas».</p></div>`;
    return;
  }
  const p = personById(a.personId);
  const kid = p.kind !== 'self';
  const doc = doctor(a.docId);
  const open = new Date(c.deadline) > NOW;
  const limit = atTime(new Date(c.deadline));
  const r = refundOf(a.folio);
  const follow = c.followFolio ? appointmentNow(c.followFolio) : null;
  const phase = !c.choice ? 'eleccion' : c.choice === 'seguimiento' ? 'cita' : r && refundDone(r) ? 'hecho' : 'reemb';
  const st = { eleccion: open ? ['Pendiente de su elección', ''] : ['Solo puede pedir reembolso', 'warn'], cita: ['Cita de seguimiento agendada', 'done'], reemb: ['Reembolso en proceso: caso cerrado', 'done'], hecho: ['Reembolso realizado: caso cerrado', 'done'] }[phase];
  const chose = c.choiceAt ? `el ${stamp(c.choiceAt, true)}` : '';
  if (!open && pick === 'seg') pick = '';

  let html = `<a class="back" href="inicio.html">Volver al inicio</a><div class="ci">
    <div class="top"><div class="intro"><h1>Consulta incompleta</h1><p>Caso ${esc(c.id)}. La consulta no se pudo completar y su receta no se emitió.</p></div><span class="status sm ${st[1]}">${st[0]}</span></div>
    <p class="done-msg" role="status" id="done-msg" tabindex="-1">${esc(doneMsg)}</p>
    <section class="sec" aria-labelledby="s-caso"><div class="sec-head"><h2 id="s-caso" class="plain">Datos del caso</h2></div>
    <dl class="paygrid">
      <div><dt>Folio del caso</dt><dd>${esc(c.id)}</dd></div>
      <div><dt>Paciente</dt><dd>${esc(kid ? `${p.name}, menor a su cargo; usted elige como su ${p.relation === 'Padre' ? 'tutor' : 'tutora'}` : p.name)}</dd></div>
      <div><dt>Cita</dt><dd>${esc(a.folio)}</dd></div>
      <div><dt>Especialidad</dt><dd>${esc(specialty(a.espId).name)}</dd></div>
      <div><dt>Médico</dt><dd>${esc(doc.name)}</dd></div>
      <div><dt>Fecha de la cita</dt><dd>${esc(cap(longDate(parseDay(a.day), true)))}, ${clock(a.start)} a ${clock(a.start + 120)}</dd></div>
      <div><dt>Motivo</dt><dd>${esc(`${c.reason} ${c.by === 'medico' ? `Lo registró ${doc.name.startsWith('Dra.') ? 'la médica' : 'el médico'}.` : c.by === 'recepcion' ? 'Lo registró recepción.' : 'Lo marcó el sistema.'}`)}</dd></div>
      <div><dt>Caso abierto</dt><dd>${esc(cap(stamp(c.declaredAt, true)))}</dd></div>
      <div><dt>Pago verificado de la consulta</dt><dd>${mxn(a.price)}</dd></div>
      <div><dt>Estado de la cita</dt><dd>Atención incompleta</dd></div>
      <div><dt>Estado del caso</dt><dd>${st[0]}</dd></div>
    </dl>
    <p class="help">Aquí no se muestra contenido clínico de la consulta. La consulta original no se reanuda: si elige seguimiento, tendrá una consulta nueva.</p></section>`;

  if (phase === 'eleccion') {
    const errId = tried && !pick ? 'el-err' : '';
    html += `<section class="sec" aria-labelledby="s-el"><fieldset><legend class="choice-legend" id="s-el">¿Qué prefiere?</legend>
      <p class="help">Puede elegir una de las dos opciones; no puede tener ambas.</p>
      <div class="opts">
        <label class="opt ${!open ? 'is-off' : pick === 'seg' ? 'is-on' : ''}"><input type="radio" name="eleccion" value="seg"${pick === 'seg' ? ' checked' : ''}${open ? '' : ' disabled'} aria-describedby="seg-plazo ${errId}"><span><span class="opt-name">Continuar seguimiento</span><span class="opt-meta">Usted agenda una cita de consulta nueva, sin costo, de ${esc(specialty(a.espId).name)}. Ya vienen la persona y la especialidad; usted elige fecha y horario.</span><span class="opt-meta" id="seg-plazo">${open ? `Tiene hasta el ${esc(limit)} para reagendarla sin costo.` : `Ya no está disponible: pasaron las 48 horas desde que se abrió el caso (venció el ${esc(limit)}). Solo puede pedir reembolso.`}</span></span><span class="opt-end">Sin costo</span></label>
        <label class="opt ${pick === 'reem' ? 'is-on' : ''}"><input type="radio" name="eleccion" value="reem"${pick === 'reem' ? ' checked' : ''}${errId ? ` aria-describedby="${errId}"` : ''}><span><span class="opt-name">Solicitar reembolso</span><span class="opt-meta">Se le reembolsa el 100% del pago de la consulta en línea y el caso se cierra. Lo sigue en «Seguimiento de reembolsos».</span></span><span class="opt-end">${mxn(a.price)}</span></label>
      </div>${errId ? fieldErr('Elija una opción para continuar.', 'el-err') : ''}</fieldset></section>
      <div class="actions">${pick === 'seg' ? `<a class="btn primary" href="agendar.html?caso=${encodeURIComponent(c.id)}">Agendar cita de seguimiento</a>` : '<button type="button" class="btn primary" id="btn-enviar" data-enviar>Solicitar reembolso</button>'}<a class="btn quiet" href="inicio.html">Volver al inicio</a></div>`;
  } else {
    const title = { cita: 'Su cita de seguimiento', reemb: 'Reembolso en proceso', hecho: 'Reembolso realizado' }[phase];
    const txt = phase === 'cita'
      ? `Usted agendó su cita de seguimiento sin costo ${chose}, ligada a la cita ${a.folio} y a este caso. Se atiende como cualquier otra cita.`
      : `Usted eligió «Solicitar reembolso» ${chose}${chose.endsWith('.') ? '' : '.'} ${phase === 'hecho' ? 'Se le reembolsaron' : 'Se le reembolsan'} ${mxn(a.price)} (100% del pago de la consulta) en línea y el caso quedó cerrado.`;
    html += `<section class="sec" aria-labelledby="s-sig"><div class="sec-head"><h2 id="s-sig" class="plain">${title}</h2></div><p class="body">${esc(txt)}</p>
      ${follow ? `<dl class="paygrid"><div><dt>Folio</dt><dd>${esc(follow.folio)}</dd></div><div><dt>Fecha y horario</dt><dd>${esc(cap(longDate(parseDay(follow.day), true)))}, ${clock(follow.start)} a ${clock(follow.start + 120)}</dd></div><div><dt>Médico</dt><dd>${esc(doctor(follow.docId).name)}, consultorio ${esc(doctor(follow.docId).office)}</dd></div><div><dt>Importe</dt><dd>Sin costo, sin línea de captura</dd></div><div><dt>Estado</dt><dd>${follow.status === 2 ? 'Pagada pendiente por atender' : 'Ver en Citas'}</dd></div></dl>` : ''}
      <div class="links">${phase === 'cita' ? `<a class="link48" href="citas.html?folio=${esc(c.followFolio ?? '')}">Ver en Citas</a>` : `<a class="link48" href="reembolsos.html?id=${r?.id ?? ''}">Ver seguimiento del reembolso</a>`}</div></section>`;
  }
  html += '</div>';
  if (dlg) {
    html += `<div class="scrim"><section class="dlg" role="dialog" aria-modal="true" aria-labelledby="dlg-t" aria-describedby="dlg-d"><h2 id="dlg-t" tabindex="-1">¿Solicitar el reembolso del caso ${esc(c.id)}?</h2>
      <p id="dlg-d">Se le reembolsan ${mxn(a.price)} (100% del pago de la consulta) en línea y el caso se cierra.${open ? ' Ya no podrá agendar la cita de seguimiento sin costo.' : ''}</p>
      <div class="dlg-acts"><button type="button" class="btn primary" data-confirmar${sending ? ' aria-disabled="true"' : ''}>${sending ? 'Enviando…' : 'Solicitar reembolso'}</button><button type="button" class="btn quiet" data-cerrar>Volver</button></div></section></div>`;
  }
  main.innerHTML = html;
}

main.addEventListener('change', (e) => {
  const t = e.target as HTMLInputElement;
  if (t.name !== 'eleccion') return;
  pick = t.value as 'seg' | 'reem';
  tried = false;
  render();
  main.querySelector<HTMLInputElement>(`input[value="${pick}"]`)?.focus();
});
main.addEventListener('keydown', (e) => { if (dlg && e.key === 'Escape') { dlg = false; render(); document.getElementById('btn-enviar')?.focus(); } });
main.addEventListener('click', async (e) => {
  const el = e.target as HTMLElement;
  if (el.closest('[data-enviar]')) {
    if (!pick) { tried = true; render(); main.querySelector<HTMLInputElement>('input[name="eleccion"]:not([disabled])')?.focus(); return; }
    dlg = true; render(); document.getElementById('dlg-t')?.focus();
  } else if (el.closest('[data-cerrar]')) {
    dlg = false; render(); document.getElementById('btn-enviar')?.focus();
  } else if (el.closest('[data-confirmar]') && !sending) {
    sending = true; render();
    const r = await chooseRefund(id).catch(() => ({ ok: false }));
    sending = false; dlg = false;
    const c = caseById(id);
    doneMsg = r.ok ? `Se registró su solicitud. El reembolso de ${mxn(appointmentNow(c!.folio)!.price)} ya se está procesando en línea.` : c?.choice ? 'Este caso ya tenía una elección registrada; se muestra su estado actual.' : 'No se pudo registrar su solicitud. Intente de nuevo.';
    render();
    document.getElementById('done-msg')?.focus();
  }
});

render();
