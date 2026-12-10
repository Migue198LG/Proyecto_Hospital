// Owner: team front-medico (UI-D05). Other teams change this file only through a reviewed PR. xd
// «Horario de trabajo»: the schedule in force and, when reception already registered one, the next, read-only (D-121; D-132: no breaks, no absences). xd
import type { DoctorProfile } from '../../../../../../shared/contract.js';
import { el } from '../../../../ui/dom.js';
import { formatTime } from '../../../../ui/format.js';
import { keyDateInSentence } from '../../comun/fechas.js';

type Block = DoctorProfile['schedule'][number];
const SHIFT: Record<string, string> = { morning: 'matutino', afternoon: 'vespertino', night: 'nocturno' };
const SECTION_ID = 'perfil-horario';

// '14:00' (hospital wall time) -> '2:00 p. m.'; the hospital zone is UTC-6 all year, as in formatDay. xd
const clock = (hhmm: string): string => formatTime(`2026-01-01T${hhmm.slice(0, 5)}:00-06:00`);

const row = (b: Block): HTMLElement =>
  el('li', { text: `${b.weekdayName}: ${clock(b.startTime)} a ${clock(b.endTime)}, turno ${SHIFT[b.shift] ?? b.shift}, consultorio ${b.roomCode}` });

/** The blocks that share the same validity dates, in the order the server sent them: each group has its own heading. xd */
function byValidity(blocks: Block[]): Block[][] {
  const groups = new Map<string, Block[]>();
  for (const b of blocks) {
    const key = `${b.isCurrent}|${b.validFrom}|${b.validTo ?? ''}`;
    groups.set(key, [...(groups.get(key) ?? []), b]);
  }
  return [...groups.values()];
}

function period(blocks: Block[]): HTMLElement | undefined {
  const [first] = blocks;
  if (!first) return undefined;
  const until = first.validTo ? ` hasta el ${keyDateInSentence(first.validTo)}` : '';
  return el('div', { class: 'mt-3' }, [
    el('h3', { class: 'font-semibold', text: `${first.isCurrent ? 'Horario vigente' : 'Próximo horario'}, desde el ${keyDateInSentence(first.validFrom)}${until}` }),
    el('ul', { class: 'mt-1 flex flex-col gap-1' }, blocks.map(row)),
  ]);
}

/** `problem` is the Spanish message of the failed read of the profile. xd */
export function renderSchedule(profile: DoctorProfile | null, problem: string): HTMLElement {
  const parts: Node[] = [el('h2', { class: 'text-lg font-semibold', text: 'Horario de trabajo', attrs: { id: SECTION_ID } })];
  if (!profile) parts.push(el('p', { class: 'text-ink-soft', text: problem || 'No se pudo leer su horario.' }));
  else if (!profile.schedule.length) parts.push(el('p', { class: 'text-ink-soft', text: 'Recepción aún no registra su horario.' }));
  else {
    for (const group of byValidity(profile.schedule)) {
      const node = period(group);
      if (node) parts.push(node);
    }
    parts.push(el('p', { class: 'mt-2 text-sm text-ink-soft', text: 'Recepción registra y cambia su horario y su consultorio.' }));
  }
  return el('section', { class: 'mb-8', attrs: { 'aria-labelledby': SECTION_ID } }, parts);
}
