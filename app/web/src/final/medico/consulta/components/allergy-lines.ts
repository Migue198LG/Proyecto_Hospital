// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// «Alergias encontradas» (MED-04): the allergies this consultation adds, as lines of the consultation in progress like the medication lines. They follow the
// autosave and enter the patient's record at closure; they are never corrected afterwards (D-120). xd
import { button } from '../../../../ui/controls.js';
import { el } from '../../../../ui/dom.js';
import { FIELD_WRAP, INPUT, LABEL } from '../../../../ui/look-form.js';
import { ALLERGY_MAX, MAX_ALLERGIES, type Draft } from '../draft.js';

/** `recorded` says what the record already holds, so the doctor does not repeat it; empty when the record could not be read. xd */
export function allergyLines(draft: Draft, onEdit: () => void, recorded: string): HTMLElement {
  const lines = draft.allergies;
  const root = el('div', { class: 'flex flex-col gap-4', attrs: { tabindex: '-1' } });

  const row = (i: number): HTMLElement => {
    const id = `allergies-${i}`;
    const input = el('input', { class: INPUT, attrs: { id, type: 'text', maxlength: String(ALLERGY_MAX), autocomplete: 'off' } });
    input.value = lines[i] ?? '';
    input.addEventListener('input', () => { lines[i] = input.value; onEdit(); });
    const remove = button(`Quitar alergia ${i + 1}`, () => {
      lines.splice(i, 1);
      onEdit();
      draw();
      (document.getElementById('allergies-add') ?? root).focus();
    }, false);
    return el('div', { class: 'flex flex-col gap-3 border-b border-line-soft pb-4 sm:flex-row sm:items-end' }, [
      el('div', { class: `${FIELD_WRAP} flex-1` }, [el('label', { class: LABEL, text: `Alergia ${i + 1}`, attrs: { for: id } }), input]),
      remove,
    ]);
  };

  function draw(): void {
    const parts: Node[] = lines.map((_, i) => row(i));
    if (lines.length < MAX_ALLERGIES) {
      // An empty line is not sent, so adding one needs no save; the box appears and takes the focus. xd
      const add = button('Agregar alergia', () => {
        lines.push('');
        draw();
        document.getElementById(`allergies-${lines.length - 1}`)?.focus();
      }, false);
      add.id = 'allergies-add';
      parts.push(el('div', {}, [add]));
    }
    root.replaceChildren(...parts);
  }
  draw();
  return el('section', { class: 'flex flex-col gap-3', attrs: { 'aria-labelledby': 'h-alergias-consulta' } }, [
    el('h3', { class: 'font-medium', text: 'Alergias encontradas', attrs: { id: 'h-alergias-consulta' } }),
    el('p', { class: 'text-sm text-ink-soft', text: `Se guardan con la consulta y pasan al expediente al cerrarla; no se corrigen después.${recorded}` }),
    root,
  ]);
}
