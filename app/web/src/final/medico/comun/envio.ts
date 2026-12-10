// Owner: team front-medico (UI-D06). Other teams change this file only through a reviewed PR. xd
// Sends a cancellation request and tells what the server really holds afterwards: a lost answer is unknown until the lists are read again (D-145). xd
import type { ErrorCode } from '../../../../../shared/contract.js';
import { isLost } from '../../../api.js';
import { doctorApi } from '../../../api-medico.js';
import { message } from '../../../ui/controls.js';
import { errorCode, errorText, isOffNetwork, showFailure } from './fallo.js';
import type { DoctorFrame } from './marco.js';
import { requestOf } from './solicitudes.js';

const SENT = 'Solicitud enviada a recepción.';
const UNKNOWN = 'No hubo respuesta del servidor y no se sabe si la solicitud se envió. Vuelva a cargar las solicitudes antes de intentarlo otra vez.';

export interface SendResult {
  sent: boolean;
  text: string;
  /** Set when the lists could not be read again after the send. xd */
  reloadError?: unknown;
}

// No answer, or a 5xx of this operation (the server or its database failed): the request may be saved. xd
const SERVER_FAILED: readonly ErrorCode[] = ['INTERNAL_ERROR', 'DB_UNAVAILABLE'];
export const isUnknown = (error: unknown): boolean => isLost(error) || SERVER_FAILED.includes(errorCode(error));

/** Sends the reason, runs `reload` (requests and appointments) and returns the result as the server has it. xd */
export async function sendRequest(folio: string, reason: string, reload: () => Promise<void>): Promise<SendResult> {
  const before = requestOf(folio)?.requestId;
  let failure: { error: unknown } | undefined;
  try {
    await doctorApi.requestCancellation({ folio, reason });
  } catch (error) {
    failure = { error };
  }
  const notSent = failure ? `No se envió la solicitud. ${errorText(failure.error)}` : '';
  // Outside the network the server refused it before reading it, and the lists cannot be read either. xd
  if (failure && isOffNetwork(failure.error)) return { sent: false, text: notSent };
  const unknown = failure !== undefined && isUnknown(failure.error);
  try {
    await reload();
  } catch (reloadError) {
    return { sent: !failure, text: failure ? (unknown ? UNKNOWN : notSent) : SENT, reloadError };
  }
  const now = requestOf(folio)?.requestId;
  const sent = !failure || (unknown && now !== undefined && now !== before);
  return { sent, text: sent ? SENT : notSent };
}

/** Nothing could be read after a write: the failed load with its retry, and above it what is known of the write. xd */
export function showUnread(frame: DoctorFrame, r: SendResult, onRetry: () => void): void {
  showFailure(frame.main, frame.live, r.reloadError, onRetry);
  const box = message(r.sent ? 'ok' : 'error', r.text);
  box.setAttribute('tabindex', '-1');
  frame.main.prepend(box);
  frame.live.textContent = r.text;
  box.focus();
}
