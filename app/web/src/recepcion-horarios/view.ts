// Owner: team front-recepcion (UI-R07). Other teams change this file only through a reviewed PR.
// Draws «Horarios de médicos»: doctor choice, blocks in force and the editor of the complete new weekly schedule.
import { button, field, heading, message } from '../recepcion-comun/controls.js';
import { el } from '../ui/dom.js';
import { blockEditor } from './components/block-editor.js';
import { currentBlocks } from './components/current-blocks.js';
import { doctorChoice, type ChoiceActions } from './components/doctor-choice.js';
import { state, type DraftBlock } from './state.js';

export interface ViewActions extends ChoiceActions {
  onEdit: () => void;
  onChange: () => void;
  onAdd: () => void;
  onRemove: (index: number) => void;
  onSave: () => void;
  onCancel: () => void;
  onRetry: () => void;
}

function editor(d: DraftBlock[], a: ViewActions): HTMLElement {
  const save = button(state.sending ? 'Guardando…' : 'Guardar horario', a.onSave);
  save.disabled = state.sending;
  const parts: HTMLElement[] = [
    el('h2', { class: 'text-xl font-semibold', text: 'Nuevo horario semanal' }),
    el('p', { class: 'text-sm text-ink-soft', text: 'Escriba el horario completo. Matutino de 07:00 a 14:00 y vespertino de 14:00 a 21:00; cada bloque dura al menos dos horas y usa un solo consultorio por turno.' }),
    el('ol', { class: 'flex flex-col gap-4' }, d.map((b, i) => blockEditor(b, i, state.rooms, a.onChange, () => a.onRemove(i)))),
    el('div', {}, [button('Agregar bloque', a.onAdd, false)]),
  ];
  if (state.errors.draft) parts.push(el('p', { class: 'text-error', text: state.errors.draft, attrs: { role: 'alert' } }));
  parts.push(
    el('div', { class: 'w-56' }, [field({ id: 'from', label: 'Aplica desde', type: 'date', value: state.effectiveFrom, error: state.errors.effectiveFrom, onInput: (v) => { state.effectiveFrom = v; } })]),
    el('div', { class: 'max-w-xl' }, [field({ id: 'reason', label: 'Motivo (opcional)', value: state.reason, onInput: (v) => { state.reason = v; } })]),
  );
  if (state.errors.server) parts.push(message('error', state.errors.server));
  if (state.folios.length) parts.push(el('ul', { class: 'list-disc pl-6 text-sm' }, state.folios.map((f) => el('li', { text: f }))));
  parts.push(el('div', { class: 'flex flex-wrap gap-3' }, [save, button('Cancelar', a.onCancel, false)]));
  return el('section', { class: 'flex max-w-3xl flex-col gap-4' }, parts);
}

function doctorPart(a: ViewActions): HTMLElement[] {
  if (state.doctorId === undefined) return [];
  if (state.blocksStatus === 'loading') return [message('loading', 'Cargando horario…')];
  if (state.blocksStatus === 'failed') return [message('error', state.loadError)];
  const parts: HTMLElement[] = [el('h2', { class: 'text-xl font-semibold', text: 'Horario actual' }), currentBlocks(state.blocks)];
  if (state.done) parts.push(message('ok', state.done));
  parts.push(state.draft ? editor(state.draft, a) : el('div', {}, [button('Cambiar horario', a.onEdit)]));
  return [el('div', { class: 'flex flex-col gap-4' }, parts)];
}

export function render(main: HTMLElement, a: ViewActions): void {
  const intro = heading('Horarios de médicos', 'Recepción mantiene el horario semanal de cada médico. Un cambio que deje citas fuera del horario se rechaza.');
  if (state.status === 'loading') { main.replaceChildren(intro, message('loading', 'Cargando…')); return; }
  if (state.status === 'failed') { main.replaceChildren(intro, message('error', state.loadError), button('Reintentar', a.onRetry)); return; }
  main.replaceChildren(intro, el('div', { class: 'flex flex-col gap-8' }, [doctorChoice(a), ...doctorPart(a)]));
}
