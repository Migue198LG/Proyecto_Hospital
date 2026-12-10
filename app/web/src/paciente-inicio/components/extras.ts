// Owner: team front-paciente (UI-P01). Other teams change this file only through a reviewed PR.
// The notice of open incomplete-consultation cases (D-57; D-80) and the list of linked minors.
import type { FreeBenefitItem, SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { icon } from '../../ui/icon.js';
import { formatDateTime } from '../../ui/format.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { ROW, ROW_END, ROW_NAME, ROWS, statusChip } from '../../ui/look-list.js';
import { NOTICE } from '../../ui/notice.js';
import { noteMore, switchText } from '../../paciente-comun/more.js';
import { firstName } from '../../paciente-comun/records.js';
import { lowerFirst, when } from '../../paciente-comun/texts.js';

export function casesNotice(list: FreeBenefitItem[], who: string): HTMLElement | undefined {
  if (!list.length) return undefined;
  const n = list.length;
  const head = `${who ? `${who} tiene` : 'Tiene'} ${n} ${n === 1 ? 'caso' : 'casos'} de consulta incompleta que ${n === 1 ? 'espera' : 'esperan'} su elección (seguimiento o reembolso).`;
  const items = list.map((c) => {
    const open = Date.parse(c.deadline) > Date.now();
    const term = open ? `Tiene hasta el ${lowerFirst(formatDateTime(c.deadline))} para reagendarla sin costo.` : 'Solo puede pedir reembolso: pasaron las 48 horas para reagendarla sin costo.';
    return el('li', { class: 'flex flex-wrap items-center justify-between gap-x-4 gap-y-1' }, [
      el('span', {}, [
        el('span', { class: 'block font-semibold', text: `${c.specialty} con ${c.originalDoctor}` }),
        el('span', { class: 'block text-base', text: `Caso ${c.folio}: ${when(c.originalStartAt)}` }),
        el('span', { class: 'block text-base font-medium', text: term }),
      ]),
      el('a', { class: LINK_ACTION, text: 'Ver detalle del caso', attrs: { href: `/final/paciente/consulta-incompleta.html?caso=${encodeURIComponent(c.folio)}` } }),
    ]);
  });
  // The canvas ends the summary with «Ver más / Ver menos», which switches as the details open. xd
  const toggle = el('span', { class: 'inline-flex min-h-11 items-center text-base font-medium underline underline-offset-3', text: 'Ver más' });
  const box = el('details', { class: NOTICE.warn }, [
    el('summary', { class: 'flex min-h-12 cursor-pointer list-none flex-wrap items-center justify-between gap-x-4 gap-y-1.5 text-md font-semibold text-amber [&::-webkit-details-marker]:hidden' }, [
      el('span', { class: 'flex items-start gap-2.5' }, [icon('warning', { size: 22, class: 'mt-0.75' }), el('span', { text: head })]),
      toggle,
    ]),
    el('ul', { class: 'mt-3 flex flex-col gap-2.5 border-t border-line-mid pt-3' }, items),
  ]);
  switchText(box, toggle, 'Ver más', 'Ver menos');
  return box;
}

export function minorsList(minors: SessionPatient[]): HTMLElement {
  const adult = minors.find((m) => !m.isMinor);
  const rows = minors.map((m) => el('li', { class: ROW }, [
    el('span', { class: ROW_NAME, text: m.name }),
    el('span', { class: ROW_END }, [
      ...(m.isMinor ? [] : [statusChip('Ya cumplió 18 años', 'warn')]),
      el('a', { class: LINK_ACTION, text: 'Ver información', attrs: { href: `/final/paciente/menor.html?id=${m.patientId}`, 'aria-label': `Ver información de ${m.name}` } }),
    ]),
  ]));
  const parts: Node[] = [el('h2', { class: 'text-3xl leading-tight font-semibold', text: 'Sus menores' }), el('ul', { class: ROWS }, rows)];
  if (adult) {
    parts.push(noteMore(`${firstName(adult)} ya cumplió 18 años: debe crear su propia cuenta.`,
      `${firstName(adult)} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y su acceso como tutor termina. Mientras tanto usted ya no puede agendar a su nombre.`));
  }
  return el('div', { class: 'flex flex-col gap-4' }, parts);
}
