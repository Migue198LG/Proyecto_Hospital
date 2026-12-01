// Owner: team front-agendar (UI-P03). Other teams change this file only through a reviewed PR.
import { el } from '../../ui/dom.js';
import { button } from '../dom.js';
import { formatMoney } from '../../ui/format.js';
import { selectedSpecialty, state } from '../state.js';

interface Props { onContinue: () => void; onBack: () => void; onConfirm: () => void; onErrorAction: (action: string) => void; }

export function renderFooter(props: Props): HTMLElement {
  const specialty = selectedSpecialty();
  const total = specialty ? formatMoney(specialty.price) : 'Por calcular';
  const left = el('div', { class: 'flex min-w-0 flex-col text-sm' }, [
    el('span', { class: 'text-ink-soft', text: 'Consulta' }),
    el('strong', { class: 'text-lg', text: total }),
  ]);
  const back = state.step === 1
    ? el('a', { class: 'rounded-md px-3 py-3 text-sm font-medium text-ink underline focus-visible:outline-3 focus-visible:outline-mint', text: 'Volver al inicio', attrs: { href: '/' } })
    : button('Anterior: persona, médico y horario', props.onBack);
  const controls: Node[] = [back];
  if (state.step === 1) controls.push(button('Continuar a revisión', props.onContinue, 'bg-mint text-white'));
  else if (state.bookingError) {
    const code = state.bookingError.code;
    const label = code === 'SLOT_TAKEN' || code === 'OUTSIDE_DOCTOR_SCHEDULE' ? 'Elegir otro horario'
      : code === 'TOO_SOON_48H' || code === 'TOO_FAR_3_MONTHS' ? 'Elegir otro día'
      : code === 'AGE_SPECIALTY_MISMATCH' ? 'Elegir otra especialidad'
      : code === 'DOCTOR_OR_SPECIALTY_INACTIVE' ? 'Elegir otro médico'
      : code === 'PATIENT_INACTIVE' ? 'Volver al inicio'
      : code === 'PENDING_WITH_SAME_DOCTOR' ? 'Ver mis citas'
      : code === 'VALIDATION_ERROR' ? 'Volver al paso 1' : 'Intentar de nuevo';
    const action = code === 'INTERNAL_ERROR' || code === 'AGENDA_BUSY' || code === 'DB_UNAVAILABLE' ? 'retry' : code === 'PATIENT_INACTIVE' ? 'home'
      : code === 'PENDING_WITH_SAME_DOCTOR' ? 'appointments' : code;
    controls.push(button(label, () => props.onErrorAction(action), 'bg-mint text-white'));
  } else {
    controls.push(button(state.sending ? 'Confirmando...' : 'Confirmar cita', props.onConfirm, 'bg-mint text-white'));
    const confirmButton = controls[controls.length - 1];
    if (confirmButton instanceof HTMLButtonElement) confirmButton.disabled = state.sending;
  }
  return el('footer', { class: 'mt-6 flex flex-wrap items-center justify-between gap-3 border-t-2 border-line bg-white py-4 max-[700px]:fixed max-[700px]:bottom-0 max-[700px]:left-0 max-[700px]:right-0 max-[700px]:z-10 max-[700px]:px-4' }, [
    left, el('div', { class: 'flex flex-wrap items-center gap-2' }, controls),
  ]);
}
