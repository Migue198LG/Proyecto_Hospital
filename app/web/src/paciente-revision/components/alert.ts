// Owner: team front-paciente (UI-P03). Other teams change this file only through a reviewed PR.
// What went wrong when confirming: the server checks the hour again and creates nothing on any of these (D-32; D-74).
import type { SessionPatient } from '../../../../shared/contract.js';
import { el } from '../../ui/dom.js';
import { formatDay, formatTime } from '../../ui/format.js';
import { lowerFirst } from '../../paciente-comun/texts.js';
import { firstName } from '../../paciente-comun/records.js';
import type { BookingDraft } from '../../paciente-comun/draft.js';
import { isoAt } from '../../ui/days.js';
import { backHref, state } from '../state.js';

const LINK = 'inline-flex min-h-11 items-center font-medium text-mint underline underline-offset-4';

export function alert(d: BookingDraft, person: SessionPatient | undefined): HTMLElement | undefined {
  if (!state.outcome) return undefined;
  const who = person && !person.isOwn ? `${firstName(person)} ya tiene` : 'Usted ya tiene';
  const hour = `${formatTime(isoAt(d.day, d.start))} a ${formatTime(isoAt(d.day, d.start + 120))}`;
  const texts: Record<Exclude<typeof state.outcome, ''>, [string, string]> = {
    taken: ['Ese horario ya no está disponible.', `Otra persona agendó el ${lowerFirst(formatDay(d.day))} de ${hour} mientras usted revisaba. No se creó ninguna cita ni se generó un pago. Elija otro horario.`],
    pending: ['No se pudo agendar esta cita.', `${who} una cita pendiente de pago con ${d.doctor}, y solo puede tener una cita pendiente con cada médico. No se creó ninguna cita. Puede cancelar la otra en «Citas» o elegir otro médico.`],
    failed: ['No se pudo confirmar la cita.', 'Revise su conexión e intente de nuevo. Si el problema sigue, revise en «Citas» si la cita se creó antes de volver a confirmar.'],
  };
  const [title, text] = texts[state.outcome];
  const parts: Node[] = [el('p', {}, [el('strong', { text: `${title} ` }), text])];
  if (state.outcome === 'pending') parts.push(el('a', { class: LINK, text: 'Elegir otro médico', attrs: { href: backHref(d) } }));
  return el('div', { class: 'flex flex-col gap-1 rounded-md border border-error px-4 py-3 text-error', attrs: { id: 'notice', tabindex: '-1', role: 'alert' } }, parts);
}
