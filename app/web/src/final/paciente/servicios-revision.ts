// UI-P10 Revisión y pago: the services are paid online in this step and the purchase exists only once paid (D-83).
// A rejected payment buys nothing and records no charge (D-138); a payment with no answer is not retried blindly (D-145).
import { cap, clock, longDate, mxn, parseDay } from './fechas';
import { buyServices, labOf, personById, service } from './datos';
import { ICON, SVC_DRAFT, esc, readSvcDraft, renderHeader, steps } from './portal';

renderHeader('servicios');
const main = document.querySelector<HTMLElement>('#contenido')!;
const draft = readSvcDraft();
if (!draft || draft.svcIds.some((id) => !draft.slots[id])) location.replace(draft ? 'servicios-horario.html' : 'comprar-servicios.html');
let phase: 'pending' | 'verifying' | 'failed' | 'noanswer' = 'pending';

const when = (day: string, start: number, year = true) => `${cap(longDate(parseDay(day), year))}, ${clock(start)} a ${clock(start + 60)}`;

function render(): void {
  if (!draft) return;
  const hasKids = !!document.querySelector('.nav a[href="menores.html"]');
  const step1 = hasKids ? 'Persona y servicios' : 'Servicios';
  const p = personById(draft.personId);
  const kid = p.kind !== 'self';
  const total = draft.svcIds.reduce((t, id) => t + service(id).price, 0);
  const busy = phase === 'verifying';
  const items = draft.svcIds.map((id) => ({ id, s: service(id), slot: draft.slots[id] }));
  main.innerHTML = `${steps('Pasos para comprar servicios', [{ name: step1, href: 'comprar-servicios.html' }, { name: 'Fecha y horario', href: 'servicios-horario.html' }, { name: 'Revisión y pago' }], 2)}
  <div class="cols review"><div class="form">
    <div class="top"><div class="intro"><h1 id="h1" tabindex="-1">Revisión y pago</h1><p>Revise sus servicios y páguelos en línea: con el pago, la compra queda hecha.</p></div></div>
    <section class="sec" aria-labelledby="s1-t"><div class="sec-head"><h2 id="s1-t"><span class="sec-n"><span class="sr">Sección </span>1</span><span>Servicios, horarios y lugar</span></h2></div>
      <ul class="rows">${items.map(({ id, s, slot }) => `<li><span><span class="r-name">${esc(s.name)}</span><span class="r-meta">${esc(when(slot.day, slot.start))}</span><span class="r-meta">${esc(labOf(id))}</span></span><span class="r-end"><span class="r-price">${mxn(s.price)}</span><a class="lnk" href="servicios-horario.html">Cambiar horario<span class="sr"> de ${esc(s.name)}</span></a></span></li>`).join('')}</ul></section>
    <section class="sec" aria-labelledby="s2-t"><div class="sec-head"><h2 id="s2-t"><span class="sec-n"><span class="sr">Sección </span>2</span><span>Antes de pagar</span></h2></div>
      <ul class="facts">
        <li><b>Llegada</b><div><p>Registre ${kid ? 'la' : 'su'} llegada en recepción entre 15 minutos antes y 15 minutos después de la hora de cada servicio, con una identificación oficial.</p><details class="more"><summary><span class="m-open">Leer más</span><span class="m-close">Leer menos</span></summary><div><p>Si el servicio es de un menor, presente la identificación oficial de quien lo acompaña como tutor. Si no registra su llegada a tiempo, el servicio queda como «No acudió» y no se devuelve el pago.</p></div></details></div></li>
        <li><b>Técnico</b><div><p>Al registrar su llegada, recepción le asigna un técnico del laboratorio.</p></div></li>
        <li><b>Sin cancelación</b><div><p>Los servicios no se cancelan ni se reembolsan, como un medicamento.</p></div></li>
      </ul></section>
    <section class="sec due" aria-labelledby="pay-t">
      ${phase === 'failed' ? `<div class="alert" role="alert" id="aviso" tabindex="-1">${ICON.error}<p><b>No se pudo completar el pago.</b> No se realizó ningún cargo y no se compró nada. Vuelva a pulsar «Pagar en línea».</p></div>` : ''}
      ${phase === 'noanswer' ? `<div class="alert" role="alert" id="aviso" tabindex="-1">${ICON.error}<p><b>No recibimos respuesta del pago.</b> Antes de volver a pagar, revise en «Servicios» si la compra ya aparece; si no aparece, no se le cobró nada.</p></div>` : ''}
      <div class="paybox"><h3 class="howto-t" id="pay-t">Pagar en línea</h3>
        <ol class="howto"><li>Revise que los servicios, los horarios y el total sean correctos.</li><li>Pulse «Pagar en línea».</li><li>Espere el aviso «Pago verificado» sin cerrar esta página.</li></ol>
        <div class="note">${ICON.info}<p>Pago de demostración académica: no se realiza ningún cargo real.</p></div>
        ${busy ? '<div class="verif" aria-hidden="true"><svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.5" stroke-linecap="round" aria-hidden="true"><path d="M21 12a9 9 0 1 1-9-9"/></svg>No cierre esta página.</div>' : ''}
      </div></section>
    <div class="actions"><div class="mtotal"><span>Total</span><b>${mxn(total)}</b></div>
      <a class="btn quiet prev" href="servicios-horario.html">Anterior<span class="prev-long">: fecha y horario</span></a>
      <button type="button" class="btn primary" data-pagar aria-disabled="${busy}">${busy ? 'Verificando su pago…' : 'Pagar en línea'}</button>
      <button type="button" class="btn quiet" data-rechazo aria-disabled="${busy}">Simular pago rechazado</button></div>
    <p class="sr" role="status">${busy ? 'Verificando su pago.' : ''}</p>
  </div>
  <aside class="doc" aria-labelledby="doc-t"><div class="doc-head"><h2 id="doc-t">Su compra</h2><span>Folio: se asigna al pagar</span></div>
    <dl><div><dt>Paciente</dt><dd>${esc(p.name)}</dd></div>${items.map(({ id, s, slot }) => `<div><dt>${esc(s.name)}</dt><dd>${esc(when(slot.day, slot.start, false))}, ${esc(labOf(id))}</dd></div>`).join('')}</dl>
    <dl class="lines" aria-label="Precios">${items.map(({ s }) => `<div><dt>${esc(s.name)}</dt><dd>${mxn(s.price)}</dd></div>`).join('')}</dl>
    <div class="sum"><span>Total</span><b>${mxn(total)}</b></div><p class="pay-line">Se paga en este paso, en línea.</p></aside></div>`;
}

async function pay(outcome: 'aprobado' | 'rechazado'): Promise<void> {
  if (phase === 'verifying' || !draft) return;
  phase = 'verifying';
  render();
  try {
    const r = await buyServices(draft.personId, draft.svcIds.map((id) => ({ svcId: id, ...draft.slots[id] })), outcome);
    if (r.ok) {
      sessionStorage.removeItem(SVC_DRAFT);
      location.href = `servicios-comprobante.html?folio=${encodeURIComponent(r.folio)}&nueva=1`;
      return;
    }
    phase = r.error === 'rechazado' ? 'failed' : 'noanswer';
  } catch {
    phase = 'noanswer';
  }
  render();
  document.getElementById('aviso')?.focus();
}

main.addEventListener('click', (e) => {
  const el = e.target as HTMLElement;
  if (el.closest('[data-pagar]')) void pay('aprobado');
  else if (el.closest('[data-rechazo]')) void pay('rechazado');
});

render();
