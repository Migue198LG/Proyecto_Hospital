// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The request form: a required reason of up to 300 characters, sent before the start of the appointment (D-122). xd
import { el } from '../../../../ui/dom.js';
import { LINK_ACTION } from '../../../../ui/look-form.js';
import { doctorPage } from '../../comun/reglas.js';
import { link } from '../../comun/piezas.js';
import { MAX_REASON, state } from '../state.js';

export interface FormProps {
  onInput: (value: string) => void;
  onSubmit: (button: HTMLButtonElement) => void;
}

export function renderForm(p: FormProps): HTMLElement {
  const attrs: Record<string, string> = { id: 'motivo', maxlength: String(MAX_REASON), rows: '5', 'aria-required': 'true', 'aria-describedby': state.error ? 'motivo-ayuda motivo-error' : 'motivo-ayuda' };
  if (state.error) attrs['aria-invalid'] = 'true';
  const reason = el('textarea', { class: 'w-full rounded-md border border-line px-3 py-2', attrs });
  reason.value = state.reason;
  reason.addEventListener('input', () => p.onInput(reason.value));
  const send = el('button', { class: 'min-h-11 rounded-md bg-mint px-4 py-2 font-medium text-white disabled:opacity-60', text: 'Enviar solicitud', attrs: { type: 'submit' } });
  const parts: Node[] = [
    el('label', { class: 'font-medium', text: 'Motivo (obligatorio)', attrs: { for: 'motivo' } }),
    el('p', { class: 'text-sm text-ink-soft', text: `Recepción lo lee para decidir. Hasta ${MAX_REASON} caracteres. No se puede retirar después de enviarla.`, attrs: { id: 'motivo-ayuda' } }),
    reason,
  ];
  if (state.error) parts.push(el('p', { class: 'text-sm text-error', text: state.error, attrs: { id: 'motivo-error' } }));
  const form = el('form', { class: 'mt-4 flex max-w-xl flex-col gap-2', attrs: { novalidate: '' } }, [
    ...parts,
    el('div', { class: 'mt-2 flex flex-wrap items-center gap-4' }, [send, link('Cancelar', doctorPage('solicitudes'), LINK_ACTION)]),
  ]);
  form.addEventListener('submit', (event) => {
    event.preventDefault();
    p.onSubmit(send);
  });
  return form;
}
