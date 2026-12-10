// Owner: team front-paciente (UI-P05). Other teams change this file only through a reviewed PR.
// One sentence about an incomplete-consultation case (D-57; D-79; D-80) and the extra line under each status.
import type { FreeBenefitItem } from '../../../../shared/contract.js';
import { formatDateTime } from '../../ui/format.js';
import type { Appointment } from '../../paciente-comun/records.js';
import { lowerFirst, payAction } from '../../paciente-comun/texts.js';
import { refundOf } from '../state.js';

export function caseLine(c: FreeBenefitItem): string {
  if (c.state === 'used') return `Caso ${c.folio}: agendó su cita de seguimiento sin costo${c.freeFolio ? ` (${c.freeFolio})` : ''}.`;
  // Canceling the follow-up loses the benefit: no other free appointment and no refund (D-80; D-82; RN-64) xd
  if (c.state === 'forfeited') return `Caso ${c.folio}: canceló su cita de seguimiento sin costo${c.freeFolio ? ` (${c.freeFolio})` : ''} y perdió ese beneficio; no hay otra cita sin costo ni reembolso.`;
  if (c.state === 'refund_chosen') {
    const r = refundOf(c.folio);
    return `Caso ${c.folio}: solicitó reembolso; ${r?.executedAt ? 'ya se realizó' : 'está en proceso'}.`;
  }
  return Date.parse(c.deadline) > Date.now()
    ? `Caso ${c.folio}: puede reagendarla sin costo hasta el ${lowerFirst(formatDateTime(c.deadline))}, o pedir reembolso.`
    : `Caso ${c.folio}: pasaron las 48 horas para reagendarla sin costo; solo puede pedir reembolso.`;
}

export function extraLine(a: Appointment): { text: string; late: boolean } | undefined {
  if (a.statusNo === 1) return { text: `${payAction(a)}; si no, la cita se cancela.`, late: true };
  if (a.statusNo === 3) return { text: 'Sin pago, sin reembolso', late: false };
  if (a.statusNo === 7) return { text: 'Sin reembolso', late: false };
  if (a.statusNo === 4 || a.statusNo === 5) {
    const r = refundOf(a.folio);
    return { text: r ? `Reembolso del ${r.percent}%` : 'Sin reembolso', late: false };
  }
  return undefined;
}
