// Owner: team front-medico (UI-D01–UI-D06). Other teams change this file only through a reviewed PR. xd
// An autosave whose answer was lost may be saved: the consultation is read again, and its revision is adopted only when the server holds
// exactly what this tab sent. Anything else is another tab's version and is never overwritten (D-30; RN-45; D-145). xd
import type { ConsultationDetail, SaveConsultationRequest } from '../../../../../shared/contract.js';
import { ApiClientError } from '../../../api.js';
import { errorCode, isOffNetwork } from '../comun/fallo.js';
import { consultationOrNull } from '../comun/lecturas.js';
import { draftOf, toSaveRequest } from './draft.js';
import { state, type Page } from './state.js';

/** saved: adopted; not_saved: the server still has the revision this tab knew; closed: the page already shows why there is no form. xd */
export type Found = 'saved' | 'not_saved' | 'conflict' | 'closed' | 'unknown' | 'off_network';

const NOT_IN_PROGRESS = new ApiClientError({ code: 'CONSULTATION_NOT_IN_PROGRESS', message: 'La consulta ya no está en curso.' });

// The database trims the texts and keeps two decimals of the weight and the height. xd
const cents = (n: number | null): number | null => (n === null ? null : Math.round(n * 100) / 100);
const trimmed = (s: string | null): string => (s ?? '').trim();

const contentOf = (b: SaveConsultationRequest): string => JSON.stringify([
  cents(b.weightKg), cents(b.heightM),
  ...[b.findings, b.diagnosis, b.treatment, b.treatmentDuration, b.observations, b.outcome].map(trimmed),
  b.medications.map((m) => [trimmed(m.text), trimmed(m.instructions)]),
  b.services.map((s) => [trimmed(s.text), trimmed(s.indication)]),
  (b.allergies ?? []).map(trimmed),
]);

/** The lost save the server holds, if it is one of this tab's. xd */
function lostSaveIn(c: ConsultationDetail): SaveConsultationRequest | undefined {
  const held = toSaveRequest(draftOf(c), c.revision);
  return held && state.lost.find((b) => contentOf(b) === contentOf(held));
}

/** Takes the revision of this tab's own save; what was typed after it stays on screen and is still to save. xd */
function adopt(c: ConsultationDetail, own: SaveConsultationRequest): void {
  state.revision = c.revision;
  state.savedAt = c.lastSavedAt;
  state.lost = [];
  const now = state.draft && toSaveRequest(state.draft, c.revision);
  state.dirty = !now || contentOf(now) !== contentOf(own);
}

/** The consultation can no longer be saved: the page reads again and says why; the save is over, so the new bar does not say «Guardando…». xd */
export async function readAgain(page: Page, error: unknown): Promise<Found> {
  state.saving = false;
  await page.reloadWith(error);
  return 'closed';
}

/** Reads the consultation after a lost answer and says what became of the save. xd */
export async function findLostSave(page: Page): Promise<Found> {
  let c: ConsultationDetail | null;
  try {
    c = await consultationOrNull(state.folio);
  } catch (error) {
    if (isOffNetwork(error)) return 'off_network';
    if (errorCode(error) !== 'CONSULTATION_WINDOW_CLOSED') return 'unknown';
    return readAgain(page, error);
  }
  if (!state.draft) return 'closed';
  if (c?.state !== 'in_progress') {
    return readAgain(page, NOT_IN_PROGRESS);
  }
  if (c.revision === state.revision) return 'not_saved';
  const own = lostSaveIn(c);
  if (!own) return 'conflict';
  adopt(c, own);
  return 'saved';
}
