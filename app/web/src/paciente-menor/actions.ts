// Owner: team front-paciente (UI-P12). Other teams change this file only through a reviewed PR. xd
// The health writes of the guardian (D-61; D-67): one at a time, each with its result or its failure visible and announced. xd
import type { HealthProfile } from '../../../shared/contract.js';
import { api, ApiClientError, isLost } from '../api.js';
import { openReasonDialog, UNKNOWN_RESULT } from '../paciente-comun/reason-dialog.js';
import type { ModalDialog } from '../ui/dialog.js';
import type { AllergyActions } from './components/allergies.js';
import type { MeasureActions } from './components/measure.js';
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
  if (state.busy) {
    if (typeof target !== 'string') target.setError('Se está guardando otro cambio. Intente de nuevo en un momento.');
    return;
  }
  if (typeof target !== 'string') target.setBusy('Eliminando…');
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
          // With no answer the write may have been saved, so the text does not say it was not (D-145). xd
          const text = isLost(error) ? f.text : `No se pudo guardar. ${f.text}`;
          if (typeof target === 'string') return invalid(ctx, target, text, focusId);
          target.setBusy();
          target.setError(text);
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
      openReasonDialog({
        title: `¿Eliminar la alergia «${allergy.description}»?`,
        text: `Dejará de aparecer entre las alergias de ${firstName(minor)}. No se borra: queda en su historial con el motivo que escriba.`,
        placeholder: 'Por ejemplo: ya no la tiene',
        invalid: 'Escriba el motivo para eliminarla.',
        onConfirm: (reason, dialog) => {
          // D-145: with no answer the result is unknown, so the profile is read before telling it. xd
          const call = (): Promise<HealthProfile> => api.withdrawAllergy(allergyId, { reason }, ctx.id).catch(async (error: unknown) => {
            if (!isLost(error)) throw error;
            const profile = await api.health(ctx.id).catch(() => { throw new ApiClientError({ code: 'INTERNAL_ERROR', message: UNKNOWN_RESULT }, true); });
            if (profile.allergies.some((x) => x.allergyId === allergyId && x.active)) throw error;
            return profile;
          });
          write(ctx, dialog, 'reason', call, `Se eliminó la alergia ${allergy.description}; queda en su historial.`);
        },
      });
    },
  };
}
