// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// One linked minor: data, next appointment, the 18-year notice and the actions, with the inline unlink confirmation (D-133). xd
import type { MinorItem } from '../../../../shared/contract.js';
import { button } from '../../ui/controls.js';
import { el } from '../../ui/dom.js';
import { formatBirthDate } from '../../ui/format.js';
import { noticeMore } from '../../paciente-comun/look-servicios.js';
import { sentence, when } from '../../paciente-comun/texts.js';
import { LINK_ACTION } from '../../ui/look-form.js';
import { ACTS, INLINE_PANEL, INLINE_TITLE, ROW, ROW_META, ROW_NAME, statusChip } from '../../ui/look-list.js';
import { NOTICE_TITLE } from '../../ui/notice.js';
import { fullName, pronoun, state } from '../state.js';

export interface RowActions {
  onAskUnlink: (id: number) => void;
  onCancelUnlink: () => void;
  onUnlink: (m: MinorItem) => void;
}

function adultNotice(m: MinorItem): HTMLElement {
  return el('div', { class: 'col-span-full' }, [noticeMore('div', el('p', { class: NOTICE_TITLE.info, text: 'Ya cumplió 18 años: debe crear su propia cuenta.' }),
    `${m.names} puede crearla con su propio correo. Al crearla, su expediente se vincula a esa cuenta automáticamente y usted deja de tener acceso a su información. Este aviso se queda aquí hasta entonces.`)]);
}

function confirmation(m: MinorItem, a: RowActions): HTMLElement {
  const name = fullName(m);
  const yes = button(state.sending ? 'Desvinculando…' : 'Desvincular', () => a.onUnlink(m));
  yes.disabled = state.sending;
  return el('div', { class: `${INLINE_PANEL} col-span-full`, attrs: { role: 'group', 'aria-labelledby': `confirm-${m.patientId}` } }, [
    el('p', { class: INLINE_TITLE, text: `¿Desvincular a ${name} de su cuenta?`, attrs: { id: `confirm-${m.patientId}`, tabindex: '-1' } }),
    el('p', { text: `${name} dejará de aparecer en Mis menores y usted ya no podrá ver su información ni agendar por ${pronoun(m)}. Su expediente y su historial médico se conservan: no se borra nada.` }),
    el('p', { text: 'Si lo desvincula por error, puede volver a vincularlo escribiendo su CURP en «Agregar o vincular menor».' }),
    el('div', { class: ACTS }, [yes, button('Cancelar', a.onCancelUnlink, false)]),
  ]);
}

export function minorRow(m: MinorItem, a: RowActions): HTMLElement {
  const name = fullName(m);
  const next = state.next[m.patientId];
  const unlink = el('button', { class: LINK_ACTION, text: 'Desvincular', attrs: { type: 'button', id: `unlink-${m.patientId}`, 'aria-label': `Desvincular a ${name}` } });
  unlink.addEventListener('click', () => a.onAskUnlink(m.patientId));
  const actions: Node[] = [el('a', { class: LINK_ACTION, text: 'Ver información', attrs: { href: `/final/paciente/menor.html?id=${m.patientId}`, 'aria-label': `Ver información de ${name}` } })];
  if (m.canBook) {
    actions.push(el('a', { class: LINK_ACTION, text: 'Agendar consulta', attrs: { href: '/final/paciente/agendar.html' } }),
      el('a', { class: LINK_ACTION, text: 'Agendar servicio', attrs: { href: '/final/paciente/comprar-servicios.html' } }));
  } else {
    actions.push(el('span', { class: 'inline-flex min-h-12 items-center text-base text-ink-soft', text: `Ya no puede agendar por ${pronoun(m)}.` }));
  }
  actions.push(unlink);
  const parts: Node[] = [
    el('span', { class: 'min-w-0' }, [
      el('span', { class: ROW_NAME, text: name }),
      el('span', { class: ROW_META, text: `Nació el ${formatBirthDate(m.birthDate)} (${m.age} años). Parentesco: ${m.relationship}.` }),
      el('span', { class: ROW_META, text: next ? sentence(`Próxima cita: ${next.specialty}, ${when(next.startAt)}`) : 'Sin citas próximas.' }),
    ]),
    el('span', { class: '@min-[521px]:justify-self-end' }, [statusChip(m.canBook ? 'Vínculo activo' : 'Ya cumplió 18 años', m.canBook ? 'normal' : 'warn')]),
  ];
  if (!m.canBook) parts.push(adultNotice(m));
  parts.push(state.confirmId === m.patientId ? confirmation(m, a) : el('div', { class: 'col-span-full flex flex-wrap items-center gap-x-6' }, actions));
  return el('li', { class: ROW }, parts);
}
