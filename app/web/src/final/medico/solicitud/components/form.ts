// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The request form: a required reason of up to 300 characters, sent before the start of the appointment (D-122). xd
import { el } from '../../../../ui/dom.js';
import { ACTION_PRIMARY, ACTION_QUIET, FIELD_MAX } from '../../../../ui/look-form.js';
import { ACTS } from '../../../../ui/look-list.js';
import { reasonField } from '../../comun/motivo.js';
import { doctorPage } from '../../comun/reglas.js';
import { link } from '../../comun/piezas.js';
import { state } from '../state.js';

export interface FormProps {
  onInput: (value: string) => void;
  onSubmit: (button: HTMLButtonElement) => void;
}

export function renderForm(p: FormProps): HTMLElement {
  const field = reasonField({ id: 'motivo', rows: 5, value: state.reason, error: state.error, onInput: p.onInput });
  const send = el('button', { class: ACTION_PRIMARY, text: 'Enviar solicitud', attrs: { type: 'submit' } });
  const form = el('form', { class: `flex flex-col gap-4 ${FIELD_MAX}`, attrs: { novalidate: '' } }, [
    field.root,
    el('div', { class: ACTS }, [send, link('Cancelar', doctorPage('solicitudes'), ACTION_QUIET)]),
  ]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    p.onSubmit(send);
  });
  return form;
}
