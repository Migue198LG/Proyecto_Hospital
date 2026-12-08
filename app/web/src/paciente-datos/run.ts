// Owner: team front-paciente (UI-P02). Other teams change this file only through a reviewed PR. xd
// What every action needs from main.ts, and the guard that runs one write at a time and always draws the result. xd
import { state, type WriteKey } from './state.js';

export interface Ctx {
  update: () => void;
  focus: (id: string) => void;
  say: (text: string) => void;
}

type Next = string | undefined;

// A write: ignored while another runs; the form that started it shows «Guardando…». xd
// The task or the failure handler return the id to focus once the page is drawn again. xd
export async function guarded(ctx: Ctx, key: WriteKey, task: () => Promise<Next>, fail: (error: unknown) => Next | Promise<Next>): Promise<void> {
  if (state.busy) return;
  state.busy = key;
  ctx.update();
  ctx.say('Guardando…');
  let next: Next;
  try {
    next = await task();
  } catch (error) {
    next = await fail(error);
  }
  state.busy = undefined;
  ctx.update();
  if (next) ctx.focus(next);
}
