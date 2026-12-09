// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
// The Express app without listening, so tests can call it without opening a port. index.ts starts it. xd
import path from 'node:path';
import express, { type ErrorRequestHandler } from 'express';
import type { Health } from '../shared/contract.js';
import { attachSession, requirePasswordChangeDone, requireSameOrigin } from './auth.js';
import { config } from './config.js';
import { getPool } from './db.js';
import { AppError, toApiError } from './errors.js';
import { requireHospitalNetwork } from './network.js';
import { accountsRouter } from './routes/accounts.js';
import { adminRouter } from './routes/admin.js';
import { adminCatalogsRouter } from './routes/adminCatalogs.js';
import { adminReviewRouter } from './routes/adminReview.js';
import { doctorPatientRecordRouter } from './routes/doctorPatientRecord.js';
import { doctorRecordsRouter } from './routes/doctorRecords.js';
import { cashierRouter } from './routes/cashier.js';
import { appointmentsRouter } from './routes/appointments.js';
import { authRouter } from './routes/auth.js';
import { healthRouter } from './routes/healthProfile.js';
import { cancellationsRouter, staffCancellationsRouter } from './routes/cancellations.js';
import { freeAppointmentsRouter, staffFreeAppointmentsRouter } from './routes/freeAppointments.js';
import { catalogRouter } from './routes/catalog.js';
import { listsRouter } from './routes/lists.js';
import { staffConsultationsRouter } from './routes/consultations.js';
import { meRouter } from './routes/me.js';
import { minorsRouter } from './routes/minors.js';
import { peopleRouter } from './routes/people.js';
import { patientsRouter } from './routes/patients.js';
import { publicPaymentRouter } from './routes/publicPayment.js';
import { paymentsRouter } from './routes/payments.js';
import { receiptsRouter } from './routes/receipts.js';
import { receptionRouter } from './routes/reception.js';
import { registrationRouter } from './routes/registration.js';
import { schedulesRouter } from './routes/schedules.js';
import { staffRouter } from './routes/staff.js';
import { temporaryPasswordsRouter } from './routes/temporaryPasswords.js';
import { ticketsRouter } from './routes/tickets.js';
import { servicesHospitalRouter } from './routes/servicesHospital.js';
import { servicesRouter } from './routes/services.js';
import { servicesStaffRouter } from './routes/servicesStaff.js';

export function createApp(): express.Express {
  const app = express();
  app.disable('x-powered-by');
  // Basic hardening headers on every response; no CORS (same origin only) xd
  app.use((_req, res, next) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('X-Frame-Options', 'DENY');
    res.setHeader('Referrer-Policy', 'no-referrer');
    next();
  });
  // Network check before body parsing, so a client outside the hospital gets 403 even with a malformed or huge body; every staff route,
  // the doctor's included, is on site only with no exception (D-41; D-122; D-134) xd
  app.use('/api/staff', requireHospitalNetwork);
  // Then the same-origin check for state-changing requests, before the body is read (CSRF defense, SPEC-009), the body, and the session xd
  app.use('/api', requireSameOrigin);
  app.use(express.json());
  app.use('/api', attachSession);
  // Deny by default for a session whose password someone else set (D-150; finding F1): only the five exact pairs stay open xd
  app.use('/api', requirePasswordChangeDone);

  let healthWarned = false;
  app.get('/api/health', async (_req, res) => {
    let body: Health;
    if (config.useMocks) {
      body = { ok: true, db: 'mock' };
    } else {
      try {
        await (await getPool()).request().query('SELECT 1 AS ok');
        body = { ok: true, db: 'up' };
      } catch (e) {
        // Log the failure once, never the password xd
        if (!healthWarned) {
          healthWarned = true;
          const err = e as { code?: string; message?: string };
          console.warn(`Health check: database down (${err.code ?? 'no code'}): ${err.message ?? ''}`);
        }
        body = { ok: false, db: 'down' };
      }
    }
    res.status(body.ok ? 200 : 503).json(body);
  });

  // Staff routes are mounted first and guarded by the hospital-network check (D-03/D-09/D-41; D-122: every doctor function on site, no exception); each route then runs session and role xd
  app.use('/api/staff', staffRouter, staffCancellationsRouter, accountsRouter, listsRouter, peopleRouter, staffConsultationsRouter, schedulesRouter);
  // L6: cashier under /api/staff/cashier/* and administrator log reads under /api/staff/admin/* (a deviation from the planned prefixes, recorded in SPEC-015 and SPEC-018); block 6: the administrator's catalog routes (A10, SPEC-017) xd
  app.use('/api/staff', cashierRouter, adminRouter, adminCatalogsRouter, staffFreeAppointmentsRouter);
  // Patient record and catalog change log (030_administracion_revision.sql; SPEC-018, ADM-28) xd
  app.use('/api/staff', adminReviewRouter);
  app.use('/api/staff', doctorRecordsRouter); // rubric 3P (038): the doctor's patient log and the history of issued prescriptions xd
  app.use('/api/staff', doctorPatientRecordRouter); // 041: the doctor's own profile, the record of a patient inside the D-24 window, a service result and an incomplete case xd
  app.use('/api/staff', ticketsRouter); // D-113; D-147: patient ticket for reception and the administrator
  app.use('/api/staff', servicesHospitalRouter); // D-94 in-hospital service purchases (reception and cashier), lane servicios-c xd
  app.use('/api/staff', temporaryPasswordsRouter); // D-136, D-149: a new temporary password for an existing account (reception and the administrator)
  app.use('/api/staff', receptionRouter); // block 5 (042): reception patients, status changes, details and replacements; GET /reception/patients/search is registered before /:patientId xd
  app.use('/api/staff', servicesStaffRouter); // carril servicios-a: reception check-in, day's services and technicians (D-84) xd
  app.use('/api/public', publicPaymentRouter); // 041: payment by folio and payment reference, no session (D-139); outside /api/staff, so no network check xd
  app.use('/api/auth', authRouter);
  app.use('/api', meRouter, minorsRouter, catalogRouter, appointmentsRouter, patientsRouter, cancellationsRouter, paymentsRouter, receiptsRouter, freeAppointmentsRouter);
  // Alta-perfil-paciente: registration of people (staff paths under /staff/registration keep the prefix-level network check above) and POST /auth/register xd
  app.use('/api', registrationRouter);
  // Alta-perfil-paciente: the patient's health profile (/me/health, /patients/:id/health, /me/profile) xd
  app.use('/api', healthRouter);
  app.use('/api', servicesRouter); // carril servicios-a: catalog, slots, online purchase and reads of the patient (M6) xd
  // Unknown API paths answer JSON instead of falling through to the static files xd
  app.use('/api', (_req, _res, next) => next(new AppError('NOT_FOUND')));

  // Production: serve the built web app (dist/server/server/index.js -> dist/web). The HTML pages go out with Cache-Control: no-store, so after
  // "Cerrar sesión" the browser's Back button cannot bring back a page with the previous user's data from its back/forward cache (finding F13 of
  // the security scan; the page-side half, a pageshow handler in app/web, is left to the team) xd
  const webDir = path.resolve(import.meta.dirname, '../../web');
  app.use(express.static(webDir, {
    setHeaders(res, filePath) {
      if (filePath.endsWith('.html')) res.setHeader('Cache-Control', 'no-store');
    },
  }));

  // Final handler: logs the real error, answers with a safe Spanish message xd
  const onError: ErrorRequestHandler = (err, _req, res, _next) => {
    if (res.headersSent || (err as { type?: string } | null)?.type === 'request.aborted') return; // nothing left to answer xd
    const { status, body } = toApiError(err);
    if (body.code === 'INTERNAL_ERROR') console.error(err);
    if (body.retryAfterMinutes !== undefined && (err as AppError).retryAfterSeconds !== undefined) res.setHeader('Retry-After', String((err as AppError).retryAfterSeconds));
    res.status(status).json(body);
  };
  app.use(onError);
  return app;
}
