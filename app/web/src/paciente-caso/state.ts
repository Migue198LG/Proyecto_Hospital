// Owner: team front-paciente (UI-P13). Other teams change this file only through a reviewed PR.
// State of «Consulta incompleta»: the case, the option picked and the confirmation of the refund.
import type { Records } from '../paciente-comun/records.js';

export type Pick = 'follow' | 'refund';

export interface CaseState {
  status: 'loading' | 'ready' | 'failed';
  error: string;
  records: Records;
  pick: Pick | undefined;
  tried: boolean;
  confirming: boolean;
  sending: boolean;
  notice: string;
  /** True when the notice is the Spanish message of an error (the refund could not be requested). xd */
  failed: boolean;
}

export const caseId = new URLSearchParams(location.search).get('caso') ?? '';

export const state: CaseState = {
  status: 'loading', error: '', records: { appointments: [], cases: [], replacements: [], refunds: [] }, pick: undefined, tried: false, confirming: false, sending: false, notice: '', failed: false,
};

export const current = (): Records['cases'][number] | undefined => state.records.cases.find((c) => c.item.folio === caseId);
export const appointment = (folio: string | null): Records['appointments'][number] | undefined => state.records.appointments.find((a) => a.folio === folio);
