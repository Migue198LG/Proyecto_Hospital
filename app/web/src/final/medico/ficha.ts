// Pieces shared by «Consulta» (UI-D02) and «Expediente» (UI-D03): the patient's data, previous consultations, and service results.
// D-142: a previous consultation shows its prescription only when this doctor issued it.
import { age, birthText, Day, esc, hm, short } from './marco';
import { clinical, history, nowDate, patient, results, type Appointment } from './mock';

export function patientBox(a: Appointment): string {
  const p = patient(a.patientId);
  const c = clinical(a.patientId);
  const allergy = c.allergy[0] ? `${c.allergy[0].text} (registrada ${short(c.allergy[0].when)})` : `${p.selfAllergy} (dato del paciente)`;
  const body = c.body[0] ? `${c.body[0].text} (registrado ${short(c.body[0].when)})` : `${p.selfBody} (dato del paciente)`;
  return `<dl class="pbox">
    <div><dt>Paciente</dt><dd>${esc(p.name)}</dd></div>
    <div><dt>Identificador</dt><dd>${esc(p.id)}</dd></div>
    <div><dt>Edad</dt><dd>${age(p.birth, nowDate())} años · ${esc(p.gender)}</dd></div>
    <div><dt>Fecha de nacimiento</dt><dd>${esc(birthText(p.birth))}</dd></div>
    <div><dt>Cita</dt><dd>${esc(a.folio)} · ${esc(Day(a.start))}, ${esc(hm(a.start))}</dd></div>
    <div><dt>Llegada</dt><dd>${a.checkIn ? `${esc(hm(a.checkIn.at))} · identificación ${esc(a.checkIn.idDoc)}` : 'Sin registrar'}</dd></div>
    <div style="grid-column:1/-1"><dt>Padecimientos</dt><dd>${esc(p.conditions)}</dd></div>
    <div><dt>Alergias</dt><dd>${esc(allergy)}</dd></div>
    <div><dt>Estatura y peso</dt><dd>${esc(body)}</dd></div>
  </dl>`;
}

export function previous(patientId: string, all = false): string {
  const h = history(patientId);
  const list = all ? h : h.slice(0, 3);
  const rows = list.map((x) => `<li><span><span class="r-name">${esc(Day(x.date, true))} · ${esc(x.specialty)}</span>
      <span class="r-meta">${esc(x.doctor)} · ${esc(x.cita)}</span></span>
      <span class="r-end">${x.rx ? `<a class="lnk" href="receta.html?folio=${x.rx}">Ver receta</a>` : '<span class="soft" style="font-size:var(--fs-7)">Receta de otro médico: no se muestra.</span>'}</span></li>`).join('');
  return `<section class="sec" aria-labelledby="h-ant"><h2 id="h-ant">Consultas anteriores</h2>
    <p class="help flush">Solo puede abrir las recetas que usted emitió.</p>
    ${h.length ? `<ul class="rows">${rows}</ul>${!all && h.length > 3 ? `<button type="button" class="lnk" data-todas>Ver las ${h.length} consultas</button>` : ''}`
      : '<p class="soft" style="margin:0">Es la primera consulta del paciente en el hospital.</p>'}
  </section>`;
}

export function serviceResults(patientId: string, all = false): string {
  const r = results(patientId);
  const list = all ? r : r.slice(0, 3);
  return `<section class="sec" aria-labelledby="h-res"><h2 id="h-res">Resultados de servicios</h2>
    ${r.length ? `<ul class="rows">${list.map((s) => `<li><details class="ficha" style="max-width:none"><summary>${esc(s.name)} · ${esc(Day(s.at, true))}</summary>
        <p class="soft" style="margin:6px 0 0;font-size:var(--fs-7)">${esc(s.folio)} · ${esc(s.lab)} · técnico ${esc(s.tech)}</p>
        <ul class="vals">${s.values.map((v) => `<li>${esc(v)}</li>`).join('')}</ul></details></li>`).join('')}</ul>
      ${!all && r.length > 3 ? `<button type="button" class="lnk" data-todos>Ver los ${r.length} resultados</button>` : ''}`
      : '<p class="soft" style="margin:0">El paciente no tiene resultados de servicios.</p>'}
  </section>`;
}
