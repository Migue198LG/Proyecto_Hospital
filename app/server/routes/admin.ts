// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// Administrator routes (lane L6, SPEC-018 minimum): the two audit-log reads of the administrator, read-only. Mounted under /api/staff behind the hospital
// network check of app.ts (RNF-03, D-41); each route then runs session and role before reading anything. Paths are /api/staff/admin/logs/* (a deviation
// from the planned /api/admin/logs of SPEC-018, recorded there). The catalog routes of SPEC-017 are not built in this lane (cut by the owner). xd
import { Router } from 'express';
import type { Request } from 'express';
import type { AccountEventLogItem, AppointmentStatusLogItem, ConsultationHistoryLogItem, LogPage } from '../../shared/contract.js';
import { requireStaffRole } from '../auth.js';
import { config } from '../config.js';
import { getPool, sql } from '../db.js';
import { PROC_ADMIN_ACCOUNT_EVENT_LOG, PROC_ADMIN_APPOINTMENT_STATUS_LOG, PROC_ADMIN_CONSULTATION_HISTORY } from '../dbNames.js';
import { AppError } from '../errors.js';
import * as mock from '../adminMock.js';
import { toOffsetIso } from '../time.js';
import { isRealDate, onBadPathEncoding } from './catalog.js';
import { ACTOR_ROLE, eventLabel, label, labelOrNull } from '../adminLabels.js';
import { pageParams } from './adminReview.js';

export const adminRouter = Router();

// The actor of every procedure is the session's institutional identifier (D-87), never a value of the request; an account without one has no session here xd
function adminIdentifier(req: Request): string {
  const id = req.actor?.identifier;
  if (!id) throw new AppError('SESSION_INVALID');
  return id;
}

// RN-17: the logs are read-only. Any verb other than GET and HEAD under /admin/logs is rejected after session and role, with nothing read or written xd
adminRouter.all(['/admin/logs', '/admin/logs/*splat'], requireStaffRole('administrator'), (req, _res, next) => {
  if (req.method === 'GET' || req.method === 'HEAD') return next();
  next(new AppError('METHOD_NOT_ALLOWED'));
});

// One query value as text: absent is undefined; a repeated or nested value is an invalid filter xd
function queryText(value: unknown): string | undefined {
  if (value === undefined) return undefined;
  if (typeof value !== 'string') throw new AppError('READ_FILTER_INVALID');
  return value;
}

// A local date YYYY-MM-DD that exists; anything else is an invalid period (the database still checks the order and the range) xd
function periodDate(value: unknown): string | null {
  const text = queryText(value);
  if (text === undefined) return null;
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(text);
  if (!m || !isRealDate(Number(m[1]), Number(m[2]), Number(m[3]))) throw new AppError('PERIOD_INVALID');
  return text;
}

function wholeNumber(value: unknown, fallback: number): number {
  const text = queryText(value);
  if (text === undefined) return fallback;
  if (!/^\d{1,7}$/.test(text)) throw new AppError('READ_FILTER_INVALID');
  return Number(text);
}

function parseFilters(req: Request): mock.LogFilters {
  const folio = queryText(req.query.folio);
  if (folio !== undefined && folio.length > 100) throw new AppError('READ_FILTER_INVALID');
  return { from: periodDate(req.query.from), to: periodDate(req.query.to), folio: folio === undefined ? null : folio, page: wholeNumber(req.query.page, 1), pageSize: wholeNumber(req.query.pageSize, 25) };
}

const iso = (v: unknown) => (v instanceof Date ? toOffsetIso(v) : String(v));
const textOrNull = (v: unknown) => (v === null || v === undefined ? null : String(v));

// Runs one log procedure: one page in the only result set and the number of rows of the filter in the OUTPUT parameter @total xd
async function runLog(proc: string, identifier: string, f: mock.LogFilters): Promise<{ rows: Array<Record<string, unknown>>; total: number }> {
  const request = (await getPool())
    .request()
    .input('identificador_administrador', sql.VarChar(20), identifier)
    .input('desde', sql.Date, f.from === null ? null : new Date(`${f.from}T00:00:00Z`)) // UTC midnight: the server's time zone cannot shift the day xd
    .input('hasta', sql.Date, f.to === null ? null : new Date(`${f.to}T00:00:00Z`))
    .input('folio', sql.VarChar(8000), f.folio)
    .input('pagina', sql.Int, f.page)
    .input('tamano', sql.Int, f.pageSize)
    .output('total', sql.Int);
  const result = await request.execute(proc);
  return { rows: result.recordset as unknown as Array<Record<string, unknown>>, total: Number(result.output.total ?? 0) };
}

// GET /api/staff/admin/logs/appointment-status?from=&to=&folio=&page=&pageSize= (ADM-25). from and to are local dates, both ends included xd
adminRouter.get('/admin/logs/appointment-status', requireStaffRole('administrator'), async (req, res) => {
  const f = parseFilters(req);
  const identifier = adminIdentifier(req);
  if (config.useMocks) return res.json(mock.appointmentStatusLog(f));
  const { rows, total } = await runLog(PROC_ADMIN_APPOINTMENT_STATUS_LOG, identifier, f);
  const body: LogPage<AppointmentStatusLogItem> = {
    total,
    page: f.page,
    pageSize: f.pageSize,
    items: rows.map((r) => ({
      logId: Number(r.logId),
      loggedAt: iso(r.loggedAt),
      folio: String(r.folio),
      previousStatus: String(r.previousStatus),
      newStatus: String(r.newStatus),
      cost: Number(r.cost),
      policy: String(r.policy),
      band: textOrNull(r.band),
      refundedAmount: Number(r.refundedAmount),
      actor: String(r.actor),
      reason: textOrNull(r.reason),
    })),
  };
  res.json(body);
});

// GET /api/staff/admin/logs/consultation-history (ADM-27): no clinical column; the prescription folio only for a completed, issued consultation (D-42) xd
adminRouter.get('/admin/logs/consultation-history', requireStaffRole('administrator'), async (req, res) => {
  const f = parseFilters(req);
  const identifier = adminIdentifier(req);
  if (config.useMocks) return res.json(mock.consultationHistoryLog(f));
  const { rows, total } = await runLog(PROC_ADMIN_CONSULTATION_HISTORY, identifier, f);
  const body: LogPage<ConsultationHistoryLogItem> = {
    total,
    page: f.page,
    pageSize: f.pageSize,
    items: rows.map((r) => ({
      logId: Number(r.logId),
      loggedAt: iso(r.loggedAt),
      username: textOrNull(r.username),
      role: String(r.role),
      ip: textOrNull(r.ip),
      folio: String(r.folio),
      doctor: String(r.doctor),
      patient: String(r.patient),
      prescriptionFolio: textOrNull(r.prescriptionFolio),
      outcome: r.outcome as ConsultationHistoryLogItem['outcome'],
      specialty: String(r.specialty),
      room: String(r.room),
    })),
  };
  res.json(body);
});

// GET /api/staff/admin/logs/account-events?from=&to=&type=&account=&page=&pageSize= (UI-A06, D-120; block 6). Only the administrator reads it. eventType is open text (blocks 3-5 add
// types), so an unknown type gets a fallback label. The text typed at a failed sign-in (acceso_intentado) is never returned: it can be a password typed in the wrong box xd
adminRouter.get('/admin/logs/account-events', requireStaffRole('administrator'), async (req, res) => {
  const { page, pageSize } = pageParams(req);
  const from = periodDate(req.query.from);
  const to = periodDate(req.query.to);
  if (from !== null && to !== null && to < from) throw new AppError('PERIOD_INVALID');
  const type = queryText(req.query.type);
  if (type !== undefined && !/^[a-z_]{1,32}$/.test(type)) throw new AppError('READ_FILTER_INVALID');
  const accountRaw = queryText(req.query.account);
  const account = accountRaw === undefined ? undefined : accountRaw.trim();
  if (account !== undefined && (account.length < 1 || account.length > 254)) throw new AppError('READ_FILTER_INVALID');
  const identifier = adminIdentifier(req);
  const f: mock.AccountEventFilters = { from, to, type: type ?? null, account: account ?? null, page, pageSize };
  let total: number;
  let rows: Array<Record<string, unknown>>;
  if (config.useMocks) {
    const m = mock.accountEventLog(f);
    total = m.total;
    rows = m.items as unknown as Array<Record<string, unknown>>;
  } else {
    const result = await (await getPool())
      .request()
      .input('identificador_administrador', sql.VarChar(20), identifier)
      .input('desde', sql.Date, from === null ? null : new Date(`${from}T00:00:00Z`))
      .input('hasta', sql.Date, to === null ? null : new Date(`${to}T00:00:00Z`))
      .input('tipo_evento', sql.VarChar(40), f.type)
      .input('cuenta', sql.NVarChar(254), f.account)
      .input('pagina', sql.Int, page)
      .input('tamano', sql.Int, pageSize)
      .output('total', sql.Int)
      .execute(PROC_ADMIN_ACCOUNT_EVENT_LOG);
    rows = result.recordset as unknown as Array<Record<string, unknown>>;
    total = Number(result.output.total ?? 0);
  }
  // Explicit mapping: no other column of the row, and never the typed text, reaches the JSON xd
  const body: LogPage<AccountEventLogItem> = {
    total, page, pageSize,
    items: rows.map((r) => {
      const eventType = String(r.eventType);
      const actorType = String(r.actorType);
      const subjectRole = textOrNull(r.subjectRole);
      return {
        logId: Number(r.logId), loggedAt: iso(r.loggedAt), eventType, eventLabel: eventLabel(eventType), subjectAccount: textOrNull(r.subjectAccount), subjectRole,
        subjectRoleLabel: labelOrNull(ACTOR_ROLE, subjectRole), subjectName: textOrNull(r.subjectName), previousValue: textOrNull(r.previousValue), newValue: textOrNull(r.newValue),
        actorType, actorTypeLabel: label(ACTOR_ROLE, actorType), actor: textOrNull(r.actor), ip: textOrNull(r.ip), reason: textOrNull(r.reason),
      };
    }),
  };
  res.json(body);
});

adminRouter.use(onBadPathEncoding);
