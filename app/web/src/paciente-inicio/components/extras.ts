// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// The notice of open incomplete-consultation cases (D-57; D-80) and the list of linked minors.
import type { FreeBenefitItem, SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDateTime } from '../../ui/format.js';
import { firstName } from '../../paciente-comun/records.js';
import { lowerFirst, when } from '../../paciente-comun/texts.js';

const LINK = 'font-medium text-mint underline underline-offset-4';

export function casesNotice(list: FreeBenefitItem[], who: string): HTMLElement | undefined {
  if (!list.length) return undefined;
  const n = list.length;
  const head = `${who ? `${who} tiene` : 'Tiene'} ${n} ${n === 1 ? 'caso' : 'casos'} de consulta incompleta que ${n === 1 ? 'espera' : 'esperan'} su elección (seguimiento o reembolso).`;
  const items = list.map((c) => {
    const open = Date.parse(c.deadline) > Date.now();
    const term = open ? `Tiene hasta el ${lowerFirst(formatDateTime(c.deadline))} para reagendarla sin costo.` : 'Solo puede pedir reembolso: pasaron las 48 horas para reagendarla sin costo.';
    return el('li', { class: 'flex flex-col gap-1 border-t border-line-soft pt-2' }, [
      el('span', { class: 'font-semibold', text: `${c.specialty} con ${c.originalDoctor}` }),
      el('span', { class: 'text-sm', text: `${when(c.originalStartAt)} · Caso ${c.folio}` }),
      el('span', { class: 'text-sm', text: term }),
      el('a', { class: LINK, text: 'Ver detalle del caso', attrs: { href: `/final/paciente/consulta-incompleta.html?caso=${encodeURIComponent(c.folio)}` } }),
    ]);
  });
  return el('details', { class: 'rounded-md border border-amber px-4 py-2' }, [
    el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-amber', text: head }),
    el('ul', { class: 'flex flex-col gap-2 pb-2' }, items),
  ]);
}

export function minorsList(minors: SessionPatient[]): HTMLElement {
  const adult = minors.find((m) => !m.isMinor);
  const rows = minors.map((m) => el('li', { class: 'flex flex-wrap items-center justify-between gap-2 border-b border-line-soft py-2' }, [
    el('span', { class: 'font-medium', text: m.name }),
    el('span', { class: 'flex items-center gap-3' }, [
      ...(m.isMinor ? [] : [el('span', { class: 'text-sm text-amber', text: 'Ya cumplió 18 años' })]),
      el('a', { class: LINK, text: 'Ver información', attrs: { href: `/final/paciente/menor.html?id=${m.patientId}`, 'aria-label': `Ver información de ${m.name}` } }),
    ]),
  ]));
  const parts: Node[] = [el('h2', { class: 'text-xl font-semibold', text: 'Sus menores' }), el('ul', {}, rows)];
  if (adult) {
    parts.push(el('div', { class: 'rounded-md bg-mint-bg px-4 py-3' }, [
      el('p', { class: 'font-semibold', text: `${firstName(adult)} ya cumplió 18 años: debe crear su propia cuenta.` }),
      el('p', { text: `${firstName(adult)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso como tutor termina. Mientras tanto usted ya no puede agendar a su nombre.` }),
    ]));
  }
  return el('div', { class: 'flex flex-col gap-2' }, parts);
}
