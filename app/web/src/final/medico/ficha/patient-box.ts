// Owner: team front-medico (UI-D02, UI-D03). Other teams change this file only through a reviewed PR. xd
// The patient's box shared by «Consulta» and «Expediente»: name, age and birth date (once the consultation is started), appointment, arrival. xd
// The API has no doctor endpoint yet for the patient's conditions, allergies, body data, previous consultations or service results. xd
import type { ConsultationDetail } from '../../../../../shared/contract.js';
import { el } from '../../../ui/dom.js';
import { formatBirthDate, formatTime } from '../../../ui/format.js';
import type { Appt } from '../comun/citas.js';
import { dateInSentence } from '../comun/fechas.js';
import { UNAVAILABLE } from '../comun/constantes.js';

// The database keeps the gender as a code; the screen writes it in Spanish. xd
// Lowercase: the gender follows the age after a comma («52 años, masculino»). xd
const GENDER: Record<string, string> = { male: 'masculino', female: 'femenino', other: 'otro', undisclosed: 'sin especificar' };

const fact = (label: string, value: string, wide = false): HTMLElement =>
  el('div', { class: wide ? 'sm:col-span-2' : '' }, [
    el('dt', { class: 'text-sm text-ink-soft', text: label }),
    el('dd', { class: 'font-medium', text: value }),
  ]);

/** `detail` is the consultation once it was started; before that only the day list's data are known. xd */
export function patientBox(a: Appt, detail: ConsultationDetail | null = null): HTMLElement {
  const place = a.room ? `, ${a.room}` : '';
  const facts = [fact('Paciente', a.isMinor ? `${a.patient}, menor de edad` : a.patient)];
  if (detail) {
    const gender = detail.gender ? `, ${GENDER[detail.gender] ?? detail.gender}` : '';
    facts.push(fact('Edad', `${detail.ageYears} años${gender}`), fact('Fecha de nacimiento', formatBirthDate(detail.birthDate)));
  }
  facts.push(
    fact('Cita', `${a.folio}, ${dateInSentence(a.start)}, ${formatTime(a.start)}${place}`),
    fact('Llegada', a.arrivedAt ? formatTime(a.arrivedAt) : 'Sin registrar'),
    fact('Padecimientos, alergias, estatura y peso', UNAVAILABLE, true),
  );
  return el('dl', { class: 'grid gap-4 border-y border-line-soft py-4 sm:grid-cols-2' }, facts);
}
