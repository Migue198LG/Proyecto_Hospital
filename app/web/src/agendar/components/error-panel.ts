// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import type { ErrorCode } from '../../../../shared/contract.js';
import { button, el } from '../dom.js';
import { errorStatus, errorTitle } from '../errors.js';
import { formatDate, formatTime } from '../format.js';
import { selectedDoctor, state } from '../state.js';

interface Props { onAction: (action: string) => void; }

function bodyFor(code: ErrorCode, message: string): string {
  if (code === 'SLOT_TAKEN' && state.slot && state.day) {
    return `Otra persona agendó el ${formatDate(`${state.day}T12:00:00-06:00`).split(' ').slice(0, 4).join(' ')} de ${formatTime(state.slot.startAt)} a ${formatTime(state.slot.endAt)} mientras usted revisaba. No se creó ninguna cita ni se generó un pago. Elija otro horario.`;
  }
  if (code === 'PENDING_WITH_SAME_DOCTOR') {
    return `Usted ya tiene una cita pendiente con ${selectedDoctor()?.name ?? 'este médico'}, y solo puede tener una cita pendiente con cada médico. No se creó ninguna cita. Puede cancelar la otra en «Mis citas» o elegir otro médico.`;
  }
  if (code === 'TOO_SOON_48H' || code === 'TOO_FAR_3_MONTHS') return 'No se creó ninguna cita ni se generó un pago.';
  return `${message} No se creó ninguna cita ni se generó un pago.`;
}

export function renderErrorPanel(props: Props): HTMLElement | undefined {
  const error = state.bookingError;
  if (!error) return undefined;
  const panel = el('div', { class: 'mt-5 border border-line bg-white p-4 text-sm text-error', attrs: { role: 'alert', tabindex: '-1' } }, [
    el('p', {}, [
      el('strong', { text: errorTitle(error.code) }),
      el('span', { text: ` (${errorStatus(error.code)}) ${bodyFor(error.code, error.message)}` }),
    ]),
  ]);
  if (error.code === 'PENDING_WITH_SAME_DOCTOR') {
    panel.append(el('div', { class: 'mt-3 flex flex-wrap items-center gap-4' }, [
      el('a', { class: 'font-semibold underline', text: 'Ver mis citas', attrs: { href: '/mis-citas.html' } }),
      button('Elegir otro médico', () => props.onAction('doctor')),
    ]));
  }
  return panel;
}
