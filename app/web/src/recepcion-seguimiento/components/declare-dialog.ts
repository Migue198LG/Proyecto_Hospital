// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// The question that declares a consultation incomplete (canvas R08 .dlg): care given and an administrative reason; it cannot be undone.
import type { DeclareIncompleteRequest, ReceptionInProgressItem } from '../../../../shared/contract.js';
import { labelOf, radios } from '../../ui/controls.js';
import { openDialog, type ModalDialog } from '../../ui/dialog.js';
import { el } from '../../ui/dom.js';
import { FIELD_ERROR, FIELD_WRAP, HINT, TEXTAREA } from '../../ui/look-form.js';

type Care = DeclareIncompleteRequest['careProvided'];

const CARE: [Care, string][] = [['none', 'Sin atención: el médico no atendió al paciente'], ['partial', 'Atención parcial: se empezó, pero no se pudo terminar']];
// Length the database stores; a longer reason is rejected there xd
const MAX_REASON = 300;

/** The reason box with its hint; with an error, it is marked and linked to it. xd */
function reasonBox(value: string, error: string, onInput: (v: string) => void): HTMLElement {
  const box = el('textarea', { class: TEXTAREA, attrs: { id: 'reason', rows: '3', maxlength: String(MAX_REASON), 'aria-describedby': error ? 'reason-hint reason-error' : 'reason-hint' } });
  box.value = value;
  box.addEventListener('input', () => onInput(box.value));
  const parts: Node[] = [labelOf('reason', 'Motivo administrativo (obligatorio)'), box,
    el('p', { class: HINT, text: 'Sin datos clínicos. Por ejemplo: corte de energía en el consultorio.', attrs: { id: 'reason-hint' } })];
  if (error) {
    box.setAttribute('aria-invalid', 'true');
    parts.push(el('p', { class: FIELD_ERROR, text: error, attrs: { id: 'reason-error' } }));
  }
  return el('div', { class: FIELD_WRAP }, parts);
}

/** onConfirm receives a complete request; what is missing is marked here, with the focus on it. xd */
export function openDeclareDialog(x: ReceptionInProgressItem, onConfirm: (request: DeclareIncompleteRequest, dialog: ModalDialog) => void): void {
  let care: Care | undefined;
  let reason = '';
  const form = el('div', { class: 'flex flex-col gap-4' });
  const draw = (tried: boolean): void => form.replaceChildren(
    radios<Care>({ name: 'care', legend: '¿Hubo atención?', options: CARE, selected: care, error: tried && !care ? 'Elija si hubo atención.' : undefined, onSelect: (v) => { care = v; } }),
    reasonBox(reason, tried && !reason.trim() ? 'Escriba el motivo administrativo.' : '', (v) => { reason = v; }),
  );
  draw(false);
  openDialog({
    id: 'declare-dialog',
    title: `¿Declarar incompleta la consulta de ${x.patient}?`,
    body: [el('p', { text: 'Se abre el caso y el paciente elige en línea entre una cita de seguimiento sin costo o el reembolso del 100%. No se puede deshacer.' }), form],
    confirmText: 'Declarar incompleta',
    cancelText: 'Cancelar',
    onConfirm: (dialog) => {
      dialog.setError('');
      draw(true);
      if (!care || !reason.trim()) { form.querySelector<HTMLElement>('[aria-invalid="true"]')?.focus(); return; }
      dialog.confirm.focus();
      onConfirm({ careProvided: care, reason: reason.trim() }, dialog);
    },
  });
}
