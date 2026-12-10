// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// The reason field of a cancellation request, shared by the request page (form) and the Solicitudes modal. xd
import { el } from '../../../ui/dom.js';
import { FIELD_ERROR, FIELD_WRAP, HINT, LABEL, TEXTAREA } from '../../../ui/look-form.js';

export const MAX_REASON = 300;

export interface ReasonProps {
  id: string;
  rows: number;
  value: string;
  error: string;
  onInput: (value: string) => void;
}

export interface ReasonField {
  root: HTMLElement;
  textarea: HTMLTextAreaElement;
  setError: (text: string) => void;
}

/** '' when the trimmed reason is valid; else 'Escriba el motivo.' or `El motivo admite hasta ${MAX_REASON} caracteres.` xd */
export function reasonError(reason: string): string {
  if (reason.trim() === '') return 'Escriba el motivo.';
  if (reason.trim().length > MAX_REASON) return `El motivo admite hasta ${MAX_REASON} caracteres.`;
  return '';
}

/** The labeled textarea with its help and its error line; setError shows or clears the error and its ARIA. xd */
export function reasonField(p: ReasonProps): ReasonField {
  const help = `${p.id}-ayuda`;
  const errorId = `${p.id}-error`;
  const textarea = el('textarea', {
    class: TEXTAREA,
    attrs: { id: p.id, maxlength: String(MAX_REASON), rows: String(p.rows), 'aria-required': 'true', 'aria-describedby': help },
  });
  textarea.value = p.value;
  textarea.addEventListener('input', () => p.onInput(textarea.value));
  const error = el('p', { class: FIELD_ERROR, attrs: { id: errorId } });
  const setError = (text: string): void => {
    error.textContent = text;
    error.hidden = text === '';
    textarea.setAttribute('aria-describedby', text === '' ? help : `${help} ${errorId}`);
    if (text === '') textarea.removeAttribute('aria-invalid');
    else textarea.setAttribute('aria-invalid', 'true');
  };
  setError(p.error);
  const root = el('div', { class: FIELD_WRAP }, [
    el('label', { class: LABEL, text: 'Motivo (obligatorio)', attrs: { for: p.id } }),
    el('p', { class: HINT, text: `Recepción lo lee para decidir. Hasta ${MAX_REASON} caracteres. No se puede retirar después de enviarla.`, attrs: { id: help } }),
    textarea,
    error,
  ]);
  return { root, textarea, setError };
}
