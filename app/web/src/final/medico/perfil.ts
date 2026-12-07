// UI-D05 Mi perfil (D-121): the doctor reads the data reception keeps and edits only contact e-mail, telephone, and password.
import { busy } from '../ui';
import { birthText, esc, frame, note } from './marco';
import { changePassword, doctor, updateContact } from './mock';

if (frame('perfil')) {
  const main = document.querySelector<HTMLElement>('main')!;
  const draw = (msg = '') => {
    const d = doctor();
    main.innerHTML = `<div class="ptitle"><h1>Mi perfil</h1><p>Recepción corrige sus datos personales y su horario. Usted cambia su correo, teléfono y contraseña.</p></div>${msg}
      <dl class="pbox">
        <div><dt>Nombre</dt><dd>${esc(d.name)}</dd></div><div><dt>Usuario</dt><dd>${esc(d.id)}</dd></div>
        <div><dt>Especialidad</dt><dd>${esc(d.specialty)}</dd></div><div><dt>Consultorio</dt><dd>${esc(d.room)}</dd></div>
        <div><dt>CURP</dt><dd>${esc(d.curp)}</dd></div><div><dt>Cédula profesional</dt><dd>${esc(d.license)}</dd></div>
        <div><dt>Número de empleado</dt><dd>${esc(d.employee)}</dd></div><div><dt>Fecha de ingreso</dt><dd>${esc(birthText(d.since))}</dd></div>
        <div><dt>Atiende menores</dt><dd>${d.minors ? 'Sí' : 'No'}</dd></div></dl>
      <section class="sec" aria-labelledby="h-c"><h2 id="h-c">Contacto</h2>
        <form id="fc" novalidate class="two" style="align-items:end">
          <div class="field" id="fld-e"><label for="e">Correo de contacto</label><input id="e" type="email" value="${esc(d.email)}" autocomplete="email"><p class="err" id="ee"></p></div>
          <div class="field" id="fld-t"><label for="t">Teléfono</label><input id="t" type="tel" value="${esc(d.phone)}" autocomplete="tel"><p class="err" id="te"></p></div>
          <div class="acts"><button class="btn primary" type="submit" id="gc">Guardar contacto</button></div></form></section>
      <section class="sec" aria-labelledby="h-p"><h2 id="h-p">Contraseña</h2>
        <form id="fp" novalidate class="two" style="align-items:end">
          <div class="field" id="fld-a"><label for="a">Contraseña actual</label><input id="a" type="password" autocomplete="current-password"><p class="err" id="ae"></p></div>
          <div class="field" id="fld-n"><label for="n">Contraseña nueva</label><p class="hint">Al menos 12 caracteres.</p><input id="n" type="password" autocomplete="new-password"><p class="err" id="ne"></p></div>
          <div class="acts"><button class="btn primary" type="submit" id="gp">Cambiar contraseña</button></div></form></section>`;
  };
  const err = (id: string, text: string) => { main.querySelector(`#fld-${id}`)!.classList.toggle('bad', !!text); main.querySelector(`#${id}e`)!.textContent = text; };
  main.addEventListener('submit', async (e) => {
    e.preventDefault();
    const f = e.target as HTMLFormElement;
    if (f.id === 'fc') {
      const em = main.querySelector<HTMLInputElement>('#e')!, tel = main.querySelector<HTMLInputElement>('#t')!;
      const okE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(em.value.trim()), okT = tel.value.replace(/\D/g, '').length === 10;
      err('e', okE ? '' : 'Escriba un correo válido, como nombre@correo.com.');
      err('t', okT ? '' : 'Escriba un teléfono de 10 dígitos.');
      if (!okE) return em.focus();
      if (!okT) return tel.focus();
      await busy(main.querySelector<HTMLButtonElement>('#gc')!, 'Guardando…', async () => { await updateContact('email', em.value.trim()); await updateContact('phone', tel.value.trim()); });
      draw(note('Se guardó su contacto.'));
    } else {
      const cur = main.querySelector<HTMLInputElement>('#a')!, nw = main.querySelector<HTMLInputElement>('#n')!;
      err('a', cur.value ? '' : 'Escriba su contraseña actual.');
      err('n', nw.value.length >= 12 ? '' : 'La contraseña nueva debe tener al menos 12 caracteres.');
      if (!cur.value) return cur.focus();
      if (nw.value.length < 12) return nw.focus();
      const r = await busy(main.querySelector<HTMLButtonElement>('#gp')!, 'Cambiando…', () => changePassword(cur.value, nw.value));
      if (!r.ok) { cur.value = ''; err('a', 'La contraseña actual no es correcta.'); return cur.focus(); }
      draw(note('Se cambió su contraseña.'));
    }
    main.querySelector<HTMLElement>('.note')?.setAttribute('tabindex', '-1');
    main.querySelector<HTMLElement>('.note')?.focus();
  });
  draw();
}
