// UI-D02 Consulta: the consultation in progress with server-side autosave and revision check, explicit atomic closure that creates
// the final prescription, and the declaration of an incomplete consultation (D-30; RN-45; D-57; D-79; D-81; D-142).
import { busy } from '../ui';
import { alertBox, Day, day, dialog, esc, frame, hm, note, param } from './marco';
import { previous, patientBox, serviceResults } from './ficha';
import {
  appointment, closeConsultation, declareIncomplete, deadline, patient, saveDraft, simulate, startConsultation, type Draft,
} from './mock';

if (frame('consultas')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const folio = param('cita');
  let a = appointment(folio);
  let allPrev = false, allRes = false;
  // Autosave state
  let draft: Draft | null = null;
  let rev = 0, savedAt = '';
  let dirty = false, saving = false;
  let problem: '' | 'falla' | 'conflicto' | 'fuera_de_red' = '';
  let timer = 0;

  const title = (p: string) => `<p class="crumb"><a href="consultas.html">Consultas</a> / ${esc(folio)}</p><div class="ptitle"><h1>${p}</h1></div>`;

  const field = (id: keyof Draft, label: string, kind: 'input' | 'textarea' = 'textarea', hint = '') =>
    `<div class="field"><label for="d-${id}">${label}</label>${hint ? `<p class="hint">${hint}</p>` : ''}${kind === 'input'
      ? `<input id="d-${id}" data-k="${id}" inputmode="decimal" value="${esc(draft![id] as string)}">`
      : `<textarea id="d-${id}" data-k="${id}">${esc(draft![id] as string)}</textarea>`}</div>`;
  const lines = (k: 'meds' | 'svcs') => {
    const [a1, a2, l1, l2] = k === 'meds' ? ['med', 'ind', 'Medicamento', 'Indicación'] : ['svc', 'ind', 'Servicio', 'Indicación'];
    const list = draft![k] as Record<string, string>[];
    return `${list.map((x, i) => `<div class="line-row">
        <div class="field"><label for="${k}-${i}-a">${l1} ${i + 1}</label><input id="${k}-${i}-a" data-l="${k}" data-i="${i}" data-f="${a1}" value="${esc(x[a1])}"></div>
        <div class="field"><label for="${k}-${i}-b">${l2}</label><input id="${k}-${i}-b" data-l="${k}" data-i="${i}" data-f="${a2}" value="${esc(x[a2])}"></div>
        <button type="button" class="btn quiet" data-quitar="${k}" data-i="${i}">Quitar</button></div>`).join('')}
      <button type="button" class="lnk" data-agregar="${k}">Agregar ${k === 'meds' ? 'medicamento' : 'servicio'}</button>`;
  };

  const barText = () => {
    if (problem === 'falla') return ['err', 'No se pudo guardar el último cambio.', '<button type="button" class="lnk" data-reintentar>Reintentar ahora</button>'];
    if (problem === 'conflicto') return ['err', 'Esta consulta se guardó en otra pestaña o equipo después de abrirla aquí. Para no sobrescribirla, aquí ya no se guarda.', '<button type="button" class="lnk" data-recargar>Cargar la versión guardada</button>'];
    if (problem === 'fuera_de_red') return ['err', 'El equipo salió de la red del hospital: no se guardó el último cambio.', '<button type="button" class="lnk" data-reintentar>Reintentar</button>'];
    if (saving) return ['', 'Guardando…', ''];
    if (dirty) return ['warn', 'Cambios sin guardar: se guardan solos en unos segundos.', ''];
    return ['', `Guardado el ${day(savedAt)} a las ${hm(savedAt)} · versión ${rev}`, ''];
  };
  const drawBar = () => {
    const bar = main.querySelector<HTMLElement>('.savebar');
    if (!bar) return;
    const [cls, text, act] = barText();
    bar.className = `savebar ${cls}`;
    bar.querySelector('.st')!.textContent = text;
    bar.querySelector('.act')!.innerHTML = act;
  };

  const draw = (msg = '') => {
    a = appointment(folio);
    if (!a) {
      main.innerHTML = `${title('Consulta')}<div class="empty"><h3>No se encontró la cita</h3><p>Revise el folio o vuelva a <a href="consultas.html">Consultas</a>.</p></div>`;
      return;
    }
    const p = patient(a.patientId);
    const head = `${title(`Consulta de ${esc(p.name)}`)}${msg}${patientBox(a)}`;
    const tail = previous(a.patientId, allPrev) + serviceResults(a.patientId, allRes);
    const c = a.consult;
    if (!c) {
      if (a.status === 2 && a.checkIn) {
        main.innerHTML = `${head}${note('Recepción registró la llegada del paciente. Al iniciar, la consulta se guarda sola mientras escribe.')}
          <div class="acts"><button type="button" class="btn primary" data-iniciar>Iniciar consulta</button></div>${tail}`;
      } else {
        main.innerHTML = `${head}${note(a.status === 2 ? 'La consulta se inicia cuando recepción registre la llegada del paciente con una identificación oficial.' : 'Esta cita no tiene consulta.')}${tail}`;
      }
      return;
    }
    if (c.state === 'closed') {
      main.innerHTML = `${head}<div class="note">${'<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" aria-hidden="true"><circle cx="12" cy="12" r="9"/><path d="m8 12.5 2.8 2.8L16.5 9.5"/></svg>'}<div>
          <p><b>Consulta cerrada el ${esc(day(c.closedAt))} a las ${esc(hm(c.closedAt))}.</b> Se emitió la receta ${esc(c.rx)}; ya no se puede modificar.</p>
          <p>«Imprimir receta» descarga el PDF. Después imprímala y entréguesela al paciente: no la ve en su portal.</p></div></div>
        <div class="acts"><a class="btn primary" href="receta.html?folio=${c.rx}&imprimir=1">Imprimir receta</a><a class="btn quiet" href="receta.html?folio=${c.rx}">Ver receta</a></div>${tail}`;
      return;
    }
    if (c.state === 'incomplete') {
      main.innerHTML = `${head}${note(`<b>Consulta incompleta</b> (${esc(day(c.at))}, ${esc(hm(c.at))}). Motivo: ${esc(c.reason)}<br>La cita quedó en «Atención incompleta». El paciente elige una consulta de seguimiento sin costo, que agenda dentro de 48 horas, o el reembolso del 100%, sin revisión del administrador. No se emitió receta.`, 'warn')}${tail}`;
      return;
    }
    // In progress
    if (!draft) { draft = structuredClone(c.draft); rev = c.rev; savedAt = c.savedAt; }
    const dl = deadline(a);
    main.innerHTML = `${head}
      <div class="savebar" role="status" aria-live="polite"><span class="st"></span><span class="act"></span><span class="sp"></span>
        <span class="soft">Cierre a más tardar el ${esc(day(dl))}, ${esc(hm(dl))}</span></div>
      <form id="cf" class="sec" style="border-top:0;padding-top:0" novalidate>
        <h2>Exploración</h2>
        <div class="two">${field('weight', 'Peso (kg)', 'input')}${field('height', 'Estatura (m)', 'input')}</div>
        ${field('allergy', 'Alergias encontradas', 'textarea', 'Déjelo vacío si no encontró alergias nuevas.')}
        ${field('findings', 'Hallazgos')}
        <h2>Diagnóstico y tratamiento</h2>
        ${field('dx', 'Diagnóstico (obligatorio para cerrar)')}
        ${field('tx', 'Tratamiento (obligatorio para cerrar)')}
        <h2>Medicamentos</h2><p class="help flush">Comprarlos en la caja del hospital es opcional para el paciente.</p>${lines('meds')}
        <h2>Servicios indicados</h2><p class="help flush">Se escriben en la receta; el paciente los agenda aparte si quiere.</p>${lines('svcs')}
        ${field('obs', 'Observaciones')}
        ${field('result', 'Resultado de la consulta (obligatorio para cerrar)', 'input')}
      </form>
      <div class="acts"><button type="button" class="btn primary" data-cerrar>Cerrar consulta y emitir receta</button>
        <button type="button" class="btn quiet" data-incompleta>Declarar consulta incompleta</button></div>
      <p class="soft noprint" style="margin:0;font-size:var(--fs-7)">Demostración: <button type="button" class="linkbtn" data-sim="falla">simular falla al guardar</button> ·
        <button type="button" class="linkbtn" data-sim="otra_pestana">simular guardado en otra pestaña</button></p>
      ${tail}`;
    drawBar();
  };

  const save = async () => {
    if (!a || !draft || saving || problem === 'conflicto') return;
    saving = true; problem = ''; drawBar();
    const sent = JSON.stringify(draft);
    const r = await saveDraft(folio, JSON.parse(sent), rev);
    saving = false;
    if (r.ok) { rev = r.rev; savedAt = r.savedAt; dirty = JSON.stringify(draft) !== sent; if (dirty) schedule(); }
    else if (r.error === 'estado') return draw(alertBox('La consulta ya no está en curso. Se muestra su estado actual.'));
    else problem = r.error;
    drawBar();
  };
  const schedule = () => { clearTimeout(timer); timer = window.setTimeout(save, 1500); };

  main.addEventListener('input', (e) => {
    const t = e.target as HTMLInputElement;
    if (!draft) return;
    if (t.dataset.k) (draft as Record<string, unknown>)[t.dataset.k] = t.value;
    else if (t.dataset.l) (draft[t.dataset.l as 'meds'][Number(t.dataset.i)] as Record<string, string>)[t.dataset.f!] = t.value;
    else return;
    dirty = true; drawBar(); schedule();
  });

  main.addEventListener('click', async (e) => {
    const t = e.target as HTMLElement;
    if (t.closest('[data-todas]')) { allPrev = true; return draw(); }
    if (t.closest('[data-todos]')) { allRes = true; return draw(); }
    const ini = t.closest<HTMLButtonElement>('[data-iniciar]');
    if (ini) { const r = await busy(ini, 'Iniciando…', () => startConsultation(folio)); return draw(r.ok ? '' : alertBox('No se pudo iniciar la consulta.')); }
    const sim = t.closest<HTMLElement>('[data-sim]');
    if (sim) { simulate(sim.dataset.sim as 'falla'); dirty = true; drawBar(); return schedule(); }
    if (t.closest('[data-reintentar]')) return save();
    if (t.closest('[data-recargar]')) { draft = null; problem = ''; dirty = false; return draw(note('Se cargó la versión guardada más reciente. Revise sus últimos cambios antes de seguir.', 'warn')); }
    const add = t.closest<HTMLElement>('[data-agregar]');
    if (add && draft) {
      const k = add.dataset.agregar as 'meds' | 'svcs';
      (draft[k] as unknown[]).push(k === 'meds' ? { med: '', ind: '' } : { svc: '', ind: '' });
      dirty = true; draw(); schedule();
      return main.querySelector<HTMLInputElement>(`#${k}-${draft[k].length - 1}-a`)?.focus();
    }
    const rm = t.closest<HTMLElement>('[data-quitar]');
    if (rm && draft) { draft[rm.dataset.quitar as 'meds'].splice(Number(rm.dataset.i), 1); dirty = true; draw(); return schedule(); }
    if (t.closest('[data-cerrar]')) return askClose();
    if (t.closest('[data-incompleta]')) return askIncomplete();
  });

  function askClose() {
    if (!draft || !a) return;
    if (saving || dirty || problem) {
      return draw(alertBox(problem === 'conflicto' ? 'No puede cerrar: hay una versión más nueva guardada en otra pestaña. Cárguela primero.'
        : 'No puede cerrar mientras haya cambios sin guardar o un guardado fallido. Espere a que diga «Guardado» o reintente.')), main.querySelector<HTMLElement>('.alert')?.focus();
    }
    const miss = [['dx', 'el diagnóstico'], ['tx', 'el tratamiento'], ['result', 'el resultado de la consulta']].filter(([k]) => !(draft![k as keyof Draft] as string).trim()).map(([, l]) => l);
    if (miss.length) {
      draw(alertBox(`Para cerrar falta ${miss.join(', ')}.`));
      main.querySelector<HTMLElement>('.alert')?.focus();
      return;
    }
    const { root, close } = dialog(`<h2 id="dlg-t">¿Cerrar la consulta?</h2>
      <p>Se emite la receta final con lo guardado (versión ${rev}). Después ya no se puede corregir ni agregar nada.</p>
      <p class="soft">Después imprímala y entréguesela al paciente: no la ve en su portal.</p>
      <div class="dlg-acts"><button type="button" class="btn primary" data-ok>Cerrar y emitir receta</button><button type="button" class="btn quiet" data-no>Seguir editando</button></div>`);
    root.querySelector('[data-no]')!.addEventListener('click', close);
    root.querySelector<HTMLButtonElement>('[data-ok]')!.addEventListener('click', async (ev) => {
      const r = await busy(ev.currentTarget as HTMLButtonElement, 'Cerrando…', () => closeConsultation(folio, rev));
      close();
      if (r.ok) { draft = null; draw(); main.querySelector<HTMLElement>('h1')?.focus(); }
      else draw(alertBox(r.error === 'conflicto' ? 'No se cerró: hay una versión más nueva guardada en otra pestaña.' : r.error === 'faltan' ? 'No se cerró: faltan datos obligatorios en lo guardado.' : 'No se cerró: la consulta ya no está en curso.'));
    });
  }

  function askIncomplete() {
    const { root, close } = dialog(`<h2 id="dlg-t">Declarar consulta incompleta</h2>
      <p>La cita queda en «Atención incompleta» y no se emite receta. El paciente elige una consulta de seguimiento sin costo o el reembolso del 100%, sin revisión del administrador.</p>
      <div class="field"><label for="inc-r">Motivo (obligatorio)</label><textarea id="inc-r"></textarea><p class="err" id="inc-e"></p></div>
      <fieldset class="field" style="border:0;padding:0;margin:0"><legend style="font-weight:500">¿Hubo atención?</legend>
        <label><input type="radio" name="care" value="partial" checked> Se atendió en parte</label>
        <label><input type="radio" name="care" value="none"> No se atendió</label></fieldset>
      <div class="dlg-acts"><button type="button" class="btn primary" data-ok>Declarar incompleta</button><button type="button" class="btn quiet" data-no>Volver</button></div>`);
    root.querySelector('[data-no]')!.addEventListener('click', close);
    root.querySelector<HTMLButtonElement>('[data-ok]')!.addEventListener('click', async (ev) => {
      const reason = root.querySelector<HTMLTextAreaElement>('#inc-r')!;
      if (!reason.value.trim()) { root.querySelector('#inc-e')!.textContent = 'Escriba el motivo.'; return reason.focus(); }
      const care = root.querySelector<HTMLInputElement>('input[name=care]:checked')!.value as 'none' | 'partial';
      const r = await busy(ev.currentTarget as HTMLButtonElement, 'Guardando…', () => declareIncomplete(folio, reason.value, care));
      close();
      clearTimeout(timer);
      draft = null;
      draw(r.ok ? '' : alertBox('No se pudo declarar incompleta: la consulta ya no está en curso.'));
    });
  }

  window.addEventListener('beforeunload', (e) => { if (dirty || saving) e.preventDefault(); });
  draw();
}
