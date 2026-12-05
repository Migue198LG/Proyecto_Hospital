// Owner: server/DB team (project owner). Changes through a reviewed PR. xd
import path from 'node:path';
import express, { type ErrorRequestHandler } from 'express';
import type { Health } from '../shared/contract.js';
import { config } from './config.js';
import { closePool, getPool } from './db.js';
import { AppError, toApiError } from './errors.js';
import { requireHospitalNetwork } from './network.js';
import { appointmentsRouter } from './routes/appointments.js';
import { cancellationsRouter, staffCancellationsRouter } from './routes/cancellations.js';
import { catalogRouter } from './routes/catalog.js';
import { patientsRouter } from './routes/patients.js';
import { startScheduler, stopScheduler } from './scheduler.js';
import { staffRouter } from './routes/staff.js';

const app = express();
app.disable('x-powered-by');
// Basic hardening headers on every response; no CORS (same origin only) xd
app.use((_req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'no-referrer');
  next();
});
// Network check before body parsing, so a client outside the hospital gets 403 even with a malformed or huge body xd
app.use('/api/staff', requireHospitalNetwork);
app.use(express.json());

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

// Staff routes are mounted first and guarded by the hospital-network check (D-03/D-09/D-41) xd
app.use('/api/staff', staffRouter, staffCancellationsRouter);
app.use('/api', catalogRouter, appointmentsRouter, patientsRouter, cancellationsRouter);
// Unknown API paths answer JSON instead of falling through to the static files xd
app.use('/api', (_req, _res, next) => next(new AppError('NOT_FOUND')));

// Production: serve the built web app (dist/server/server/index.js -> dist/web) xd
const webDir = path.resolve(import.meta.dirname, '../../web');
app.use(express.static(webDir));

// Final handler: logs the real error, answers with a safe Spanish message xd
const onError: ErrorRequestHandler = (err, _req, res, _next) => {
  if (res.headersSent || (err as { type?: string } | null)?.type === 'request.aborted') return; // nothing left to answer xd
  const { status, body } = toApiError(err);
  if (body.code === 'INTERNAL_ERROR') console.error(err);
  res.status(status).json(body);
};
app.use(onError);

if (config.useMocks) {
  console.log('Mode: mocks');
} else {
  console.log(`Mode: database (${config.db.server}:${config.db.port}, db ${config.db.database}, user ${config.db.user || '(none)'})`);
  // Provisional actor (D-87): a wrong value makes arrivals fail with a logged 51016, so it is shown at startup; not a secret xd
  console.log(`Demo receptionist (DEMO_RECEPTIONIST_LOGIN): ${config.demoActors.receptionist}; it must be an active receptionist account.`);
  console.log(`Demo doctor (DEMO_DOCTOR_LOGIN): ${config.demoActors.doctor}; it must be an active doctor account.`); // a wrong value makes the doctor's request fail with a logged 51022 xd
}

const server = app.listen(config.port, (err?: Error) => {
  if (err) return; // Express 5 also passes listen errors here; the 'error' handler below reports them xd
  const { hospitalCidrs, trustedProxies } = config.network;
  console.log(`Hospital network CIDRs: ${hospitalCidrs.length}; trusted proxies: ${trustedProxies.length}`);
  if (hospitalCidrs.length === 0) console.warn('WARNING: HOSPITAL_NETWORK_CIDRS is empty; staff routes deny every request (fail closed).');
  console.log(`Server on http://localhost:${config.port} (${config.useMocks ? 'mocks' : 'database'})`);
  if (!config.useMocks) {
    void checkPrivileges();
    startScheduler();
  }
});
server.requestTimeout = 30000;
server.headersTimeout = 31000;

server.on('error', (err: NodeJS.ErrnoException) => {
  console.error(err.code === 'EADDRINUSE' ? `Port ${config.port} is already in use` : `Server error: ${err.message}`);
  process.exit(1);
});

// Database mode: warn loudly if the login is too powerful (D-51) xd
async function checkPrivileges(): Promise<void> {
  try {
    const r = await (await getPool()).request().query('SELECT IS_SRVROLEMEMBER(\'sysadmin\') AS sa, IS_MEMBER(\'db_owner\') AS dbo');
    const row = r.recordset[0] as { sa: number | null; dbo: number | null } | undefined;
    if (row?.sa === 1 || row?.dbo === 1) {
      console.warn('WARNING: ################ the DB login is sysadmin or db_owner; the app should run as app_hospital with EXECUTE/SELECT only, D-51 ################');
    }
  } catch (e) {
    console.warn('Privilege check skipped:', (e as { code?: string }).code ?? 'error');
  }
}

let shuttingDown = false;
function shutdown(): void {
  if (shuttingDown) return;
  shuttingDown = true;
  setTimeout(() => process.exit(1), 10000).unref();
  // Stop accepting; exit only after in-flight requests finish, then close the pool. xd
  server.close(() => {
    void stopScheduler().then(closePool).then(() => process.exit(0));
  });
  server.closeIdleConnections?.(); // idle keep-alive sockets must not hold the shutdown xd
}
process.on('SIGINT', shutdown);
process.on('SIGTERM', shutdown);
