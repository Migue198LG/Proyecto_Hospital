// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// The health writes of the guardian (D-61; D-67): one at a time, each with its result or its failure visible and announced. xd
import type { HealthProfile } from '../../../shared/contract.js';
import { api } from '../api.js';
import type { ModalDialog } from '../ui/dialog.js';
import type { AllergyActions } from './components/allergies.js';
import type { MeasureActions } from './components/measure.js';
import { openRemoveDialog } from './components/remove-dialog.js';
import { writeFailure } from './errors.js';
import { firstName, history, state, valueOf, type Measure } from './state.js';
import { MEASURE_HELP, parseMeasure, showMeasure } from './texts.js';

export interface Ctx {
  id: number;
  update: () => void;
  focus: (id: string) => void;
  say: (text: string) => void;
  /** Reads the health profile again and then moves the focus to the notice. xd */
  reload: () => void;
  end: () => void;
}

type Form = 'editing' | 'adding';

function invalid(ctx: Ctx, form: Form, text: string, focusId: string): void {
  const open = state[form];
  if (open) open.error = text;
  ctx.say(text);
  ctx.update();
  ctx.focus(focusId);
}

// target: the inline form that is saved, or the modal that keeps its error inside and closes when the write succeeds. xd
function write(ctx: Ctx, target: Form | ModalDialog, focusId: string, call: () => Promise<HealthProfile>, done: string): void {
  if (state.busy) return;
  const label = typeof target === 'string' ? undefined : target.confirm.textContent;
  if (typeof target !== 'string') { target.confirm.textContent = 'Eliminando…'; target.confirm.disabled = true; }
  state.busy = true;
  state.notice = undefined;
  ctx.say('Guardando…');
  ctx.update();
  call()
    .then((profile) => {
      state.health = profile;
      if (typeof target === 'string') state[target] = undefined; else target.close();
      state.busy = false;
      state.notice = { kind: 'ok', text: `Datos guardados. ${done}` };
      ctx.say(state.notice.text);
      ctx.update();
      ctx.focus('notice');
    })
    .catch((error: unknown) => {
      state.busy = false;
      if (typeof target !== 'string') { target.confirm.textContent = label ?? null; target.confirm.disabled = false; }
      const f = writeFailure(error);
      switch (f.kind) {
        case 'ended':
          if (typeof target !== 'string') target.close();
          return ctx.end();
        case 'reload':
          if (typeof target === 'string') state[target] = undefined; else target.close();
          state.notice = { kind: 'error', text: `No se guardó. ${f.text}` };
          ctx.say(state.notice.text);
          return ctx.reload();
        case 'field': {
          const text = `No se pudo guardar. ${f.text}`;
          if (typeof target === 'string') return invalid(ctx, target, text, focusId);
          target.setError(text);
          ctx.say(text);
          return ctx.update();
        }
      }
    });
}

const name = (): string => (state.minor ? firstName(state.minor) : '');

export function healthActions(ctx: Ctx): MeasureActions & AllergyActions {
  return {
    onEdit(k) {
      if (state.busy) return;
      const { current } = history(k);
      const now = current ? valueOf(current, k) : null;
      state.editing = { kind: k, draft: now === null ? '' : String(now), error: '' };
      state.notice = undefined;
      ctx.update();
      ctx.focus(`edit-${k}`);
    },
    onDraft(v) { if (state.editing) state.editing.draft = v; },
    onCancel() { const k = state.editing?.kind; state.editing = undefined; ctx.update(); if (k) ctx.focus(`open-${k}`); },
    onToggle(k: Measure) { state.open[k] = !state.open[k]; ctx.update(); },
    onSave(k) {
      const v = parseMeasure(k, state.editing?.draft ?? '');
      if (v === undefined) return invalid(ctx, 'editing', MEASURE_HELP[k], `edit-${k}`);
      const body = k === 'height' ? { heightCm: v } : { weightKg: v };
      const done = `${k === 'height' ? 'La estatura reportada' : 'El peso reportado'} de ${name()} ahora es ${showMeasure(k, v)}.`;
      write(ctx, 'editing', `edit-${k}`, () => api.reportMeasurement(body, ctx.id), done);
    },
    onOpenAdd() { state.adding = { draft: '', error: '' }; state.notice = undefined; ctx.update(); ctx.focus('allergy'); },
    onAddDraft(v) { if (state.adding) state.adding.draft = v; },
    onCloseAdd() { state.adding = undefined; ctx.update(); ctx.focus('open-allergy'); },
    onAdd() {
      const draft = state.adding?.draft.trim() ?? '';
      if (!draft) return invalid(ctx, 'adding', 'Escriba el nombre de la alergia.', 'allergy');
      write(ctx, 'adding', 'allergy', () => api.addAllergy({ description: draft }, ctx.id), `Alergia agregada: ${draft}.`);
    },
    onAskRemove(allergyId) {
      const allergy = state.health?.allergies.find((x) => x.allergyId === allergyId);
      const minor = state.minor;
      if (!allergy || !minor) return;
      openRemoveDialog(allergy, minor, (raw, dialog) => {
        const reason = raw.trim();
        if (!reason) {
          const text = 'Escriba el motivo para eliminarla.';
          dialog.setError(text);
          ctx.say(text);
          dialog.root.querySelector<HTMLElement>('#reason')?.focus();
          return;
        }
        write(ctx, dialog, 'reason', () => api.withdrawAllergy(allergyId, { reason }, ctx.id), `Se eliminó la alergia ${allergy.description}; queda en su historial.`);
      });
    },
  };
}
