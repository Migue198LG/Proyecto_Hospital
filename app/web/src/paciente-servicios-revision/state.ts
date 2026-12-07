// Owner: team front-paciente (UI-P10). Other teams change this file only through a reviewed PR.
// State of «Revisión y pago» of a service purchase (D-83; D-138; D-145).
import { readServices } from '../paciente-comun/draft.js';

export type Phase = 'pending' | 'verifying' | 'declined' | 'noanswer' | 'changed';

export const draft = readServices();
export const state: { phase: Phase; message: string } = { phase: 'pending', message: '' };
export const total = (): number => (draft?.lines ?? []).reduce((t, l) => t + l.price, 0);
