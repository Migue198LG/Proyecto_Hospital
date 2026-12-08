// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// «Horario de trabajo»: the current schedule and, when reception already registered one, the next, read-only (D-121; D-132: no breaks, no absences). xd
import type { DoctorProfile } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { keyDateInSentence } from '../../comun/fechas.js';

type Block = DoctorProfile['schedule'][number];
const SHIFT: Record<string, string> = { morning: 'matutino', afternoon: 'vespertino', evening: 'vespertino', night: 'nocturno' };
const SECTION_ID = 'perfil-horario';

const row = (b: Block): HTMLElement =>
  el('li', { text: `${b.weekdayName}: ${b.startTime} a ${b.endTime}, turno ${SHIFT[b.shift] ?? b.shift}, consultorio ${b.roomCode}` });

function period(title: string, blocks: Block[]): HTMLElement {
  const first = blocks[0]!;
  const until = first.validTo ? ` hasta el ${keyDateInSentence(first.validTo)}` : '';
  return el('div', { class: 'mt-3' }, [
    el('h3', { class: 'font-semibold', text: `${title}, desde el ${keyDateInSentence(first.validFrom)}${until}` }),
    el('ul', { class: 'mt-1 flex flex-col gap-1' }, blocks.map(row)),
  ]);
}

export function renderSchedule(profile: DoctorProfile | null): HTMLElement {
  const parts: Node[] = [el('h2', { class: 'text-lg font-semibold', text: 'Horario de trabajo', attrs: { id: SECTION_ID } })];
  if (!profile) parts.push(el('p', { class: 'text-ink-soft', text: 'No se pudo leer su horario. Recargue la página.' }));
  else if (!profile.schedule.length) parts.push(el('p', { class: 'text-ink-soft', text: 'Recepción aún no registra su horario.' }));
  else {
    const current = profile.schedule.filter((b) => b.isCurrent);
    const next = profile.schedule.filter((b) => !b.isCurrent);
    if (current.length) parts.push(period('Horario vigente', current));
    if (next.length) parts.push(period('Próximo horario', next));
    parts.push(el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Recepción registra y cambia su horario y su consultorio.' }));
  }
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': SECTION_ID } }, parts);
}
