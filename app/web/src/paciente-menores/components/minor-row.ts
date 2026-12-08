// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// One linked minor: data, next appointment, the 18-year notice and the actions, with the inline unlink confirmation (D-133). xd
import type { MinorItem } from '../../../../shared/contract.js';
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate } from '../../ui/format.js';
import { sentence, when } from '../../paciente-comun/texts.js';
import { fullName, pronoun, state } from '../state.js';

export interface RowActions {
  onAskUnlink: (id: number) => void;
  onCancelUnlink: () => void;
  onUnlink: (m: MinorItem) => void;
}

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

function adultNotice(m: MinorItem): HTMLElement {
  return el('div', { class: 'border-l-4 border-amber pl-3' }, [
    el('p', { class: 'font-medium', text: 'Ya cumplió 18 años: debe crear su propia cuenta.' }),
    el('details', {}, [
      el('summary', { class: 'min-h-11 cursor-pointer content-center font-medium text-mint', text: 'Leer más' }),
      el('p', { text: `${m.names} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y usted deja de tener acceso a su información. Este aviso se queda aquí hasta entonces.` }),
    ]),
  ]);
}

function confirmation(m: MinorItem, a: RowActions): HTMLElement {
  const name = fullName(m);
  const yes = button(state.sending ? 'Desvinculando…' : 'Desvincular', () => a.onUnlink(m));
  yes.disabled = state.sending;
  return el('div', { class: 'flex flex-col gap-3 rounded-md border border-line px-4 py-3', attrs: { role: 'group', 'aria-labelledby': `confirm-${m.patientId}` } }, [
    el('p', { class: 'font-semibold', text: `¿Desvincular a ${name} de su cuenta?`, attrs: { id: `confirm-${m.patientId}`, tabindex: '-1' } }),
    el('p', { text: `${name} dejará de aparecer en Mis menores y usted ya no podrá ver su información ni agendar por ${pronoun(m)}. Su expediente y su historial médico se conservan: no se borra nada.` }),
    el('p', { text: 'Si lo desvincula por error, puede volver a vincularlo escribiendo su CURP en «Agregar o vincular menor».' }),
    el('div', { class: 'flex flex-wrap gap-3' }, [yes, button('Cancelar', a.onCancelUnlink, false)]),
  ]);
}

export function minorRow(m: MinorItem, a: RowActions): HTMLElement {
  const name = fullName(m);
  const next = state.next[m.patientId];
  const unlink = el('button', { class: `${LINK} cursor-pointer`, text: 'Desvincular', attrs: { type: 'button', id: `unlink-${m.patientId}`, 'aria-label': `Desvincular a ${name}` } });
  unlink.addEventListener('click', () => a.onAskUnlink(m.patientId));
  const actions: Node[] = [el('a', { class: LINK, text: 'Ver información', attrs: { href: `/final/paciente/menor.html?id=${m.patientId}`, 'aria-label': `Ver información de ${name}` } })];
  if (m.canBook) {
    actions.push(el('a', { class: LINK, text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
      el('a', { class: LINK, text: 'Agendar servicio', attrs: { href: '/final/paciente/comprar-servicios.html' } }));
  } else {
    actions.push(el('span', { class: 'inline-flex min-h-11 items-center text-ink-soft', text: `Ya no puede agendar por ${pronoun(m)}.` }));
  }
  actions.push(unlink);
  const parts: Node[] = [
    el('div', { class: 'flex flex-wrap items-start justify-between gap-2' }, [
      el('p', { class: 'text-lg font-medium', text: name }),
      el('span', { class: m.canBook ? 'font-medium text-mint' : 'font-medium text-amber', text: m.canBook ? 'Vínculo activo' : 'Ya cumplió 18 años' }),
    ]),
    el('p', { class: 'text-ink-soft', text: `Nació el ${formatBirthDate(m.birthDate)} (${m.age} años). Parentesco: ${m.relationship}.` }),
    el('p', { class: 'text-ink-soft', text: next ? sentence(`Próxima cita: ${next.specialty}, ${when(next.startAt)}`) : 'Sin citas próximas.' }),
  ];
  if (!m.canBook) parts.push(adultNotice(m));
  parts.push(state.confirmId === m.patientId ? confirmation(m, a) : el('div', { class: 'flex flex-wrap items-center gap-x-5' }, actions));
  return el('li', { class: 'flex flex-col gap-2 border-b border-line-soft py-4' }, parts);
}
