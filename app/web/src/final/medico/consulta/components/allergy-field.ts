// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// «Alergias encontradas» (MED-04; 041): the doctor adds one allergy at a time; each is written at once in the patient's record with origin «médico»,
// apart from the prescription and its autosave, and is never corrected afterwards (D-120). The record below is read again after each one. xd
import type { DoctorPatientFile } from '../../../../../../shared/contract.js';
import { doctorApi } from '../../../../api-medico.js';
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { errorText } from '../../comun/fallo.js';

export interface AllergyProps {
  folio: string;
  file: DoctorPatientFile | null;
  live: HTMLElement;
  onAdded: () => void;
}

// What is already recorded; without the record (it could not be read) the box says nothing rather than «none» xd
function known(file: DoctorPatientFile | null): string {
  if (!file) return '';
  const list = file.health.filter((f) => f.kind === 'allergy' && f.active).map((f) => f.description);
  return list.length ? ` Ya registradas: ${list.join(', ')}.` : ' Sin alergias registradas.';
}

export function allergyField(p: AllergyProps): HTMLElement {
  const input = el('input', { class: 'min-h-11 w-full rounded-md border border-line px-3 py-2', attrs: { id: 'd-allergy', type: 'text', maxlength: '200', autocomplete: 'off', 'aria-describedby': 'd-allergy-hint d-allergy-status' } });
  const status = el('p', { class: 'text-sm', attrs: { id: 'd-allergy-status', role: 'status' } });
  const add = button('Agregar alergia', () => {
    const text = input.value.trim();
    if (text.length < 2) {
      status.className = 'text-sm text-error';
      status.textContent = 'Escriba la alergia (al menos 2 caracteres).';
      input.setAttribute('aria-invalid', 'true');
      input.focus();
      return;
    }
    add.disabled = true;
    add.textContent = 'Agregando…';
    doctorApi.recordAllergy(p.folio, text)
      .then((a) => {
        input.value = '';
        input.removeAttribute('aria-invalid');
        status.className = 'text-sm text-mint';
        status.textContent = `«${a.description}» quedó registrada en el expediente.`;
        p.live.textContent = status.textContent;
        p.onAdded();
      })
      .catch((error: unknown) => {
        status.className = 'text-sm text-error';
        status.textContent = errorText(error);
        input.focus();
      })
      .finally(() => { add.disabled = false; add.textContent = 'Agregar alergia'; });
  }, false);
  input.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); add.click(); } });
  return el('div', { class: 'flex flex-col gap-1' }, [
    el('label', { class: 'font-medium', text: 'Alergias encontradas', attrs: { for: 'd-allergy' } }),
    el('p', { class: 'text-sm text-ink-soft', attrs: { id: 'd-allergy-hint' },
      text: `Cada alergia se guarda en el expediente al agregarla, aparte de la receta, y no se corrige después.${known(p.file)}` }),
    el('div', { class: 'flex flex-wrap items-center gap-3' }, [el('div', { class: 'min-w-0 flex-1' }, [input]), add]),
    status,
  ]);
}
