// Owner: team front-recepcion (UI-R08). Other teams change this file only through a reviewed PR.
// State of «Citas sin costo»: the patient's benefits; the booking has its own page (D-80; D-102).
import type { FreeBenefitItem } from '../../../shared/contract.js';

export interface FreeState {
  patientId: string;
  patientError: string | undefined;
  status: 'idle' | 'loading' | 'ready' | 'failed';
  loadError: string;
  benefits: FreeBenefitItem[];
}

export const state: FreeState = { patientId: '', patientError: undefined, status: 'idle', loadError: '', benefits: [] };

export const STATE_TEXT: Record<FreeBenefitItem['state'], string> = {
  available: 'Disponible', used: 'Ya agendada', forfeited: 'Perdida', refund_chosen: 'Eligió reembolso', expired: 'Vencida',
};

export const REASON_TEXT: Record<FreeBenefitItem['reason'], string> = {
  incomplete_consultation: 'Consulta incompleta', no_show: 'Inasistencia',
};
