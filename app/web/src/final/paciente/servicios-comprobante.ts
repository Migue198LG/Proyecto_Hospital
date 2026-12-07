// UI-P10 Confirmación: receipt of a paid service purchase, with each service's hour, laboratory and arrival window.
// Services are paid once (never charged again at the cash desk) and are neither cancelable nor refundable (D-78; D-83).
import { cap, clock, longDate, mxn, parseDay, stamp } from './fechas';
import { labOf, personById, purchaseNow, service } from './datos';
import { ICON, esc, param, renderHeader, steps } from './portal';

renderHeader('servicios');
const main = document.querySelector<HTMLElement>('#contenido')!;
const folio = param('folio');
const fresh = param('nueva') === '1';

function render(): void {
  const p = purchaseNow(folio);
  if (!p) {
    main.innerHTML = `<div class="flow"><div class="alert" role="alert">${ICON.error}<p><b>No encontramos esa compra.</b> Revise sus servicios en «Servicios».</p></div><a class="btn primary" href="servicios.html">Ir a Servicios</a></div>`;
    return;
  }
  const per = personById(p.personId);
  const kid = per.kind !== 'self';
  const hasKids = !!document.querySelector('.nav a[href="menores.html"]');
  const when = (day: string, start: number, year = true) => `${cap(longDate(parseDay(day), year))}, ${clock(start)} a ${clock(start + 60)}`;
  const paid = `${p.channel === 'caja' ? 'En caja' : 'En línea'}, el ${stamp(p.paidAt)}`;
  main.innerHTML = `${fresh ? steps('Pasos para comprar servicios', [{ name: hasKids ? 'Persona y servicios' : 'Servicios' }, { name: 'Fecha y horario' }, { name: 'Revisión y pago' }], 3, true) : ''}
  <div class="cols"><div class="form">
    <div class="top done"><div class="intro"><h1 id="h1" tabindex="-1">${fresh ? 'Pago verificado: su compra está hecha' : 'Comprobante de compra'}</h1><p>Folio ${esc(p.folio)}. ${fresh ? 'Sus servicios quedaron «Por realizar».' : ''}</p></div><span class="status paid">Pagada</span></div>
    <div class="flow ok"><ul class="ok-list">
      <li><b>Pagado</b><p>${mxn(p.total)}. ${esc(paid)}</p></li>
      ${p.items.map((it) => `<li><b>${esc(service(it.svcId).name)}</b><div><p>${esc(when(it.day, it.start))}, ${esc(labOf(it.svcId))}.</p><p>Llegada en recepción entre ${clock(it.start - 15)} y ${clock(it.start + 15)}${kid ? `, con la identificación oficial de quien acompaña a ${esc(per.first)}` : ', con una identificación oficial'}.</p></div></li>`).join('')}
      <li><b>Técnico</b><p>Al registrar ${kid ? 'la' : 'su'} llegada, recepción asigna un técnico del laboratorio.</p></li>
      <li><b>Sin cancelación</b><p>Los servicios no se cancelan ni se reembolsan. Si nadie registra la llegada a tiempo, el servicio queda «No acudió» y no se devuelve el pago.</p></li>
    </ul></div>
    <div class="more-actions"><button type="button" class="btn quiet" data-pdf>Descargar comprobante (PDF)</button><a class="link48" href="servicios.html">Ir a Servicios</a></div>
    <p class="sr" role="status">${fresh ? 'Pago verificado. Su compra está hecha.' : ''}</p>
  </div>
  <aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Comprobante de compra</h2><span class="folio">Folio ${esc(p.folio)}</span></div>
    <dl><div><dt>Paciente</dt><dd>${esc(per.name)}</dd></div>${p.items.map((it) => `<div><dt>${esc(service(it.svcId).name)}</dt><dd>${esc(when(it.day, it.start, false))}, ${esc(labOf(it.svcId))}</dd></div>`).join('')}</dl>
    <dl class="lines" aria-label="Precios">${p.items.map((it) => `<div><dt>${esc(service(it.svcId).name)}</dt><dd>${mxn(service(it.svcId).price)}</dd></div>`).join('')}</dl>
    <div class="sum"><span>Total pagado</span><b>${mxn(p.total)}</b></div><p class="pay-line">${esc(paid)}${paid.endsWith('.') ? '' : '.'} No se cobra otra vez en caja.</p></aside></div>`;
  if (fresh) document.getElementById('h1')?.focus();
}

main.addEventListener('click', (e) => { if ((e.target as HTMLElement).closest('[data-pdf]')) window.print(); });
render();
