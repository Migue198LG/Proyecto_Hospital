// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// The declaration of an incomplete consultation: a mandatory reason and whether any care was given (D-57; D-79; D-81). xd
import type { DeclareIncompleteRequest } from '../../../../../../shared/contract.js';
import { radios } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { openDialog, type ConfirmDialog } from '../../comun/dialogo.js';
import { readMore } from '../../comun/piezas.js';

type Care = DeclareIncompleteRequest['careProvided'];

const CARE_OPTIONS: [Care, string][] = [['partial', 'Se atendió en parte'], ['none', 'No se atendió']];

// What was sent last: while the consultation is still open, a failed declaration opens again with it. xd
let kept: DeclareIncompleteRequest = { reason: '', careProvided: 'partial' };

/** `onConfirm` receives the valid request; an empty reason is stopped here with its message and the focus on the box. xd */
export function openIncompleteDialog(onConfirm: (dialog: ConfirmDialog, request: DeclareIncompleteRequest) => void): ConfirmDialog {
  let care: Care = kept.careProvided;
  // The error sits under the box and is linked to it, so a screen reader reads it when the focus returns to the box. xd
  const error = el('p', { class: 'text-sm text-error', attrs: { id: 'incomplete-reason-error' } });
  const reason = el('textarea', {
    class: 'min-h-24 w-full rounded-md border border-line px-3 py-2',
    attrs: { id: 'incomplete-reason', maxlength: '4000', 'aria-describedby': 'incomplete-reason-error' },
  });
  reason.value = kept.reason;
  const careGroup = (): HTMLElement => radios<Care>({ name: 'care', legend: '¿Hubo atención?', options: CARE_OPTIONS, selected: care, onSelect: (v) => { care = v; } });
  return openDialog({
    id: 'incomplete-dialog',
    title: 'Declarar consulta incompleta',
    body: [
      readMore(
        'La cita queda en «Atención incompleta» y no se emite receta.',
        'El paciente elige una consulta de seguimiento sin costo o el reembolso del 100%, sin revisión del administrador.',
        'incomplete-dialog-more',
      ),
      el('div', { class: 'flex flex-col gap-1' }, [el('label', { class: 'font-medium', text: 'Motivo (obligatorio)', attrs: { for: 'incomplete-reason' } }), reason, error]),
      careGroup(),
    ],
    confirmText: 'Declarar incompleta',
    cancelText: 'Volver',
    onConfirm: (dialog) => {
      if (reason.value.trim() === '') {
        reason.setAttribute('aria-invalid', 'true');
        error.textContent = 'Escriba el motivo.';
        reason.focus();
        return;
      }
      reason.removeAttribute('aria-invalid');
      error.textContent = '';
      kept = { reason: reason.value.trim(), careProvided: care };
      onConfirm(dialog, kept);
    },
  });
}
