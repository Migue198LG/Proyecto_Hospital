// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import { Router } from 'express';
import type { AppointmentReceiptData } from '../../shared/contract.js';
import { requirePatient, resolvePatientSubject } from '../auth.js';
import { config } from '../config.js';
import { execProc, sql } from '../db.js';
import { PARAMS, PROC_RECEIPT_DATA } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mocks from '../mocks.js';
import { pdfFieldTable, pdfHeader, pdfNote, renderPdf } from '../pdf.js';
import { toOffsetIso } from '../time.js';
import { onBadPathEncoding, parseIdText } from './catalog.js';

// GET /api/appointments/CIT-2026-000110/receipt.pdf?patientId=1: the receipt of a paid appointment as a PDF (D-52, D-76, UI-P05). The patient, or the guardian
// of a linked minor, only; the procedure checks the account against the patient again (51082) and answers 51019 for a foreign folio, so a foreign appointment
// is a 404 and the receipt of an unpaid one is a 409 RECEIPT_NOT_AVAILABLE (51112). Provisional reading of PD-6 and PD-7 (see SPEC-012): the receipt shows
// the payment data and the cancellation policy, never clinical data xd
export const receiptsRouter = Router();

const FOLIO = /^CIT-\d{4}-\d{6}$/;

// "dd/mm/aaaa hh:mm" in the hospital's fixed -06:00 offset, 24-hour; the receipt text is Spanish xd
export function localText(value: string | null): string {
  if (!value) return 'No disponible';
  const iso = value.length > 19 ? value : toOffsetIso(new Date(value));
  return `${iso.slice(8, 10)}/${iso.slice(5, 7)}/${iso.slice(0, 4)} ${iso.slice(11, 16)}`;
}

export async function receiptPdf(d: AppointmentReceiptData): Promise<Buffer> {
  return renderPdf(`Comprobante de cita ${d.folio}`, (doc) => {
    pdfHeader(doc, 'Comprobante de cita', `Folio ${d.folio}`);
    pdfFieldTable(doc, [
      ['Paciente', d.patient],
      ['Especialidad', d.specialty],
      ['Médico', d.doctor],
      ['Fecha y hora', `${localText(d.startAt)} a ${localText(d.endAt).slice(11)}`],
      ['Lugar', d.room],
      ['Estado de la cita', d.appointmentStatus],
      ['Monto pagado', `$${d.amount.toFixed(2)} ${d.currency}`],
      ['Fecha de pago', localText(d.paidAt)],
      ['Transacción', d.transactionId ?? 'No disponible'],
      ['Referencia de pago', d.paymentReference ?? 'No disponible'],
      ['Política de cancelación', d.policyName],
      ['Reembolso total', `${d.fullRefundPercent}% con al menos ${d.fullRefundHours} horas de anticipación`],
      ['Reembolso parcial', `${d.partialRefundPercent}% con al menos ${d.partialRefundHours} horas de anticipación`],
      ['Reembolso tardío', `${d.lateRefundPercent}% después de ese plazo`],
    ]);
    pdfNote(doc, 'Pago de demostración académica: no se realizó ningún cargo real. Registre su llegada con una identificación oficial, de 15 minutos antes a 15 minutos después de la hora de su cita.');
  });
}

receiptsRouter.get('/appointments/:folio/receipt.pdf', requirePatient, async (req, res) => {
  const folio = req.params.folio;
  if (typeof folio !== 'string' || !FOLIO.test(folio)) throw new AppError('VALIDATION_ERROR');
  const patientId = resolvePatientSubject(req, req.query.patientId === undefined ? undefined : parseIdText(req.query.patientId));
  let data: AppointmentReceiptData;
  if (config.useMocks) {
    data = mocks.receiptData(folio, patientId);
  } else {
    const [rows] = await execProc<Record<string, unknown>>(
      PROC_RECEIPT_DATA,
      {
        [PARAMS.actorAccountId]: { type: sql.Int, value: req.actor!.accountId },
        [PARAMS.patientId]: { type: sql.Int, value: patientId },
        [PARAMS.folio]: { type: sql.VarChar(20), value: folio },
      },
      { retryDeadlock: true },
    );
    const r = rows?.[0];
    if (!r) throw new AppError('INTERNAL_ERROR');
    const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
    data = {
      folio: String(r.folio),
      patient: String(r.patient),
      specialty: String(r.specialty),
      doctor: String(r.doctor),
      startAt: iso(r.startAt),
      endAt: iso(r.endAt),
      room: String(r.room),
      appointmentStatus: String(r.appointmentStatus),
      amount: Number(r.amount),
      currency: String(r.currency),
      paidAt: r.paidAt === null || r.paidAt === undefined ? null : iso(r.paidAt),
      transactionId: r.transactionId === null || r.transactionId === undefined ? null : String(r.transactionId),
      paymentReference: r.paymentReference === null || r.paymentReference === undefined ? null : String(r.paymentReference),
      policyName: String(r.policyName),
      fullRefundHours: Number(r.fullRefundHours),
      partialRefundHours: Number(r.partialRefundHours),
      fullRefundPercent: Number(r.fullRefundPercent),
      partialRefundPercent: Number(r.partialRefundPercent),
      lateRefundPercent: Number(r.lateRefundPercent),
    };
  }
  const pdf = await receiptPdf(data);
  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader('Content-Disposition', `attachment; filename="comprobante-${data.folio}.pdf"`);
  res.setHeader('Cache-Control', 'private, no-store');
  res.send(pdf);
});
receiptsRouter.use(onBadPathEncoding);
